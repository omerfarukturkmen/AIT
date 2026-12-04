import 'dart:typed_data';

import 'package:video_player/video_player.dart';

/// Length of the picked video ([path] is its blob URL), read by the
/// browser's video element; null when unknown (the server checks again).
Future<Duration?> videoDuration(String path) async {
  final controller = VideoPlayerController.networkUrl(Uri.parse(path));
  try {
    await controller.initialize().timeout(const Duration(seconds: 15));
    final duration = controller.value.duration;
    return duration > Duration.zero ? duration : null;
  } catch (_) {
    return null;
  } finally {
    await controller.dispose();
  }
}

/// The browser cannot re-encode the video here: it is sent as it is.
Future<Uint8List?> shrinkVideo(
  String path, {
  void Function(double fraction)? onProgress,
}) async => null;
