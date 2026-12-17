import 'dart:async';
import 'dart:io' as io;

import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_library/src/audio/data/audio_file_fetcher.dart';

void main() {
  late io.Directory temp;

  setUp(() async {
    temp = await io.Directory.systemTemp.createTemp('quran_lib_fetch_test_');
  });

  tearDown(() async {
    if (await temp.exists()) await temp.delete(recursive: true);
  });

  /// خادم محلي يستدعي [handler] لكل طلب. / Local server calling [handler].
  Future<String> serve(
      Future<void> Function(io.HttpResponse response) handler) async {
    final server = await io.HttpServer.bind(io.InternetAddress.loopbackIPv4, 0);
    server.listen((request) => handler(request.response));
    addTearDown(() => server.close(force: true));
    return 'http://127.0.0.1:${server.port}/ayah.mp3';
  }

  List<String> filesIn(io.Directory dir) => dir
      .listSync(recursive: true)
      .whereType<io.File>()
      .map((f) => f.path.substring(dir.path.length + 1))
      .toList()
    ..sort();

  test('ينقل التنزيل المكتمل إلى المسار النهائي ولا يترك ملفًا مؤقتًا',
      () async {
    final bytes = List<int>.generate(2048, (i) => i % 256);
    final url = await serve((r) async {
      r.contentLength = bytes.length;
      r.add(bytes);
      await r.close();
    });
    final path = '${temp.path}/reader/001001.mp3';

    expect(await AudioFileFetcher.fetch(url, path), isTrue);
    expect(await io.File(path).readAsBytes(), bytes);
    expect(filesIn(temp), ['reader/001001.mp3']);
  });

  test('يستبدل ملفًا قديمًا موجودًا في المسار نفسه', () async {
    final url = await serve((r) async {
      r.add([1, 2, 3]);
      await r.close();
    });
    final path = '${temp.path}/001001.mp3';
    await io.File(path).writeAsBytes([9, 9, 9, 9, 9]);

    expect(await AudioFileFetcher.fetch(url, path), isTrue);
    expect(await io.File(path).readAsBytes(), [1, 2, 3]);
  });

  test('الاتصال المقطوع قبل اكتمال البيانات لا يترك ملفًا مبتورًا', () async {
    // خادم خام يعلن 10000 بايت ويرسل 100 فقط ثم يغلق الاتصال.
    final server =
        await io.ServerSocket.bind(io.InternetAddress.loopbackIPv4, 0);
    addTearDown(server.close);
    server.listen((socket) async {
      await socket.first; // الطلب
      socket.add('HTTP/1.1 200 OK\r\nContent-Type: audio/mpeg\r\n'
              'Content-Length: 10000\r\n\r\n'
          .codeUnits);
      socket.add(List<int>.filled(100, 7));
      await socket.flush();
      socket.destroy();
    });
    final url = 'http://127.0.0.1:${server.port}/ayah.mp3';
    final path = '${temp.path}/001001.mp3';

    expect(await AudioFileFetcher.fetch(url, path), isFalse);
    expect(filesIn(temp), isEmpty);
  });

  test('استجابة فارغة لا تُعتبر تنزيلًا صالحًا', () async {
    final url = await serve((r) async {
      r.contentLength = 0;
      await r.close();
    });
    final path = '${temp.path}/001001.mp3';

    expect(await AudioFileFetcher.fetch(url, path), isFalse);
    expect(filesIn(temp), isEmpty);
  });

  test('خطأ HTTP مثل 404 يعيد false دون إنشاء ملف', () async {
    final url = await serve((r) async {
      r.statusCode = 404;
      r.write('not found');
      await r.close();
    });
    final path = '${temp.path}/001001.mp3';

    expect(await AudioFileFetcher.fetch(url, path), isFalse);
    expect(filesIn(temp), isEmpty);
  });

  test('الإلغاء أثناء التنزيل يحذف الملف المؤقت ذا اللاحقة المخصّصة', () async {
    final firstChunkSent = Completer<void>();
    final url = await serve((r) async {
      r.contentLength = 100000;
      r.add(List<int>.filled(1000, 1));
      await r.flush();
      firstChunkSent.complete();
      // لا يكمل الإرسال: ينتظر حتى يلغي العميل.
      await Future<void>.delayed(const Duration(seconds: 5));
    });
    final path = '${temp.path}/001001.mp3';
    final token = CancelToken();

    final result = AudioFileFetcher.fetch(url, path,
        cancelToken: token, tempSuffix: '.cache.part');
    await firstChunkSent.future;
    await Future<void>.delayed(const Duration(milliseconds: 50));
    token.cancel();

    expect(await result, isFalse);
    expect(filesIn(temp), isEmpty);
  });

  test('hasContent يرفض الملفات الفارغة وغير الموجودة', () async {
    final empty = io.File('${temp.path}/empty.mp3')..createSync();
    final full = io.File('${temp.path}/full.mp3')..writeAsBytesSync([1]);

    expect(await AudioFileFetcher.hasContent(empty.path), isFalse);
    expect(await AudioFileFetcher.hasContent('${temp.path}/none.mp3'), isFalse);
    expect(await AudioFileFetcher.hasContent(full.path), isTrue);
  });
}
