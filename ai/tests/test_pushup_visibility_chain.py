"""Push-up visibility only needs the arm and hip; a hidden ankle is fine."""

from __future__ import annotations

import sys
from pathlib import Path
from types import SimpleNamespace

ROOT = Path(__file__).resolve().parents[1]
for path in (ROOT, ROOT / "src"):
    if str(path) not in sys.path:
        sys.path.insert(0, str(path))

from visibility_utils import evaluate_exercise_landmark_visibility  # noqa: E402


def _landmarks(hidden: set[int]) -> SimpleNamespace:
    pts = [
        SimpleNamespace(x=0.5, y=0.5, z=0.0, visibility=0.1 if i in hidden else 0.95)
        for i in range(33)
    ]
    return SimpleNamespace(landmark=pts)


def test_pushup_usable_when_ankles_hidden():
    lm = _landmarks({27, 28, 25, 26})
    assert evaluate_exercise_landmark_visibility(lm, "pushup").is_usable is True


def test_pushup_not_usable_without_arm():
    lm = _landmarks({13, 14, 15, 16})
    assert evaluate_exercise_landmark_visibility(lm, "pushup").is_usable is False
