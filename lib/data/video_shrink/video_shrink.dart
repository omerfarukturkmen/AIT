/// Prepares a picked video before it is uploaded: reads its length, and on
/// Android/iOS shrinks it to 720p (elsewhere it is sent as it is).
library;

export 'video_shrink_io.dart'
    if (dart.library.js_interop) 'video_shrink_web.dart';

/// Phone and server round lengths a little differently; a video stopped
/// right at the limit still passes.
const Duration videoDurationGrace = Duration(seconds: 2);

/// True when [duration] is over [limit] (with [videoDurationGrace]).
bool isVideoTooLong(Duration duration, Duration limit) =>
    duration > limit + videoDurationGrace;

/// "1:30", "4:12": minutes and seconds.
String formatMinutes(Duration duration) {
  final seconds = (duration.inMilliseconds / 1000).round();
  return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}

/// Name for the shrunk copy: the original name with an .mp4 extension,
/// since the copy is always an MP4 file.
String shrunkFileName(String original) {
  final dot = original.lastIndexOf('.');
  final base = dot > 0 ? original.substring(0, dot) : original;
  return '${base.isEmpty ? 'video' : base}.mp4';
}
