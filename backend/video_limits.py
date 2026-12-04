"""How long a video may be.

One set of reps fits well inside 1:30; a plank hold can run longer. A long
video would hold an analysis worker for minutes and make everyone in the
queue wait. The app checks the same limits before uploading
(lib/data/exercise_catalog.dart, maxVideoDuration).
"""

from __future__ import annotations

MAX_VIDEO_SECONDS = 90
MAX_VIDEO_SECONDS_BY_EXERCISE = {"plank": 180}

# Phone and server measure lengths a little differently; a recording
# stopped right at the limit still passes.
GRACE_SECONDS = 2.0


def max_seconds(exercise_type: str) -> int:
    return MAX_VIDEO_SECONDS_BY_EXERCISE.get(exercise_type, MAX_VIDEO_SECONDS)


def is_too_long(duration: float, exercise_type: str) -> bool:
    return duration > max_seconds(exercise_type) + GRACE_SECONDS


def format_minutes(seconds: float) -> str:
    total = int(round(seconds))
    return f"{total // 60}:{total % 60:02d}"


def duration_seconds(path: str) -> float | None:
    """Duration from the container header (no decoding); None if unknown.

    Not for browser recordings (WebM): their headers carry no reliable
    length; those are cut at the limit when they are converted instead.
    """
    try:
        import cv2
    except ImportError:
        return None
    capture = cv2.VideoCapture(path)
    try:
        if not capture.isOpened():
            return None
        fps = float(capture.get(cv2.CAP_PROP_FPS) or 0.0)
        frames = float(capture.get(cv2.CAP_PROP_FRAME_COUNT) or 0.0)
        if fps <= 1e-3 or frames <= 0:
            return None
        return frames / fps
    except Exception:
        return None
    finally:
        capture.release()
