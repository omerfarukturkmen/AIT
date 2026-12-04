"""Does the video show the exercise the user picked?

While the video is analyzed, every frame with a pose adds three numbers:

* body axis: how upright the shoulder->ankle line is (vertical span divided
  by horizontal span; standing is large, a push-up or plank from the side
  is small). Frames without visible ankles add nothing here.
* knee angle (hip-knee-ankle) and elbow angle (shoulder-elbow-wrist), from
  the better visible side.

At the end only clear contradictions are reported, so a correct video is
never rejected for a borderline reading:

* push-up / plank picked, but the person stands upright the whole time;
* squat / lunge / curl picked, but the body is horizontal;
* curl picked, but the knees bend a lot (arms often move in a squat too,
  so the elbows are not compared; a curl keeps the knees nearly straight);
* squat / lunge picked, but the knees barely bend while the elbows do.

Squat and lunge are not told apart: their poses are too alike to decide
without labeled videos.
"""

from __future__ import annotations

import math
from dataclasses import dataclass, field
from typing import Any

MIN_VISIBILITY = 0.5
MIN_FRAMES = 15

# shoulder->ankle: vertical span / horizontal span
UPRIGHT_AXIS_RATIO = 2.5
HORIZONTAL_AXIS_RATIO = 0.6
# Range of motion = 90th - 10th percentile of the angle (degrees)
LEGS_MOVING_DEG = 45.0
LEGS_STILL_DEG = 20.0
ARMS_MOVING_DEG = 60.0

HORIZONTAL_EXERCISES = frozenset({"pushup", "plank"})
UPRIGHT_EXERCISES = frozenset({"squat", "lunge", "curl"})
LEG_EXERCISES = frozenset({"squat", "lunge"})

# Landmark indices (MediaPipe Pose)
_SHOULDER = (11, 12)
_ELBOW = (13, 14)
_WRIST = (15, 16)
_HIP = (23, 24)
_KNEE = (25, 26)
_ANKLE = (27, 28)


def _visible(lm: Any) -> bool:
    vis = getattr(lm, "visibility", None)
    return vis is None or float(vis) >= MIN_VISIBILITY


def _angle(a: tuple[float, float], b: tuple[float, float], c: tuple[float, float]) -> float | None:
    v1 = (a[0] - b[0], a[1] - b[1])
    v2 = (c[0] - b[0], c[1] - b[1])
    n1 = math.hypot(*v1)
    n2 = math.hypot(*v2)
    if n1 < 1e-6 or n2 < 1e-6:
        return None
    cos = max(-1.0, min(1.0, (v1[0] * v2[0] + v1[1] * v2[1]) / (n1 * n2)))
    return math.degrees(math.acos(cos))


def _percentile(values: list[float], q: float) -> float:
    ordered = sorted(values)
    pos = (len(ordered) - 1) * q
    low = math.floor(pos)
    high = math.ceil(pos)
    return ordered[low] + (ordered[high] - ordered[low]) * (pos - low)


def _range(values: list[float]) -> float | None:
    if len(values) < MIN_FRAMES:
        return None
    return _percentile(values, 0.9) - _percentile(values, 0.1)


@dataclass
class MotionProfile:
    axis_ratios: list[float] = field(default_factory=list)
    knee_angles: list[float] = field(default_factory=list)
    elbow_angles: list[float] = field(default_factory=list)
    frames: int = 0

    def add(self, landmarks: Any, width: int, height: int) -> None:
        """One frame's pose (normalized landmarks, image size in pixels)."""
        try:
            # The detector wraps points like MediaPipe's legacy API
            # (``.landmark``); plain lists work too.
            pts = list(getattr(landmarks, "landmark", landmarks))
            if len(pts) < 29:
                return
            px = lambda i: (float(pts[i].x) * width, float(pts[i].y) * height)  # noqa: E731
            self.frames += 1

            # Body axis from the side with both shoulder and ankle visible.
            for s, a in zip(_SHOULDER, _ANKLE):
                if _visible(pts[s]) and _visible(pts[a]):
                    (sx, sy), (ax, ay) = px(s), px(a)
                    self.axis_ratios.append(abs(ay - sy) / (abs(ax - sx) + 1e-6))
                    break

            def best_side(trio: tuple[tuple[int, int], ...]) -> float | None:
                best: tuple[float, float] | None = None
                for side in (0, 1):
                    idx = [t[side] for t in trio]
                    if not all(_visible(pts[i]) for i in idx):
                        continue
                    vis = sum(float(getattr(pts[i], "visibility", 1.0) or 0) for i in idx)
                    value = _angle(*(px(i) for i in idx))
                    if value is not None and (best is None or vis > best[0]):
                        best = (vis, value)
                return None if best is None else best[1]

            knee = best_side((_HIP, _KNEE, _ANKLE))
            if knee is not None:
                self.knee_angles.append(knee)
            elbow = best_side((_SHOULDER, _ELBOW, _WRIST))
            if elbow is not None:
                self.elbow_angles.append(elbow)
        except (AttributeError, IndexError, TypeError, ValueError):
            return

    def summary(self) -> dict[str, Any]:
        axis = (
            _percentile(self.axis_ratios, 0.5)
            if len(self.axis_ratios) >= MIN_FRAMES
            else None
        )
        knee = _range(self.knee_angles)
        elbow = _range(self.elbow_angles)
        return {
            "frames": self.frames,
            "body_axis_ratio": None if axis is None else round(axis, 3),
            "knee_range_deg": None if knee is None else round(knee, 1),
            "elbow_range_deg": None if elbow is None else round(elbow, 1),
        }


def mismatch(exercise_key: str, motion: dict[str, Any] | None) -> str | None:
    """Why the video does not look like ``exercise_key``, or None.

    Returns "upright", "horizontal", "legs" or "arms": what the video shows
    instead. None also when there is not enough data to be sure.
    """
    if not motion or int(motion.get("frames") or 0) < MIN_FRAMES:
        return None
    axis = motion.get("body_axis_ratio")
    knee = motion.get("knee_range_deg")
    elbow = motion.get("elbow_range_deg")

    if axis is not None:
        if exercise_key in HORIZONTAL_EXERCISES and axis >= UPRIGHT_AXIS_RATIO:
            return "upright"
        if exercise_key in UPRIGHT_EXERCISES and axis <= HORIZONTAL_AXIS_RATIO:
            return "horizontal"
    if knee is not None and exercise_key == "curl" and knee >= LEGS_MOVING_DEG:
        return "legs"
    if knee is not None and elbow is not None:
        if (
            exercise_key in LEG_EXERCISES
            and knee <= LEGS_STILL_DEG
            and elbow >= ARMS_MOVING_DEG
        ):
            return "arms"
    return None
