/// Shrinks a picked video to 720p before it is uploaded: on Android/iOS the
/// phone re-encodes it, elsewhere (web, desktop) it is sent as it is.
library;

export 'video_shrink_io.dart'
    if (dart.library.js_interop) 'video_shrink_web.dart';

/// Name for the shrunk copy: the original name with an .mp4 extension,
/// since the copy is always an MP4 file.
String shrunkFileName(String original) {
  final dot = original.lastIndexOf('.');
  final base = dot > 0 ? original.substring(0, dot) : original;
  return '${base.isEmpty ? 'video' : base}.mp4';
}
