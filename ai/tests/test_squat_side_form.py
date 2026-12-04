"""Heels lifting / hips not going back, judged against the user's own reps."""

from __future__ import annotations

import sys
from pathlib import Path
from types import SimpleNamespace

ROOT = Path(__file__).resolve().parents[1]
for path in (ROOT, ROOT / "src"):
    if str(path) not in sys.path:
        sys.path.insert(0, str(path))

from src.squat_analyzer import ERROR_MESSAGES, SquatAnalyzer  # noqa: E402
from squat_side_form import (  # noqa: E402
    HEEL_RISE,
    HIPS_NOT_BACK,
    frame_sample,
    side_form_issues,
)

SIZE = 1000  # image is 1000 x 1000 px, landmarks given in pixels below


def _pose(*, hip_x=40.0, shoulder_x=100.0, heel_y=900.0, side_view=True):
    """A person facing right, seen from the side (near side = left)."""
    pts = {
        11: (shoulder_x, 600), 12: (shoulder_x, 600),
        23: (hip_x, 780), 24: (hip_x, 780),
        25: (160, 760), 26: (160, 760),
        29: (100, heel_y), 30: (100, 900),
        31: (180, 900), 32: (180, 900),
    }
    marks = [
        SimpleNamespace(
            x=pts.get(i, (500, 500))[0] / SIZE,
            y=pts.get(i, (500, 500))[1] / SIZE,
            visibility=0.95 if i % 2 else 0.6,  # left (odd) side nearer
        )
        for i in range(33)
    ]
    world = [SimpleNamespace(x=0.0, y=0.0, z=0.0) for _ in range(33)]
    if side_view:
        world[11], world[12] = SimpleNamespace(x=0, y=0, z=0.2), SimpleNamespace(x=0, y=0, z=-0.2)
    else:
        world[11], world[12] = SimpleNamespace(x=0.2, y=0, z=0), SimpleNamespace(x=-0.2, y=0, z=0)
    return SimpleNamespace(landmark=marks), world


def _session(bottoms: dict[int, dict], *, n=5, side_view=True, errors=None, knees=None):
    """n reps, 40 frames apart; ``bottoms`` changes rep positions' bottom pose."""
    samples, reps = {}, []
    for pos in range(n):
        start = pos * 40 + 1
        for f in range(start, start + 30):
            at_bottom = abs(f - (start + 15)) <= 2
            pose = _pose(side_view=side_view, **(bottoms.get(pos, {}) if at_bottom else {}))
            knee = 80.0 if at_bottom else 150.0
            samples[f] = frame_sample(*pose, SIZE, SIZE, knee)
        reps.append({
            "start_frame": start,
            "end_frame": start + 29,
            "errors": list((errors or {}).get(pos, [])),
            "min_knee_angle": (knees or {}).get(pos, 80.0),
            "valid": True,
        })
    return reps, samples


HIPS_FORWARD = {"hip_x": 95.0, "shoulder_x": 110.0}
HEEL_UP = {"heel_y": 860.0}


def test_hips_not_back_and_heel_rise_are_found():
    reps, samples = _session({1: HIPS_FORWARD, 3: HEEL_UP})
    assert side_form_issues(reps, samples, 30.0) == {1: HIPS_NOT_BACK, 3: HEEL_RISE}


def test_clean_set_has_no_issue():
    reps, samples = _session({})
    assert side_form_issues(reps, samples, 30.0) == {}


def test_front_camera_is_not_judged():
    reps, samples = _session({1: HIPS_FORWARD, 3: HEEL_UP}, side_view=False)
    assert side_form_issues(reps, samples, 30.0) == {}


def test_too_few_reps_to_compare():
    reps, samples = _session({1: HEEL_UP}, n=2)
    assert side_form_issues(reps, samples, 30.0) == {}


def test_a_forward_lean_rep_keeps_only_that_fault():
    reps, samples = _session({3: HEEL_UP}, errors={3: ["torso_lean"]})
    assert side_form_issues(reps, samples, 30.0) == {}


def test_shallow_rep_is_not_judged_for_the_hips():
    reps, samples = _session({1: HIPS_FORWARD}, knees={1: 120.0})
    assert side_form_issues(reps, samples, 30.0) == {}


def test_heels_win_when_both_happen():
    reps, samples = _session({3: {**HIPS_FORWARD, **HEEL_UP}})
    assert side_form_issues(reps, samples, 30.0) == {3: HEEL_RISE}


def test_analyzer_adds_them_as_form_notes():
    a = SquatAnalyzer(fps=30.0)
    reps, samples = _session({1: HIPS_FORWARD, 3: HEEL_UP})
    a.rep_history = [{**r, "rep_index": i + 1, "feedback": []} for i, r in enumerate(reps)]
    a._side_samples = samples
    a._apply_side_form()

    assert a.rep_history[1]["errors"] == [HIPS_NOT_BACK]
    assert a.rep_history[3]["errors"] == [HEEL_RISE]
    # The rep still counts; it is a form note.
    assert all(r["valid"] for r in a.rep_history)
    assert ERROR_MESSAGES[HEEL_RISE] in a.rep_history[3]["feedback"]
    assert {HIPS_NOT_BACK, HEEL_RISE} <= set(a._session_errors)
