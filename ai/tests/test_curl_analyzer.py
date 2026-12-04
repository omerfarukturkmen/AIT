"""Biceps curl: rep detection and session-relative form checks."""

from __future__ import annotations

import math
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
for path in (ROOT, ROOT / "src"):
    if str(path) not in sys.path:
        sys.path.insert(0, str(path))

from src.curl_analyzer import (  # noqa: E402
    CURL_NO_REP_MESSAGE,
    ISSUE_ELBOW_DRIFT,
    ISSUE_FAST,
    ISSUE_PARTIAL,
    ISSUE_SWING,
    CurlAnalyzer,
    calculate_curl_metrics,
)
from src.exercise_registry import normalize_exercise_type  # noqa: E402
from src.pose_detector import LandmarkListAdapter, NormalizedLandmarkPoint  # noqa: E402
from src.result_writer import build_result  # noqa: E402

FPS = 30.0


def _frame(
    elbow: float,
    *,
    lean: float = 0.0,
    arm: float = 15.0,
    shoulder: float = 2.6,
    lift: float | None = None,
) -> dict:
    return {
        "valid": True,
        "side": "both",
        "elbow": elbow,
        "upper_arm": arm,
        "torso_lean": lean,
        "shoulder_height": shoulder,
        "wrist_lift": lift,
    }


def _rest(a: CurlAnalyzer, seconds: float = 1.0) -> None:
    for _ in range(int(seconds * FPS)):
        a.analyze_frame(_frame(175.0))


def _rep(
    a: CurlAnalyzer,
    *,
    bottom: float = 15.0,
    seconds: float = 1.4,
    swing: float = 0.0,
    arm: float = 15.0,
    lift: float | None = None,
) -> None:
    n = int(seconds * FPS)
    for i in range(n):
        phase = math.sin(math.pi * i / (n - 1))  # 0 -> 1 -> 0
        a.analyze_frame(
            _frame(
                175.0 - (175.0 - bottom) * phase,
                lean=swing * phase,
                arm=15.0 + (arm - 15.0) * phase,
                lift=None if lift is None else -1.0 + (lift + 1.0) * phase,
            )
        )
    _rest(a)


def _session(*overrides: dict) -> CurlAnalyzer:
    a = CurlAnalyzer(fps=FPS)
    _rest(a)
    for kw in overrides:
        _rep(a, **kw)
    return a


def _errors(a: CurlAnalyzer) -> list[list[str]]:
    return [rep["errors"] for rep in a.get_result()["rep_history"]]


def test_clean_reps_are_counted_without_issues():
    a = _session({}, {}, {}, {}, {})
    result = a.get_result()
    assert result["rep_count"] == 5
    assert result["valid_reps"] == 5
    assert result["errors"] == []


def test_partial_rep_against_own_reps_is_flagged_and_invalid():
    a = _session({}, {"bottom": 90.0}, {}, {}, {})
    assert _errors(a) == [[], [ISSUE_PARTIAL], [], [], []]
    assert a.get_result()["valid_reps"] == 4


def test_front_camera_half_rep_is_found_from_the_wrist_height():
    # From the front the elbow reads ~5 deg at the top of every rep, half or
    # full; the wrist of the half rep stays near elbow height.
    full = {"bottom": 5.0, "lift": 0.8}
    a = _session(full, {"bottom": 5.0, "lift": 0.3}, full, full, full)
    assert _errors(a) == [[], [ISSUE_PARTIAL], [], [], []]
    assert a.get_result()["rep_history"][1]["wrist_lift"] == 0.3


def test_small_wrist_height_differences_are_fine():
    a = _session(*[{"bottom": 5.0, "lift": v} for v in (0.8, 0.65, 0.75, 0.9, 0.7)])
    assert _errors(a) == [[]] * 5


