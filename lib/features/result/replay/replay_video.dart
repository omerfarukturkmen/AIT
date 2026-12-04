/// The user's own video, played under the skeleton. It comes from memory
/// (the set just analyzed): a temporary file on Android/iOS, a blob URL in
/// the browser.
library;

import 'package:video_player/video_player.dart';

export 'replay_video_io.dart'
    if (dart.library.js_interop) 'replay_video_web.dart';

/// A player for the video and how to free what it uses.
class ReplayVideo {
  final VideoPlayerController controller;
  final Future<void> Function() _release;

  ReplayVideo(this.controller, this._release);

  Future<void> dispose() async {
    await controller.dispose();
    await _release();
  }
}
