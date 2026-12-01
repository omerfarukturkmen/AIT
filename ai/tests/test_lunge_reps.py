"""Lunge: rep detection, depth, torso lean and view-specific knee checks."""

from __future__ import annotations

import math
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
for path in (ROOT, ROOT / "src"):
    if str(path) not in sys.path:
        sys.path.insert(0, str(path))

from src.lunge_analyzer import (  # noqa: E402
    ISSUE_KNEE_PAST_TOES,
    ISSUE_KNEE_VALGUS,
    ISSUE_SHALLOW,
    ISSUE_TORSO_LEAN,
    LUNGE_NO_REP_MESSAGE,
    LungeAnalyzer,
    calculate_lunge_metrics,
)
from src.pose_detector import LandmarkListAdapter, NormalizedLandmarkPoint  # noqa: E402
from src.result_writer import build_result  # noqa: E402

FPS = 30.0
LEG = 400.0
STAND_Y = 500.0
YAW = {"front": 5.0, "side": 80.0, "diagonal": 40.0}


def _frame(drop: float, view: str, *, lean=2.0, medial=0.0, toe=0.0) -> dict:
    return {
        "valid": True,
        "hip_y": STAND_Y + drop * LEG,
        "leg_length": LEG,
        "torso_lean": lean,
        "knee_medial_left": 0.02,
        "knee_medial_right": 0.02 + medial,
        "knee_toe_left": -0.3,
        "knee_toe_right": 0.05 + toe,
        "shoulder_yaw": YAW[view],
    }


def _stand(a: LungeAnalyzer, view: str, seconds: float = 1.0) -> None:
    for _ in range(int(seconds * FPS)):
        a.analyze_frame(_frame(0.0, view))


def _rep(a: LungeAnalyzer, view: str, *, depth=0.65, lean=2.0, medial=0.0, toe=0.0, seconds=1.4) -> None:
    n = int(seconds * FPS)
    for i in range(n):
        phase = math.sin(math.pi * i / (n - 1))
        a.analyze_frame(
            _frame(depth * phase, view, lean=2.0 + (lean - 2.0) * phase, medial=medial * phase, toe=toe * phase)
        )
    _stand(a, view)


def _session(view: str, *reps: dict) -> LungeAnalyzer:
    a = LungeAnalyzer(fps=FPS)
    _stand(a, view)
    for kw in reps:
        _rep(a, view, **kw)
    return a


def _errors(a: LungeAnalyzer) -> list[list[str]]:
    return [rep["errors"] for rep in a.get_result()["rep_history"]]


def test_clean_reps_counted_without_issues():
    a = _session("front", {}, {}, {}, {}, {})
    result = a.get_result()
    assert result["rep_count"] == 5
    assert result["valid_reps"] == 5
    assert result["camera_view"] == "front"
    assert result["errors"] == []


def test_shallow_rep_against_own_reps():
    a = _session("side", {}, {"depth": 0.42}, {}, {}, {})
    assert _errors(a) == [[], [ISSUE_SHALLOW], [], [], []]
    assert a.get_result()["valid_reps"] == 4


def test_torso_lean():
    a = _session("side", {}, {}, {"lean": 40.0}, {}, {})
    assert _errors(a)[2] == [ISSUE_TORSO_LEAN]


def test_knee_caving_in_only_judged_from_the_front():
    front = _session("front", {}, {"medial": 0.25}, {}, {}, {})
    assert _errors(front)[1] == [ISSUE_KNEE_VALGUS]
    assert front.get_result()["valid_reps"] == 4
    diagonal = _session("diagonal", {}, {"medial": 0.25}, {}, {}, {})
    assert _errors(diagonal)[1] == []


def test_knee_past_toes_only_judged_from_the_side_and_not_when_leaning():
    side = _session("side", {}, {"toe": 0.3}, {}, {"toe": 0.3, "lean": 40.0}, {})
    errors = _errors(side)
    assert errors[1] == [ISSUE_KNEE_PAST_TOES]
    assert errors[3] == [ISSUE_TORSO_LEAN]
    front = _session("front", {}, {"toe": 0.3}, {}, {}, {})
    assert _errors(front)[1] == []


def test_few_reps_use_absolute_depth_only():
    a = _session("side", {}, {"depth": 0.4})
    assert _errors(a) == [[], []]
    b = _session("side", {}, {"depth": 0.27})
    assert _errors(b) == [[], [ISSUE_SHALLOW]]


def test_standing_still_has_no_reps():
    a = LungeAnalyzer(fps=FPS)
    _stand(a, "front", 5.0)
    result = a.get_result()
    assert result["rep_count"] == 0
    assert result["feedback"] == [LUNGE_NO_REP_MESSAGE]


def _pose(knee_shift_x: float) -> LandmarkListAdapter:
    pts = [NormalizedLandmarkPoint(0.5, 0.5, 0.0, 0.99) for _ in range(33)]

    def put(i, x, y):
        pts[i] = NormalizedLandmarkPoint(x, y, 0.0, 0.99)

    put(11, 0.45, 0.2)
    put(12, 0.55, 0.2)
    put(23, 0.45, 0.5)  # left hip, image left
    put(24, 0.55, 0.5)
    put(25, 0.45 + knee_shift_x, 0.65)  # left knee
    put(26, 0.55, 0.65)
    put(27, 0.45, 0.8)
    put(28, 0.55, 0.8)
    put(31, 0.45, 0.82)
    put(32, 0.55, 0.82)
    return LandmarkListAdapter(pts)


def test_metrics_medial_sign_points_toward_the_midline():
    inward = calculate_lunge_metrics(_pose(0.03), 1000, 1000)  # toward the other hip
    outward = calculate_lunge_metrics(_pose(-0.03), 1000, 1000)
    assert inward["knee_medial_left"] > 0.05
    assert outward["knee_medial_left"] < -0.05
    assert abs(inward["knee_medial_right"]) < 1e-6
    assert inward["torso_lean"] < 1.0


def test_lunge_fits_the_result_contract():
    a = _session("front", {}, {"medial": 0.25}, {}, {"depth": 0.4}, {})
    payload = build_result(a, exercise_type="lunge")
    assert payload["exercise_type"] == "lunge"
    assert payload["reps"] == {"successful": 3, "failed": 2, "total": 5}
    codes = [i["code"] for i in payload["feedback"]["all"]]
    assert codes == ["LUNGE_KNEE_VALGUS", "LUNGE_SHALLOW"]
    assert set(payload["score"]["components"]) == {"depth", "knee_alignment", "posture"}
