"""Lunge analysis: rep count, depth, torso lean and knee tracking.

Per frame: hip height, torso lean, each knee's sideways offset from its
hip-ankle line (front camera) and its distance in front of the toes (side
camera), plus the camera angle from the 3D shoulder line. After the video,
reps are found from the hip drop and each rep is compared with the user's
other reps:

* shallow           - the hip drops clearly less than in the user's own reps
* torso lean        - the upper body tips forward
* knee caving in    - front knee moves toward the midline (front camera only)
* knee past toes    - front knee travels far past its usual spot (side only)

Knee checks are view specific: from the front the knee's forward travel is
invisible, from the side its inward travel is, and on a diagonal both mix
(the squat front-view check is limited the same way).

The bilateral angle helpers below the analyzer are the original frame-level
scaffold and are kept for callers / tests.
"""

from __future__ import annotations

from typing import Any

import math

from angle_utils import calculate_hip_angles, calculate_knee_angles
from pose_schema import PoseLandmark
from recorded_analyzer import (
    RecordedExerciseAnalyzer,
    finite,
    make_process_frame,
    median,
    point,
    rolling_median,
)

MIN_VISIBILITY = 0.5
SMOOTH_WINDOW_S = 0.23

# Camera angle from the 3D shoulder line (0 = facing the camera)
FRONT_VIEW_MAX_YAW = 20.0
SIDE_VIEW_MIN_YAW = 60.0

# Rep detection on hip drop (fraction of leg length below standing height)
STANDING_PERCENTILE = 0.10
REP_START_DROP = 0.15
REP_MIN_PEAK_DROP = 0.25
MIN_REP_S = 0.4
BOTTOM_WINDOW_S = 0.1

SESSION_REFERENCE_MIN_REPS = 3
REL_SHALLOW_RATIO = 0.75
ABS_SHALLOW_DROP = 0.30
REL_TORSO_LEAN_DEG = 15.0
ABS_TORSO_LEAN_DEG = 25.0
REL_KNEE_VALGUS = 0.12
REL_KNEE_PAST_TOES = 0.14

ISSUE_SHALLOW = "lunge_shallow"
ISSUE_TORSO_LEAN = "lunge_torso_lean"
ISSUE_KNEE_VALGUS = "lunge_knee_valgus"
ISSUE_KNEE_PAST_TOES = "lunge_knee_past_toes"

LUNGE_ISSUE_MESSAGES: dict[str, str] = {
    ISSUE_SHALLOW: "Daha asagi in; arka dizin yere yaklassin.",
    ISSUE_TORSO_LEAN: "Govdeni dik tut, one egilme.",
    ISSUE_KNEE_VALGUS: "On dizini iceri kapatma; ayak parmaginla ayni yone baksin.",
    ISSUE_KNEE_PAST_TOES: "On dizin fazla one gidiyor; adimini biraz uzat, agirligi topuga ver.",
}
LUNGE_NO_REP_MESSAGE = "Lunge tekrari algilanamadi; tum vucudun kadrajda olsun."
REP_INVALIDATING_ISSUES = frozenset({ISSUE_SHALLOW, ISSUE_KNEE_VALGUS})

LUNGE_SCORE_COMPONENT_KEYS: tuple[str, ...] = ("depth", "knee_alignment", "posture")
LUNGE_SCORE_WEIGHTS: dict[str, float] = {
    "depth": 0.40,
    "knee_alignment": 0.35,
    "posture": 0.25,
}

_LEGS = {
    "left": (23, 25, 27, 31),
    "right": (24, 26, 28, 32),
}

# Required landmarks for bilateral lunge knee + hip chains (scaffold).
LUNGE_REQUIRED_LANDMARKS: tuple[PoseLandmark, ...] = (
    PoseLandmark.LEFT_SHOULDER,
    PoseLandmark.RIGHT_SHOULDER,
    PoseLandmark.LEFT_HIP,
    PoseLandmark.RIGHT_HIP,
    PoseLandmark.LEFT_KNEE,
    PoseLandmark.RIGHT_KNEE,
    PoseLandmark.LEFT_ANKLE,
    PoseLandmark.RIGHT_ANKLE,
)


