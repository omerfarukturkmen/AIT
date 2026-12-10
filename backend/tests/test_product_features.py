"""Migrations, background analysis, video retention, password reset,
e-mail verification and Google/Apple sign-in."""

from __future__ import annotations

import email
import os
import re
import sqlite3
import subprocess
import sys
import textwrap
import time
from datetime import datetime, timedelta
from pathlib import Path

import jwt
import pytest

from tests.conftest import DEVICE_HEADERS
from cryptography.hazmat.primitives.asymmetric import rsa
from fastapi.testclient import TestClient

from tests.conftest import BACKEND_DIR, OUTBOX_DIR
from tests.test_api_security import MP4_BYTES, _fake_analysis, _signup, _upload

import account_recovery  # noqa: E402
import ai_analyzer  # noqa: E402
import analysis_jobs  # noqa: E402
import quota  # noqa: E402
import auth  # noqa: E402
import mailer  # noqa: E402
import main  # noqa: E402
import models  # noqa: E402
import social_auth  # noqa: E402
from database import SessionLocal  # noqa: E402

PASSWORD = "guclu1234"


@pytest.fixture()
def client(monkeypatch):
    db = SessionLocal()
    for table in (
        models.UserState,
        models.DeviceChange,
        models.VideoUpload,
        models.AnalysisResult,
        models.Video,
        models.AuthSession,
        models.OneTimeCode,
        models.SocialIdentity,
        models.User,
    ):
        db.query(table).delete()
    db.commit()
    db.close()
    for message in OUTBOX_DIR.glob("*.eml"):
        message.unlink()
    monkeypatch.setattr(ai_analyzer, "analyze_video", _fake_analysis)
    with TestClient(main.app, raise_server_exceptions=False, headers=DEVICE_HEADERS) as test_client:
        yield test_client


def _latest_code() -> str:
    newest = max(OUTBOX_DIR.glob("*.eml"), key=os.path.getmtime)
    body = email.message_from_bytes(newest.read_bytes()).get_payload(decode=True)
    return re.search(rb"\b(\d{6})\b", body).group(1).decode()


def _login(client, email_address, password=PASSWORD):
    return client.post("/auth/login", json={"email": email_address, "password": password})


# --- Migrations -----------------------------------------------------------


def test_migrations_upgrade_a_pre_auth_database(tmp_path):
    """The original schema (plaintext users table) upgrades without data loss."""
    db_file = tmp_path / "legacy.db"
    con = sqlite3.connect(db_file)
    con.executescript(
        """
        CREATE TABLE users (id INTEGER PRIMARY KEY, username VARCHAR UNIQUE, password VARCHAR);
        CREATE TABLE videos (id INTEGER PRIMARY KEY, filename VARCHAR, owner_id INTEGER,
            exercise_type VARCHAR, score INTEGER, repetition_count INTEGER, feedback VARCHAR);
        CREATE TABLE analysis_results (id INTEGER PRIMARY KEY, video_id INTEGER,
            exercise_type VARCHAR, score INTEGER, repetition_count INTEGER,
            feedback VARCHAR, status VARCHAR, created_at DATETIME);
        INSERT INTO users (id, username, password) VALUES (1, 'eski', 'x');
        INSERT INTO videos (id, filename, owner_id) VALUES (1, 'IMG.mp4', 1);
        """
    )
    con.commit()
    con.close()

    script = textwrap.dedent(
        """
        import sys
        sys.path.insert(0, sys.argv[1])
        import migrate
        migrate.upgrade_database()
        migrate.upgrade_database()
        """
    )
    env = {**os.environ, "DATABASE_URL": "sqlite:///" + str(db_file).replace("\\", "/")}
    result = subprocess.run(
        [sys.executable, "-c", script, str(BACKEND_DIR)],
        capture_output=True, text=True, env=env, cwd=str(tmp_path), timeout=120,
    )
    assert result.returncode == 0, result.stderr[-2000:]

    con = sqlite3.connect(db_file)
    tables = {r[0] for r in con.execute("select name from sqlite_master where type='table'")}
    user_columns = {r[1] for r in con.execute("pragma table_info(users)")}
    assert {"auth_sessions", "one_time_codes", "social_identities"} <= tables
    assert {"password_hash", "full_name", "email_verified"} <= user_columns
    assert "password" not in user_columns  # plaintext column dropped
    assert con.execute("select username from users").fetchall() == [("eski",)]
    assert con.execute("select count(*) from videos").fetchone() == (1,)
    analysis_columns = {r[1] for r in con.execute("pragma table_info(analysis_results)")}
    assert {"error_code", "set_group", "set_index"} <= analysis_columns
    tables_after = {r[0] for r in con.execute("select name from sqlite_master")}
    assert "user_states" in tables_after
    assert con.execute("select version_num from alembic_version").fetchone() == (
        "0008_free_video_quota",
    )
    con.close()


# --- Background analysis --------------------------------------------------


