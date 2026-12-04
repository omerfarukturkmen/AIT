import 'analysis_result_model.dart';

/// Totals over the sets of one exercise analyzed together.
class SessionSummary {
  /// Results ordered by set number.
  final List<AnalysisResult> results;

  SessionSummary(Iterable<AnalysisResult> results)
    : results = [...results]
        ..sort((a, b) => (a.setIndex ?? 0).compareTo(b.setIndex ?? 0));

  List<AnalysisResult> get scored => results.where((r) => r.isScored).toList();

  bool get isScored => scored.isNotEmpty;

  /// Mean form score of the scored sets (unscored sets would drag it to 0).
  int get averageScore {
    final s = scored;
    if (s.isEmpty) return 0;
    return (s.fold<int>(0, (sum, r) => sum + r.score) / s.length).round();
  }

  int get totalReps => results.fold(0, (sum, r) => sum + r.repetitionCount);

  int get totalHoldSeconds =>
      results.fold(0, (sum, r) => sum + r.holdSecondsRounded);

  /// The last scored set is clearly worse than the first: form dropped as
  /// the user got tired.
  bool get formDropped {
    final s = scored;
    return s.length >= 2 && s.last.score <= s.first.score - fatigueDrop;
  }

  static const int fatigueDrop = 10;
}