def lunge_pose_landmark_indices(pose_landmark_enum: object = PoseLandmark) -> tuple[Any, ...]:
    """Landmark indices used for future lunge pose-confidence scoring."""
    L = pose_landmark_enum
    return (
        L.LEFT_SHOULDER,
        L.RIGHT_SHOULDER,
        L.LEFT_HIP,
        L.RIGHT_HIP,
        L.LEFT_KNEE,
        L.RIGHT_KNEE,
        L.LEFT_ANKLE,
        L.RIGHT_ANKLE,
    )


def _empty_lunge_angles(*, landmarks_valid: bool = False) -> dict[str, Any]:
    return {
        "left_knee_angle": None,
        "right_knee_angle": None,
        "left_hip_angle": None,
        "right_hip_angle": None,
        "landmarks_valid": bool(landmarks_valid),
        "left_knee_confidence": 0.0,
        "right_knee_confidence": 0.0,
        "left_hip_confidence": 0.0,
        "right_hip_confidence": 0.0,
    }


def extract_lunge_angles(
    landmarks: Any,
    pose_landmarks_enum: Any = PoseLandmark,
    image_width: int = 1,
    image_height: int = 1,
) -> dict[str, Any]:
    """Extract bilateral knee and hip angles for one lunge frame.

    Stateless and deterministic. Reuses shared ``angle_utils`` knee/hip helpers
    (same 2D pixel coordinate pipeline as squat/push-up).

    Returns:
        Internal frame dict with ``left_knee_angle``, ``right_knee_angle``,
        ``left_hip_angle``, ``right_hip_angle``, ``landmarks_valid``, and
        per-side confidence fields. Angles are ``None`` when landmarks are
        missing or below the shared visibility thresholds.
    """
    if landmarks is None:
        return _empty_lunge_angles(landmarks_valid=False)

    try:
        _ = landmarks.landmark
    except AttributeError:
        return _empty_lunge_angles(landmarks_valid=False)

    width = int(image_width) if image_width else 1
    height = int(image_height) if image_height else 1
    if width <= 0:
        width = 1
    if height <= 0:
        height = 1

    try:
        knees = calculate_knee_angles(
            landmarks, pose_landmarks_enum, width, height
        )
        hips = calculate_hip_angles(
            landmarks, pose_landmarks_enum, width, height
        )
    except (AttributeError, IndexError, TypeError, ValueError):
        return _empty_lunge_angles(landmarks_valid=False)

    left_knee = knees.get("left")
    right_knee = knees.get("right")
    left_hip = hips.get("left")
    right_hip = hips.get("right")

    landmarks_valid = any(
        value is not None for value in (left_knee, right_knee, left_hip, right_hip)
    )

    return {
        "left_knee_angle": left_knee,
        "right_knee_angle": right_knee,
        "left_hip_angle": left_hip,
        "right_hip_angle": right_hip,
        "landmarks_valid": landmarks_valid,
        "left_knee_confidence": float(knees.get("left_confidence") or 0.0),
        "right_knee_confidence": float(knees.get("right_confidence") or 0.0),
        "left_hip_confidence": float(hips.get("left_confidence") or 0.0),
        "right_hip_confidence": float(hips.get("right_confidence") or 0.0),
    }


# Alias matching task naming options.
analyze_lunge_landmarks = extract_lunge_angles


# ---------------------------------------------------------------------------
# Rep / form analysis
# ---------------------------------------------------------------------------


def _shoulder_yaw(world_landmarks: Any) -> float | None:
    try:
        a, b = world_landmarks[11], world_landmarks[12]
        dx, dz = float(a.x) - float(b.x), float(a.z) - float(b.z)
    except (AttributeError, IndexError, TypeError, ValueError):
        return None
    if not (math.isfinite(dx) and math.isfinite(dz)) or (abs(dx) + abs(dz)) < 1e-6:
        return None
    return math.degrees(math.atan2(abs(dz), abs(dx)))


