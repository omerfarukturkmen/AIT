import 'package:flutter/material.dart';

import '../../data/exercise_catalog.dart';
import 'set_collector_page.dart';
import 'record_page.dart';

/// Entry points for a new analysis: pick one to three set videos, or record
/// them one after another.
abstract final class StartAnalysis {
  /// Opens "Your sets", where a video is added to each set (up to three).
  static Future<void> fromGallery(BuildContext context, ExerciseId exercise) {
    return Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => SetCollectorPage(exercise: exercise)),
    );
  }

  static Future<void> withCamera(BuildContext context, ExerciseId exercise) {
    return Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => RecordPage(exercise: exercise)));
  }
}
