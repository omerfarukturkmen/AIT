import 'dart:typed_data';

/// The browser cannot re-encode the video here: it is sent as it is.
Future<Uint8List?> shrinkVideo(
  String path, {
  void Function(double fraction)? onProgress,
}) async => null;