def calculate_lunge_metrics(
    landmarks: Any, width: int, height: int, *, world_landmarks: Any = None
) -> dict[str, Any]:
    pts = {i: point(landmarks, i, width, height) for i in (11, 12, 23, 24, 25, 26, 27, 28, 31, 32)}
    if any(pts[i] is None for i in (11, 12, 23, 24)):
        return {"valid": False}
    mid_hip_x = (pts[23][0] + pts[24][0]) / 2
    legs: dict[str, dict[str, float | None]] = {}
    lengths = []
    for side, (hp, kn, an, toe) in _LEGS.items():
        h, k, a, t = pts[hp], pts[kn], pts[an], pts[toe]
        info: dict[str, float | None] = {"medial": None, "toe": None, "length": None}
        if h and k and a and min(h[2], k[2], a[2]) >= MIN_VISIBILITY:
            length = math.hypot(h[0] - k[0], h[1] - k[1]) + math.hypot(k[0] - a[0], k[1] - a[1])
            dx, dy = a[0] - h[0], a[1] - h[1]
            dd = dx * dx + dy * dy
            if length > 1e-6 and dd > 1e-6:
                u = ((k[0] - h[0]) * dx + (k[1] - h[1]) * dy) / dd
                off_x = k[0] - (h[0] + u * dx)
                # Medial = toward the body midline (the other hip).
                toward_mid = 1.0 if mid_hip_x >= h[0] else -1.0
                info["medial"] = off_x * toward_mid / length
                info["length"] = length
                lengths.append(length)
                if t is not None and t[2] >= MIN_VISIBILITY:
                    info["toe"] = (k[0] - t[0]) / length
        legs[side] = info
    if not lengths:
        return {"valid": False}

    sx = (pts[11][0] + pts[12][0]) / 2
    sy = (pts[11][1] + pts[12][1]) / 2
    hy = (pts[23][1] + pts[24][1]) / 2
    torso_lean = abs(math.degrees(math.atan2(sx - mid_hip_x, hy - sy)))
    return {
        "valid": True,
        "hip_y": hy,
        "leg_length": max(lengths),
        "torso_lean": torso_lean,
        "knee_medial_left": legs["left"]["medial"],
        "knee_medial_right": legs["right"]["medial"],
        "knee_toe_left": legs["left"]["toe"],
        "knee_toe_right": legs["right"]["toe"],
        "shoulder_yaw": _shoulder_yaw(world_landmarks) if world_landmarks else None,
    }


def _quantile(values: list[float], q: float) -> float | None:
    vals = sorted(values)
    if not vals:
        return None
    return vals[min(len(vals) - 1, max(0, int(round(q * (len(vals) - 1)))))]


def _rel(value: float | None, ref: float | None) -> float | None:
    if value is None or ref is None:
        return None
    return value - ref