def test_upload_returns_pending_then_result_is_polled(client, monkeypatch):
    queued = []
    monkeypatch.setattr(analysis_jobs, "submit", queued.append)
    _, alice = _signup(client, "alice@example.com")

    upload = _upload(client, alice)
    analysis_id = upload.json()["data"]["analysis_id"]

    assert upload.status_code == 202
    assert upload.json()["data"]["analysis_status"] == "pending"
    pending = client.get(f"/analysis/{analysis_id}", headers=alice).json()
    assert pending["status"] == "pending"

    analysis_jobs.run_analysis(queued.pop())
    done = client.get(f"/analysis/{analysis_id}", headers=alice).json()

    assert done["status"] == "success"
    assert done["data"]["analysis_status"] == "completed"
    assert done["data"]["repetition_count"] == 3


def test_analysis_list_is_newest_first_with_results(client):
    _, alice = _signup(client, "alice@example.com")
    first = _upload(client, alice).json()["data"]["analysis_id"]
    second = _upload(client, alice).json()["data"]["analysis_id"]

    analyses = client.get("/analyses", headers=alice).json()["analyses"]

    assert [a["analysis_id"] for a in analyses] == [second, first]
    assert analyses[0]["result"]["data"]["score"] == 80


def test_sets_of_one_exercise_share_a_group(client):
    _, alice = _signup(client, "alice@example.com")
    group = "3f2b6c1e-9a7d-4f0e-8b1c-2d3e4f5a6b7c"
    ids = [
        _upload(client, alice, set_group=group, set_index=str(n)).json()["data"][
            "analysis_id"
        ]
        for n in (1, 2, 3)
    ]

    for n, analysis_id in enumerate(ids, start=1):
        data = client.get(f"/analysis/{analysis_id}", headers=alice).json()["data"]
        assert data["set_group"] == group
        assert data["set_index"] == n
    listed = client.get("/analyses", headers=alice).json()["analyses"]
    assert {(a["set_group"], a["set_index"]) for a in listed} == {
        (group, 1),
        (group, 2),
        (group, 3),
    }

    # A single video has no group.
    single = _upload(client, alice).json()["data"]
    assert single["set_group"] is None and single["set_index"] is None


@pytest.mark.parametrize(
    "fields",
    [
        {"set_group": "../../etc", "set_index": "1"},
        {"set_group": "3f2b6c1e-9a7d-4f0e", "set_index": "4"},
        {"set_group": "3f2b6c1e-9a7d-4f0e"},
        {"set_index": "1"},
    ],
)
def test_invalid_set_fields_are_rejected(client, fields):
    _, alice = _signup(client, "alice@example.com")
    assert _upload(client, alice, **fields).status_code in (400, 422)


# --- App data kept on the server ------------------------------------------


def test_app_data_follows_the_account(client):
    _, alice = _signup(client, "alice@example.com")
    _, bob = _signup(client, "bob@example.com")
    body = {"heightCm": 170, "weights": [{"date": "2026-12-01", "kg": 80}]}

    assert client.get("/me/state").status_code == 401
    saved = client.put(
        "/me/state/body", headers=alice, json={"data": body, "updated_at": 1000}
    )
    assert saved.status_code == 200

    # Another device of the same account reads it; other users do not.
    assert client.get("/me/state", headers=alice).json() == {
        "body": {"data": body, "updated_at": 1000}
    }
    assert client.get("/me/state", headers=bob).json() == {}


def test_the_newest_write_wins(client):
    _, alice = _signup(client, "alice@example.com")
    put = lambda data, ts: client.put(  # noqa: E731
        "/me/state/program.v2", headers=alice, json={"data": data, "updated_at": ts}
    )
    put({"level": "beginner"}, 2000)
    # An offline phone catching up with an older copy does not overwrite.
    assert put({"level": "advanced"}, 1500).json()["updated_at"] == 2000
    state = client.get("/me/state", headers=alice).json()
    assert state["program.v2"]["data"] == {"level": "beginner"}
    put({"level": "advanced"}, 2500)
    state = client.get("/me/state", headers=alice).json()
    assert state["program.v2"]["data"] == {"level": "advanced"}


def test_only_known_and_reasonably_small_documents_are_stored(client):
    _, alice = _signup(client, "alice@example.com")
    unknown = client.put(
        "/me/state/secrets", headers=alice, json={"data": 1, "updated_at": 1}
    )
    assert unknown.status_code == 404
    huge = client.put(
        "/me/state/profile.photo",
        headers=alice,
        json={"data": "x" * 500_000, "updated_at": 1},
    )
    assert huge.status_code == 413


def test_deleting_the_account_deletes_app_data(client):
    _, alice = _signup(client, "alice@example.com")
    client.put("/me/state/favorites", headers=alice, json={"data": ["squat"], "updated_at": 1})
    deleted = client.request("DELETE", "/auth/me", headers=alice, json={"password": PASSWORD})
    assert deleted.status_code == 200
    db = SessionLocal()
    assert db.query(models.UserState).count() == 0
    db.close()


# --- Account deletion needs the password or an e-mailed code -------------


def _delete(client, headers, **body):
    return client.request("DELETE", "/auth/me", headers=headers, json=body or None)


def _account_exists(email_address):
    db = SessionLocal()
    try:
        return db.query(models.User).filter(models.User.username == email_address).count() == 1
    finally:
        db.close()


def test_open_session_alone_cannot_delete_the_account(client):
    _, alice = _signup(client, "alice@example.com")

    assert _delete(client, alice).status_code == 400
    assert _delete(client, alice, password="").status_code == 400
    assert _delete(client, alice, password="yanlisSifre1").status_code == 400
    assert _account_exists("alice@example.com")
    assert client.get("/auth/me", headers=alice).status_code == 200


