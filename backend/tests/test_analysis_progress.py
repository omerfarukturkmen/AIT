"""Queue position and analysis progress shown by the app's progress bars."""

from __future__ import annotations

import analysis_jobs  # noqa: E402
import ai_analyzer  # noqa: E402
from tests.test_api_security import _signup, _upload, client  # noqa: F401


def _hold_in_queue(monkeypatch):
    """Uploads stay waiting: submit records them but no worker runs."""

    def queued_only(analysis_id):
        with analysis_jobs._live_lock:
            analysis_jobs._waiting.append(analysis_id)

    monkeypatch.setattr(analysis_jobs, "submit", queued_only)


def test_waiting_analyses_report_how_many_start_before_them(client, monkeypatch):
    _hold_in_queue(monkeypatch)
    _, alice = _signup(client, "alice@example.com")
    first = _upload(client, alice).json()["data"]["analysis_id"]
    second = _upload(client, alice).json()["data"]["analysis_id"]
    try:
        one = client.get(f"/analysis/{first}", headers=alice).json()["data"]
        two = client.get(f"/analysis/{second}", headers=alice).json()["data"]
        assert one["queue_ahead"] == 0
        assert two["queue_ahead"] == 1
        assert "progress" not in two
    finally:
        with analysis_jobs._live_lock:
            analysis_jobs._waiting.clear()


def test_running_analysis_reports_progress_and_clears_it(client, monkeypatch):
    _hold_in_queue(monkeypatch)
    _, alice = _signup(client, "alice@example.com")
    analysis_id = _upload(client, alice).json()["data"]["analysis_id"]
    seen = {}

    def analyzer(path, exercise, progress_callback=None, **kwargs):
        progress_callback(0.25)
        progress_callback(0.1)  # never goes backwards
        seen["status"] = analysis_jobs.live_status(analysis_id)
        return {"status": "success", "score": 80, "repetition_count": 3,
                "feedback": "ok", "exercise_name": "Squat", "errors": [], "details": {}}

    monkeypatch.setattr(ai_analyzer, "analyze_video", analyzer)
    analysis_jobs.run_analysis(analysis_id)

    assert seen["status"] == {"progress": 0.25}
    assert analysis_jobs.live_status(analysis_id) == {}
    done = client.get(f"/analysis/{analysis_id}", headers=alice).json()
    assert done["status"] == "success"