class LungeAnalyzer(RecordedExerciseAnalyzer):
    exercise = "lunge"
    ISSUE_MESSAGES = LUNGE_ISSUE_MESSAGES
    ISSUE_PRIORITY = (ISSUE_KNEE_VALGUS, ISSUE_SHALLOW, ISSUE_TORSO_LEAN, ISSUE_KNEE_PAST_TOES)
    NO_ACTIVITY_MESSAGE = LUNGE_NO_REP_MESSAGE
    SCORE_WEIGHTS = LUNGE_SCORE_WEIGHTS

    def _evaluate(self, records: list[dict[str, Any]]) -> None:
        usable = [r for r in records if r.get("ok") and finite(r.get("hip_y")) is not None]
        if len(usable) < 3:
            return
        times = [r["t"] for r in usable]
        dt = median(b - a for a, b in zip(times, times[1:])) or 1.0 / self.fps
        leg = median(finite(r.get("leg_length")) for r in usable)
        standing = _quantile([r["hip_y"] for r in usable], STANDING_PERCENTILE)
        if not leg or standing is None:
            return
        window = max(1, int(round(SMOOTH_WINDOW_S / dt)) | 1)
        drop = rolling_median([(r["hip_y"] - standing) / leg for r in usable], window)

        yaw = median(finite(r.get("shoulder_yaw")) for r in usable)
        if yaw is None:
            view = "unknown"
        elif yaw <= FRONT_VIEW_MAX_YAW:
            view = "front"
        elif yaw >= SIDE_VIEW_MIN_YAW:
            view = "side"
        else:
            view = "diagonal"

        reps = []
        i, n = 0, len(drop)
        half = max(1, int(round(BOTTOM_WINDOW_S / dt)))
        while i < n:
            if drop[i] is None or drop[i] < REP_START_DROP:
                i += 1
                continue
            j = i
            while j + 1 < n and (drop[j + 1] is None or drop[j + 1] >= REP_START_DROP):
                j += 1
            peak_i = max(range(i, j + 1), key=lambda k: drop[k] if drop[k] is not None else -1.0)
            if times[j] - times[i] + dt >= MIN_REP_S and drop[peak_i] >= REP_MIN_PEAK_DROP:
                win = usable[max(i, peak_i - half): min(j, peak_i + half) + 1]
                feat = {
                    key: median(finite(r.get(key)) for r in win)
                    for key in (
                        "torso_lean", "knee_medial_left", "knee_medial_right",
                        "knee_toe_left", "knee_toe_right",
                    )
                }
                feat.update(start=i, end=j, bottom=peak_i, drop=drop[peak_i])
                reps.append(feat)
            i = j + 1
        if not reps:
            return

        relative = len(reps) >= SESSION_REFERENCE_MIN_REPS
        ref = {
            key: median(r[key] for r in reps)
            for key in (
                "drop", "torso_lean", "knee_medial_left", "knee_medial_right",
                "knee_toe_left", "knee_toe_right",
            )
        }

        for rep in reps:
            issues: list[str] = []
            if rep["drop"] < ABS_SHALLOW_DROP or (
                relative and rep["drop"] <= REL_SHALLOW_RATIO * ref["drop"]
            ):
                issues.append(ISSUE_SHALLOW)
            lean = rep["torso_lean"]
            leaning = lean is not None and (
                lean >= ABS_TORSO_LEAN_DEG
                or (relative and ref["torso_lean"] is not None and lean - ref["torso_lean"] >= REL_TORSO_LEAN_DEG)
            )
            if leaning:
                issues.append(ISSUE_TORSO_LEAN)
            medial = [
                m for m in (
                    _rel(rep[f"knee_medial_{s}"], ref[f"knee_medial_{s}"]) for s in ("left", "right")
                ) if m is not None
            ]
            toe = [
                abs(t) for t in (
                    _rel(rep[f"knee_toe_{s}"], ref[f"knee_toe_{s}"]) for s in ("left", "right")
                ) if t is not None
            ]
            rep["knee_medial_shift"] = max(medial) if medial else None
            rep["knee_toe_shift"] = max(toe) if toe else None
            if relative and view == "front" and medial and max(medial) >= REL_KNEE_VALGUS:
                issues.append(ISSUE_KNEE_VALGUS)
            # Leaning forward also carries the knee forward; report the cause.
            if relative and view == "side" and not leaning and toe and max(toe) >= REL_KNEE_PAST_TOES:
                issues.append(ISSUE_KNEE_PAST_TOES)
            rep["issues"] = issues

        for n_rep, rep in enumerate(reps, start=1):
            errors = [c for c in self.ISSUE_PRIORITY if c in rep["issues"]]
            for code in errors:
                self.issue_counts[code] = self.issue_counts.get(code, 0) + 1
            self.rep_history.append({
                "rep": n_rep,
                "start_s": round(times[rep["start"]], 2),
                "bottom_s": round(times[rep["bottom"]], 2),
                "end_s": round(times[rep["end"]] + dt, 2),
                "hip_drop": round(rep["drop"], 3),
                "torso_lean": None if rep["torso_lean"] is None else round(rep["torso_lean"], 1),
                "knee_medial_shift": _round3(rep["knee_medial_shift"]),
                "knee_toe_shift": _round3(rep["knee_toe_shift"]),
                "valid": not any(c in REP_INVALIDATING_ISSUES for c in errors),
                "errors": errors,
            })
        self.extra_result = {
            "camera_view": view,
            "reference": {
                "hip_drop": round(ref["drop"], 3),
                "session_relative": relative,
            },
        }

    def _score_components(self) -> dict[str, float]:
        n = len(self.rep_history)
        depth = knee = posture = 0.0
        for rep in self.rep_history:
            errs = set(rep["errors"])
            depth += 40.0 if ISSUE_SHALLOW in errs else 100.0
            knee += 100.0 - (60.0 if ISSUE_KNEE_VALGUS in errs else 0.0) - (40.0 if ISSUE_KNEE_PAST_TOES in errs else 0.0)
            posture += 50.0 if ISSUE_TORSO_LEAN in errs else 100.0
        return {"depth": depth / n, "knee_alignment": knee / n, "posture": posture / n}


def _round3(value: float | None) -> float | None:
    return None if value is None else round(value, 3)


def create_lunge_analyzer(*, fps: float = 30.0) -> LungeAnalyzer:
    return LungeAnalyzer(fps=fps)


process_lunge_frame = make_process_frame(calculate_lunge_metrics)