def test_account_is_deleted_with_the_right_password(client):
    _, alice = _signup(client, "alice@example.com")

    assert _delete(client, alice, password=PASSWORD).status_code == 200
    assert not _account_exists("alice@example.com")


def test_wrong_password_attempts_are_limited(client):
    _, alice = _signup(client, "alice@example.com")
    statuses = [
        _delete(client, alice, password=f"yanlis{i}abc").status_code for i in range(11)
    ]
    assert statuses[:10] == [400] * 10
    assert statuses[10] == 429
    assert _account_exists("alice@example.com")


def test_account_is_deleted_with_an_emailed_code(client):
    _, alice = _signup(client, "alice@example.com")
    sent = client.post("/auth/account-deletion/request", headers=alice)
    code = _latest_code()

    assert sent.status_code == 202
    wrong = "000000" if code != "000000" else "111111"
    assert _delete(client, alice, code=wrong).status_code == 400
    assert _account_exists("alice@example.com")
    assert _delete(client, alice, code=code).status_code == 200
    assert not _account_exists("alice@example.com")


def test_other_codes_do_not_delete_the_account(client):
    _, alice = _signup(client, "alice@example.com")
    verification_code = _latest_code()  # sent at sign-up
    client.post("/auth/password-reset/request", json={"email": "alice@example.com"})
    reset_code = _latest_code()

    assert _delete(client, alice, code=verification_code).status_code == 400
    assert _delete(client, alice, code=reset_code).status_code == 400
    assert _account_exists("alice@example.com")


def test_deletion_code_needs_a_session(client):
    assert client.post("/auth/account-deletion/request").status_code == 401


def test_limits_concurrent_analyses_per_user(client, monkeypatch):
    monkeypatch.setattr(analysis_jobs, "submit", lambda analysis_id: None)
    _, alice = _signup(client, "alice@example.com")

    for _ in range(main.MAX_ACTIVE_ANALYSES_PER_USER):
        assert _upload(client, alice).status_code == 202

    assert _upload(client, alice).status_code == 429


def test_interrupted_analyses_are_marked_failed(client, monkeypatch):
    monkeypatch.setattr(analysis_jobs, "submit", lambda analysis_id: None)
    _, alice = _signup(client, "alice@example.com")
    analysis_id = _upload(client, alice).json()["data"]["analysis_id"]

    assert analysis_jobs.fail_interrupted_analyses() == 1

    data = client.get(f"/analysis/{analysis_id}", headers=alice).json()
    assert data["status"] == "failed"
    assert "tekrar yükle" in data["data"]["feedback"]
    assert data["data"]["error_code"] == "analysis_interrupted"


def test_failed_analysis_reports_a_code_the_app_can_translate(client, monkeypatch):
    def _too_short(*_args, **_kwargs):
        raise ai_analyzer.AnalysisError(
            "Video too short: 1.0s", status_code=422, code="video_too_short"
        )

    monkeypatch.setattr(ai_analyzer, "analyze_video", _too_short)
    _, alice = _signup(client, "alice@example.com")
    analysis_id = _upload(client, alice).json()["data"]["analysis_id"]

    data = client.get(f"/analysis/{analysis_id}", headers=alice).json()
    assert data["status"] == "failed"
    assert data["data"]["error_code"] == "video_too_short"
    # Older app versions still get the Turkish text, and no internals.
    assert data["data"]["feedback"] == ai_analyzer.TOO_SHORT_MESSAGE
    assert "1.0s" not in str(data)


def test_unexpected_failures_get_the_generic_code(client, monkeypatch):
    def _crash(*_args, **_kwargs):
        raise RuntimeError("/srv/secret/path exploded")

    monkeypatch.setattr(ai_analyzer, "analyze_video", _crash)
    _, alice = _signup(client, "alice@example.com")
    analysis_id = _upload(client, alice).json()["data"]["analysis_id"]

    data = client.get(f"/analysis/{analysis_id}", headers=alice).json()
    assert data["data"]["error_code"] == "analysis_failed"
    assert "secret" not in str(data)


# --- Video retention ------------------------------------------------------


def _age_video(video_id: int, days: int) -> str:
    db = SessionLocal()
    video = db.get(models.Video, video_id)
    video.created_at = models.utcnow() - timedelta(days=days)
    db.commit()
    path = analysis_jobs.video_path(video)
    db.close()
    return path


def test_retention_deletes_old_files_and_keeps_results(client):
    _, alice = _signup(client, "alice@example.com")
    old = _upload(client, alice).json()["data"]
    recent = _upload(client, alice).json()["data"]
    old_path = _age_video(old["video_id"], 31)
    recent_path = _age_video(recent["video_id"], 5)

    assert analysis_jobs.delete_expired_videos(retention_days=30) == 1

    assert not os.path.exists(old_path)
    assert os.path.exists(recent_path)
    result = client.get(f"/analysis/{old['analysis_id']}", headers=alice).json()
    assert result["data"]["score"] == 80  # the analysis survives the file


