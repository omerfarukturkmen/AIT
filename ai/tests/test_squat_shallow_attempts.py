"""Knee bends the live rep counter missed become invalid, shallow reps."""

from __future__ import annotations

import sys
from pathlib import Path

SRC = Path(__file__).resolve().parents[1] / "src"
if str(SRC) not in sys.path:
    sys.path.insert(0, str(SRC))

from squat_analyzer import SquatAnalyzer  # noqa: E402
from squat_shallow_attempts import find_shallow_attempts  # noqa: E402

CAVED = {"out_left": -0.25, "out_right": -0.24, "shift": 0.0}
SQUARE = {"out_left": 0.2, "out_right": 0.2, "shift": 0.0}


def _hold(angle, n):
    return [angle] * n


def _ramp(a, b, n):
    return [a + (b - a) * i / (n - 1) for i in range(n)]


def _feed(analyzer, frames):
    """frames: (knee angle, frontal tracking or None)."""
    for angle, tracking in frames:
        knees = {
            "left": angle, "right": angle, "average": angle, "avg_knee": angle,
            "left_hip": angle, "right_hip": angle, "avg_hip": angle,
            "selected_hip": angle, "selected_side": "right",
        }
        if tracking is not None:
            knees["frontal_tracking"] = tracking
        analyzer.analyze_frame(knees, pose_confidence=0.9, torso_lean=10.0, fps=30.0)


def _full_rep(tracking=SQUARE):
    return [(a, tracking) for a in _ramp(175, 70, 18) + _hold(70, 4) + _ramp(70, 175, 18) + _hold(175, 12)]


def _shallow_caved_rep():
    # Knees cave in and the user only reaches ~148 deg: the live counter
    # never starts a rep (it needs < 145 deg).
    return [(a, CAVED) for a in _ramp(175, 148, 12) + _hold(148, 10) + _ramp(148, 175, 12)] + [
        (175, SQUARE)
    ] * 12


def test_missed_caved_in_rep_is_added_as_an_invalid_rep():
    a = SquatAnalyzer(fps=30.0)
    _feed(a, [(175, SQUARE)] * 20 + _full_rep() + _full_rep() + _shallow_caved_rep() + _full_rep())
    a.finalize_session()
    result = a.get_result()

    assert result["rep_count"] == 4
    assert result["valid_reps"] == 3
    third = result["rep_history"][2]
    assert third["rep_index"] == 3
    assert third["valid"] is False
    assert third["recovered_shallow_attempt"] is True
    assert third["errors"][0] == "knee_valgus"
    assert "insufficient_depth" in third["errors"]
    assert "knee_valgus" in a._session_errors


def test_small_wobbles_are_not_reps():
    a = SquatAnalyzer(fps=30.0)
    wobble = [(a_, SQUARE) for a_ in _ramp(175, 162, 10) + _ramp(162, 175, 10)]
    _feed(a, [(175, SQUARE)] * 20 + _full_rep() + wobble + _full_rep() + _full_rep())
    a.finalize_session()
    assert a.get_result()["rep_count"] == 3


def test_side_view_shallow_rep_has_no_knee_tracking_error():
    a = SquatAnalyzer(fps=30.0)
    shallow = [(a_, None) for a_ in _ramp(175, 148, 12) + _hold(148, 10) + _ramp(148, 175, 12)]
    _feed(a, [(175, None)] * 20 + _full_rep(None) + shallow + [(175, None)] * 12 + _full_rep(None))
    a.finalize_session()
    added = [r for r in a.get_result()["rep_history"] if r.get("recovered_shallow_attempt")]
    assert len(added) == 1
    assert added[0]["errors"] == ["insufficient_depth", "knee_angle_insufficient"]


def test_needs_standing_before_and_after_and_counted_reps():
    trace = [(i, 175.0, None) for i in range(20)] + [(20 + i, 140.0, None) for i in range(20)]
    reps = [{"start_frame": 0, "end_frame": 5}, {"start_frame": 6, "end_frame": 8}]
    # Ends squatting: not a rep.
    assert find_shallow_attempts(trace, reps, 30.0, lambda t: [], 3) == []
    closed = trace + [(40 + i, 175.0, None) for i in range(10)]
    assert len(find_shallow_attempts(closed, reps, 30.0, lambda t: [], 3)) == 1
    # Fewer than two counted reps: not sure it is a squat video.
    assert find_shallow_attempts(closed, reps[:1], 30.0, lambda t: [], 3) == []
