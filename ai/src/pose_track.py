"""Joint positions over time, for the skeleton replay in the app.

While a video is analyzed, every analyzed frame's pose is offered to a
``PoseTrack``. It keeps about 15 samples a second of the joints the app
draws, as image coordinates (0-1000 of the upright frame). At the end
``build`` adds what the app needs to colour and navigate the replay: rep
times, the body parts each form issue concerns, one joint angle per sample
and the "worst moment" of the set.

The app plays the user's own video and draws the skeleton on top, so only
this small payload (tens of kilobytes) travels, never a rendered video.
"""

from __future__ import annotations

import math
from typing import Any, Iterable, Mapping, Sequence

VERSION = 1

# Samples kept per second; the app interpolates between them.
SAMPLE_FPS = 15.0

# A joint the detector is unsure about is hidden instead of drawn wrong.
MIN_VISIBILITY = 0.5

# Samples further apart than this are not smoothed together.
SMOOTH_MAX_GAP_MS = 200

# MediaPipe pose indices of the joints drawn, in payload order.
JOINTS: tuple[tuple[str, int], ...] = (
    ("nose", 0),
    ("l_shoulder", 11),
    ("r_shoulder", 12),
    ("l_elbow", 13),
    ("r_elbow", 14),
    ("l_wrist", 15),
    ("r_wrist", 16),
    ("l_hip", 23),
    ("r_hip", 24),
    ("l_knee", 25),
    ("r_knee", 26),
    ("l_ankle", 27),
    ("r_ankle", 28),
)
JOINT_NAMES = [name for name, _ in JOINTS]

# Body parts the app colours: head, torso, arms, legs; "all" for the whole
# skeleton (tempo issues and anything unknown).
ISSUE_PARTS: dict[str, list[str]] = {
    # depth / range of motion
    "insufficient_depth": ["legs"],
    "squat_depth_reach": ["legs"],
    "knee_angle_insufficient": ["legs"],
    "too_deep_or_unstable": ["legs"],
    "hip_flexion_mismatch": ["torso", "legs"],
    "lunge_shallow": ["legs"],
    "not_low_enough": ["arms"],
    "incomplete_up": ["arms"],
    "curl_partial_range": ["arms"],
    # knees
    "knee_valgus": ["legs"],
    "lunge_knee_valgus": ["legs"],
    "knee_lateral_shift": ["legs"],
    "lunge_knee_past_toes": ["legs"],
    "heel_rise": ["legs"],
    # torso / back
    "torso_lean": ["torso"],
    "excessive_forward_lean": ["torso"],
    "lunge_torso_lean": ["torso"],
    "back_bent": ["torso"],
    "back_bending": ["torso"],
    "curl_body_swing": ["torso"],
    # hips / body line
    "hips_sagging": ["torso", "legs"],
    "hips_not_aligned": ["torso", "legs"],
    "hips_too_high": ["torso", "legs"],
    "plank_hips_sagging": ["torso", "legs"],
    "plank_hips_too_high": ["torso", "legs"],
    # arms / shoulders / head
    "elbows_flared": ["arms"],
    "curl_elbow_drift": ["arms"],
    "shoulder_alignment_issue": ["torso", "arms"],
    "shoulder_position": ["torso", "arms"],
    "plank_head_dropped": ["head"],
    # tempo / whole rep
    "too_fast": ["all"],
    "curl_too_fast": ["all"],
    "incomplete_rep": ["all"],
}

# Joint angle shown next to the joint while the video plays:
# (label joint, (a, b, c) MediaPipe indices per side, how sides combine).
_LEFT, _RIGHT = 0, 1
_KNEE = ((23, 25, 27), (24, 26, 28))
_ELBOW = ((11, 13, 15), (12, 14, 16))
_HIP_LINE = ((11, 23, 27), (12, 24, 28))
METRICS: dict[str, tuple[str, tuple[tuple[int, int, int], ...], str]] = {
    "squat": ("knee", _KNEE, "mean"),
    "lunge": ("knee", _KNEE, "min"),
    "pushup": ("elbow", _ELBOW, "mean"),
    "curl": ("elbow", _ELBOW, "min"),
    "plank": ("hip", _HIP_LINE, "mean"),
}


def issue_parts(codes: Iterable[str]) -> list[str]:
    """Body parts to colour for these issue codes, in a stable order."""
    parts: set[str] = set()
    for code in codes:
        parts.update(ISSUE_PARTS.get(str(code), ["all"]))
    if "all" in parts:
        return ["all"]
    return [p for p in ("head", "torso", "arms", "legs") if p in parts]


def _finite(value: Any) -> float | None:
    try:
        out = float(value)
    except (TypeError, ValueError):
        return None
    return out if math.isfinite(out) else None


