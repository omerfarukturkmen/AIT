"""Biceps curl analysis (both arms together, front or side camera).

Per frame: elbow angles, the upper-arm angle against the torso (elbow drifting
forward), torso lean and shoulder height. After the video, reps are found from
the elbow angle and each rep is compared with the user's other reps in the same
video:

* partial range  - the elbow bends clearly less than in the user's own reps
* too fast       - the rep takes much less time than the user's own reps
* body swing     - torso lean or shoulder height moves much more than usual
* elbow drift    - the upper arm leaves the torso (side view)

Comparing against the user's own reps cancels camera angle (a front camera
reads the bent elbow near 10 deg, a side camera near 40-60 deg) and personal
tempo. With fewer than three reps only clear absolute limits are used.
"""

from __future__ import annotations

import math
from typing import Any

from recorded_analyzer import (
    RecordedExerciseAnalyzer,
    angle_deg,
    finite,
    make_process_frame,
    median,
    point,
    rolling_median,
)

MIN_VISIBILITY = 0.5
SMOOTH_WINDOW_S = 0.17

# Rep detection on the smoothed elbow angle, relative to the arms-extended
# angle of this video (90th percentile).
EXTENDED_PERCENTILE = 0.90
REP_START_DROP_DEG = 20.0
REP_MIN_DROP_DEG = 28.0
MIN_REP_S = 0.25
REP_MERGE_GAP_S = 0.3
SWING_WINDOW_S = 0.17

SESSION_REFERENCE_MIN_REPS = 3
# Relative limits (vs the user's median rep in the same video)
REL_PARTIAL_DEG = 22.0
# From the front the forearm points at the camera at the top of every curl,
# so the elbow angle reads ~0-10 deg whether the dumbbell reached the
# shoulder or stopped at elbow height. How high the wrist rose above the
# elbow (in upper-arm lengths) still shows it. Labeled videos: half reps
# 0.30-0.89 below the user's usual, other reps at most 0.19 below.
REL_PARTIAL_LIFT = 0.25
REL_FAST_RATIO = 0.65
REL_SWING_LEAN_DEG = 15.0
REL_SWING_SHOULDER = 0.18
REL_ELBOW_DRIFT_DEG = 15.0
# Absolute limits (always applied; the only ones with < 3 reps)
ABS_PARTIAL_DEG = 110.0
ABS_FAST_S = 0.4
ABS_SWING_LEAN_DEG = 25.0
ABS_ELBOW_DRIFT_DEG = 45.0

ISSUE_PARTIAL = "curl_partial_range"
ISSUE_FAST = "curl_too_fast"
ISSUE_SWING = "curl_body_swing"
ISSUE_ELBOW_DRIFT = "curl_elbow_drift"

CURL_ISSUE_MESSAGES: dict[str, str] = {
    ISSUE_PARTIAL: "Hareketi tam yap; dambili omzuna kadar kaldir, kolunu tam ac.",
    ISSUE_FAST: "Daha yavas ve kontrollu kaldir-indir.",
    ISSUE_SWING: "Govdeni sallama; agirligi belinden destek almadan kaldir.",
    ISSUE_ELBOW_DRIFT: "Dirseklerini govdenin yaninda sabit tut.",
}
CURL_NO_REP_MESSAGE = "Biceps curl tekrari algilanamadi; kollarin ve govden kadrajda olsun."
# A partial rep is not a completed curl; the other issues are form notes.
REP_INVALIDATING_ISSUES = frozenset({ISSUE_PARTIAL})

CURL_SCORE_COMPONENT_KEYS: tuple[str, ...] = ("range_of_motion", "stability", "tempo")
CURL_SCORE_WEIGHTS: dict[str, float] = {
    "range_of_motion": 0.40,
    "stability": 0.40,
    "tempo": 0.20,
}

_ARMS = {
    "left": (11, 13, 15, 23),
    "right": (12, 14, 16, 24),
}


def curl_pose_landmark_indices(pose_landmark_enum: object) -> tuple[Any, ...]:
    L = pose_landmark_enum
    return (
        L.LEFT_SHOULDER, L.RIGHT_SHOULDER, L.LEFT_ELBOW, L.RIGHT_ELBOW,
        L.LEFT_WRIST, L.RIGHT_WRIST, L.LEFT_HIP, L.RIGHT_HIP,
    )