def test_retention_skips_legacy_rows_and_running_analyses(client, monkeypatch):
    _, alice = _signup(client, "alice@example.com")
    legacy = _upload(client, alice).json()["data"]
    db = SessionLocal()
    db.get(models.Video, legacy["video_id"]).created_at = None  # pre-policy row
    db.commit()
    db.close()

    monkeypatch.setattr(analysis_jobs, "submit", lambda analysis_id: None)
    running = _upload(client, alice).json()["data"]
    running_path = _age_video(running["video_id"], 90)

    assert analysis_jobs.delete_expired_videos(retention_days=30) == 0
    assert os.path.exists(running_path)
    assert analysis_jobs.delete_expired_videos(retention_days=0) == 0


# --- Password reset -------------------------------------------------------


def test_password_reset_flow(client):
    _signup(client, "alice@example.com")
    old_session = _login(client, "alice@example.com").json()["access_token"]

    response = client.post("/auth/password-reset/request", json={"email": "alice@example.com"})
    code = _latest_code()

    assert response.status_code == 202
    wrong = client.post(
        "/auth/password-reset/confirm",
        json={"email": "alice@example.com", "code": "000000" if code != "000000" else "111111",
              "new_password": "yeniSifre99"},
    )
    assert wrong.status_code == 400

    ok = client.post(
        "/auth/password-reset/confirm",
        json={"email": "alice@example.com", "code": code, "new_password": "yeniSifre99"},
    )
    assert ok.status_code == 200
    assert _login(client, "alice@example.com").status_code == 401
    assert _login(client, "alice@example.com", "yeniSifre99").status_code == 200
    me = client.get("/auth/me", headers={"Authorization": f"Bearer {old_session}"})
    assert me.status_code == 401  # all sessions ended
    # A used code cannot be replayed.
    replay = client.post(
        "/auth/password-reset/confirm",
        json={"email": "alice@example.com", "code": code, "new_password": "baskaSifre77"},
    )
    assert replay.status_code == 400


def test_password_reset_does_not_reveal_accounts(client):
    _signup(client, "alice@example.com")
    known = client.post("/auth/password-reset/request", json={"email": "alice@example.com"})
    unknown = client.post("/auth/password-reset/request", json={"email": "yok@example.com"})

    assert known.status_code == unknown.status_code == 202
    assert known.json() == unknown.json()


def test_reset_code_locks_after_too_many_attempts(client):
    _signup(client, "alice@example.com")
    client.post("/auth/password-reset/request", json={"email": "alice@example.com"})
    code = _latest_code()
    wrong = "000000" if code != "000000" else "111111"

    for _ in range(account_recovery.MAX_CODE_ATTEMPTS):
        client.post(
            "/auth/password-reset/confirm",
            json={"email": "alice@example.com", "code": wrong, "new_password": "yeniSifre99"},
        )
    correct = client.post(
        "/auth/password-reset/confirm",
        json={"email": "alice@example.com", "code": code, "new_password": "yeniSifre99"},
    )

    assert correct.status_code == 400


def test_expired_reset_code_is_rejected(client):
    _signup(client, "alice@example.com")
    client.post("/auth/password-reset/request", json={"email": "alice@example.com"})
    code = _latest_code()
    db = SessionLocal()
    for record in db.query(models.OneTimeCode).all():
        record.expires_at = models.utcnow() - timedelta(seconds=1)
    db.commit()
    db.close()

    response = client.post(
        "/auth/password-reset/confirm",
        json={"email": "alice@example.com", "code": code, "new_password": "yeniSifre99"},
    )
    assert response.status_code == 400


def test_reset_codes_are_not_stored_or_logged(client, caplog):
    _signup(client, "alice@example.com")
    client.post("/auth/password-reset/request", json={"email": "alice@example.com"})
    code = _latest_code()

    db = SessionLocal()
    stored = [r.code_hash for r in db.query(models.OneTimeCode).all()]
    db.close()
    assert all(code not in value for value in stored)
    assert code not in caplog.text


def test_reset_unavailable_in_production_without_smtp(client, monkeypatch):
    monkeypatch.setenv("APP_ENV", "production")
    monkeypatch.delenv("SMTP_HOST", raising=False)

    response = client.post("/auth/password-reset/request", json={"email": "a@example.com"})

    assert response.status_code == 503


# --- E-mail verification --------------------------------------------------


def test_signup_sends_verification_code(client):
    _, alice = _signup(client, "alice@example.com")
    code = _latest_code()

    assert client.get("/auth/me", headers=alice).json()["email_verified"] is False
    bad = client.post("/auth/email-verification/confirm", headers=alice,
                      json={"code": "000000" if code != "000000" else "111111"})
    assert bad.status_code == 400

    ok = client.post("/auth/email-verification/confirm", headers=alice, json={"code": code})
    assert ok.status_code == 200
    assert client.get("/auth/me", headers=alice).json()["email_verified"] is True


def test_verification_code_can_be_resent(client):
    _, alice = _signup(client, "alice@example.com")
    first = _latest_code()
    time.sleep(0.02)

    response = client.post("/auth/email-verification/request", headers=alice)
    second = _latest_code()

    assert response.status_code == 202
    assert response.json()["sent"] is True
    new = client.post("/auth/email-verification/confirm", headers=alice, json={"code": second})
    assert new.status_code == 200


