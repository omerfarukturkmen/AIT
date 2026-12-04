"""Skeleton replay data: sampling, hidden joints, rep times, worst moment."""

from __future__ import annotations

import sys
from pathlib import Path
from types import SimpleNamespace

SRC = Path(__file__).resolve().parents[1] / "src"
if str(SRC) not in sys.path:
    sys.path.insert(0, str(SRC))

from pose_track import JOINT_NAMES, PoseTrack, issue_parts  # noqa: E402


def _marks(x=0.5, y=0.5, visibility=0.9, hidden=()):
    out = []
    for i in range(33):
        out.append(SimpleNamespace(x=x, y=y, visibility=0.1 if i in hidden else visibility))
    return SimpleNamespace(landmark=out)


def _world(knee_deg: float):
    """World landmarks with both knees bent to ``knee_deg``."""
    import math

    pts = [SimpleNamespace(x=0.0, y=0.0, z=0.0) for _ in range(33)]
    rad = math.radians(knee_deg)
    for hip, knee, ankle in ((23, 25, 27), (24, 26, 28)):
        pts[hip] = SimpleNamespace(x=0.0, y=-1.0, z=0.0)
        pts[knee] = SimpleNamespace(x=0.0, y=0.0, z=0.0)
        pts[ankle] = SimpleNamespace(x=math.sin(rad), y=-math.cos(rad), z=0.0)
    return pts


def test_about_15_samples_a_second_are_kept():
    track = PoseTrack("squat")
    for frame in range(60):  # 2 s at 30 fps
        track.add(frame * 1000 / 30, _marks(), None, 1080, 1920)
    assert 28 <= len(track.times) <= 31
    assert (track.width, track.height) == (1080, 1920)


def test_unsure_joints_are_hidden_and_coordinates_are_per_mille():
    track = PoseTrack("squat")
    track.add(0, _marks(x=0.25, y=0.75, hidden={25}), None, 100, 100)
    payload = track.build([])
    row = payload["p"][0]
    knee = JOINT_NAMES.index("l_knee")
    assert row[2 * knee] == -1 and row[2 * knee + 1] == -1
    assert row[0:2] == [250, 750]
    assert len(row) == 2 * len(JOINT_NAMES)


def test_nothing_tracked_gives_no_payload():
    assert PoseTrack("squat").build([]) is None


def test_knee_angle_is_read_from_world_landmarks():
    track = PoseTrack("squat")
    track.add(0, _marks(), _world(90.0), 10, 10)
    track.add(100, _marks(), _world(170.0), 10, 10)
    payload = track.build([])
    assert payload["metric"]["joint"] == "knee"
    assert payload["metric"]["a"] == [90, 170]


def test_frame_numbered_reps_get_video_times_and_their_deepest_moment():
    track = PoseTrack("squat")
    for i, angle in enumerate([170, 150, 95, 80, 120, 168]):
        t = i * 100
        track.add(t, _marks(), _world(angle), 10, 10)
        track.note_counter(i + 1, t)
    reps = [{
        "rep_index": 1, "start_frame": 2, "end_frame": 6, "bottom_frame": 6,
        "valid": False, "errors": ["insufficient_depth"],
    }]
    payload = track.build(reps)
    rep = payload["reps"][0]
    assert (rep["start"], rep["end"]) == (100, 500)
    assert rep["bottom"] == 300  # smallest knee angle, not the analyzer's guess
    assert rep["parts"] == ["legs"]
    assert payload["highlight"] == {"t": 300, "rep": 1, "code": "insufficient_depth"}


def test_second_based_reps_and_the_worst_one_is_chosen():
    track = PoseTrack("curl")
    track.add(0, _marks(), None, 10, 10)
    reps = [
        {"rep": 1, "start_s": 0.5, "end_s": 1.5, "valid": True, "errors": ["curl_too_fast"]},
        {"rep": 2, "start_s": 2.0, "end_s": 3.0, "valid": False, "errors": ["curl_partial_range"]},
        {"rep": 3, "start_s": 3.5, "end_s": 4.5, "valid": True, "errors": []},
    ]
    payload = track.build(reps)
    assert [r["parts"] for r in payload["reps"]] == [["all"], ["arms"], []]
    # An invalid rep is worse than a counted one with a tempo issue.
    assert payload["highlight"] == {"t": 2500, "rep": 2, "code": "curl_partial_range"}


def test_plank_issues_are_timed_events_and_the_longest_is_the_worst():
    track = PoseTrack("plank")
    track.add(0, _marks(), None, 10, 10)
    events = [
        {"code": "plank_head_dropped", "start_s": 2.0, "end_s": 3.0},
        {"code": "plank_hips_sagging", "start_s": 10.0, "end_s": 16.0},
    ]
    payload = track.build([{"rep": 1, "start_s": 0, "end_s": 20, "errors": []}], events)
    assert payload["hold"] is True
    assert [e["parts"] for e in payload["events"]] == [["head"], ["torso", "legs"]]
    assert payload["highlight"] == {"t": 13000, "rep": None, "code": "plank_hips_sagging"}


def test_a_clean_set_has_no_worst_moment():
    track = PoseTrack("squat")
    track.add(0, _marks(), None, 10, 10)
    payload = track.build([{"rep_index": 1, "start_s": 0, "end_s": 1, "errors": []}])
    assert payload["highlight"] is None


def test_issue_codes_map_to_body_parts():
    assert issue_parts(["knee_valgus"]) == ["legs"]
    assert issue_parts(["torso_lean", "plank_head_dropped"]) == ["head", "torso"]
    assert issue_parts(["too_fast", "knee_valgus"]) == ["all"]
    assert issue_parts(["something_new"]) == ["all"]


def test_smoothing_keeps_hidden_joints_hidden():
    track = PoseTrack("squat")
    track.add(0, _marks(x=0.1), None, 10, 10)
    track.add(100, _marks(x=0.4, hidden={0}), None, 10, 10)
    track.add(200, _marks(x=0.1), None, 10, 10)
    rows = track.build([])["p"]
    assert rows[1][0] == -1
    # l_shoulder x: (100 + 2*400 + 100) / 4
    assert rows[1][2] == 250
