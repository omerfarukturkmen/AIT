"""Plank analysis: hold time, hip line and head position.

Each frame records three side-view measurements:

* ``body_tilt``  angle of the shoulder-ankle line from horizontal (in plank < 35)
* ``hip_offset`` hip distance from the shoulder-ankle line / that line's length,
  positive when the hip is below the line (sagging), negative when above (piked)
* ``neck_angle`` angle between the hip->shoulder line and the shoulder->ear line,
  positive when the head hangs toward the floor

After the video, the plank hold is found and every frame is compared with the
user's own median position in that hold. The phone's height above the floor
and body shape shift the absolute numbers a lot (a correct hold measured from
-0.12 to +0.06 across the labeled videos) while the change when the hips drop,
pike or the head hangs is consistent, so the relative check carries the
decision. Large absolute deviations are still reported when the whole hold is
off.
"""

from __future__ import annotations

import math
from typing import Any

from recorded_analyzer import (
    RecordedExerciseAnalyzer,
    downward_normal,
    finite,
    make_process_frame,
    median,
    merge_runs,
    point,
    rolling_median,
    runs,
)

# Position / hold detection
PLANK_MAX_BODY_TILT = 35.0
MIN_SIDE_VISIBILITY = 0.5
HOLD_MAX_GAP_S = 0.7
MIN_HOLD_S = 3.0
# Getting into position (hips still moving) is not judged
HOLD_SETTLE_S = 1.5
SMOOTH_WINDOW_S = 0.5

# Hip line, relative to the user's own median in the hold
REL_HIP_SAG = 0.045
REL_HIP_HIGH = -0.07
# Absolute guards for a hold that is off from start to end
ABS_HIP_SAG = 0.13
ABS_HIP_HIGH = -0.25

# Head: neck angle relative to the user's median (deg)
REL_HEAD_DROP_DEG = 25.0
ABS_HEAD_DROP_DEG = 80.0

# An issue must last this long to be reported (short wobbles are ignored)
MIN_ISSUE_S = 1.0
ISSUE_MERGE_GAP_S = 1.5
# Coming down at the end of a hold drops the hips; an issue that only starts
# in the last seconds and runs to the end of the hold is that exit.
HOLD_EXIT_S = 3.0
# A hold with less than this share of issue time still counts as good form
VALID_MAX_ISSUE_RATIO = 0.15
# Hold length that earns the full duration component
FULL_SCORE_HOLD_S = 20.0

ISSUE_HIPS_SAGGING = "plank_hips_sagging"
ISSUE_HIPS_TOO_HIGH = "plank_hips_too_high"
ISSUE_HEAD_DROPPED = "plank_head_dropped"

PLANK_ISSUE_MESSAGES: dict[str, str] = {
    ISSUE_HIPS_SAGGING: "Kalcan dusuyor; karnini sik, vucudunu duz bir cizgide tut.",
    ISSUE_HIPS_TOO_HIGH: "Kalcan cok yukarida; omuz-kalca-topuk ayni cizgide olsun.",
    ISSUE_HEAD_DROPPED: "Basini dusurme; boynun govdenle ayni hizada olsun.",
}
PLANK_NO_HOLD_MESSAGE = "Plank pozisyonu algilanamadi; yandan, tum vucut kadrajda olacak sekilde cek."

PLANK_SCORE_COMPONENT_KEYS: tuple[str, ...] = ("body_line", "head_position", "hold_time")
PLANK_SCORE_WEIGHTS: dict[str, float] = {
    "body_line": 0.55,
    "head_position": 0.20,
    "hold_time": 0.25,
}

_SIDES = {
    "left": {"shoulder": 11, "hip": 23, "knee": 25, "ankle": 27, "ear": 7},
    "right": {"shoulder": 12, "hip": 24, "knee": 26, "ankle": 28, "ear": 8},
}


def plank_pose_landmark_indices(pose_landmark_enum: object) -> tuple[Any, ...]:
    L = pose_landmark_enum
    return (
        L.LEFT_SHOULDER, L.RIGHT_SHOULDER, L.LEFT_HIP, L.RIGHT_HIP,
        L.LEFT_KNEE, L.RIGHT_KNEE, L.LEFT_ANKLE, L.RIGHT_ANKLE,
        L.LEFT_EAR, L.RIGHT_EAR,
    )