def calculate_curl_metrics(
    landmarks: Any, width: int, height: int, *, world_landmarks: Any = None
) -> dict[str, Any]:
    elbows: dict[str, float] = {}
    upper_arms: list[float] = []
    lifts: list[float] = []
    for side, (sh_i, el_i, wr_i, hp_i) in _ARMS.items():
        sh = point(landmarks, sh_i, width, height)
        el = point(landmarks, el_i, width, height)
        wr = point(landmarks, wr_i, width, height)
        hp = point(landmarks, hp_i, width, height)
        if sh and el and wr and min(sh[2], el[2], wr[2]) >= MIN_VISIBILITY:
            a = angle_deg(sh, el, wr)
            if a is not None:
                elbows[side] = a
            upper_arm_len = math.hypot(sh[0] - el[0], sh[1] - el[1])
            if upper_arm_len > 1e-6:
                lifts.append((el[1] - wr[1]) / upper_arm_len)
        if sh and el and hp and min(sh[2], el[2], hp[2]) >= MIN_VISIBILITY:
            a = angle_deg(hp, sh, el)
            if a is not None:
                upper_arms.append(a)

    shoulders = [point(landmarks, i, width, height) for i in (11, 12)]
    hips = [point(landmarks, i, width, height) for i in (23, 24)]
    torso_lean = shoulder_height = None
    if all(shoulders) and all(hips):
        sx = (shoulders[0][0] + shoulders[1][0]) / 2
        sy = (shoulders[0][1] + shoulders[1][1]) / 2
        hx = (hips[0][0] + hips[1][0]) / 2
        hy = (hips[0][1] + hips[1][1]) / 2
        torso = math.hypot(sx - hx, sy - hy)
        if torso > 1e-6:
            torso_lean = math.degrees(math.atan2(sx - hx, hy - sy))
            shoulder_height = sy / torso

    if not elbows:
        return {"valid": False}
    side = next(iter(elbows)) if len(elbows) == 1 else "both"
    return {
        "valid": True,
        "side": side,
        "elbow_left": elbows.get("left"),
        "elbow_right": elbows.get("right"),
        "elbow": sum(elbows.values()) / len(elbows),
        "upper_arm": max(upper_arms) if upper_arms else None,
        # Wrist height above the elbow, in upper-arm lengths.
        "wrist_lift": sum(lifts) / len(lifts) if lifts else None,
        "torso_lean": torso_lean,
        "shoulder_height": shoulder_height,
    }


def _percentile(values: list[float], q: float) -> float | None:
    vals = sorted(values)
    if not vals:
        return None
    pos = q * (len(vals) - 1)
    lo = int(math.floor(pos))
    hi = min(len(vals) - 1, lo + 1)
    return vals[lo] + (vals[hi] - vals[lo]) * (pos - lo)


def _value_range(values: list[float | None]) -> float | None:
    vals = [v for v in values if v is not None]
    return (max(vals) - min(vals)) if vals else None


