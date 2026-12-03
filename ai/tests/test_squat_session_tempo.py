"""Squat tempo judged against the user's own reps (not only peak speed)."""

from __future__ import annotations

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
for path in (ROOT, ROOT / "src"):
    if str(path) not in sys.path:
        sys.path.insert(0, str(path))

from src.squat_analyzer import ERROR_MESSAGES, SquatAnalyzer  # noqa: E402


def _analyzer(*reps: tuple) -> SquatAnalyzer:
    """reps: (duration_s, errors) or (duration_s, errors, min_knee_angle)."""
    a = SquatAnalyzer(fps=30.0)
    a.rep_history = [
        {
            "rep_index": i,
            "duration_seconds": rep[0],
            "errors": list(rep[1]),
            "min_knee_angle": rep[2] if len(rep) > 2 else 60.0,
            "feedback": [],
            "valid": True,
        }
        for i, rep in enumerate(reps, start=1)
    ]
    a._apply_session_tempo()
    a._sync_form_fields()
    a._sync_rep_counters()
    return a


def test_rushed_rep_against_own_tempo_is_too_fast():
    # Labeled case: shallow first rep, then 1.67 / 1.83 / 1.1 / 1.83 s.
    a = _analyzer(
        (1.07, ["squat_depth_reach", "insufficient_depth", "knee_angle_insufficient"]),
        (1.67, []),
        (1.83, []),
        (1.10, []),
        (1.83, []),
    )
    errors = [r["errors"] for r in a.rep_history]
    assert errors[3] == ["too_fast"]
    assert "too_fast" not in errors[0]  # a shallow rep is short by nature
    assert errors[1] == errors[2] == errors[4] == []
    assert "too_fast" in a.errors
    assert ERROR_MESSAGES["too_fast"] in a._session_feedback


def test_steady_quick_tempo_is_not_flagged():
    # Some people do every rep in ~1 s; that is their tempo, not a rushed rep.
    a = _analyzer((1.0, []), (0.9, []), (1.05, []), (0.95, []), (1.0, []))
    assert all(r["errors"] == [] for r in a.rep_history)
    assert "too_fast" not in a.errors


def test_needs_three_full_reps_and_does_not_duplicate():
    few = _analyzer((1.8, []), (1.0, []))
    assert all(r["errors"] == [] for r in few.rep_history)
    already = _analyzer((1.8, []), (1.8, []), (1.0, ["too_fast"]), (1.8, []))
    assert already.rep_history[2]["errors"] == ["too_fast"]


def test_short_rep_that_is_also_shallow_is_reported_as_shallow_not_fast():
    # The depth limit passed it (100 deg), but it is far above this user's
    # usual ~55 deg: short because shallow, not rushed.
    a = _analyzer((1.6, [], 55.0), (1.7, [], 52.0), (0.8, [], 100.0), (1.6, [], 56.0), (1.7, [], 54.0))
    assert a.rep_history[2]["errors"] == ["insufficient_depth"]
    assert a.rep_history[2]["valid"] is False
    assert a.valid_reps == 4
    assert "too_fast" not in a.errors
    assert "insufficient_depth" in a.errors


def test_rushed_rep_at_normal_depth_stays_too_fast():
    a = _analyzer((1.6, [], 55.0), (1.7, [], 52.0), (1.0, [], 64.0), (1.6, [], 56.0), (1.7, [], 54.0))
    assert a.rep_history[2]["errors"] == ["too_fast"]
    assert a.rep_history[2]["valid"] is True