def test_previous_code_still_works_after_a_new_one(client):
    # The first e-mail can arrive after "send a new code"; its code must work.
    _, alice = _signup(client, "alice@example.com")
    first = _latest_code()
    time.sleep(0.02)
    client.post("/auth/email-verification/request", headers=alice)

    old = client.post("/auth/email-verification/confirm", headers=alice, json={"code": first})
    assert old.status_code == 200
    assert client.get("/auth/me", headers=alice).json()["email_verified"] is True


def test_only_the_two_newest_codes_stay_open(client):
    _, alice = _signup(client, "alice@example.com")
    first = _latest_code()
    for _ in range(2):
        time.sleep(0.02)
        client.post("/auth/email-verification/request", headers=alice)
    third = _latest_code()

    if first != third:
        dropped = client.post("/auth/email-verification/confirm", headers=alice, json={"code": first})
        assert dropped.status_code == 400
    ok = client.post("/auth/email-verification/confirm", headers=alice, json={"code": third})
    assert ok.status_code == 200


def test_opening_the_code_screen_sends_only_when_no_code_is_waiting(client):
    _, alice = _signup(client, "alice@example.com")
    sent_at_signup = len(list(OUTBOX_DIR.glob("*.eml")))

    waiting = client.post("/auth/email-verification/request?if_missing=true", headers=alice)
    assert waiting.status_code == 202
    assert waiting.json()["sent"] is False
    assert len(list(OUTBOX_DIR.glob("*.eml"))) == sent_at_signup

    db = SessionLocal()
    for record in db.query(models.OneTimeCode).all():
        record.expires_at = models.utcnow() - timedelta(seconds=1)
    db.commit()
    db.close()

    expired = client.post("/auth/email-verification/request?if_missing=true", headers=alice)
    assert expired.json()["sent"] is True
    assert len(list(OUTBOX_DIR.glob("*.eml"))) == sent_at_signup + 1
    ok = client.post("/auth/email-verification/confirm", headers=alice, json={"code": _latest_code()})
    assert ok.status_code == 200


def test_a_failing_mail_server_does_not_fail_the_request(client, monkeypatch):
    _, alice = _signup(client, "alice@example.com")

    def boom(*args, **kwargs):
        raise OSError("smtp down")

    monkeypatch.setattr(mailer, "send_email", boom)
    response = client.post("/auth/email-verification/request", headers=alice)
    assert response.status_code == 202


# --- Google / Apple sign-in -----------------------------------------------

_KEY = rsa.generate_private_key(public_exponent=65537, key_size=2048)
_OTHER_KEY = rsa.generate_private_key(public_exponent=65537, key_size=2048)
GOOGLE_CLIENT = "test-client.apps.googleusercontent.com"
APPLE_CLIENT = "com.ait.fitness"


@pytest.fixture()
def providers(monkeypatch):
    monkeypatch.setenv("GOOGLE_CLIENT_IDS", GOOGLE_CLIENT)
    monkeypatch.setenv("APPLE_CLIENT_IDS", APPLE_CLIENT)
    monkeypatch.setattr(social_auth, "signing_key", lambda provider, token: _KEY.public_key())


def _token(key=_KEY, **overrides):
    now = int(time.time())
    claims = {
        "iss": "https://accounts.google.com",
        "aud": GOOGLE_CLIENT,
        "sub": "google-user-1",
        "email": "ayse@gmail.com",
        "email_verified": True,
        "name": "Ayşe Yılmaz",
        "iat": now,
        "exp": now + 600,
    }
    claims.update(overrides)
    return jwt.encode(claims, key, algorithm="RS256")


def test_social_sign_in_not_configured(client):
    response = client.post("/auth/google", json={"id_token": _token()})
    assert response.status_code == 503
    assert "yapılandırılmadı" in response.json()["detail"]


def test_google_sign_in_creates_and_reuses_account(client, providers):
    first = client.post("/auth/google", json={"id_token": _token()})
    second = client.post("/auth/google", json={"id_token": _token()})

    assert first.status_code == second.status_code == 200
    user = first.json()["user"]
    assert user["email"] == "ayse@gmail.com"
    assert user["full_name"] == "Ayşe Yılmaz"
    assert user["email_verified"] is True
    assert second.json()["user"]["id"] == user["id"]
    me = client.get("/auth/me", headers={"Authorization": f"Bearer {first.json()['access_token']}"})
    assert me.status_code == 200


def test_google_links_existing_password_account(client, providers):
    user_id, _ = _signup(client, "ayse@gmail.com")

    response = client.post("/auth/google", json={"id_token": _token()})

    assert response.json()["user"]["id"] == user_id
    assert _login(client, "ayse@gmail.com").status_code == 200  # password still works


@pytest.mark.parametrize(
    "token",
    [
        pytest.param(lambda: _token(aud="someone-elses-app"), id="wrong-audience"),
        pytest.param(lambda: _token(iss="https://evil.example"), id="wrong-issuer"),
        pytest.param(lambda: _token(exp=int(time.time()) - 10), id="expired"),
        pytest.param(lambda: _token(key=_OTHER_KEY), id="forged-signature"),
        pytest.param(lambda: _token(email_verified=False), id="unverified-email"),
        pytest.param(lambda: "not-a-jwt", id="garbage"),
    ],
)
def test_google_rejects_invalid_tokens(client, providers, token):
    response = client.post("/auth/google", json={"id_token": token()})
    assert response.status_code == 401
    db = SessionLocal()
    assert db.query(models.User).count() == 0
    db.close()