def test_wrist_lift_is_measured_from_landmarks():
    # Upper arm 0.15 long; a 45 deg elbow puts the wrist ~0.71 arm above it.
    bent = calculate_curl_metrics(_arm_pose(45.0), 1000, 1000)
    straight = calculate_curl_metrics(_arm_pose(180.0), 1000, 1000)
    assert abs(bent["wrist_lift"] - math.cos(math.radians(45.0))) < 1e-6
    assert abs(straight["wrist_lift"] + 1.0) < 1e-6


def test_side_camera_bend_shared_by_all_reps_is_a_full_rep():
    # From the side a fully bent elbow reads ~45 deg; that is this user's range.
    a = _session(*[{"bottom": 45.0}] * 5)
    assert _errors(a) == [[]] * 5


def test_fast_rep_is_flagged_but_not_a_short_partial_rep():
    a = _session({}, {"seconds": 0.6}, {}, {"bottom": 95.0, "seconds": 0.6}, {})
    assert _errors(a) == [[], [ISSUE_FAST], [], [ISSUE_PARTIAL], []]


def test_body_swing_and_elbow_drift():
    a = _session({}, {"swing": 30.0, "arm": 55.0}, {}, {"arm": 55.0}, {})
    errors = _errors(a)
    # A swinging torso moves the line the elbow is judged against.
    assert errors[1] == [ISSUE_SWING]
    assert errors[3] == [ISSUE_ELBOW_DRIFT]
    assert errors[0] == errors[2] == errors[4] == []


def test_two_reps_use_only_absolute_limits():
    a = _session({}, {"bottom": 60.0})
    assert _errors(a) == [[], []]
    b = _session({}, {"bottom": 120.0})
    assert _errors(b) == [[], [ISSUE_PARTIAL]]


def test_small_fidget_is_not_a_rep():
    a = CurlAnalyzer(fps=FPS)
    _rest(a)
    for _ in range(6):
        a.analyze_frame(_frame(160.0))
    _rest(a)
    result = a.get_result()
    assert result["rep_count"] == 0
    assert result["feedback"] == [CURL_NO_REP_MESSAGE]


def _arm_pose(elbow_deg: float) -> LandmarkListAdapter:
    pts = [NormalizedLandmarkPoint(0.5, 0.5, 0.0, 0.99) for _ in range(33)]
    for sh, el, wr, hp, x in ((11, 13, 15, 23, 0.4), (12, 14, 16, 24, 0.6)):
        pts[sh] = NormalizedLandmarkPoint(x, 0.3, 0.0, 0.99)
        pts[hp] = NormalizedLandmarkPoint(x, 0.6, 0.0, 0.99)
        pts[el] = NormalizedLandmarkPoint(x, 0.45, 0.0, 0.99)
        rad = math.radians(elbow_deg)
        pts[wr] = NormalizedLandmarkPoint(x + 0.15 * math.sin(rad), 0.45 - 0.15 * math.cos(rad), 0.0, 0.99)
    return LandmarkListAdapter(pts)


def test_metrics_elbow_angle_and_upright_torso():
    straight = calculate_curl_metrics(_arm_pose(180.0), 1000, 1000)
    bent = calculate_curl_metrics(_arm_pose(45.0), 1000, 1000)
    assert abs(straight["elbow"] - 180.0) < 1.0
    assert abs(bent["elbow"] - 45.0) < 1.0
    assert abs(straight["torso_lean"]) < 1.0
    assert straight["upper_arm"] < 1.0


def test_curl_is_registered_and_fits_the_result_contract():
    assert normalize_exercise_type("biceps-curl") == "curl"
    assert normalize_exercise_type("biceps_curl") == "curl"
    a = _session({}, {"bottom": 90.0}, {}, {}, {})
    payload = build_result(a, exercise_type="curl")
    assert payload["exercise_type"] == "curl"
    assert payload["reps"] == {"successful": 4, "failed": 1, "total": 5}
    assert [i["code"] for i in payload["feedback"]["all"]] == ["CURL_PARTIAL_RANGE"]
    assert set(payload["score"]["components"]) == {"range_of_motion", "stability", "tempo"}
