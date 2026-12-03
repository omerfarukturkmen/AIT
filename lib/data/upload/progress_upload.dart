/// Multipart upload with progress: XMLHttpRequest on the web, a streamed
/// package:http request on Android/iOS/desktop.
library;

export 'progress_upload_io.dart'
    if (dart.library.js_interop) 'progress_upload_web.dart';
