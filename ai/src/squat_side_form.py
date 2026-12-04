"""Squat form checks seen from the side: heels lifting, hips not going back.

Both are judged per rep against the user's own reps in the same video, like
the session tempo rule: camera height, distance, shoe shape and body build
shift the raw numbers a lot from person to person, but within one video a
faulty rep stands out from the user's other reps.

- Heels lift: the heel-to-toe line of the foot nearest the camera tilts up.
  The rep's steepest tilt (around its bottom) is compared with the user's
  usual tilt.
- Hips not back: at the bottom the hips sit over the heels instead of
  behind them, and the torso stays clearly more upright than usual (knees
  shoot forward instead of the hips going back). Shallow reps are skipped:
  they are naturally upright and already reported as not deep enough.

The two often come together (knees forward pull the heels up). When the
heels clearly lift, the rep reports only that, the more visible fault.

Only a side camera shows these; from the front or diagonal nothing is
judged. Labeled side videos (5 people, 50 reps): 5/5 heel lifts and 5/5
hips-not-back reps found, no other rep flagged (200 reps incl. front and
diagonal videos).
"""

from __future__ import annotations

import math
from statistics import median
from typing import Any, Mapping, Sequence

HEEL_RISE = "heel_rise"
HIPS_NOT_BACK = "hip_flexion_mismatch"

# At least this many reps to know the user's usual form.
MIN_REPS = 3
# World shoulder line turned at least this much from the image plane.
SIDE_VIEW_MIN_YAW_DEG = 55.0
# Heel-to-toe tilt above the user's usual, degrees (labeled: other reps
# at most +5.5, heel lifts +9.1 to +19.9).
HEEL_EXTRA_TILT_DEG = 9.0
# Hips moved forward over the heels by this share of the thigh length...
HIPS_FORWARD_THIGHS = 0.18
# ...and torso at least this much more upright than usual, degrees.
TORSO_UPRIGHT_EXTRA_DEG = 8.0
# Reps this much shallower than usual are not judged for the hips.
SHALLOW_EXTRA_DEG = 15.0
# Seconds around the bottom where the heel tilt is looked at.
BOTTOM_WINDOW_S = 0.5

_DEPTH_ERRORS = frozenset(
    {"insufficient_depth", "squat_depth_reach", "knee_angle_insufficient"}
)
_LEAN_ERRORS = frozenset({"torso_lean", "excessive_forward_lean"})

# MediaPipe indices: (shoulder, hip, knee, heel, toe) per side.
_SIDES = ((11, 23, 25, 29, 31), (12, 24, 26, 30, 32))


def _xyv(marks: Sequence[Any], index: int, width: float, height: float):
    p = marks[index]
    return (
        float(p.x) * width,
        float(p.y) * height,
        float(getattr(p, "visibility", 1.0) or 0.0),
    )


def frame_sample(
    landmarks: Any,
    world_landmarks: Sequence[Any] | None,
    width: int,
    height: int,
    knee_angle: float | None,
) -> dict[str, Any] | None:
    """What one analyzed frame tells about the feet and hips (pixels)."""
    marks = getattr(landmarks, "landmark", landmarks)
    if marks is None or len(marks) <= 32 or not width or not height:
        return None
    try:
        sides = []
        for sh, hip, knee, heel, toe in _SIDES:
            s, h, k, he, to = (_xyv(marks, i, width, height) for i in (sh, hip, knee, heel, toe))
            an = _xyv(marks, knee + 2, width, height)  # 27 / 28
            sides.append({
                "vis": (he[2] + to[2]) / 2.0,
                "shoulder": s[:2], "hip": h[:2], "knee": k[:2],
                "heel": he[:2], "toe": to[:2], "ankle": an[:2],
            })
        yaw = None
        if world_landmarks is not None and len(world_landmarks) > 12:
            a, b = world_landmarks[11], world_landmarks[12]
            dx, dz = float(a.x) - float(b.x), float(a.z) - float(b.z)
            yaw = math.degrees(math.atan2(abs(dz), abs(dx)))
    except (AttributeError, TypeError, ValueError, IndexError):
        return None
    return {"yaw": yaw, "knee": knee_angle, "sides": sides}


