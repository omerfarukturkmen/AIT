"""Clear mismatches between the picked exercise and the video are caught;
borderline or missing data never rejects a video."""

from __future__ import annotations

import math
import sys
from pathlib import Path
from types import SimpleNamespace

SRC = Path(__file__).resolve().parents[1] / "src"
if str(SRC) not in sys.path:
    sys.path.insert(0, str(SRC))

from exercise_check import MotionProfile, mismatch  # noqa: E402

W, H = 1000, 1000


def _pose(points: dict[int, tuple[float, float]], vis: float = 0.9):
    lms = [SimpleNamespace(x=0.0, y=0.0, visibility=0.0) for _ in range(33)]
    for i, (x, y) in points.items():
        lms[i] = SimpleNamespace(x=x / W, y=y / H, visibility=vis)
    return lms


def _limb(origin, length, degrees):
    rad = math.radians(degrees)
    return (origin[0] + length * math.cos(rad), origin[1] + length * math.sin(rad))


def standing(knee_bend=0.0, elbow_bend=0.0):
    """Upright person seen from the side; bends in degrees (0 = straight)."""
    pts = {}
    for side in (0, 1):
        shoulder, hip = (500, 300), (500, 500)
        knee = _limb(hip, 180, 90 - knee_bend / 2)
        ankle = _limb(knee, 180, 90 + knee_bend / 2)
        elbow = _limb(shoulder, 120, 90)
        wrist = _limb(elbow, 110, 90 - (180 - (180 - elbow_bend)))
        pts.update({11 + side: shoulder, 23 + side: hip, 25 + side: knee,
                    27 + side: ankle, 13 + side: elbow, 15 + side: wrist})
    return _pose(pts)


def lying(elbow_bend=0.0):
    """Push-up / plank position from the side."""
    pts = {}
    for side in (0, 1):
        shoulder, hip = (300, 600), (550, 610)
        knee, ankle = (720, 615), (880, 620)
        elbow = (300, 700 - elbow_bend)
        wrist = (300 + elbow_bend, 800)
        pts.update({11 + side: shoulder, 23 + side: hip, 25 + side: knee,
                    27 + side: ankle, 13 + side: elbow, 15 + side: wrist})
    return _pose(pts)


def profile(frames):
    p = MotionProfile()
    for f in frames:
        p.add(f, W, H)
    return p.summary()


SQUATS = [standing(knee_bend=b) for b in list(range(0, 100, 5)) * 2]
CURLS = [standing(elbow_bend=b) for b in list(range(0, 130, 6)) * 2]
PUSHUPS = [lying(elbow_bend=b) for b in list(range(0, 80, 4)) * 2]


def test_matching_videos_pass():
    assert mismatch("squat", profile(SQUATS)) is None
    assert mismatch("lunge", profile(SQUATS)) is None  # not told apart
    assert mismatch("curl", profile(CURLS)) is None
    assert mismatch("pushup", profile(PUSHUPS)) is None
    assert mismatch("plank", profile(PUSHUPS)) is None


def test_squat_video_is_not_a_curl_push_up_or_plank():
    motion = profile(SQUATS)
    assert mismatch("curl", motion) == "legs"
    assert mismatch("pushup", motion) == "upright"
    assert mismatch("plank", motion) == "upright"


def test_squat_with_moving_arms_is_still_not_a_curl():
    # Arms swing forward in many squats: the knees alone decide.
    frames = [
        standing(knee_bend=b, elbow_bend=min(150, b * 2))
        for b in list(range(0, 100, 5)) * 2
    ]
    assert mismatch("curl", profile(frames)) == "legs"
    assert mismatch("squat", profile(frames)) is None


def test_lying_video_is_not_a_standing_exercise():
    motion = profile(PUSHUPS)
    for key in ("squat", "lunge", "curl"):
        assert mismatch(key, motion) == "horizontal"


def test_curl_video_is_not_a_squat():
    assert mismatch("squat", profile(CURLS)) == "arms"


def test_too_little_data_never_rejects():
    assert mismatch("curl", profile(SQUATS[:5])) is None
    assert mismatch("curl", None) is None
    # Without visible ankles there is no body axis and no knee angle.
    hidden = [_pose({11: (500, 300), 13: (500, 420), 15: (520, 520)})] * 30
    assert mismatch("pushup", profile(hidden)) is None


def test_detector_wrapped_landmarks_are_read():
    wrapped = [SimpleNamespace(landmark=f) for f in SQUATS]
    assert profile(wrapped) == profile(SQUATS)
