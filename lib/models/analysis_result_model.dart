import '../data/exercise_catalog.dart';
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

  /// Analyzer codes such as `insufficient_depth` or `elbows_flared`.
  final List<String> issueCodes;

  /// Recording-quality warnings such as `low_frame_rate`.
  final List<String> warningCodes;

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
    required this.issueCodes,
    this.warningCodes = const [],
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
    return AnalysisResult(
      id: response.analysisId,
      createdAt: response.createdAt ?? DateTime.now(),
      exercise:
          exerciseFromApiKey(response.exerciseType) ??
          exerciseFromApiKey(response.exercise) ??
          ExerciseId.squat,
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
      issueCodes: response.errors.toSet().toList(),
      warningCodes: response.warningCodes.toSet().toList(),
    );
  }

  factory AnalysisResult.fromPayload(Map<String, dynamic> json) =>
      AnalysisResult.fromBackend(BackendAnalysisResponse.fromJson(json));
}
