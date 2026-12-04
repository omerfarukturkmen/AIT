import 'dart:js_interop';
import 'dart:typed_data';

import 'package:video_player/video_player.dart';
import 'package:web/web.dart' as web;

import 'replay_video.dart';

/// Plays the video from a blob URL; the URL is revoked when the replay
/// closes.
Future<ReplayVideo> openReplayVideo(Uint8List bytes, String fileName) async {
  final blob = web.Blob(
    <JSAny>[bytes.toJS].toJS,
    web.BlobPropertyBag(type: _mimeType(fileName)),
  );
  final url = web.URL.createObjectURL(blob);
  return ReplayVideo(
    VideoPlayerController.networkUrl(Uri.parse(url)),
    () async => web.URL.revokeObjectURL(url),
  );
}

String _mimeType(String fileName) {
  final name = fileName.toLowerCase();
  if (name.endsWith('.webm')) return 'video/webm';
  if (name.endsWith('.mov')) return 'video/quicktime';
  return 'video/mp4';
}