def test_apple_sign_in_uses_name_from_app(client, providers):
    token = _token(
        iss="https://appleid.apple.com",
        aud=APPLE_CLIENT,
        sub="apple-user-1",
        email="abc123@privaterelay.appleid.com",
        email_verified="true",
        name=None,
    )

    response = client.post(
        "/auth/apple", json={"identity_token": token, "full_name": "Mehmet Demir"}
    )

    assert response.status_code == 200
    assert response.json()["user"]["full_name"] == "Mehmet Demir"


def test_google_token_cannot_be_used_for_apple(client, providers):
    response = client.post("/auth/apple", json={"identity_token": _token()})
    assert response.status_code == 401


def test_account_deletion_removes_social_links_and_codes(client, providers):
    session = client.post("/auth/google", json={"id_token": _token()}).json()
    headers = {"Authorization": f"Bearer {session['access_token']}"}
    client.post("/auth/password-reset/request", json={"email": "ayse@gmail.com"})
    client.post("/auth/account-deletion/request", headers=headers)

    assert _delete(client, headers, code=_latest_code()).status_code == 200

    db = SessionLocal()
    assert db.query(models.SocialIdentity).count() == 0
    assert db.query(models.OneTimeCode).count() == 0
    db.close()


# --- Skeleton replay --------------------------------------------------------

POSE_TRACK = {
    "v": 1, "w": 720, "h": 1280, "joints": ["nose"], "t": [0, 66], "p": [[500, 200], [501, 201]],
    "metric": None, "hold": False,
    "reps": [{"n": 1, "start": 0, "end": 66, "bottom": 33, "valid": False,
              "errors": ["insufficient_depth"], "parts": ["legs"]}],
    "events": [], "highlight": {"t": 33, "rep": 1, "code": "insufficient_depth"},
}


def test_pose_track_is_saved_beside_the_analysis_and_served(client, monkeypatch):
    def with_track(path, exercise_type, **kwargs):
        return {**_fake_analysis(path, exercise_type), "pose_track": dict(POSE_TRACK)}

    queued = []
    monkeypatch.setattr(analysis_jobs, "submit", queued.append)
    monkeypatch.setattr(ai_analyzer, "analyze_video", with_track)
    _, alice = _signup(client, "alice@example.com")
    _, bob = _signup(client, "bob@example.com")
    analysis_id = _upload(client, alice).json()["data"]["analysis_id"]

    assert client.get(f"/analysis/{analysis_id}/pose", headers=alice).status_code == 404
    analysis_jobs.run_analysis(queued.pop())

    done = client.get(f"/analysis/{analysis_id}", headers=alice).json()
    assert done["data"]["pose_track"] is True
    assert "pose_track" not in str(done["data"].get("details", ""))
    pose = client.get(f"/analysis/{analysis_id}/pose", headers=alice)
    assert pose.status_code == 200
    assert pose.json()["reps"][0]["parts"] == ["legs"]
    # Someone else's analysis does not exist for them.
    assert client.get(f"/analysis/{analysis_id}/pose", headers=bob).status_code == 404

    video_id = done["data"]["video_id"]
    assert client.delete(f"/videos/{video_id}", headers=alice).status_code == 200
    assert not os.path.exists(analysis_jobs.pose_path(analysis_id))


def test_analysis_without_track_says_so(client, monkeypatch):
    queued = []
    monkeypatch.setattr(analysis_jobs, "submit", queued.append)
    _, alice = _signup(client, "alice@example.com")
    analysis_id = _upload(client, alice).json()["data"]["analysis_id"]
    analysis_jobs.run_analysis(queued.pop())

    done = client.get(f"/analysis/{analysis_id}", headers=alice).json()
    assert done["data"]["pose_track"] is False
    assert client.get(f"/analysis/{analysis_id}/pose", headers=alice).status_code == 404


def test_pose_track_codes_match_the_codes_the_app_gets():
    track = {
        "reps": [{"errors": ["squat_depth_reach", "knee_angle_insufficient", "too_fast"]}],
        "events": [{"code": "squat_depth_reach"}],
        "highlight": {"t": 1, "rep": 1, "code": "knee_angle_insufficient"},
    }
    out = ai_analyzer._canonical_pose_track(track)
    assert out["reps"][0]["errors"] == ["insufficient_depth", "too_fast"]
    assert out["events"][0]["code"] == "insufficient_depth"
    assert out["highlight"]["code"] == "insufficient_depth"


@pytest.mark.parametrize(
    "picked,shown,code",
    [
        ("lunge", "squat", "exercise_looks_like_squat"),
        ("squat", "lunge", "exercise_looks_like_lunge"),
        ("squat", "arms", "exercise_mismatch"),
    ],
)
def test_squat_and_lunge_mixups_name_the_right_exercise(tmp_path, monkeypatch, picked, shown, code):
    video = tmp_path / "clip.mp4"
    video.write_bytes(b"x")
    monkeypatch.setattr(
        ai_analyzer,
        "run_video_analysis",
        lambda **_kw: {"domain_result": {}, "ai_result": {}, "metrics": {"motion": {}}},
    )
    monkeypatch.setattr(ai_analyzer.exercise_check, "mismatch", lambda *_a: shown)

    with pytest.raises(ai_analyzer.AnalysisError) as caught:
        ai_analyzer.analyze_video(str(video), picked)

    assert caught.value.code == code
    assert caught.value.status_code == 422
    assert caught.value.user_message  # Turkish text for older apps


