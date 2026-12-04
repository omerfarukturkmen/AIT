"""Browser recordings (WebM) are re-encoded to a 30 fps MP4 for analysis."""

from __future__ import annotations

import os
import shutil
import subprocess

import cv2
import pytest

import ai_analyzer
import video_convert

needs_ffmpeg = pytest.mark.skipif(
    shutil.which("ffmpeg") is None, reason="ffmpeg is not installed"
)


def test_mp4_and_mov_are_used_as_is(tmp_path):
    path = str(tmp_path / "set.mp4")
    with video_convert.analyzable(path) as analyzable:
        assert analyzable == path


@needs_ffmpeg
def test_webm_becomes_a_30fps_mp4_and_the_copy_is_removed(tmp_path):
    webm = tmp_path / "recording.webm"
    made = subprocess.run(
        [
            "ffmpeg", "-y", "-v", "error",
            "-f", "lavfi", "-i", "testsrc=duration=2:size=96x160:rate=24",
            "-c:v", "libvpx", str(webm),
        ],
        capture_output=True,
        check=False,
    )
    if made.returncode != 0:
        pytest.skip("ffmpeg without a WebM encoder")

    with video_convert.analyzable(str(webm)) as mp4:
        assert mp4.endswith(".mp4") and os.path.getsize(mp4) > 0
        capture = cv2.VideoCapture(mp4)
        assert round(capture.get(cv2.CAP_PROP_FPS)) == 30
        assert capture.get(cv2.CAP_PROP_FRAME_HEIGHT) == 160  # still portrait
        capture.release()
    assert not os.path.exists(mp4)


@needs_ffmpeg
def test_unreadable_webm_fails_as_unreadable_video(tmp_path):
    broken = tmp_path / "broken.webm"
    broken.write_bytes(b"\x1a\x45\xdf\xa3" + b"\x00" * 64)
    with pytest.raises(ai_analyzer.AnalysisError) as error:
        with video_convert.analyzable(str(broken)):
            pass
    assert error.value.code == "video_unreadable"


@needs_ffmpeg
def test_long_webm_is_cut_at_the_limit(tmp_path):
    webm = tmp_path / "long.webm"
    made = subprocess.run(
        [
            "ffmpeg", "-y", "-v", "error",
            "-f", "lavfi", "-i", "testsrc=duration=6:size=96x160:rate=30",
            "-c:v", "libvpx", "-live", "1", "-f", "webm", str(webm),
        ],
        capture_output=True,
        check=False,
    )
    if made.returncode != 0:
        pytest.skip("ffmpeg without a WebM encoder")

    with video_convert.analyzable(str(webm), max_seconds=2) as mp4:
        capture = cv2.VideoCapture(mp4)
        frames = capture.get(cv2.CAP_PROP_FRAME_COUNT)
        capture.release()
    assert 55 <= frames <= 62  # 2 s at 30 fps
