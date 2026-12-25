import 'dart:io' as io show Directory, File;

import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:quran_library/quran.dart';

class _FakePathProvider extends PathProviderPlatform {
  _FakePathProvider(this.docsPath);

  final String docsPath;

  @override
  Future<String?> getApplicationDocumentsPath() async => docsPath;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late io.Directory docs;

  setUp(() async {
    docs = await io.Directory.systemTemp.createTemp('quran_lib_fonts_docs_');
    PathProviderPlatform.instance = _FakePathProvider(docs.path);
    // إعادة ضبط حالة الخدمة الثابتة بين الاختبارات.
    await QuranFontsService.clearCache();
  });

  tearDown(() async {
    await QuranFontsService.clearCache();
    if (await docs.exists()) {
      await docs.delete(recursive: true);
    }
  });

  io.Directory cacheDir() => io.Directory('${docs.path}/quran_fonts_cache');

  Future<void> waitUntilDeleted() async {
    for (var i = 0; i < 200 && cacheDir().existsSync(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
  }

  test('تحميل صفحة لا يكتب شيئًا على القرص', () async {
    await QuranFontsService.ensurePagesLoaded(1, radius: 1);

    expect(QuranFontsService.isPageReady(1), isTrue);
    expect(QuranFontsService.isPageReady(2), isTrue);
    expect(docs.listSync(), isEmpty);
  });

  test('الخطوط المفكوكة من إصدار سابق تُحذف ولا تُقرأ', () async {
    cacheDir().createSync(recursive: true);
    io.File('${cacheDir().path}/cache_version.txt').writeAsStringSync('2');
    io.File('${cacheDir().path}/page1.ttf').writeAsBytesSync([1, 2, 3]);
    final other = io.File('${docs.path}/user_data.txt')..writeAsStringSync('x');

    await QuranFontsService.ensurePagesLoaded(1, radius: 0);
    await waitUntilDeleted();

    expect(QuranFontsService.isPageReady(1), isTrue);
    expect(cacheDir().existsSync(), isFalse);
    expect(other.existsSync(), isTrue, reason: 'لا يُمس غير مجلد الخطوط');
  });
}
