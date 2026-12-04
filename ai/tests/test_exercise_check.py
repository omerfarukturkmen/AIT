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


# --- 3D (world landmarks): squat vs lunge, front camera --------------------


def _world(drop: float, stagger: float):
    """World landmarks (metres, y down): hips ``drop`` below standing, the
    ankles ``stagger`` apart front to back (feet hip-width apart sideways)."""
    pts = [SimpleNamespace(x=0.0, y=0.0, z=0.0) for _ in range(33)]
    for side, x in ((0, -0.1), (1, 0.1)):
        pts[23 + side] = SimpleNamespace(x=x, y=-0.9 + drop, z=0.0)
        z = stagger / 2 if side == 0 else -stagger / 2
        pts[25 + side] = SimpleNamespace(x=x, y=-0.45 + drop / 2, z=z / 2)
        pts[27 + side] = SimpleNamespace(x=x, y=0.0, z=z)
    return pts


def world_profile(frames):
    """frames: (2D pose, drop, stagger at that moment)."""
    p = MotionProfile()
    for pose, drop, stagger in frames:
        p.add(pose, W, H, _world(drop, stagger))
    return p.summary()


DEPTHS = [0.4 * math.sin(math.pi * i / 19) for i in range(20)] * 2
# From the front the knees bend toward the camera: their image angle stays
# straight while the hips go down and the hands move in front of the chest.
FRONT_SQUAT = [(standing(elbow_bend=90 * d / 0.4), d, 0.05) for d in DEPTHS]
FRONT_LUNGE = [(standing(elbow_bend=90 * d / 0.4), d, 0.05 + 1.6 * d) for d in DEPTHS]
WORLD_CURL = [(standing(elbow_bend=b), 0.01 * (b % 2), 0.05) for b in list(range(0, 130, 6)) * 2]


def test_front_squat_and_lunge_are_not_taken_for_arm_exercises():
    assert mismatch("squat", world_profile(FRONT_SQUAT)) is None
    assert mismatch("lunge", world_profile(FRONT_LUNGE)) is None


def test_squat_and_lunge_are_told_apart_by_the_stance():
    squat, lunge = world_profile(FRONT_SQUAT), world_profile(FRONT_LUNGE)
    assert squat["stance_stagger"] < 0.3 < 0.4 < lunge["stance_stagger"]
    assert mismatch("lunge", squat) == "squat"
    assert mismatch("squat", lunge) == "lunge"


def test_legs_from_3d_reject_a_leg_video_as_curl_and_a_curl_as_legs():
    assert mismatch("curl", world_profile(FRONT_SQUAT)) == "legs"
    curl = world_profile(WORLD_CURL)
    assert mismatch("curl", curl) is None
    assert mismatch("squat", curl) == "arms"
    assert mismatch("lunge", curl) == "arms"


def test_borderline_stance_rejects_nothing():
    between = [(pose, d, 0.05 + 0.45 * d) for pose, d, _ in FRONT_SQUAT]
    motion = world_profile(between)
    assert 0.3 < motion["stance_stagger"] < 0.4
    assert mismatch("squat", motion) is None
    assert mismatch("lunge", motion) is None
