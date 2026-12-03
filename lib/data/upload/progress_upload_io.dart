import 'dart:typed_data';

import 'package:http/http.dart' as http;

/// Size of the pieces the file is streamed in; progress moves per piece.
const int _chunkSize = 64 * 1024;

/// Multipart POST that reports how much of the body has been sent.
///
/// The body is handed to the socket piece by piece with backpressure, so
/// [onProgress] follows the real network upload (0.0 – 1.0).
Future<http.Response> postMultipartWithProgress({
  required Uri uri,
  required Map<String, String> headers,
  required Map<String, String> fields,
  required String fileField,
  required Uint8List bytes,
  required String fileName,
  void Function(double fraction)? onProgress,
}) async {
  final request = _ProgressMultipartRequest(uri, onProgress)
    ..headers.addAll(headers)
    ..fields.addAll(fields)
    ..files.add(
      http.MultipartFile(
        fileField,
        Stream.fromIterable(_chunks(bytes)),
        bytes.lengthInBytes,
        filename: fileName,
      ),
    );
  return http.Response.fromStream(await request.send());
}

Iterable<List<int>> _chunks(Uint8List bytes) sync* {
  for (var start = 0; start < bytes.lengthInBytes; start += _chunkSize) {
    final end = start + _chunkSize < bytes.lengthInBytes
        ? start + _chunkSize
        : bytes.lengthInBytes;
    yield Uint8List.sublistView(bytes, start, end);
  }
}

class _ProgressMultipartRequest extends http.MultipartRequest {
  _ProgressMultipartRequest(Uri uri, this._onProgress) : super('POST', uri);

  final void Function(double fraction)? _onProgress;

  @override
  http.ByteStream finalize() {
    final body = super.finalize();
    final onProgress = _onProgress;
    final total = contentLength;
    if (onProgress == null || total <= 0) return body;
    var sent = 0;
    return http.ByteStream(
      body.map((chunk) {
        sent += chunk.length;
        onProgress(sent / total);
        return chunk;
      }),
    );
  }
}
