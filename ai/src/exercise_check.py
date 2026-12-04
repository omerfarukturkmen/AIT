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
* squat / lunge picked, but the legs barely move while the elbows do;
* lunge picked but the feet stay side by side (a squat), or squat picked
  but one foot is far in front of the other at the bottom (a lunge).

Leg movement and foot stance come from MediaPipe's 3D (world) landmarks,
which do not depend on where the camera stands. From the front a bending
knee points at the camera and its image angle barely changes, so the old
image-angle check took front squats and lunges for arm exercises.

Labeled videos (squat 44, lunge 22, curl 18; front, side, diagonal):
* how far the hips go down, in leg lengths: curl 0.01-0.05, squat and
  lunge 0.13 and more;
* front-to-back distance of the ankles at the bottom, in leg lengths:
  squat 0.02-0.21, lunge 0.50-0.98.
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
# 3D: how far the hips travel down (90th - 10th percentile of the hip height
# above the ankles), in leg lengths.
LEGS_MOVING_DROP = 0.10
LEGS_STILL_DROP = 0.08
# 3D: front-to-back distance of the ankles at the bottom, in leg lengths.
SQUAT_MAX_STAGGER = 0.30
LUNGE_MIN_STAGGER = 0.40
# Frames counted as "the bottom": the lowest 15 % of hip heights.
BOTTOM_SHARE = 0.15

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
    # 3D (world landmarks, metres): hip height above the ankles, the ankles'
    # front-to-back distance and the leg length, per frame.
    hip_heights: list[float] = field(default_factory=list)
    staggers: list[float] = field(default_factory=list)
    leg_lengths: list[float] = field(default_factory=list)
    frames: int = 0

    def add(
        self,
        landmarks: Any,
        width: int,
        height: int,
        world_landmarks: Any = None,
    ) -> None:
        """One frame's pose (normalized landmarks, image size in pixels,
        optional world landmarks)."""
        if world_landmarks is not None:
            self._add_world(world_landmarks)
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

    def _add_world(self, world: Any) -> None:
        try:
            pts = list(getattr(world, "landmark", world))
            if len(pts) < 29:
                return
            p = lambda i: (float(pts[i].x), float(pts[i].y), float(pts[i].z))  # noqa: E731
            lh, rh, la, ra = p(23), p(24), p(27), p(28)
            # y points down: height of the hips above the ankles.
            hip_height = (la[1] + ra[1]) / 2 - (lh[1] + rh[1]) / 2
            leg = (math.dist(lh, la) + math.dist(rh, ra)) / 2
            # Floor plane (x, z): "sideways" is along the hips, "forward" is
            # across them; a lunge puts one ankle far forward of the other.
            hx, hz = rh[0] - lh[0], rh[2] - lh[2]
            norm = math.hypot(hx, hz)
            if norm < 1e-6 or leg < 1e-6:
                return
            fx, fz = -hz / norm, hx / norm
            stagger = abs((la[0] - ra[0]) * fx + (la[2] - ra[2]) * fz)
            values = (hip_height, stagger, leg)
            if not all(math.isfinite(v) for v in values):
                return
        except (AttributeError, IndexError, TypeError, ValueError):
            return
        self.hip_heights.append(hip_height)
        self.staggers.append(stagger)
        self.leg_lengths.append(leg)

    def _world_summary(self) -> tuple[float | None, float | None]:
        """(hip travel, ankle stagger at the bottom), in leg lengths."""
        if len(self.hip_heights) < MIN_FRAMES:
            return None, None
        leg = _percentile(self.leg_lengths, 0.5)
        if leg < 1e-6:
            return None, None
        drop = (_percentile(self.hip_heights, 0.9) - _percentile(self.hip_heights, 0.1)) / leg
        bottom = _percentile(self.hip_heights, BOTTOM_SHARE)
        at_bottom = [s for h, s in zip(self.hip_heights, self.staggers) if h <= bottom]
        stagger = _percentile(at_bottom, 0.5) / leg if at_bottom else None
        return drop, stagger

    def summary(self) -> dict[str, Any]:
        axis = (
            _percentile(self.axis_ratios, 0.5)
            if len(self.axis_ratios) >= MIN_FRAMES
            else None
        )
        knee = _range(self.knee_angles)
        elbow = _range(self.elbow_angles)
        drop, stagger = self._world_summary()
        return {
            "frames": self.frames,
            "body_axis_ratio": None if axis is None else round(axis, 3),
            "knee_range_deg": None if knee is None else round(knee, 1),
            "elbow_range_deg": None if elbow is None else round(elbow, 1),
            "leg_drop": None if drop is None else round(drop, 3),
            "stance_stagger": None if stagger is None else round(stagger, 3),
        }


def mismatch(exercise_key: str, motion: dict[str, Any] | None) -> str | None:
    """Why the video does not look like ``exercise_key``, or None.

    Returns "upright", "horizontal", "legs", "arms", "squat" or "lunge":
    what the video shows instead. None also when there is not enough data
    to be sure.
    """
    if not motion or int(motion.get("frames") or 0) < MIN_FRAMES:
        return None
    axis = motion.get("body_axis_ratio")
    knee = motion.get("knee_range_deg")
    elbow = motion.get("elbow_range_deg")
    drop = motion.get("leg_drop")
    stagger = motion.get("stance_stagger")

    if axis is not None:
        if exercise_key in HORIZONTAL_EXERCISES and axis >= UPRIGHT_AXIS_RATIO:
            return "upright"
        if exercise_key in UPRIGHT_EXERCISES and axis <= HORIZONTAL_AXIS_RATIO:
            return "horizontal"
    # Legs moving / still: 3D hip travel when known (works from the front),
    # else the image knee angle.
    if drop is not None:
        legs_moving = drop >= LEGS_MOVING_DROP
        legs_still = drop <= LEGS_STILL_DROP
    else:
        legs_moving = knee is not None and knee >= LEGS_MOVING_DEG
        legs_still = knee is not None and knee <= LEGS_STILL_DEG
    if exercise_key == "curl" and legs_moving:
        return "legs"
    if (
        exercise_key in LEG_EXERCISES
        and legs_still
        and elbow is not None
        and elbow >= ARMS_MOVING_DEG
    ):
        return "arms"
    if drop is not None and legs_moving and stagger is not None:
        if exercise_key == "lunge" and stagger <= SQUAT_MAX_STAGGER:
            return "squat"
        if exercise_key == "squat" and stagger >= LUNGE_MIN_STAGGER:
            return "lunge"
    return None