def _angle_3d(a, b, c) -> float | None:
    v1 = (a[0] - b[0], a[1] - b[1], a[2] - b[2])
    v2 = (c[0] - b[0], c[1] - b[1], c[2] - b[2])
    n1 = math.sqrt(sum(x * x for x in v1))
    n2 = math.sqrt(sum(x * x for x in v2))
    if n1 < 1e-6 or n2 < 1e-6:
        return None
    cos_ = sum(x * y for x, y in zip(v1, v2)) / (n1 * n2)
    return math.degrees(math.acos(max(-1.0, min(1.0, cos_))))


def _world_point(world: Sequence[Any] | None, index: int):
    if world is None:
        return None
    try:
        p = world[index]
        xyz = (_finite(p.x), _finite(p.y), _finite(p.z))
    except (AttributeError, IndexError, TypeError):
        return None
    return None if None in xyz else xyz


def _landmark_list(landmarks: Any) -> Sequence[Any] | None:
    """Normalized landmarks as a sequence (adapter object or plain list)."""
    if landmarks is None:
        return None
    inner = getattr(landmarks, "landmark", None)
    return inner if inner is not None else landmarks


class PoseTrack:
    """Collects joint samples during one analysis (see module docstring)."""

    def __init__(self, exercise_key: str, sample_fps: float = SAMPLE_FPS) -> None:
        self.exercise_key = exercise_key
        self.min_step_ms = 1000.0 / sample_fps - 1.0
        self.width = 0
        self.height = 0
        self.times: list[int] = []
        # Per sample: [x0, y0, x1, y1, ...] in 0-1000, None when hidden.
        self.points: list[list[float | None]] = []
        self.angles: list[float | None] = []
        # Analyzer frame counter -> video time, for analyzers whose reps are
        # stored as frame numbers (squat, push-up).
        self.counter_times: dict[int, int] = {}

    # --- collection -----------------------------------------------------

    def note_counter(self, counter: Any, timestamp_ms: float) -> None:
        """Remembers when the analyzer's frame counter reached a value."""
        if isinstance(counter, bool) or not isinstance(counter, int):
            return
        self.counter_times.setdefault(counter, int(round(timestamp_ms)))

    def add(
        self,
        timestamp_ms: float,
        landmarks: Any,
        world_landmarks: Sequence[Any] | None,
        width: int,
        height: int,
    ) -> None:
        """Offers one analyzed frame; about 15 per second are kept."""
        t = int(round(timestamp_ms))
        if self.times and t - self.times[-1] < self.min_step_ms:
            return
        marks = _landmark_list(landmarks)
        if marks is None:
            return
        coords: list[float | None] = []
        for _, index in JOINTS:
            try:
                p = marks[index]
                x, y = _finite(p.x), _finite(p.y)
                vis = _finite(getattr(p, "visibility", 1.0))
            except (AttributeError, IndexError, TypeError):
                x = y = vis = None
            if x is None or y is None or vis is None or vis < MIN_VISIBILITY:
                coords += [None, None]
            else:
                coords += [x * 1000.0, y * 1000.0]
        if all(c is None for c in coords):
            return
        if width and height:
            self.width, self.height = int(width), int(height)
        self.times.append(t)
        self.points.append(coords)
        self.angles.append(self._angle(world_landmarks))

    def _angle(self, world: Sequence[Any] | None) -> float | None:
        spec = METRICS.get(self.exercise_key)
        if spec is None:
            return None
        _, sides, combine = spec
        values = []
        for a, b, c in sides:
            pa, pb, pc = (_world_point(world, i) for i in (a, b, c))
            if pa and pb and pc:
                angle = _angle_3d(pa, pb, pc)
                if angle is not None:
                    values.append(angle)
        if not values:
            return None
        return min(values) if combine == "min" else sum(values) / len(values)

    # --- payload ----------------------------------------------------------

    def _frame_ms(self, frame: Any) -> int | None:
        """Video time of an analyzer frame number (nearest known)."""
        if frame is None or not self.counter_times:
            return None
        try:
            frame = int(frame)
        except (TypeError, ValueError):
            return None
        if frame in self.counter_times:
            return self.counter_times[frame]
        nearest = min(self.counter_times, key=lambda k: abs(k - frame))
        return self.counter_times[nearest]

    def _rep_times(self, rep: Mapping[str, Any]) -> tuple[int, int, int | None] | None:
        if rep.get("start_s") is not None and rep.get("end_s") is not None:
            start = int(round(float(rep["start_s"]) * 1000))
            end = int(round(float(rep["end_s"]) * 1000))
            bottom = rep.get("bottom_s")
            bottom_ms = None if bottom is None else int(round(float(bottom) * 1000))
            return start, end, bottom_ms
        start = self._frame_ms(rep.get("start_frame"))
        end = self._frame_ms(rep.get("end_frame"))
        if start is None or end is None:
            return None
        return start, end, self._frame_ms(rep.get("bottom_frame"))

    def _deepest_ms(self, start: int, end: int) -> int | None:
        """Time of the smallest joint angle inside a rep (its bottom)."""
        if self.exercise_key == "plank":
            return None
        inside = [
            (angle, t)
            for t, angle in zip(self.times, self.angles)
            if start <= t <= end and angle is not None
        ]
        return min(inside)[1] if inside else None

    def _smoothed_points(self) -> list[list[int]]:
        """[1, 2, 1] smoothing of each coordinate; hidden stays hidden (-1)."""
        n = len(self.points)
        out: list[list[int]] = []
        for i in range(n):
            row: list[int] = []
            for k, value in enumerate(self.points[i]):
                if value is None:
                    row.append(-1)
                    continue
                total, weight = 2.0 * value, 2.0
                for j in (i - 1, i + 1):
                    if 0 <= j < n and abs(self.times[j] - self.times[i]) <= SMOOTH_MAX_GAP_MS:
                        neighbour = self.points[j][k]
                        if neighbour is not None:
                            total += neighbour
                            weight += 1.0
                row.append(int(round(total / weight)))
            out.append(row)
        return out

    def build(
        self,
        rep_history: Sequence[Mapping[str, Any]] | None,
        plank_events: Sequence[Mapping[str, Any]] | None = None,
        canonical: Any = None,
    ) -> dict[str, Any] | None:
        """The payload the app replays, or None when nothing was tracked.

        ``canonical`` maps a raw issue code to the code the app shows (the
        backend merges aliases); identity when omitted.
        """
        if not self.times:
            return None
        canon = canonical or (lambda code: code)

        def codes(raw: Iterable[Any]) -> list[str]:
            out: list[str] = []
            for code in raw or []:
                code = canon(str(code))
                if code not in out:
                    out.append(code)
            return out

        reps: list[dict[str, Any]] = []
        for n, rep in enumerate(rep_history or [], start=1):
            if not isinstance(rep, Mapping):
                continue
            times = self._rep_times(rep)
            if times is None:
                continue
            start, end, bottom = times
            deepest = self._deepest_ms(start, end)
            if deepest is not None:
                bottom = deepest
            errors = codes(rep.get("errors"))
            reps.append({
                "n": int(rep.get("rep_index") or rep.get("rep") or n),
                "start": start,
                "end": max(end, start),
                "bottom": bottom,
                "valid": bool(rep.get("valid", True)),
                "errors": errors,
                "parts": issue_parts(errors) if errors else [],
            })

        events: list[dict[str, Any]] = []
        for event in plank_events or []:
            try:
                start = int(round(float(event["start_s"]) * 1000))
                end = int(round(float(event["end_s"]) * 1000))
            except (KeyError, TypeError, ValueError):
                continue
            code = canon(str(event.get("code") or ""))
            events.append({
                "code": code,
                "start": start,
                "end": max(end, start),
                "parts": issue_parts([code]),
            })

        metric = METRICS.get(self.exercise_key)
        angles = [None if a is None else int(round(a)) for a in self.angles]
        return {
            "v": VERSION,
            "w": self.width,
            "h": self.height,
            "joints": JOINT_NAMES,
            "t": list(self.times),
            "p": self._smoothed_points(),
            "metric": (
                {"joint": metric[0], "a": angles}
                if metric is not None and any(a is not None for a in angles)
                else None
            ),
            "hold": self.exercise_key == "plank",
            "reps": reps,
            "events": events,
            "highlight": _highlight(reps, events),
        }


def _highlight(
    reps: Sequence[Mapping[str, Any]], events: Sequence[Mapping[str, Any]]
) -> dict[str, Any] | None:
    """The set's worst moment: the longest plank issue, or the bottom of the
    first invalid rep (else the rep with most issues)."""
    if events:
        worst = max(events, key=lambda e: (e["end"] - e["start"], -e["start"]))
        return {
            "t": (worst["start"] + worst["end"]) // 2,
            "rep": None,
            "code": worst["code"],
        }
    flawed = [r for r in reps if r["errors"]]
    if not flawed:
        return None
    worst = min(flawed, key=lambda r: (r["valid"], -len(r["errors"]), r["start"]))
    moment = worst["bottom"]
    if moment is None or not worst["start"] <= moment <= worst["end"]:
        moment = (worst["start"] + worst["end"]) // 2
    return {"t": moment, "rep": worst["n"], "code": worst["errors"][0]}
