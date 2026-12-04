"""Turn browser recordings into a file the analyzer reads reliably.

Browsers record the camera as WebM (MediaRecorder). Those files often carry
no duration and a millisecond time base, so OpenCV reports a wrong frame
rate and frame count. Before analysis they are re-encoded once to a
constant-30-fps MP4 in a temporary file; other formats are used as is.
"""

from __future__ import annotations

import contextlib
import os
import shutil
import subprocess
import tempfile
from collections.abc import Iterator

import ai_analyzer

TARGET_FPS = 30
TIMEOUT_SECONDS = 300


def needs_conversion(path: str) -> bool:
    return path.lower().endswith(".webm")


@contextlib.contextmanager
def analyzable(path: str, max_seconds: float | None = None) -> Iterator[str]:
    """Yields a path the analyzer can read; temporary files are removed.

    A converted recording keeps at most its first ``max_seconds``: its
    header has no reliable length to check at upload.
    """
    if not needs_conversion(path):
        yield path
        return
    ffmpeg = shutil.which("ffmpeg")
    if ffmpeg is None:
        raise ai_analyzer.AnalysisError(
            "ffmpeg is not installed; cannot read WebM",
            status_code=422,
            code="video_unreadable",
        )
    fd, out = tempfile.mkstemp(suffix=".mp4")
    os.close(fd)
    try:
        completed = subprocess.run(
            [
                ffmpeg, "-y", "-v", "error", "-i", path,
                "-an", "-r", str(TARGET_FPS),
                "-c:v", "libx264", "-preset", "veryfast", "-crf", "23",
                "-pix_fmt", "yuv420p",
                *(["-t", f"{max_seconds:g}"] if max_seconds else []),
                out,
            ],
            capture_output=True,
            timeout=TIMEOUT_SECONDS,
            check=False,
        )
        if completed.returncode != 0 or os.path.getsize(out) == 0:
            raise ai_analyzer.AnalysisError(
                "WebM conversion failed: "
                + completed.stderr.decode(errors="replace")[-300:],
                status_code=422,
                code="video_unreadable",
            )
        yield out
    finally:
        with contextlib.suppress(OSError):
            os.remove(out)
