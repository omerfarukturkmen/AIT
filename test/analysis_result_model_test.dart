import 'package:flutter_application_1/core/state/analysis_history_store.dart';
import 'package:flutter_application_1/data/exercise_catalog.dart';
import 'package:flutter_application_1/l10n/analysis_messages.dart';
import 'package:flutter_application_1/l10n/form_issues.dart';
import 'package:flutter_application_1/models/analysis_result_model.dart';
import 'package:flutter_application_1/models/session_summary.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  test('parses a completed analysis payload', () {
    final result = AnalysisResult.fromPayload(
      resultPayload(
        analysisId: 12,
        score: 85,
        reps: 2,
        errors: ['torso_lean', 'torso_lean'],
      ),
    );

    expect(result.id, 12);
    expect(result.exercise, ExerciseId.squat);
    expect(result.score, 85);
    expect(result.repetitionCount, 2);
    expect(result.averageMinKneeAngle, 78.5);
    expect(result.confidencePercent, 88.7);
    expect(result.issueCodes, ['torso_lean']); // de-duplicated
    // Naive UTC timestamp from the server becomes local time.
    expect(result.createdAt, DateTime.utc(2026, 10, 26, 8, 15).toLocal());
  });

  test('rep count is not confused with frame counts', () {
    final result = AnalysisResult.fromPayload(resultPayload(reps: 2));
    expect(result.repetitionCount, 2);
  });

  test('push-up type maps to the push-up exercise', () {
    final result = AnalysisResult.fromPayload(
      resultPayload(exerciseType: 'push-up'),
    );
    expect(result.exercise, ExerciseId.pushUp);
  });

  test('every analyzer code has a specific localized text', () {
    const codes = [
      'insufficient_depth',
      'squat_depth_reach',
      'knee_angle_insufficient',
      'too_deep_or_unstable',
      'too_fast',
      'incomplete_rep',
      'torso_lean',
      'excessive_forward_lean',
      'hip_flexion_mismatch',
      'heel_rise',
      'hips_sagging',
      'hips_not_aligned',
      'hips_too_high',
      'back_bent',
      'back_bending',
      'not_low_enough',
      'incomplete_up',
      'elbows_flared',
      'shoulder_alignment_issue',
      'shoulder_position',
      'curl_partial_range',
      'curl_too_fast',
      'curl_body_swing',
      'curl_elbow_drift',
      'lunge_shallow',
      'lunge_torso_lean',
      'lunge_knee_valgus',
      'lunge_knee_past_toes',
      'plank_hips_sagging',
      'plank_hips_too_high',
      'plank_head_dropped',
    ];
    final generic = formIssue(trL10n, 'unknown_code');
    for (final code in codes) {
      expect(formIssue(trL10n, code).title, isNot(generic.title), reason: code);
      expect(
        formIssue(enL10n, code).title,
        isNot(formIssue(trL10n, code).title),
        reason: code,
      );
    }
  });

  test('squat, push-up, biceps curl, plank and lunge can be analyzed', () {
    expect(ExerciseId.values.where((e) => e.analysisSupported), [
      ExerciseId.squat,
      ExerciseId.pushUp,
      ExerciseId.bicepsCurl,
      ExerciseId.plank,
      ExerciseId.lunge,
    ]);
    expect(ExerciseId.lunge.apiKey, 'lunge');
    expect(ExerciseId.plank.apiKey, 'plank');
    expect(exerciseFromApiKey('lunge'), ExerciseId.lunge);
    expect(exerciseFromApiKey('plank'), ExerciseId.plank);
    expect(ExerciseId.deadlift.analysisSupported, isFalse);
    expect(ExerciseId.shoulderPress.analysisSupported, isFalse);
    expect(ExerciseId.bicepsCurl.apiKey, 'biceps-curl');
    expect(exerciseFromApiKey('biceps-curl'), ExerciseId.bicepsCurl);
    expect(exerciseFromApiKey('curl'), ExerciseId.bicepsCurl);
  });

  test('warning codes are read and localized; unknown ones are skipped', () {
    final result = AnalysisResult.fromPayload(
      resultPayload(warningCodes: ['low_frame_rate', 'something_new']),
    );
    expect(result.warningCodes, ['low_frame_rate', 'something_new']);
    expect(
      analysisWarningText(enL10n, 'low_frame_rate'),
      enL10n.warningLowFrameRate,
    );
    expect(analysisWarningText(trL10n, 'something_new'), isNull);
  });

  test('a video without a finished rep is not scored', () {
    final none = AnalysisResult.fromPayload(
      resultPayload(score: 0, reps: 0, errors: ['no_completed_reps']),
    );
    expect(none.isScored, isFalse);
    expect(AnalysisResult.fromPayload(resultPayload()).isScored, isTrue);
  });

  test('unscored analyses stay out of the average and best score', () {
    AnalysisHistoryStore.results.value = [
      AnalysisResult.fromPayload(resultPayload(score: 0, reps: 0)),
      AnalysisResult.fromPayload(resultPayload(score: 80)),
      AnalysisResult.fromPayload(resultPayload(score: 90)),
    ];
    addTearDown(AnalysisHistoryStore.clearHistory);
    expect(AnalysisHistoryStore.averageScore, 85);
    expect(AnalysisHistoryStore.bestScore, 90);
  });

  test('a plank reports seconds held and is scored by its hold', () {
    final held = AnalysisResult.fromPayload(
      resultPayload(exerciseType: 'plank', reps: 1, holdSeconds: 32.4),
    );
    expect(held.exercise, ExerciseId.plank);
    expect(held.holdSecondsRounded, 32);
    expect(held.isScored, isTrue);

    final noHold = AnalysisResult.fromPayload(
      resultPayload(exerciseType: 'plank', reps: 0, holdSeconds: 0),
    );
    expect(noHold.isScored, isFalse);

    // Repetition exercises keep ignoring the hold field.
    final squat = AnalysisResult.fromPayload(resultPayload(reps: 2));
    expect(squat.holdSeconds, isNull);
    expect(squat.isScored, isTrue);
  });

  test('one shallow squat is one issue, with the reps it happened on', () {
    final payload = resultPayload(
      reps: 5,
      errors: [
        'squat_depth_reach',
        'insufficient_depth',
        'knee_angle_insufficient',
        'too_fast',
      ],
    );
    final data = payload['data'] as Map<String, dynamic>;
    data['rep_history'] = [
      {
        'rep_index': 1,
        'errors': ['squat_depth_reach', 'knee_angle_insufficient'],
      },
      {'rep_index': 2, 'errors': <String>[]},
      {
        'rep_index': 4,
        'errors': ['too_fast'],
      },
    ];
    final result = AnalysisResult.fromPayload(payload);
    expect(result.issueCodes, ['insufficient_depth', 'too_fast']);
    expect(result.issueReps, {
      'insufficient_depth': [1],
      'too_fast': [4],
    });
  });

  test('server issue_reps wins over the rep history', () {
    final payload = resultPayload(errors: ['too_fast']);
    final data = payload['data'] as Map<String, dynamic>;
    data['details'] = {
      'issue_reps': {
        'too_fast': [2, 4],
      },
    };
    data['rep_history'] = [
      {
        'rep_index': 1,
        'errors': ['too_fast'],
      },
    ];
    final result = AnalysisResult.fromPayload(payload);
    expect(result.issueReps, {
      'too_fast': [2, 4],
    });
  });

  group('sets', () {
    AnalysisResult set(int index, {int score = 80, int reps = 10}) =>
        AnalysisResult.fromPayload(
          resultPayload(
            score: score,
            reps: reps,
            setGroup: 'g-123456',
            setIndex: index,
          ),
        );

    test('a result keeps its set group and number', () {
      final result = set(2);
      expect(result.setGroup, 'g-123456');
      expect(result.setIndex, 2);
      expect(AnalysisResult.fromPayload(resultPayload()).setIndex, isNull);
    });

    test('the summary averages scored sets and adds up reps', () {
      final summary = SessionSummary([
        set(3, score: 70, reps: 8),
        set(1, score: 90, reps: 10),
        set(2, score: 0, reps: 0), // not scored: left out of the average
      ]);
      expect(summary.results.map((r) => r.setIndex), [1, 2, 3]);
      expect(summary.averageScore, 80);
      expect(summary.totalReps, 18);
      expect(summary.formDropped, isTrue); // 90 -> 70
    });

    test('a steady session shows no form drop', () {
      final summary = SessionSummary([set(1, score: 82), set(2, score: 80)]);
      expect(summary.formDropped, isFalse);
    });
  });

  test('a counted rep with an issue is a form note, not a failed rep', () {
    final payload = resultPayload(
      reps: 5,
      errors: ['insufficient_depth', 'too_fast'],
    );
    final data = payload['data'] as Map<String, dynamic>;
    data['rep_history'] = [
      {
        'rep_index': 1,
        'valid': false,
        'errors': ['insufficient_depth'],
      },
      {'rep_index': 2, 'valid': true, 'errors': <String>[]},
      {'rep_index': 3, 'valid': true, 'errors': <String>[]},
      {
        'rep_index': 4,
        'valid': true,
        'errors': ['too_fast'],
      },
      {'rep_index': 5, 'valid': true, 'errors': <String>[]},
    ];
    final result = AnalysisResult.fromPayload(payload);
    expect(result.invalidRepNumbers, [1]);
    expect(result.validRepsWithIssues, 1);
  });

  test('every analyzable exercise has its own filming tip', () {
    final tips = {
      for (final e in ExerciseId.values.where((e) => e.analysisSupported))
        e: e.filmingTip(trL10n),
    };
    expect(tips.values.toSet(), hasLength(tips.length));
    expect(tips[ExerciseId.plank], contains('yandan'));
  });

  test('a video of another exercise gets its own message', () {
    expect(
      analysisFailureText(trL10n, 'exercise_mismatch'),
      contains('seçtiğin harekete benzemiyor'),
    );
    expect(
      analysisFailureText(enL10n, 'exercise_mismatch'),
      contains("doesn't look like the exercise"),
    );
  });

  test('a squat picked for a lunge video (and back) names the other one', () {
    expect(
      analysisFailureText(trL10n, 'exercise_looks_like_squat'),
      contains("squat'a benziyor"),
    );
    expect(
      analysisFailureText(trL10n, 'exercise_looks_like_lunge'),
      contains("lunge'a benziyor"),
    );
    expect(
      analysisFailureText(enL10n, 'exercise_looks_like_lunge'),
      contains('looks like a lunge'),
    );
  });
}
