import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../app.dart';
import '../../data/exercise_catalog.dart';
import '../../models/set_video.dart';
import 'analysis_progress_page.dart';
import 'record_page.dart';

/// Entry points for a new analysis: pick one to three set videos, or record
/// them one after another.
abstract final class StartAnalysis {
  static const _maxBytes = 200 * 1024 * 1024;

  static Future<void> fromGallery(
    BuildContext context,
    ExerciseId exercise,
  ) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    var picked = await ImagePicker().pickMultiVideo(limit: maxSetsPerAnalysis);
    if (picked.isEmpty) return;
    if (picked.length > maxSetsPerAnalysis) {
      // Some platforms ignore the limit: keep the first sets.
      picked = picked.take(maxSetsPerAnalysis).toList();
      messenger.showSnackBar(SnackBar(content: Text(l10n.uploadMaxSets)));
    }

    final videos = <SetVideo>[];
    for (final video in picked) {
      final bytes = await video.readAsBytes();
      if (bytes.lengthInBytes > _maxBytes) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.errorTooLarge)));
        return;
      }
      videos.add(
        SetVideo(
          bytes: bytes,
          fileName: video.name.isNotEmpty ? video.name : 'video.mp4',
        ),
      );
    }
    await navigator.push(
      MaterialPageRoute(
        builder: (_) =>
            AnalysisProgressPage(exercise: exercise, videos: videos),
      ),
    );
  }

  static Future<void> withCamera(BuildContext context, ExerciseId exercise) {
    return Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => RecordPage(exercise: exercise)));
  }
}
