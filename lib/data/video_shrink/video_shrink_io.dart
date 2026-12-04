import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:video_compress/video_compress.dart';

/// Longest side the analysis needs. Phones film at 1080p or 4K; the
/// server only looks at a small copy of every frame, so 720p gives the
/// same result with a file 10–50 times smaller.
const int _targetLongSide = 1280;

/// A short clip takes a few seconds; past this the original is sent.
const Duration _timeout = Duration(minutes: 3);

/// Re-encodes the video at [path] to 720p (30 fps, the rate the server
/// analyzes at) on Android/iOS and returns the copy's bytes.
///
/// Returns null when the original should be sent as it is: another
/// platform, a video that is already 720p or smaller, a copy that is not
/// smaller, or any failure. [onProgress] gets the done share (0.0 – 1.0).
/// The user's original video is never changed.
Future<Uint8List?> shrinkVideo(
  String path, {
  void Function(double fraction)? onProgress,
}) async {
  if (!Platform.isAndroid && !Platform.isIOS) return null;
  if (VideoCompress.isCompressing) return null;

  Subscription? progress;
  File? copy;
  try {
    final originalBytes = await File(path).length();
    if (await _isSmallEnough(path)) return null;

    if (onProgress != null) {
      progress = VideoCompress.compressProgress$.subscribe(
        (percent) => onProgress((percent / 100).clamp(0.0, 1.0)),
      );
    }
    final info = await VideoCompress.compressVideo(
      path,
      quality: VideoQuality.Res1280x720Quality,
    ).timeout(_timeout);
    final outPath = info?.path;
    if (info == null || info.isCancel == true || outPath == null) return null;

    copy = File(outPath);
    final bytes = await copy.readAsBytes();
    if (bytes.isEmpty || bytes.lengthInBytes >= originalBytes) return null;
    return bytes;
  } on TimeoutException {
    VideoCompress.cancelCompression().ignore();
    return null;
  } catch (_) {
    // Any problem: the original video is uploaded instead.
    return null;
  } finally {
    progress?.unsubscribe();
    try {
      await copy?.delete();
    } catch (_) {
      // The copy sits in the app's cache; the system clears it.
    }
  }
}

/// Length of the video at [path] on Android/iOS; null when unknown (the
/// server checks the length again).
Future<Duration?> videoDuration(String path) async {
  if (!Platform.isAndroid && !Platform.isIOS) return null;
  try {
    final millis = (await VideoCompress.getMediaInfo(path)).duration;
    if (millis == null || millis <= 0) return null;
    return Duration(milliseconds: millis.round());
  } catch (_) {
    return null;
  }
}

/// True when the video is already 720p or smaller. Unknown size: false,
/// so the video is shrunk.
Future<bool> _isSmallEnough(String path) async {
  try {
    final info = await VideoCompress.getMediaInfo(path);
    final width = info.width ?? 0;
    final height = info.height ?? 0;
    return width > 0 &&
        height > 0 &&
        math.max(width, height) <= _targetLongSide;
  } catch (_) {
    return false;
  }
}