def calculate_plank_metrics(
    landmarks: Any, width: int, height: int, *, world_landmarks: Any = None
) -> dict[str, Any]:
    """Side-view plank measurements for one frame (pixel space)."""
    best: tuple[float, str, dict[str, Any]] | None = None
    for side, idx in _SIDES.items():
        pts = {name: point(landmarks, i, width, height) for name, i in idx.items()}
        if pts["shoulder"] is None or pts["hip"] is None:
            continue
        foot = pts["ankle"]
        if foot is None or foot[2] < MIN_SIDE_VISIBILITY:
            foot = pts["knee"]  # feet cut off by the frame: knee keeps the line
        if foot is None:
            continue
        vis = (pts["shoulder"][2] + pts["hip"][2] + foot[2]) / 3.0
        if best is None or vis > best[0]:
            best = (vis, side, {**pts, "foot": foot})
    if best is None:
        return {"valid": False}

    vis, side, p = best
    sx, sy, _ = p["shoulder"]
    hx, hy, _ = p["hip"]
    fx, fy, _ = p["foot"]
    dx, dy = fx - sx, fy - sy
    length = math.hypot(dx, dy)
    if length < 1e-6:
        return {"valid": False}
    nx, ny = downward_normal(dx, dy)
    hip_offset = ((hx - sx) * nx + (hy - sy) * ny) / length
    body_tilt = math.degrees(math.atan2(abs(dy), abs(dx)))

    neck_angle = None
    ear = p["ear"]
    if ear is not None and ear[2] >= MIN_SIDE_VISIBILITY:
        ux, uy = sx - hx, sy - hy
        un = math.hypot(ux, uy)
        wx, wy = ear[0] - sx, ear[1] - sy
        if un > 1e-6 and math.hypot(wx, wy) > 1e-6:
            ux, uy = ux / un, uy / un
            mx, my = downward_normal(ux, uy)
            neck_angle = math.degrees(
                math.atan2(wx * mx + wy * my, wx * ux + wy * uy)
            )

    return {
        "valid": vis >= MIN_SIDE_VISIBILITY,
        "side": side,
        "visibility": vis,
        "body_tilt": body_tilt,
        "hip_offset": hip_offset,
        "neck_angle": neck_angle,
    }


