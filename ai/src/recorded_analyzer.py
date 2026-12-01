"""Shared base for analyzers that judge the whole recording at the end.

Plank, biceps curl and lunge are analyzed from uploaded videos, so they keep a
compact per-frame metric record and do rep / hold detection once the video is
finished. That lets every check compare the user against their own reps (or
their own hold) in the same video, which cancels camera height, distance and
body shape the same way the push-up session-relative checks do.

Subclasses implement ``_evaluate(records)`` and fill ``rep_history``,
``issue_counts`` and any extra result fields. Everything the pipeline reads
(get_result, rep summary, score, feedback items, errors) lives here.
"""

from __future__ import annotations

import math
from typing import Any, Iterable, Mapping, Sequence

MIN_POSE_CONFIDENCE = 0.50


def finite(value: Any) -> float | None:
    if value is None:
        return None
    try:
        out = float(value)
    except (TypeError, ValueError):
        return None
    return out if math.isfinite(out) else None


def rolling_median(values: Sequence[float | None], window: int) -> list[float | None]:
    """Centered rolling median that skips missing values."""
    n = len(values)
    half = max(0, window // 2)
    out: list[float | None] = []
    for i in range(n):
        chunk = [v for v in values[max(0, i - half): i + half + 1] if v is not None]
        if not chunk:
            out.append(None)
            continue
        chunk.sort()
        m = len(chunk)
        out.append(chunk[m // 2] if m % 2 else 0.5 * (chunk[m // 2 - 1] + chunk[m // 2]))
    return out


def median(values: Iterable[float | None]) -> float | None:
    vals = sorted(v for v in values if v is not None)
    if not vals:
        return None
    m = len(vals)
    return vals[m // 2] if m % 2 else 0.5 * (vals[m // 2 - 1] + vals[m // 2])


def runs(flags: Sequence[bool]) -> list[tuple[int, int]]:
    """Inclusive (start, end) index pairs of consecutive True values."""
    out: list[tuple[int, int]] = []
    start: int | None = None
    for i, flag in enumerate(flags):
        if flag and start is None:
            start = i
        elif not flag and start is not None:
            out.append((start, i - 1))
            start = None
    if start is not None:
        out.append((start, len(flags) - 1))
    return out


def merge_runs(
    spans: Sequence[tuple[int, int]],
    times: Sequence[float],
    *,
    max_gap_s: float,
) -> list[tuple[int, int]]:
    merged: list[tuple[int, int]] = []
    for s, e in spans:
        if merged and times[s] - times[merged[-1][1]] <= max_gap_s:
            merged[-1] = (merged[-1][0], e)
        else:
            merged.append((s, e))
    return merged


class RecordedExerciseAnalyzer:
    """Base class: record frame metrics, evaluate the whole video at the end."""

    exercise = "unknown"
    #: analyzer issue key -> user-facing message (stable, also used for codes)
    ISSUE_MESSAGES: Mapping[str, str] = {}
    #: issue keys ordered by importance (most important first)
    ISSUE_PRIORITY: Sequence[str] = ()
    NO_ACTIVITY_MESSAGE = "No complete repetition detected"

    def __init__(self, *, fps: float = 30.0) -> None:
        self.fps = float(fps) if fps and fps > 1e-3 else 30.0
        self.records: list[dict[str, Any]] = []
        self._pending_time_s: float | None = None
        self._finalized_at = -1
        self.rep_history: list[dict[str, Any]] = []
        self.issue_counts: dict[str, int] = {}
        self.extra_result: dict[str, Any] = {}
        self.feedback: list[str] = []
        self._session_feedback: list[str] = []
        self.state = "idle"

    # --- frame input -----------------------------------------------------
    def mark_timestamp(self, timestamp_ms: float) -> None:
        """Video time of the next analyzed frame (set by the frame loop)."""
        self._pending_time_s = float(timestamp_ms) / 1000.0

    def _next_time(self) -> float:
        if self._pending_time_s is not None:
            t = self._pending_time_s
            self._pending_time_s = None
            if self.records and t <= self.records[-1]["t"]:
                t = self.records[-1]["t"] + 1e-3
            return t
        if not self.records:
            return 0.0
        return self.records[-1]["t"] + 1.0 / self.fps

    def analyze_frame(
        self,
        metrics: Mapping[str, Any] | None,
        *,
        pose_confidence: float = 1.0,
        landmark_visibility_ok: bool = True,
        **_: Any,
    ) -> dict[str, Any]:
        record = dict(metrics or {})
        record["t"] = self._next_time()
        record["ok"] = bool(
            landmark_visibility_ok
            and pose_confidence >= MIN_POSE_CONFIDENCE
            and record.get("valid", True)
        )
        self.records.append(record)
        return {"exercise": self.exercise, "frame_ok": record["ok"], "metrics": dict(metrics or {})}

    # --- evaluation ------------------------------------------------------
    def _evaluate(self, records: list[dict[str, Any]]) -> None:  # pragma: no cover
        raise NotImplementedError

    def finalize_session(self) -> None:
        if self._finalized_at == len(self.records):
            return
        self._finalized_at = len(self.records)
        self.rep_history = []
        self.issue_counts = {}
        self.extra_result = {}
        self._evaluate(self.records)
        self._session_feedback = self._build_feedback()
        self.feedback = list(self._session_feedback)
        self.state = "finished"

    def _build_feedback(self) -> list[str]:
        if not self.rep_history:
            return [self.NO_ACTIVITY_MESSAGE]
        out: list[str] = []
        for key in self.errors:
            msg = self.ISSUE_MESSAGES.get(key)
            if msg and msg not in out:
                out.append(msg)
        return out

    # --- result accessors used by the pipeline ----------------------------
    @property
    def errors(self) -> list[str]:
        seen: set[str] = set()
        for rep in self.rep_history:
            seen.update(str(code) for code in rep.get("errors") or [])
        ranked = [code for code in self.ISSUE_PRIORITY if code in seen]
        return ranked + sorted(seen.difference(self.ISSUE_PRIORITY))

    @property
    def valid_reps(self) -> int:
        return sum(1 for rep in self.rep_history if rep.get("valid"))

    @property
    def invalid_reps(self) -> int:
        return sum(1 for rep in self.rep_history if not rep.get("valid"))

    @property
    def rep_count(self) -> int:
        return len(self.rep_history)

    def get_rep_summary(self) -> dict[str, int]:
        from rep_summary import summarize_rep_history

        self.finalize_session()
        return summarize_rep_history(self.rep_history).as_dict()

    def _score_components(self) -> dict[str, float]:  # pragma: no cover
        raise NotImplementedError

    SCORE_WEIGHTS: Mapping[str, float] = {}

    def get_score_breakdown(self) -> dict[str, Any]:
        from scoring import calculate_score_breakdown

        self.finalize_session()
        if not self.rep_history:
            return {"score": 0, "components": {k: 0.0 for k in self.SCORE_WEIGHTS}}
        return calculate_score_breakdown(
            self._score_components(), dict(self.SCORE_WEIGHTS)
        ).as_dict()

    def _feedback_items(self) -> list[Any]:
        from feedback_priority import build_feedback_items

        self.finalize_session()
        return build_feedback_items(
            codes=self.errors if self.rep_history else [],
            messages=[] if self.rep_history else [self.NO_ACTIVITY_MESSAGE],
            sort=True,
        )

    def get_feedback_items(self) -> list[dict[str, Any]]:
        from feedback_priority import feedback_items_as_dicts

        return feedback_items_as_dicts(self._feedback_items())

    def get_top_feedback_items(self) -> list[dict[str, Any]]:
        from feedback_priority import feedback_items_as_dicts, select_top_feedback

        return feedback_items_as_dicts(select_top_feedback(self._feedback_items()))

    def get_result(self, video_path: str | None = None) -> dict[str, Any]:
        _ = video_path
        self.finalize_session()
        summary = self.get_rep_summary()
        result = {
            "exercise": self.exercise,
            "rep_count": self.rep_count,
            "valid_reps": self.valid_reps,
            "invalid_reps": self.invalid_reps,
            "successful_reps": summary["successful_reps"],
            "failed_reps": summary["failed_reps"],
            "total_reps": summary["total_reps"],
            "state": self.state,
            "current_state": self.state,
            "final_state": self.state,
            "form_errors": dict(self.issue_counts),
            "errors": self.errors,
            "rep_history": [dict(rep) for rep in self.rep_history],
            "feedback": list(self._session_feedback),
        }
        result.update(self.extra_result)
        return result


def make_process_frame(compute_metrics):
    """Registry ``process_frame`` adapter for a RecordedExerciseAnalyzer."""

    def _process(
        analyzer: RecordedExerciseAnalyzer,
        landmarks: object,
        pose_landmarks_enum: object,
        image_width: int,
        image_height: int,
        *,
        pose_confidence: float = 1.0,
        landmark_visibility_usable: bool = True,
        low_confidence: bool = False,
        visibility_dict: dict[str, Any] | None = None,
        camera_info: dict[str, Any] | None = None,
        world_landmarks: Any = None,
        **_: Any,
    ) -> dict[str, Any]:
        _ = pose_landmarks_enum
        metrics = compute_metrics(
            landmarks, image_width, image_height, world_landmarks=world_landmarks
        )
        analysis = analyzer.analyze_frame(
            metrics,
            pose_confidence=pose_confidence,
            landmark_visibility_ok=landmark_visibility_usable,
        )
        analysis["landmark_visibility"] = visibility_dict
        analysis["camera"] = {"status": (camera_info or {}).get("status")}
        return {
            "analysis": analysis,
            "counted_analyzed_frame": bool(landmark_visibility_usable and not low_confidence),
            "selected_side": metrics.get("side") if metrics else None,
            "biomechanics": None,
        }

    return _process


# --- small geometry helpers (pixel space) ---------------------------------


def point(landmarks: Any, index: int, width: int, height: int) -> tuple[float, float, float] | None:
    """(x_px, y_px, visibility) for one landmark, or None."""
    try:
        p = landmarks.landmark[int(index)]
        x, y = float(p.x) * width, float(p.y) * height
        vis = float(getattr(p, "visibility", 0.0) or 0.0)
    except (AttributeError, IndexError, TypeError, ValueError):
        return None
    if not (math.isfinite(x) and math.isfinite(y)):
        return None
    return x, y, vis


def angle_deg(a, b, c) -> float | None:
    """Angle ABC in degrees (2D)."""
    v1 = (a[0] - b[0], a[1] - b[1])
    v2 = (c[0] - b[0], c[1] - b[1])
    n1, n2 = math.hypot(*v1), math.hypot(*v2)
    if n1 < 1e-6 or n2 < 1e-6:
        return None
    cos_ = max(-1.0, min(1.0, (v1[0] * v2[0] + v1[1] * v2[1]) / (n1 * n2)))
    return math.degrees(math.acos(cos_))


def downward_normal(dx: float, dy: float) -> tuple[float, float]:
    """Unit normal of direction (dx, dy) that points down the image (+y)."""
    n = math.hypot(dx, dy) or 1.0
    nx, ny = -dy / n, dx / n
    if ny < 0:
        nx, ny = -nx, -ny
    return nx, ny