class CurlAnalyzer(RecordedExerciseAnalyzer):
    exercise = "curl"
    ISSUE_MESSAGES = CURL_ISSUE_MESSAGES
    ISSUE_PRIORITY = (ISSUE_PARTIAL, ISSUE_SWING, ISSUE_ELBOW_DRIFT, ISSUE_FAST)
    NO_ACTIVITY_MESSAGE = CURL_NO_REP_MESSAGE
    SCORE_WEIGHTS = CURL_SCORE_WEIGHTS

    def _evaluate(self, records: list[dict[str, Any]]) -> None:
        usable = [r for r in records if r.get("ok") and finite(r.get("elbow")) is not None]
        if len(usable) < 3:
            return
        times = [r["t"] for r in usable]
        dt = median(b - a for a, b in zip(times, times[1:])) or 1.0 / self.fps
        window = max(1, int(round(SMOOTH_WINDOW_S / dt)) | 1)
        elbow = rolling_median([finite(r.get("elbow")) for r in usable], window)
        extended = _percentile([e for e in elbow if e is not None], EXTENDED_PERCENTILE)
        if extended is None:
            return

        # Dips below (extended - start drop) are reps when deep enough.
        below = [e is not None and e < extended - REP_START_DROP_DEG for e in elbow]
        spans: list[list[int]] = []
        for i, flag in enumerate(below):
            if not flag:
                continue
            if spans and (i == spans[-1][1] + 1 or times[i] - times[spans[-1][1]] <= REP_MERGE_GAP_S):
                spans[-1][1] = i
            else:
                spans.append([i, i])
        reps = []
        half = max(1, int(round(SWING_WINDOW_S / dt)))
        for s, e in spans:
            duration = times[e] - times[s] + dt
            low = min(v for v in elbow[s:e + 1] if v is not None)
            if duration < MIN_REP_S or low > extended - REP_MIN_DROP_DEG:
                continue
            ws, we = max(0, s - half), min(len(usable), e + half + 1)
            reps.append({
                "start": s,
                "end": e,
                "duration": duration,
                "min_elbow": low,
                "lean_range": _value_range([finite(r.get("torso_lean")) for r in usable[ws:we]]),
                "shoulder_range": _value_range([finite(r.get("shoulder_height")) for r in usable[ws:we]]),
                "upper_arm": median(finite(r.get("upper_arm")) for r in usable[s:e + 1]),
                "wrist_lift": _max_or_none(finite(r.get("wrist_lift")) for r in usable[s:e + 1]),
            })
        if not reps:
            return

        relative = len(reps) >= SESSION_REFERENCE_MIN_REPS
        ref_min = median(r["min_elbow"] for r in reps)
        ref_lean = median(r["lean_range"] for r in reps)
        ref_shoulder = median(r["shoulder_range"] for r in reps)
        ref_arm = median(r["upper_arm"] for r in reps)
        ref_lift = median(r["wrist_lift"] for r in reps)

        for rep in reps:
            issues: list[str] = []
            lift = rep["wrist_lift"]
            partial = rep["min_elbow"] >= ABS_PARTIAL_DEG or (
                relative and (
                    rep["min_elbow"] - ref_min >= REL_PARTIAL_DEG
                    or (lift is not None and ref_lift is not None
                        and ref_lift - lift >= REL_PARTIAL_LIFT)
                )
            )
            if partial:
                issues.append(ISSUE_PARTIAL)
            lean, shoulder = rep["lean_range"], rep["shoulder_range"]
            swing = (lean is not None and lean >= ABS_SWING_LEAN_DEG) or (
                relative and (
                    (lean is not None and ref_lean is not None and lean - ref_lean >= REL_SWING_LEAN_DEG)
                    or (shoulder is not None and ref_shoulder is not None
                        and shoulder - ref_shoulder >= REL_SWING_SHOULDER)
                )
            )
            if swing:
                issues.append(ISSUE_SWING)
            arm = rep["upper_arm"]
            # A swinging torso moves the reference line, so drift is only
            # judged on a steady torso.
            if not swing and arm is not None and (
                arm >= ABS_ELBOW_DRIFT_DEG
                or (relative and ref_arm is not None and arm - ref_arm >= REL_ELBOW_DRIFT_DEG)
            ):
                issues.append(ISSUE_ELBOW_DRIFT)
            rep["issues"] = issues

        full = [r["duration"] for r in reps if ISSUE_PARTIAL not in r["issues"]]
        ref_duration = median(full) if len(full) >= SESSION_REFERENCE_MIN_REPS else None
        for rep in reps:
            if ISSUE_PARTIAL in rep["issues"]:
                continue  # a half rep is naturally short
            if rep["duration"] < ABS_FAST_S or (
                ref_duration is not None and rep["duration"] <= REL_FAST_RATIO * ref_duration
            ):
                rep["issues"].append(ISSUE_FAST)

        for n, rep in enumerate(reps, start=1):
            errors = [c for c in self.ISSUE_PRIORITY if c in rep["issues"]]
            for code in errors:
                self.issue_counts[code] = self.issue_counts.get(code, 0) + 1
            self.rep_history.append({
                "rep": n,
                "start_s": round(times[rep["start"]], 2),
                "end_s": round(times[rep["end"]] + dt, 2),
                "duration_s": round(rep["duration"], 2),
                "min_elbow_angle": round(rep["min_elbow"], 1),
                "torso_lean_range": _round(rep["lean_range"], 1),
                "shoulder_height_range": _round(rep["shoulder_range"], 3),
                "upper_arm_angle": _round(rep["upper_arm"], 1),
                "wrist_lift": _round(rep["wrist_lift"], 2),
                "valid": not any(c in REP_INVALIDATING_ISSUES for c in errors),
                "errors": errors,
            })
        self.extra_result = {
            "extended_elbow_angle": round(extended, 1),
            "reference": {
                "min_elbow_angle": _round(ref_min, 1),
                "duration_s": _round(ref_duration, 2),
                "session_relative": relative,
            },
        }

    def _score_components(self) -> dict[str, float]:
        n = len(self.rep_history)
        rom = stability = tempo = 0.0
        for rep in self.rep_history:
            errs = set(rep["errors"])
            rom += 40.0 if ISSUE_PARTIAL in errs else 100.0
            stability += 100.0 - (50.0 if ISSUE_SWING in errs else 0.0) - (40.0 if ISSUE_ELBOW_DRIFT in errs else 0.0)
            tempo += 50.0 if ISSUE_FAST in errs else 100.0
        return {"range_of_motion": rom / n, "stability": stability / n, "tempo": tempo / n}


def _max_or_none(values) -> float | None:
    vals = [v for v in values if v is not None]
    return max(vals) if vals else None


def _round(value: float | None, digits: int) -> float | None:
    return None if value is None else round(value, digits)


def create_curl_analyzer(*, fps: float = 30.0) -> CurlAnalyzer:
    return CurlAnalyzer(fps=fps)


process_curl_frame = make_process_frame(calculate_curl_metrics)
