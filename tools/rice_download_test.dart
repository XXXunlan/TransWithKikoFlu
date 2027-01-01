import 'dart:io';
import '../lib/src/rice/model_download.dart';

Future<void> main() async {
  final root = await Directory.systemTemp.createTemp('rice-download-');
  final file = File('${root.path}/test.part');
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  final base = Uri.parse('http://127.0.0.1:${server.port}/');
  var hits = 0;
  server.listen((request) async {
    hits++;
    final response = request.response;
    final range = request.headers.value('range');
    if (request.uri.path == '/redirect') {
      await response.redirect(base.resolve('/range'));
      return;
    }
    if (request.uri.path == '/range' || request.uri.path == '/bad') {
      assert(range == 'bytes=2-');
      response.statusCode = 206;
      response.headers.set(
        'Content-Range',
        request.uri.path == '/bad' ? 'bytes 1-4/5' : 'bytes 2-4/5',
      );
      response.add([3, 4, 5]);
    } else if (request.uri.path == '/short') {
      response.add([1, 2, 3]);
    } else {
      response.add([1, 2, 3, 4, 5]);
    }
    await response.close();
  });
  Future<void> get(String route) async {
    final transfer = ModelDownload();
    await transfer.receive(
      file,
      (p) {
        assert(p >= 0 && p <= 1);
      },
      url: base.resolve(route),
      length: 5,
    );
  }

  try {
    await get('/full');
    assert((await file.readAsBytes()).join() == '12345');
    await get('/full');
    assert(hits == 1);
    for (final route in ['/redirect', '/range', '/full']) {
      await file.writeAsBytes([1, 2]);
      await get(route);
      assert((await file.readAsBytes()).join() == '12345');
    }
    for (final route in ['/bad', '/short']) {
      await file.writeAsBytes([1, 2]);
      bool rejected = false;
      try {
        await get(route);
      } on HttpException {
        rejected = true;
      }
      assert(rejected);
    }
    final cancelled = ModelDownload()..cancel();
    final before = hits;
    await cancelled.receive(file, (_) {}, url: base, length: 5);
    assert(before == hits);
    print(
      'Verified redirect, resume, restart, completion, cancellation and malformed responses.',
    );
  } finally {
    await server.close(force: true);
    await root.delete(recursive: true);
  }
}
