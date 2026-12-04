import '../data/exercise_catalog.dart';
import '../l10n/form_issues.dart';
import 'backend_analysis_response.dart';

/// Result of one video analysis. Holds raw values and form-issue codes;
/// screens turn them into text in the user's language.
class AnalysisResult {
  final int? id;
  final DateTime createdAt;
  final ExerciseId exercise;
  final int score;
  final int repetitionCount;
  final int validReps;
  final int invalidReps;

  /// Pose-detection confidence, 0-100.
  final double confidencePercent;
  final double durationSeconds;
  final double? minKneeAngle;
  final double? averageMinKneeAngle;
  final double? kneeRangeOfMotion;

  /// Plank: seconds spent in the hold (null for repetition exercises).
  final double? holdSeconds;

  /// Sets uploaded together share [setGroup]; [setIndex] is 1-based.
  final String? setGroup;
  final int? setIndex;

  /// Analyzer codes such as `insufficient_depth` or `elbows_flared`.
  final List<String> issueCodes;

  /// Recording-quality warnings such as `low_frame_rate`.
  final List<String> warningCodes;

  /// Which reps (1-based) had each issue code, e.g. `{'too_fast': [4]}`.
  /// Empty for older results and for a plank (one hold, not reps).
  final Map<String, List<int>> issueReps;

  /// Reps (1-based) that did not count, e.g. a shallow squat. Issues on the
  /// other reps are form notes: the rep counted but the form was off.
  final List<int> invalidRepNumbers;

  /// Reps that counted but still had a form issue (e.g. too fast).
  final int validRepsWithIssues;

  /// The server kept joint positions: the result can be replayed with the
  /// skeleton drawn on the video (ApiService.fetchPoseTrack).
  final bool hasPoseTrack;

  const AnalysisResult({
    required this.id,
    required this.createdAt,
    required this.exercise,
    required this.score,
    required this.repetitionCount,
    required this.validReps,
    required this.invalidReps,
    required this.confidencePercent,
    required this.durationSeconds,
    required this.minKneeAngle,
    required this.averageMinKneeAngle,
    required this.kneeRangeOfMotion,
    this.holdSeconds,
    this.setGroup,
    this.setIndex,
    required this.issueCodes,
    this.warningCodes = const [],
    this.issueReps = const {},
    this.invalidRepNumbers = const [],
    this.validRepsWithIssues = 0,
    this.hasPoseTrack = false,
  });

  /// False when no repetition was finished (for a plank: no hold was found):
  /// there was nothing to score, so [score] is meaningless and is left out of
  /// averages.
  bool get isScored => exercise.isTimedHold
      ? (holdSeconds ?? 0) > 0
      : validReps + invalidReps > 0 || repetitionCount > 0;

  /// Whole seconds held, for a plank.
  int get holdSecondsRounded => (holdSeconds ?? 0).round();

  factory AnalysisResult.fromBackend(BackendAnalysisResponse response) {
    final exercise =
        exerciseFromApiKey(response.exerciseType) ??
        exerciseFromApiKey(response.exercise) ??
        ExerciseId.squat;
    return AnalysisResult(
      id: response.analysisId,
      createdAt: response.createdAt ?? DateTime.now(),
      exercise: exercise,
      score: response.score.clamp(0, 100),
      repetitionCount: response.repetitionCount,
      validReps: response.validReps,
      invalidReps: response.invalidReps,
      confidencePercent: response.confidencePercent,
      durationSeconds: response.durationSeconds,
      minKneeAngle: response.minKneeAngle,
      averageMinKneeAngle: response.averageMinKneeAngle,
      kneeRangeOfMotion: response.kneeRangeOfMotion,
      holdSeconds: response.holdSeconds,
      setGroup: response.setGroup,
      setIndex: response.setIndex,
      issueCodes: response.errors.map(canonicalIssueCode).toSet().toList(),
      warningCodes: response.warningCodes.toSet().toList(),
      issueReps: exercise.isTimedHold ? const {} : _issueReps(response),
      invalidRepNumbers: exercise.isTimedHold
          ? const []
          : [
              for (final (i, rep) in response.repHistory.indexed)
                if (rep['valid'] == false) _repNumber(rep, i),
            ],
      validRepsWithIssues: exercise.isTimedHold
          ? 0
          : response.repHistory
                .where((rep) => rep['valid'] == true && _hasErrors(rep))
                .length,
      hasPoseTrack: response.hasPoseTrack,
    );
  }

  static int _repNumber(Map<String, dynamic> rep, int index) {
    final number = rep['rep_index'] ?? rep['rep'];
    return number is num ? number.toInt() : index + 1;
  }

  static bool _hasErrors(Map<String, dynamic> rep) {
    final errors = rep['errors'];
    return errors is List && errors.isNotEmpty;
  }

  /// Rep numbers per issue: the server's `issue_reps` when present,
  /// otherwise read from the per-rep history.
  static Map<String, List<int>> _issueReps(BackendAnalysisResponse response) {
    final out = <String, List<int>>{};
    void add(String code, int rep) {
      final reps = out.putIfAbsent(canonicalIssueCode(code), () => <int>[]);
      if (!reps.contains(rep)) reps.add(rep);
    }

    final fromServer = response.details['issue_reps'];
    if (fromServer is Map) {
      for (final MapEntry(key: code, value: reps) in fromServer.entries) {
        if (reps is! List) continue;
        for (final rep in reps) {
          if (rep is num) add(code.toString(), rep.toInt());
        }
      }
      return out;
    }
    for (final (i, rep) in response.repHistory.indexed) {
      final number = rep['rep_index'] ?? rep['rep'];
      final errors = rep['errors'];
      if (errors is! List) continue;
      for (final code in errors) {
        add(code.toString(), number is num ? number.toInt() : i + 1);
      }
    }
    for (final reps in out.values) {
      reps.sort();
    }
    return out;
  }

  factory AnalysisResult.fromPayload(Map<String, dynamic> json) =>
      AnalysisResult.fromBackend(BackendAnalysisResponse.fromJson(json));
}