def test_social_account_deletes_with_an_emailed_code(client, providers):
    session = client.post("/auth/google", json={"id_token": _token()}).json()
    headers = {"Authorization": f"Bearer {session['access_token']}"}
    assert session["user"]["has_password"] is False

    # No password to give: an empty or made-up one must not pass.
    assert _delete(client, headers, password="").status_code == 400
    assert _delete(client, headers, password="herhangi1").status_code == 400
    assert _account_exists("ayse@gmail.com")

    assert client.post("/auth/account-deletion/request", headers=headers).status_code == 202
    assert _delete(client, headers, code=_latest_code()).status_code == 200
    assert not _account_exists("ayse@gmail.com")


def test_apple_android_callback_redirects_to_app(client):
    response = client.post(
        "/auth/apple/callback",
        content="code=abc&id_token=tok.en&user=%7B%22name%22%3A1%7D&extra=x",
        headers={"Content-Type": "application/x-www-form-urlencoded"},
        follow_redirects=False,
    )
    assert response.status_code == 307
    location = response.headers["location"]
    assert location.startswith("intent://callback?")
    assert "code=abc" in location and "id_token=tok.en" in location
    assert "user=%7B%22name%22%3A1%7D" in location
    assert "extra" not in location
    assert location.endswith(
        "#Intent;package=com.ait.fitness;scheme=signinwithapple;end"
    )


# --- One registered device per account ------------------------------------

PHONE = {"X-Device-Id": "phone-aaaaaaaaaaaaaaaa"}
TABLET = {"X-Device-Id": "tablet-bbbbbbbbbbbbbbbb"}
LAPTOP = {"X-Device-Id": "laptop-cccccccccccccccc"}


def _login_on(client, device, code=None, email_address="alice@example.com"):
    headers = dict(device)
    if code:
        headers["X-Device-Code"] = code
    return client.post(
        "/auth/login",
        json={"email": email_address, "password": PASSWORD},
        headers=headers,
    )


def _bearer(response):
    return {"Authorization": f"Bearer {response.json()['access_token']}"}


def _move(client, device):
    """Signs in on a new device with the e-mailed code."""
    refused = _login_on(client, device)
    assert refused.status_code == 403
    assert refused.json()["detail"]["code"] == "device_change_required"
    return _login_on(client, device, code=_latest_code())


def test_sign_in_needs_a_device_id(client):
    _signup(client, "alice@example.com")
    response = client.post(
        "/auth/login",
        json={"email": "alice@example.com", "password": PASSWORD},
        headers={"X-Device-Id": ""},
    )
    assert response.status_code == 400
    assert response.json()["detail"]["code"] == "device_id_missing"


def test_account_stays_on_its_registered_device(client):
    _signup(client, "alice@example.com")  # registers the test device
    assert _login(client, "alice@example.com").status_code == 200

    other = _login_on(client, PHONE)
    assert other.status_code == 403
    assert other.json()["detail"]["code"] == "device_change_required"
    assert "e-posta" in other.json()["detail"]["message"]
    # A wrong code does not move the account.
    wrong = "000000" if _latest_code() != "000000" else "111111"
    bad = _login_on(client, PHONE, code=wrong)
    assert bad.status_code == 400
    assert bad.json()["detail"]["code"] == "invalid_code"
    assert _login(client, "alice@example.com").status_code == 200


def test_moving_to_a_new_device_signs_out_the_old_one(client):
    _, old = _signup(client, "alice@example.com")
    assert client.get("/auth/me", headers=old).status_code == 200

    moved = _move(client, PHONE)
    assert moved.status_code == 200
    assert client.get("/auth/me", headers=_bearer(moved)).status_code == 200

    kicked = client.get("/auth/me", headers=old)
    assert kicked.status_code == 401
    assert kicked.json()["detail"]["code"] == "device_replaced"
    # The old device needs the code too now.
    assert _login(client, "alice@example.com").status_code == 403


def test_device_changes_are_limited(client):
    _signup(client, "alice@example.com")
    assert _move(client, PHONE).status_code == 200
    assert _move(client, TABLET).status_code == 200

    refused = _login_on(client, LAPTOP)
    assert refused.status_code == 403
    assert refused.json()["detail"]["code"] == "device_limit"
    # The current device still works.
    assert _login_on(client, TABLET).status_code == 200


def test_the_limit_counts_only_the_last_30_days(client):
    _signup(client, "alice@example.com")
    _move(client, PHONE)
    _move(client, TABLET)
    db = SessionLocal()
    for change in db.query(models.DeviceChange).all():
        change.created_at = models.utcnow() - timedelta(days=31)
    db.commit()
    db.close()

    assert _move(client, LAPTOP).status_code == 200


def test_sessions_from_before_device_registration_end(client):
    user_id, _ = _signup(client, "alice@example.com")
    db = SessionLocal()
    token = auth.create_access_token(db, user_id)  # no device, as before
    db.close()

    response = client.get("/auth/me", headers={"Authorization": f"Bearer {token}"})
    assert response.status_code == 401


