import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:web/web.dart' as web;

/// Multipart POST that reports how much of the body has been sent.
///
/// package:http's browser client buffers the whole body before sending and
/// has no upload events, so the web build uses XMLHttpRequest directly.
Future<http.Response> postMultipartWithProgress({
  required Uri uri,
  required Map<String, String> headers,
  required Map<String, String> fields,
  required String fileField,
  required Uint8List bytes,
  required String fileName,
  void Function(double fraction)? onProgress,
}) {
  final completer = Completer<http.Response>();

  final form = web.FormData();
  fields.forEach((name, value) => form.append(name, value.toJS));
  form.append(fileField, web.Blob(<JSAny>[bytes.toJS].toJS), fileName);

  final xhr = web.XMLHttpRequest()..open('POST', uri.toString());
  headers.forEach((name, value) => xhr.setRequestHeader(name, value));

  if (onProgress != null) {
    xhr.upload.onprogress = (web.ProgressEvent event) {
      if (event.lengthComputable && event.total > 0) {
        onProgress(event.loaded / event.total);
      }
    }.toJS;
  }
  xhr.onload = (web.Event _) {
    if (completer.isCompleted) return;
    completer.complete(
      http.Response.bytes(utf8.encode(xhr.responseText), xhr.status),
    );
  }.toJS;
  void fail(web.Event _) {
    if (!completer.isCompleted) {
      completer.completeError(http.ClientException('Upload failed', uri));
    }
  }

  xhr.onerror = fail.toJS;
  xhr.onabort = fail.toJS;
  xhr.ontimeout = fail.toJS;

  xhr.send(form);
  return completer.future;
}
