"""Session-relative push-up checks: each rep is judged against the user's own reps."""

from __future__ import annotations

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
for path in (ROOT, ROOT / "src"):
    if str(path) not in sys.path:
        sys.path.insert(0, str(path))

from src.pushup_analyzer import (  # noqa: E402
    FORM_MSG_GO_LOWER,
    FORM_MSG_HIPS_SAGGING,
    FORM_MSG_SHOULDER_ALIGN,
    PushupAnalyzer,
)


def _a(elbow: float, *, offset: float, shoulder: float = 80.0) -> dict:
    return {
        "avg_elbow": elbow,
        "avg_shoulder": shoulder,
        "avg_hip": 170.0,
        "body_alignment_angle": 170.0,
        "body_line_offset": offset,
        "alignment_side": "left",
    }


def _rep(a: PushupAnalyzer, *, bottom: float = 80.0, offset: float = 0.03, shoulder: float = 80.0) -> None:
    for elbow, frames in ((165, 8), (125, 8), (bottom, 8), (125, 8), (165, 8)):
        for _ in range(frames):
            a.analyze_frame(_a(elbow, offset=offset, shoulder=shoulder))


def test_floor_camera_offset_shared_by_all_reps_is_not_sagging():
    # A phone on the floor shifts every rep's hip line the same way (+0.08).
    a = PushupAnalyzer()
    for _ in range(5):
        _rep(a, offset=0.08)
    result = a.get_result()
    assert all("hips_sagging" not in r["errors"] for r in result["rep_history"])
    assert FORM_MSG_HIPS_SAGGING not in result["feedback"]


def test_one_sagging_rep_among_normal_reps_is_flagged():
    a = PushupAnalyzer()
    for offset in (0.02, 0.03, 0.10, 0.02, 0.03):
        _rep(a, offset=offset)
    reps = a.get_result()["rep_history"]
    flagged = [i for i, r in enumerate(reps) if "hips_sagging" in r["errors"]]
    assert flagged == [2]


def test_consistently_shallow_user_reps_count_as_full_reps():
    # Some users never bend past ~110 deg; judged against their own reps these
    # are full reps, while a clearly shallower one is still flagged.
    a = PushupAnalyzer()
    for bottom in (110, 112, 108, 111, 135):
        _rep(a, bottom=bottom)
    result = a.get_result()
    reps = result["rep_history"]
    assert [r["valid"] for r in reps] == [True, True, True, True, False]
    assert "not_low_enough" in reps[4]["errors"]
    assert FORM_MSG_GO_LOWER in result["feedback"]
    assert result["successful_reps"] == 4


def test_low_shoulder_angle_at_bottom_is_not_reported():
    a = PushupAnalyzer()
    for _ in range(3):
        _rep(a, shoulder=10.0)
    result = a.get_result()
    assert all("shoulder_alignment_issue" not in r["errors"] for r in result["rep_history"])
    assert FORM_MSG_SHOULDER_ALIGN not in result["feedback"]


def test_short_jitter_while_getting_into_position_is_not_a_rep():
    a = PushupAnalyzer()
    for elbow, frames in ((165, 8), (120, 4), (165, 8)):
        for _ in range(frames):
            a.analyze_frame(_a(elbow, offset=0.03))
    result = a.get_result()
    assert result["total_reps"] == 0


def test_lockout_at_148_degrees_separates_reps():
    # Some users only straighten to ~146-152 deg between reps.
    a = PushupAnalyzer()
    for _ in range(3):
        for elbow, frames in ((148, 8), (125, 8), (80, 8), (125, 8), (148, 8)):
            for _ in range(frames):
                a.analyze_frame(_a(elbow, offset=0.03))
    assert a.get_result()["total_reps"] == 3
