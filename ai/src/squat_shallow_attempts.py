"""Squat attempts too shallow for the rep counter, found after the video.

The live counter starts a rep only once the knee bends past ~145 deg. A rep
where the knees cave in is often that shallow too, so it was never counted
and its form never judged: the user saw one rep fewer and no "knees caving
in" warning (Ömer IMG_4786 rep 4, Elif SQ-ZOR-10 rep 3).

After the video, a clear knee bend outside every counted rep (at least
MIN_DIP_DEG below the user's standing angle for MIN_DIP_S, from standing
back to standing) is added as an invalid rep: too shallow, plus knee valgus / lateral shift when the knees
broke form during it.

Labeled squat videos (45): outside counted reps, the knee never bent more
than 12 deg below standing for 0.4 s except in those two caved-in reps
(25 and 29 deg). Adds exactly those two, nothing else.
"""

from __future__ import annotations

from typing import Any, Callable, Sequence

MIN_DIP_DEG = 20.0
MIN_DIP_S = 0.4
# A dip this close to a counted rep belongs to it (its start or end).
REP_MARGIN_S = 0.3
# Frames missing inside one dip (pose lost briefly) that still join it.
MAX_FRAME_GAP = 3
# Standing angle: this percentile of the knee angle over the video.
STANDING_PERCENTILE = 0.9
# At least this many counted reps: the video is really squats.
MIN_COUNTED_REPS = 2
# An attempt starts and ends near standing (within this many degrees); a
# video that starts or ends squatting is not a rep.
STANDING_TOLERANCE_DEG = 10.0


def _percentile(values: Sequence[float], q: float) -> float:
    ordered = sorted(values)
    pos = q * (len(ordered) - 1)
    lo = int(pos)
    hi = min(lo + 1, len(ordered) - 1)
    return ordered[lo] + (ordered[hi] - ordered[lo]) * (pos - lo)


def find_shallow_attempts(
    trace: Sequence[tuple[int, float, Any]],
    reps: Sequence[dict[str, Any]],
    fps: float,
    tracking_errors: Callable[[Any], list[str]],
    confirm_frames: int,
) -> list[dict[str, Any]]:
    """Uncounted dips as {start_frame, end_frame, bottom_frame, min_knee,
    form_errors}.

    ``trace`` is (analyzer frame number, smoothed knee angle, frontal
    tracking or None) per analyzed frame; ``tracking_errors(tracking)``
    returns the knee-tracking codes of one frame.
    """
    if len(reps) < MIN_COUNTED_REPS or len(trace) < 10:
        return []
    fps = fps if fps and fps > 1e-3 else 30.0
    standing = _percentile([k for _, k, _ in trace], STANDING_PERCENTILE)
    limit = standing - MIN_DIP_DEG
    margin = int(round(REP_MARGIN_S * fps))
    covered = [
        (int(r["start_frame"]) - margin, int(r["end_frame"]) + margin)
        for r in reps
        if r.get("start_frame") is not None and r.get("end_frame") is not None
    ]

    runs: list[list[tuple[int, float, Any]]] = []
    for item in trace:
        frame, knee, _ = item
        if knee >= limit:
            continue
        if runs and frame - runs[-1][-1][0] <= MAX_FRAME_GAP + 1:
            runs[-1].append(item)
        else:
            runs.append([item])

    near_standing = standing - STANDING_TOLERANCE_DEG
    found: list[dict[str, Any]] = []
    for run in runs:
        start, end = run[0][0], run[-1][0]
        stood_before = any(f < start and k >= near_standing for f, k, _ in trace)
        stood_after = any(f > end and k >= near_standing for f, k, _ in trace)
        if not (stood_before and stood_after):
            continue
        if (end - start + 1) / fps < MIN_DIP_S:
            continue
        if any(lo <= end and start <= hi for lo, hi in covered):
            continue
        bottom_frame, min_knee, _ = min(run, key=lambda it: it[1])
        form_errors: list[str] = []
        streaks: dict[str, int] = {}
        for _, _, tracking in run:
            seen = set(tracking_errors(tracking)) if tracking is not None else set()
            for code in ("knee_valgus", "knee_lateral_shift"):
                streaks[code] = streaks.get(code, 0) + 1 if code in seen else 0
                if streaks[code] >= confirm_frames and code not in form_errors:
                    form_errors.append(code)
        found.append({
            "start_frame": start,
            "end_frame": end,
            "bottom_frame": bottom_frame,
            "min_knee": float(min_knee),
            "form_errors": form_errors,
        })
    return found
