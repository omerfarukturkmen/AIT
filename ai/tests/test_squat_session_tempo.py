"""Squat tempo judged against the user's own reps (not only peak speed)."""

from __future__ import annotations

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
for path in (ROOT, ROOT / "src"):
    if str(path) not in sys.path:
        sys.path.insert(0, str(path))

from src.squat_analyzer import ERROR_MESSAGES, SquatAnalyzer  # noqa: E402


def _analyzer(*reps: tuple[float, list[str]]) -> SquatAnalyzer:
    a = SquatAnalyzer(fps=30.0)
    a.rep_history = [
        {"rep_index": i, "duration_seconds": d, "errors": list(e), "feedback": [], "valid": True}
        for i, (d, e) in enumerate(reps, start=1)
    ]
    a._apply_session_tempo()
    a._sync_form_fields()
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
