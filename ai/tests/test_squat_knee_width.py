"""Knees caving in / drifting sideways, judged against the user's own reps."""

from __future__ import annotations

import sys
from pathlib import Path

SRC = Path(__file__).resolve().parents[1] / "src"
if str(SRC) not in sys.path:
    sys.path.insert(0, str(SRC))

from squat_analyzer import SquatAnalyzer  # noqa: E402
from squat_knee_width import (  # noqa: E402
    knee_width_issues,
    lateral_shift_reps,
    spread_deltas,
)


def _sample(knee_gap=240.0, shift=0.0, yaw=3.0, knee=80.0):
    """Front view: ankles 200 px apart around x=500; knees ``knee_gap``
    apart, both moved ``shift`` ankle-spreads to one side."""
    lax, rax = 600.0, 400.0  # left ankle is on the right of the image
    centre = 500.0 + shift * 200.0
    side = lambda ax, kx: {  # noqa: E731
        "vis": 0.9, "shoulder": (ax, 300.0), "hip": (ax, 500.0), "knee": (kx, 700.0),
        "heel": (ax, 900.0), "toe": (ax, 910.0), "ankle": (ax, 890.0),
    }
    return {
        "yaw": yaw,
        "knee": knee,
        "sides": [side(lax, centre + knee_gap / 2), side(rax, centre - knee_gap / 2)],
    }


def _session(bottoms: dict[int, dict], n=5, yaw=3.0, errors=None):
    samples, reps = {}, []
    for pos in range(n):
        start = pos * 40 + 1
        for f in range(start, start + 30):
            at_bottom = abs(f - (start + 15)) <= 4
            kw = bottoms.get(pos, {}) if at_bottom else {}
            samples[f] = _sample(yaw=yaw, knee=80.0 if at_bottom else 150.0, **kw)
        reps.append({
            "start_frame": start, "end_frame": start + 29, "valid": True,
            "errors": list((errors or {}).get(pos, [])), "depth_status": "good_depth",
            "feedback": [], "rep_index": pos + 1,
        })
    return reps, samples


def test_one_rep_with_knees_much_closer_is_caving_in():
    reps, samples = _session({2: {"knee_gap": 150.0}})
    assert knee_width_issues(reps, samples, 30.0) == {2: "knee_valgus"}


def test_shallow_rep_needs_a_bigger_drop():
    reps, samples = _session({2: {"knee_gap": 182.0}}, errors={2: ["insufficient_depth"]})
    assert knee_width_issues(reps, samples, 30.0) == {}  # 0.29 drop < 0.30
    reps, samples = _session({2: {"knee_gap": 170.0}}, errors={2: ["insufficient_depth"]})
    assert knee_width_issues(reps, samples, 30.0) == {2: "knee_valgus"}


def test_diagonal_camera_uses_a_smaller_drop_and_side_none():
    reps, samples = _session({2: {"knee_gap": 205.0}}, yaw=45.0)
    assert knee_width_issues(reps, samples, 30.0) == {2: "knee_valgus"}
    reps, samples = _session({2: {"knee_gap": 205.0}}, yaw=3.0)
    assert knee_width_issues(reps, samples, 30.0) == {}
    reps, samples = _session({2: {"knee_gap": 100.0}}, yaw=85.0)
    assert knee_width_issues(reps, samples, 30.0) == {}
    assert spread_deltas(reps, samples, 30.0) == {}


def test_drift_every_rep_shares_is_not_a_fault_but_a_one_off_is():
    every = {pos: {"shift": 0.35} for pos in range(5)}
    reps, samples = _session(every)
    assert lateral_shift_reps(reps, samples, 30.0) == set()
    reps, samples = _session({3: {"shift": 0.2}})
    assert lateral_shift_reps(reps, samples, 30.0) == {3}
    reps, samples = _session({3: {"shift": 0.2}}, yaw=45.0)
    assert lateral_shift_reps(reps, samples, 30.0) is None


def test_analyzer_drops_shared_drift_and_adds_caved_in_rep():
    a = SquatAnalyzer(fps=30.0)
    bottoms = {pos: {"shift": 0.35} for pos in range(5)}
    bottoms[1] = {"shift": 0.35, "knee_gap": 140.0}
    reps, samples = _session(bottoms)
    # The live check flagged every rep for drifting sideways.
    for rep in reps:
        rep["errors"] = ["knee_lateral_shift"]
        rep["valid"] = False
    a.rep_history = reps
    a._side_samples = samples
    a._session_errors = ["knee_lateral_shift"]

    a._review_lateral_shift()
    a._apply_knee_width()

    assert [r["errors"] for r in a.rep_history] == [[], ["knee_valgus"], [], [], []]
    assert [r["valid"] for r in a.rep_history] == [True, False, True, True, True]
    assert a._session_errors == ["knee_valgus"]
    assert a.valid_reps == 4


def test_live_knees_in_on_a_wide_rep_is_dropped():
    a = SquatAnalyzer(fps=30.0)
    reps, samples = _session({4: {"knee_gap": 260.0}})
    reps[4]["errors"] = ["knee_valgus"]
    reps[4]["valid"] = False
    a.rep_history, a._side_samples, a._session_errors = reps, samples, ["knee_valgus"]
    a._apply_knee_width()
    assert reps[4]["errors"] == [] and reps[4]["valid"] is True
    assert a._session_errors == []