class PlankAnalyzer(RecordedExerciseAnalyzer):
    exercise = "plank"
    ISSUE_MESSAGES = PLANK_ISSUE_MESSAGES
    ISSUE_PRIORITY = (ISSUE_HIPS_SAGGING, ISSUE_HIPS_TOO_HIGH, ISSUE_HEAD_DROPPED)
    NO_ACTIVITY_MESSAGE = PLANK_NO_HOLD_MESSAGE
    SCORE_WEIGHTS = PLANK_SCORE_WEIGHTS

    def _in_position(self, r: dict[str, Any]) -> bool:
        tilt = finite(r.get("body_tilt"))
        return bool(r.get("ok")) and tilt is not None and tilt <= PLANK_MAX_BODY_TILT \
            and finite(r.get("hip_offset")) is not None

    def _evaluate(self, records: list[dict[str, Any]]) -> None:
        self.extra_result = {"hold_seconds": 0.0, "plank_events": []}
        if not records:
            return
        times = [r["t"] for r in records]
        flags = [self._in_position(r) for r in records]
        holds = [
            (s, e)
            for s, e in merge_runs(runs(flags), times, max_gap_s=HOLD_MAX_GAP_S)
            if times[e] - times[s] >= MIN_HOLD_S
        ]
        if not holds:
            return

        frame_dt = median(b - a for a, b in zip(times, times[1:])) or 1.0 / self.fps
        window = max(1, int(round(SMOOTH_WINDOW_S / frame_dt)))
        idx = [i for s, e in holds for i in range(s, e + 1) if flags[i]]
        off = rolling_median([finite(records[i].get("hip_offset")) for i in idx], window)
        neck = rolling_median([finite(records[i].get("neck_angle")) for i in idx], window)

        base_off = median(off)
        sag = [o is not None and (o - base_off >= REL_HIP_SAG or o >= ABS_HIP_SAG) for o in off]
        high = [o is not None and (o - base_off <= REL_HIP_HIGH or o <= ABS_HIP_HIGH) for o in off]
        hip_bad = [a or b for a, b in zip(sag, high)]
        # A sagging or piked hip tilts the hip->shoulder line and moves the head
        # with it, so the head reference and head checks use level-hip frames.
        base_neck = median(n for n, bad in zip(neck, hip_bad) if not bad)
        head = [
            (not bad) and n is not None and base_neck is not None
            and (n - base_neck >= REL_HEAD_DROP_DEG or n >= ABS_HEAD_DROP_DEG)
            for n, bad in zip(neck, hip_bad)
        ]

        t_idx = [times[i] for i in idx]
        hold_start = {i: times[s] for s, e in holds for i in range(s, e + 1)}
        settling = [times[i] - hold_start[i] < HOLD_SETTLE_S for i in idx]
        sag = [f and not st for f, st in zip(sag, settling)]
        high = [f and not st for f, st in zip(high, settling)]
        head = [f and not st for f, st in zip(head, settling)]
        events: list[dict[str, Any]] = []
        for code, series in (
            (ISSUE_HIPS_SAGGING, sag),
            (ISSUE_HIPS_TOO_HIGH, high),
            (ISSUE_HEAD_DROPPED, head),
        ):
            for s, e in merge_runs(runs(series), t_idx, max_gap_s=ISSUE_MERGE_GAP_S):
                if t_idx[e] - t_idx[s] + frame_dt >= MIN_ISSUE_S:
                    events.append({
                        "code": code,
                        "start_s": round(t_idx[s], 2),
                        "end_s": round(t_idx[e] + frame_dt, 2),
                    })
        hold_ends = [times[e] + frame_dt for _, e in holds]
        events = [
            ev for ev in events
            if not any(
                abs(ev["end_s"] - end) <= 2 * frame_dt + 1e-6 and end - ev["start_s"] <= HOLD_EXIT_S
                for end in hold_ends
            )
        ]
        events.sort(key=lambda ev: ev["start_s"])

        total_hold = 0.0
        for n, (s, e) in enumerate(holds, start=1):
            start, end = times[s], times[e] + frame_dt
            duration = end - start
            total_hold += duration
            hold_events = [ev for ev in events if start <= ev["start_s"] < end]
            issue_s: dict[str, float] = {}
            for ev in hold_events:
                issue_s[ev["code"]] = issue_s.get(ev["code"], 0.0) + ev["end_s"] - ev["start_s"]
            bad_s = _union_seconds(hold_events)
            self.rep_history.append({
                "rep": n,
                "start_s": round(start, 2),
                "end_s": round(end, 2),
                "duration_s": round(duration, 2),
                "valid": bad_s / duration <= VALID_MAX_ISSUE_RATIO,
                "errors": [c for c in self.ISSUE_PRIORITY if c in issue_s],
                "issue_seconds": {k: round(v, 2) for k, v in issue_s.items()},
                "good_form_seconds": round(max(0.0, duration - bad_s), 2),
                "median_hip_offset": round(base_off, 4) if base_off is not None else None,
                "median_neck_angle": round(base_neck, 1) if base_neck is not None else None,
            })
            for code in issue_s:
                self.issue_counts[code] = self.issue_counts.get(code, 0) + 1

        self.extra_result = {
            "hold_seconds": round(total_hold, 2),
            "good_form_seconds": round(sum(r["good_form_seconds"] for r in self.rep_history), 2),
            "plank_events": events,
        }

    def _score_components(self) -> dict[str, float]:
        hold = sum(r["duration_s"] for r in self.rep_history) or 1.0
        hip_s = sum(
            r["issue_seconds"].get(ISSUE_HIPS_SAGGING, 0.0) + r["issue_seconds"].get(ISSUE_HIPS_TOO_HIGH, 0.0)
            for r in self.rep_history
        )
        head_s = sum(r["issue_seconds"].get(ISSUE_HEAD_DROPPED, 0.0) for r in self.rep_history)
        return {
            "body_line": 100.0 * max(0.0, 1.0 - hip_s / hold),
            "head_position": 100.0 * max(0.0, 1.0 - head_s / hold),
            "hold_time": 100.0 * min(1.0, hold / FULL_SCORE_HOLD_S),
        }


def _union_seconds(events: list[dict[str, Any]]) -> float:
    spans = sorted((ev["start_s"], ev["end_s"]) for ev in events)
    total, cur_s, cur_e = 0.0, None, None
    for s, e in spans:
        if cur_e is None or s > cur_e:
            if cur_e is not None:
                total += cur_e - cur_s
            cur_s, cur_e = s, e
        else:
            cur_e = max(cur_e, e)
    if cur_e is not None:
        total += cur_e - cur_s
    return total


def create_plank_analyzer(*, fps: float = 30.0) -> PlankAnalyzer:
    return PlankAnalyzer(fps=fps)


process_plank_frame = make_process_frame(calculate_plank_metrics)
