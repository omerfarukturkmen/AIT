"""Knees caving in, judged per rep against the user's own reps.

The live check (frontal_view.knee_tracking_errors) needs the knee inside
its ankle by a fixed share and only runs when the camera is square-on. It
caught 10 of 22 labeled "knees caving in" reps: stance width, camera height
and a diagonal camera move the raw numbers more than the fault does.

Here each rep's knee spread at the bottom (horizontal knee-to-knee distance
over ankle-to-ankle distance in the image) is compared with the median of
the user's reps in the same video. A clearly narrower spread is knees
caving in. Shallow reps naturally spread the knees less, so they need a
bigger drop. Side views show nothing of this and are skipped.

Labeled squat videos (front, hard conditions, diagonal): see the
thresholds below; tuned on 45 videos of 6 people.
"""

from __future__ import annotations

from statistics import median
from typing import Any, Mapping, Sequence

KNEE_VALGUS = "knee_valgus"
LATERAL_SHIFT = "knee_lateral_shift"

MIN_REPS = 3
# World shoulder-line yaw: square-on up to here, diagonal up to SIDE_YAW.
FRONT_MAX_YAW_DEG = 30.0
SIDE_MIN_YAW_DEG = 70.0
# Drop of the knee/ankle spread ratio below the user's usual.
FRONT_DROP = 0.25
DIAGONAL_DROP = 0.15
# Extra drop needed for a rep that is already too shallow (labeled shallow
# reps without caving in: at most 0.27 below usual from the front).
SHALLOW_EXTRA_DROP = 0.05
# Seconds around the bottom of the rep that are measured.
BOTTOM_WINDOW_S = 0.25
MIN_ANKLE_SPREAD_PX = 8.0
# Both knees drifting to one side, relative to the user's usual drift
# (square-on cameras only). Labeled: shifted reps 0.14-0.26, other reps at
# most 0.09. A drift every rep shares (camera angle, stance) is not a fault:
# the live check flagged every rep of two hard-condition videos for it.
SHIFT_DELTA = 0.11

_DEPTH_ERRORS = frozenset(
    {"insufficient_depth", "squat_depth_reach", "knee_angle_insufficient"}
)
_KNEE_ERRORS = frozenset({"knee_valgus", "knee_lateral_shift"})


def _spread(sample: Mapping[str, Any]) -> float | None:
    left, right = sample["sides"]
    if "ankle" not in left or "ankle" not in right:
        return None
    ankles = abs(left["ankle"][0] - right["ankle"][0])
    if ankles < MIN_ANKLE_SPREAD_PX:
        return None
    return abs(left["knee"][0] - right["knee"][0]) / ankles


def _shift(sample: Mapping[str, Any]) -> float | None:
    """Same-direction drift of both knees over their ankles, in ankle spreads."""
    left, right = sample["sides"]
    if "ankle" not in left or "ankle" not in right:
        return None
    lax, rax = left["ankle"][0], right["ankle"][0]
    ankles = abs(lax - rax)
    if ankles < MIN_ANKLE_SPREAD_PX:
        return None
    sign = 1.0 if lax > rax else -1.0
    out_left = (left["knee"][0] - lax) * sign / ankles
    out_right = (rax - right["knee"][0]) * sign / ankles
    return (out_left - out_right) / 2.0


def _session(
    reps: Sequence[Mapping[str, Any]],
    samples: Mapping[int, Mapping[str, Any]],
    fps: float,
    measure,
) -> tuple[float | None, dict[int, float]]:
    """(median shoulder yaw, {rep position: measure around its bottom})."""
    frames = sorted(samples)
    yaws = [samples[f]["yaw"] for f in frames if samples[f].get("yaw") is not None]
    if not yaws:
        return None, {}
    half = max(1, int(round((fps or 30.0) * BOTTOM_WINDOW_S)))
    out: dict[int, float] = {}
    for pos, rep in enumerate(reps):
        start, end = rep.get("start_frame"), rep.get("end_frame")
        if start is None or end is None:
            continue
        inside = [
            f for f in frames
            if int(start) <= f <= int(end) and samples[f].get("knee") is not None
        ]
        if not inside:
            continue
        bottom = min(inside, key=lambda f: samples[f]["knee"])
        values = [
            v for f in frames
            if abs(f - bottom) <= half and (v := measure(samples[f])) is not None
        ]
        if values:
            out[pos] = median(values)
    return median(yaws), out


def lateral_shift_reps(
    reps: Sequence[Mapping[str, Any]],
    samples: Mapping[int, Mapping[str, Any]],
    fps: float,
) -> set[int] | None:
    """Rep positions whose knees drifted to one side more than the user's
    usual; None when this cannot be judged (not square-on, too few reps)."""
    if len(reps) < MIN_REPS or not samples:
        return None
    yaw, shifts = _session(reps, samples, fps, _shift)
    if yaw is None or yaw > FRONT_MAX_YAW_DEG or len(shifts) < MIN_REPS:
        return None
    usual = median(shifts.values())
    return {pos for pos, v in shifts.items() if abs(v - usual) >= SHIFT_DELTA}


def spread_deltas(
    reps: Sequence[Mapping[str, Any]],
    samples: Mapping[int, Mapping[str, Any]],
    fps: float,
) -> dict[int, float]:
    """{rep position: knee spread minus the user's usual} (front and
    diagonal cameras; empty when it cannot be judged)."""
    if len(reps) < MIN_REPS or not samples:
        return {}
    yaw, spreads = _session(reps, samples, fps, _spread)
    if yaw is None or yaw >= SIDE_MIN_YAW_DEG or len(spreads) < MIN_REPS:
        return {}
    usual = median(spreads.values())
    return {pos: v - usual for pos, v in spreads.items()}


def knee_width_issues(
    reps: Sequence[Mapping[str, Any]],
    samples: Mapping[int, Mapping[str, Any]],
    fps: float,
) -> dict[int, str]:
    """{rep position: "knee_valgus"} for reps whose knees caved in."""
    if len(reps) < MIN_REPS or not samples:
        return {}
    frames = sorted(samples)
    yaws = [samples[f]["yaw"] for f in frames if samples[f].get("yaw") is not None]
    if not yaws:
        return {}
    yaw = median(yaws)
    if yaw >= SIDE_MIN_YAW_DEG:
        return {}
    drop = FRONT_DROP if yaw <= FRONT_MAX_YAW_DEG else DIAGONAL_DROP
    half = max(1, int(round((fps or 30.0) * BOTTOM_WINDOW_S)))

    spreads: dict[int, float] = {}
    for pos, rep in enumerate(reps):
        start, end = rep.get("start_frame"), rep.get("end_frame")
        if start is None or end is None:
            continue
        inside = [
            f for f in frames
            if int(start) <= f <= int(end) and samples[f].get("knee") is not None
        ]
        if not inside:
            continue
        bottom = min(inside, key=lambda f: samples[f]["knee"])
        values = [
            v for f in frames
            if abs(f - bottom) <= half and (v := _spread(samples[f])) is not None
        ]
        if values:
            spreads[pos] = median(values)
    if len(spreads) < MIN_REPS:
        return {}
    usual = median(spreads.values())

    issues: dict[int, str] = {}
    for pos, value in spreads.items():
        errors = set(reps[pos].get("errors") or ())
        if not errors.isdisjoint(_KNEE_ERRORS):
            continue  # the live check already named the knee fault
        needed = drop + (SHALLOW_EXTRA_DROP if not errors.isdisjoint(_DEPTH_ERRORS) else 0.0)
        if usual - value >= needed:
            issues[pos] = KNEE_VALGUS
    return issues