def test_social_sign_in_follows_the_device_rule(client, providers):
    first = client.post("/auth/google", json={"id_token": _token()}, headers=PHONE)
    assert first.status_code == 200

    other = client.post("/auth/google", json={"id_token": _token()}, headers=TABLET)
    assert other.status_code == 403
    assert other.json()["detail"]["code"] == "device_change_required"
    moved = client.post(
        "/auth/google",
        json={"id_token": _token()},
        headers={**TABLET, "X-Device-Code": _latest_code()},
    )
    assert moved.status_code == 200
    assert client.get("/auth/me", headers=_bearer(first)).status_code == 401


def test_device_ids_are_not_stored(client):
    _signup(client, "alice@example.com")
    db = SessionLocal()
    user = db.query(models.User).one()
    sessions = db.query(models.AuthSession).all()
    db.close()
    stored = [user.device_hash, *(s.device_hash for s in sessions)]
    assert all(value and "test-device" not in value for value in stored)


def test_web_app_may_send_device_headers_and_put(client):
    response = client.options(
        "/me/state/body",
        headers={
            "Origin": "http://localhost:5050",
            "Access-Control-Request-Method": "PUT",
            "Access-Control-Request-Headers": "authorization,content-type,x-device-id,x-device-code",
        },
    )
    assert response.status_code == 200
    assert "PUT" in response.headers["access-control-allow-methods"]
    allowed = response.headers["access-control-allow-headers"].lower()
    assert "x-device-id" in allowed and "x-device-code" in allowed


# --- Free plan: videos per day ---------------------------------------------


@pytest.fixture()
def free_plan(monkeypatch):
    monkeypatch.setenv("FREE_DAILY_VIDEOS", "2")


def _quota(client, headers):
    return client.get("/me/video-quota", headers=headers).json()


def test_free_users_upload_two_videos_a_day(client, free_plan):
    _, alice = _signup(client, "alice@example.com")
    assert _quota(client, alice)["remaining"] == 2

    assert _upload(client, alice).status_code == 202
    assert _quota(client, alice)["remaining"] == 1
    assert _upload(client, alice).status_code == 202

    third = _upload(client, alice)
    assert third.status_code == 403
    assert third.json()["detail"]["code"] == "daily_limit"
    assert "yarın" in third.json()["detail"]["message"]
    status = _quota(client, alice)
    assert status == {**status, "premium": False, "daily_limit": 2, "used": 2, "remaining": 0}


def test_each_user_has_their_own_videos(client, free_plan):
    _, alice = _signup(client, "alice@example.com")
    _, bob = _signup(client, "bob@example.com")
    _upload(client, alice)
    _upload(client, alice)
    assert _upload(client, bob).status_code == 202


def test_failed_analysis_gives_the_video_back(client, free_plan, monkeypatch):
    def _too_short(*_args, **_kwargs):
        raise ai_analyzer.AnalysisError("too short", status_code=422, code="video_too_short")

    monkeypatch.setattr(ai_analyzer, "analyze_video", _too_short)
    _, alice = _signup(client, "alice@example.com")
    _upload(client, alice)
    _upload(client, alice)

    assert _quota(client, alice)["remaining"] == 2
    assert _upload(client, alice).status_code == 202


def test_deleting_a_video_does_not_give_it_back(client, free_plan):
    _, alice = _signup(client, "alice@example.com")
    first = _upload(client, alice).json()["data"]["video_id"]
    _upload(client, alice)
    assert client.delete(f"/videos/{first}", headers=alice).status_code == 200

    assert _quota(client, alice)["remaining"] == 0
    assert _upload(client, alice).status_code == 403


def test_videos_come_back_the_next_day(client, free_plan):
    _, alice = _signup(client, "alice@example.com")
    _upload(client, alice)
    _upload(client, alice)
    db = SessionLocal()
    for row in db.query(models.VideoUpload).all():
        row.created_at = quota.day_start() - timedelta(minutes=1)
    db.commit()
    db.close()

    assert _quota(client, alice)["remaining"] == 2
    assert _upload(client, alice).status_code == 202


def test_the_day_starts_at_midnight_in_turkey():
    # 20:59 UTC is 23:59 in Turkey: the day began at 21:00 UTC the day before.
    assert quota.day_start(datetime(2026, 12, 10, 20, 59)) == datetime(2026, 12, 9, 21, 0)
    # 21:00 UTC is midnight in Turkey: a new day.
    assert quota.day_start(datetime(2026, 12, 10, 21, 0)) == datetime(2026, 12, 10, 21, 0)


def test_premium_members_have_no_daily_limit(client, free_plan):
    user_id, alice = _signup(client, "alice@example.com")
    db = SessionLocal()
    db.get(models.User, user_id).premium_until = models.utcnow() + timedelta(days=30)
    db.commit()
    db.close()

    for _ in range(3):
        assert _upload(client, alice).status_code == 202
    assert _quota(client, alice)["premium"] is True


def test_deleting_the_account_deletes_its_upload_log(client, free_plan):
    _, alice = _signup(client, "alice@example.com")
    _upload(client, alice)
    deleted = client.request("DELETE", "/auth/me", headers=alice, json={"password": PASSWORD})
    assert deleted.status_code == 200
    db = SessionLocal()
    assert db.query(models.VideoUpload).count() == 0
    db.close()
