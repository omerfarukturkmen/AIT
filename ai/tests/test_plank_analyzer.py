"""Plank: hold detection and session-relative hip / head checks."""

from __future__ import annotations

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
for path in (ROOT, ROOT / "src"):
    if str(path) not in sys.path:
        sys.path.insert(0, str(path))

from src.exercise_registry import normalize_exercise_type  # noqa: E402
from src.plank_analyzer import (  # noqa: E402
    ISSUE_HEAD_DROPPED,
    ISSUE_HIPS_SAGGING,
    ISSUE_HIPS_TOO_HIGH,
    PLANK_NO_HOLD_MESSAGE,
    PlankAnalyzer,
    calculate_plank_metrics,
)
from src.pose_detector import LandmarkListAdapter, NormalizedLandmarkPoint  # noqa: E402
from src.result_writer import build_result  # noqa: E402

FPS = 30.0


def _m(offset: float = 0.0, neck: float = 10.0, tilt: float = 6.0) -> dict:
    return {
        "valid": True,
        "side": "left",
        "visibility": 0.95,
        "body_tilt": tilt,
        "hip_offset": offset,
        "neck_angle": neck,
    }


def _feed(a: PlankAnalyzer, seconds: float, **kwargs) -> None:
    for _ in range(int(seconds * FPS)):
        a.analyze_frame(_m(**kwargs))


def _codes(a: PlankAnalyzer) -> list[str]:
    return [ev["code"] for ev in a.get_result()["plank_events"]]


def test_straight_hold_has_no_issues_and_counts_hold_time():
    a = PlankAnalyzer(fps=FPS)
    _feed(a, 25, offset=0.02)
    result = a.get_result()
    assert result["rep_count"] == 1
    assert result["valid_reps"] == 1
    assert result["errors"] == []
    assert abs(result["hold_seconds"] - 25.0) < 0.2


def test_sagging_stretch_is_reported_with_its_time():
    a = PlankAnalyzer(fps=FPS)
    _feed(a, 8, offset=0.02)
    _feed(a, 5, offset=0.10)
    _feed(a, 12, offset=0.02)
    result = a.get_result()
    events = result["plank_events"]
    assert [ev["code"] for ev in events] == [ISSUE_HIPS_SAGGING]
    assert 7.5 <= events[0]["start_s"] <= 8.5
    assert 12.5 <= events[0]["end_s"] <= 13.5
    assert result["errors"] == [ISSUE_HIPS_SAGGING]
    assert result["valid_reps"] == 0


def test_piked_hips_are_reported():
    a = PlankAnalyzer(fps=FPS)
    _feed(a, 8, offset=-0.03)
    _feed(a, 5, offset=-0.15)
    _feed(a, 10, offset=-0.03)
    assert _codes(a) == [ISSUE_HIPS_TOO_HIGH]


def test_camera_angle_offset_shared_by_the_whole_hold_is_not_an_error():
    # A phone on the floor shifts every frame's hip line the same way.
    a = PlankAnalyzer(fps=FPS)
    _feed(a, 25, offset=0.08)
    assert _codes(a) == []


def test_whole_hold_sagging_far_off_the_line_is_still_reported():
    a = PlankAnalyzer(fps=FPS)
    _feed(a, 20, offset=0.18)
    assert _codes(a) == [ISSUE_HIPS_SAGGING]


def test_head_drop_is_reported_but_not_during_sagging():
    a = PlankAnalyzer(fps=FPS)
    _feed(a, 6, offset=0.0, neck=10)
    _feed(a, 5, offset=0.0, neck=50)  # head hangs, hips level
    _feed(a, 6, offset=0.0, neck=10)
    _feed(a, 5, offset=0.10, neck=40)  # sagging tilts the line, head follows
    _feed(a, 6, offset=0.0, neck=10)
    assert _codes(a) == [ISSUE_HEAD_DROPPED, ISSUE_HIPS_SAGGING]


def test_getting_into_and_out_of_position_is_not_judged():
    a = PlankAnalyzer(fps=FPS)
    _feed(a, 1, offset=-0.15)  # hips still up while setting the plank
    _feed(a, 20, offset=0.0)
    _feed(a, 2, offset=0.12)  # knees coming down at the end
    assert _codes(a) == []


def test_short_or_upright_recording_has_no_hold():
    a = PlankAnalyzer(fps=FPS)
    _feed(a, 2, offset=0.0)
    _feed(a, 5, offset=0.0, tilt=70.0)  # standing / kneeling
    result = a.get_result()
    assert result["rep_count"] == 0
    assert result["hold_seconds"] == 0.0
    assert result["feedback"] == [PLANK_NO_HOLD_MESSAGE]
    assert a.get_score_breakdown()["score"] == 0


def test_score_drops_with_issue_time():
    good, bad = PlankAnalyzer(fps=FPS), PlankAnalyzer(fps=FPS)
    _feed(good, 25, offset=0.0)
    _feed(bad, 8, offset=0.0)
    _feed(bad, 8, offset=0.12)
    _feed(bad, 9, offset=0.0)
    assert good.get_score_breakdown()["score"] == 100
    assert bad.get_score_breakdown()["score"] < 85


def test_frame_timestamps_drive_durations():
    a = PlankAnalyzer(fps=FPS)
    for i in range(300):  # 300 analyzed frames spread over 20 s of video
        a.mark_timestamp(i * 1000.0 / 15.0)
        a.analyze_frame(_m(offset=0.0))
    assert abs(a.get_result()["hold_seconds"] - 20.0) < 0.2


def _pose(hip_drop: float, ear_drop: float) -> LandmarkListAdapter:
    pts = [NormalizedLandmarkPoint(0.5, 0.5, 0.0, 0.1) for _ in range(33)]

    def put(i, x, y):
        pts[i] = NormalizedLandmarkPoint(x, y, 0.0, 0.99)

    put(11, 0.2, 0.5)  # left shoulder
    put(23, 0.5, 0.5 + hip_drop)  # left hip
    put(25, 0.65, 0.5)  # left knee
    put(27, 0.8, 0.5)  # left ankle
    put(7, 0.13, 0.5 + ear_drop)  # left ear
    return LandmarkListAdapter(pts)


def test_metrics_signs_for_sag_pike_and_head():
    straight = calculate_plank_metrics(_pose(0.0, 0.0), 1000, 1000)
    sag = calculate_plank_metrics(_pose(0.06, 0.0), 1000, 1000)
    pike = calculate_plank_metrics(_pose(-0.06, 0.0), 1000, 1000)
    head = calculate_plank_metrics(_pose(0.0, 0.05), 1000, 1000)
    assert straight["valid"] and abs(straight["hip_offset"]) < 1e-6
    assert sag["hip_offset"] > 0.09
    assert pike["hip_offset"] < -0.09
    assert abs(straight["neck_angle"]) < 1.0
    assert head["neck_angle"] > 30.0
    assert straight["body_tilt"] < 1.0


def test_plank_is_registered_and_fits_the_result_contract():
    assert normalize_exercise_type("Plank") == "plank"
    a = PlankAnalyzer(fps=FPS)
    _feed(a, 8, offset=0.0)
    _feed(a, 5, offset=0.12)
    _feed(a, 8, offset=0.0)
    payload = build_result(a, exercise_type="plank")
    assert payload["exercise_type"] == "plank"
    assert payload["reps"] == {"successful": 0, "failed": 1, "total": 1}
    codes = [item["code"] for item in payload["feedback"]["all"]]
    assert "PLANK_HIPS_SAGGING" in codes
    assert set(payload["score"]["components"]) == {"body_line", "head_position", "hold_time"}
