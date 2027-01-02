import 'dart:async';
import 'dart:io';
import '../fork/info.dart';

/// One immutable GitHub release. The existing native importer checks SHA-256
/// before installing any bytes. This class only manages a temporary file.
class ModelDownload {
  static final source = Uri.https(
    'github.com',
    '/${ForkInfo.repository}/releases/download/'
        'model-chickenrice-v2-q5-0/ChickenRice-v2-q5_0.bin',
  );
  static const size = 1080732108;
  static const cacheName = 'twkf-55b4cd1815b1ce09.part';
  final HttpClient _client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 25)
    ..autoUncompress = false;
  bool cancelled = false;

  void cancel() {
    cancelled = true;
    _client.close(force: true);
  }

  Future<void> receive(
    File file,
    void Function(double) progress, {
    Uri? url,
    int length = size,
  }) async {
    const limit = Duration(seconds: 60);
    try {
      int start = await file.exists() ? await file.length() : 0;
      if (start == length) return;
      if (start > length) start = 0;
      if (cancelled) return;
      final request = await _client.getUrl(url ?? source).timeout(limit);
      request.headers.set(HttpHeaders.acceptEncodingHeader, 'identity');
      if (start > 0) {
        request.headers.set(HttpHeaders.rangeHeader, 'bytes=$start-');
      }
      final response = await request.close().timeout(limit);
      if (cancelled) return;
      if (response.statusCode == HttpStatus.ok) {
        // A server can ignore Range and send a complete replacement.
        start = 0;
      } else if (response.statusCode == HttpStatus.partialContent) {
        final range = response.headers.value(HttpHeaders.contentRangeHeader);
        if (range != 'bytes $start-${length - 1}/$length') {
          throw const HttpException('Unexpected resume offset');
        }
      } else {
        throw HttpException('HTTP ${response.statusCode}');
      }
      if (response.contentLength != -1 &&
          response.contentLength != length - start) {
        throw const HttpException('Unexpected model length');
      }
      final output = await file.open(
        mode: start == 0 ? FileMode.write : FileMode.append,
      );
      try {
        if (await output.length() != start) {
          throw const HttpException('Cache changed during request');
        }
        int written = start, last = -1;
        progress(start / length);
        await for (final chunk in response.timeout(limit)) {
          if (cancelled) return;
          if (written + chunk.length > length) {
            throw const HttpException('Model exceeds expected size');
          }
          await output.writeFrom(chunk);
          written += chunk.length;
          final percent = written * 1000 ~/ length;
          if (percent != last) {
            progress(written / length);
            last = percent;
          }
        }
        if (written != length) throw const HttpException('Incomplete download');
      } finally {
        await output.close();
      }
    } finally {
      _client.close(force: true);
    }
  }
}
