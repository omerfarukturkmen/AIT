import 'dart:math';
import 'dart:typed_data';

import '../core/app_exception.dart';
import 'analysis_result_model.dart';

/// Most sets of one exercise analyzed together.
const int maxSetsPerAnalysis = 3;

/// One recorded or picked video: a single set of the chosen exercise.
class SetVideo {
  final Uint8List bytes;
  final String fileName;

  const SetVideo({required this.bytes, required this.fileName});
}

/// What happened to one set: its result, or why it could not be analyzed.
class SetOutcome {
  /// 1-based set number.
  final int index;
  final AnalysisResult? result;
  final AppException? error;

  const SetOutcome({required this.index, this.result, this.error});
}

/// Random id the server stores on every set of one upload (36 characters,
/// UUID-shaped), so the sets can be shown together later.
String newSetGroupId([Random? random]) {
  final rng = random ?? Random.secure();
  final hex = List.generate(
    32,
    (_) => rng.nextInt(16).toRadixString(16),
  ).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}
