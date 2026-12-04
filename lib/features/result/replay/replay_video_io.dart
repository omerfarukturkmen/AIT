import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

import 'replay_video.dart';

/// Writes the video to the app's temporary folder and plays it from there;
/// the file is deleted when the replay closes.
Future<ReplayVideo> openReplayVideo(Uint8List bytes, String fileName) async {
  final dir = await getTemporaryDirectory();
  final dot = fileName.lastIndexOf('.');
  final extension = dot >= 0 ? fileName.substring(dot) : '.mp4';
  final file = File(
    '${dir.path}/ait_replay_${DateTime.now().microsecondsSinceEpoch}$extension',
  );
  await file.writeAsBytes(bytes, flush: true);
  return ReplayVideo(VideoPlayerController.file(file), () async {
    try {
      await file.delete();
    } catch (_) {
      // The system clears the temporary folder.
    }
  });
}
