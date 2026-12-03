"""Error codes shown in the app: one card per problem, with its rep numbers."""

from ai_analyzer import _display_errors, _issue_reps


def test_shallow_squat_codes_become_one_issue():
    codes = ["squat_depth_reach", "insufficient_depth", "knee_angle_insufficient", "too_fast"]
    assert _display_errors(codes) == ["insufficient_depth", "too_fast"]


def test_issue_reps_lists_rep_numbers_per_issue():
    history = [
        {"rep_index": 1, "errors": ["squat_depth_reach", "insufficient_depth", "knee_angle_insufficient"]},
        {"rep_index": 2, "errors": []},
        {"rep_index": 3, "errors": []},
        {"rep_index": 4, "errors": ["too_fast"]},
        {"rep_index": 5, "errors": []},
    ]
    assert _issue_reps(history, "squat") == {"insufficient_depth": [1], "too_fast": [4]}


def test_rep_numbers_fall_back_to_position_and_skip_plank():
    history = [{"errors": ["curl_partial_range"]}, {"errors": ["curl_partial_range"]}]
    assert _issue_reps(history, "curl") == {"curl_partial_range": [1, 2]}
    assert _issue_reps([{"rep": 1, "errors": ["plank_hips_sagging"]}], "plank") == {}