def _torso_lean(side: Mapping[str, Any], other: Mapping[str, Any]) -> float:
    """Torso angle from vertical (shoulder and hip midpoints), degrees."""
    sx = (side["shoulder"][0] + other["shoulder"][0]) / 2
    sy = (side["shoulder"][1] + other["shoulder"][1]) / 2
    hx = (side["hip"][0] + other["hip"][0]) / 2
    hy = (side["hip"][1] + other["hip"][1]) / 2
    return math.degrees(math.atan2(abs(sx - hx), hy - sy))


def _heel_tilt(side: Mapping[str, Any]) -> float:
    """Heel-to-toe tilt, degrees; larger when the heel is higher."""
    (hx, hy), (tx, ty) = side["heel"], side["toe"]
    return math.degrees(math.atan2(ty - hy, abs(tx - hx)))


def side_form_issues(
    reps: Sequence[Mapping[str, Any]],
    samples: Mapping[int, Mapping[str, Any]],
    fps: float,
) -> dict[int, str]:
    """Issue code per rep position (index into ``reps``) for faulty reps.

    ``samples`` maps the analyzer's frame number to ``frame_sample`` output;
    reps carry ``start_frame`` / ``end_frame`` in the same numbering.
    """
    if len(reps) < MIN_REPS or not samples:
        return {}
    frames = sorted(samples)
    yaws = [samples[f]["yaw"] for f in frames if samples[f].get("yaw") is not None]
    if not yaws or median(yaws) < SIDE_VIEW_MIN_YAW_DEG:
        return {}
    near = 0 if median(samples[f]["sides"][0]["vis"] for f in frames) >= median(
        samples[f]["sides"][1]["vis"] for f in frames
    ) else 1
    facing = median(
        samples[f]["sides"][near]["toe"][0] - samples[f]["sides"][near]["heel"][0]
        for f in frames
    )
    thigh = median(
        math.dist(samples[f]["sides"][near]["hip"], samples[f]["sides"][near]["knee"])
        for f in frames
    )
    if facing == 0 or thigh < 1e-6:
        return {}
    direction = 1.0 if facing > 0 else -1.0
    half = max(1, int(round((fps or 30.0) * BOTTOM_WINDOW_S)))

    measured: dict[int, dict[str, float]] = {}
    for pos, rep in enumerate(reps):
        start, end = rep.get("start_frame"), rep.get("end_frame")
        if start is None or end is None:
            continue
        inside = [f for f in frames if int(start) <= f <= int(end)]
        with_knee = [f for f in inside if samples[f].get("knee") is not None]
        if not with_knee:
            continue
        bottom = min(with_knee, key=lambda f: samples[f]["knee"])
        around = [f for f in frames if abs(f - bottom) <= half]
        s = samples[bottom]["sides"]
        measured[pos] = {
            "tilt": max(_heel_tilt(samples[f]["sides"][near]) for f in around),
            "behind": (s[near]["heel"][0] - s[near]["hip"][0]) * direction / thigh,
            "lean": _torso_lean(s[near], s[1 - near]),
        }
    if len(measured) < MIN_REPS:
        return {}
    usual = {k: median(m[k] for m in measured.values()) for k in ("tilt", "behind", "lean")}
    knees = [float(r["min_knee_angle"]) for r in reps if r.get("min_knee_angle") is not None]
    usual_knee = median(knees) if knees else None

    issues: dict[int, str] = {}
    for pos, m in measured.items():
        errors = set(reps[pos].get("errors") or ())
        if not errors.isdisjoint(_LEAN_ERRORS):
            continue  # leaning forward is the rep's fault already
        if m["tilt"] - usual["tilt"] >= HEEL_EXTRA_TILT_DEG:
            issues[pos] = HEEL_RISE
            continue
        knee = reps[pos].get("min_knee_angle")
        shallow = not errors.isdisjoint(_DEPTH_ERRORS) or (
            usual_knee is not None
            and knee is not None
            and float(knee) > usual_knee + SHALLOW_EXTRA_DEG
        )
        if (
            not shallow
            and m["behind"] - usual["behind"] <= -HIPS_FORWARD_THIGHS
            and m["lean"] - usual["lean"] <= -TORSO_UPRIGHT_EXTRA_DEG
        ):
            issues[pos] = HIPS_NOT_BACK
    return issues
