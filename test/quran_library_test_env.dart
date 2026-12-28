import 'dart:io' as io;

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:quran_library/quran_library.dart';
import 'package:quran_library/src/service/connectivity_service.dart';
import 'package:quran_library/src/service/internet_connection_controller.dart';

class _TempPathProvider extends PathProviderPlatform {
  _TempPathProvider(this.path);

  final String path;

  @override
  Future<String?> getApplicationDocumentsPath() async => path;

  @override
  Future<String?> getApplicationSupportPath() async => path;

  @override
  Future<String?> getTemporaryPath() async => path;
}

const _playerMethods = 'com.ryanheise.just_audio.methods.';

/// مشغّل بديل: يُبلغ just_audio بالجاهزية بعد التحميل وبالفهرس بعد الانتقال.
void _simulatePlayer(String channel, ByteData? message) {
  final call = const StandardMethodCodec().decodeMethodCall(message);
  final arguments = call.arguments;
  final int? index = switch (call.method) {
    'load' => (arguments as Map)['initialIndex'] as int? ?? 0,
    'seek' => (arguments as Map)['index'] as int?,
    _ => null,
  };
  if (index == null) return;
  _playerId = channel.substring(_playerMethods.length);
  _sendPlayerEvent(ProcessingState.ready, index);
}

late String _playerId;

/// يُبلغ just_audio بأن المقطع الجاري بلغ آخره.
void completePlayback() => _sendPlayerEvent(ProcessingState.completed, 0);

void _sendPlayerEvent(ProcessingState state, int index) {
  final id = _playerId;
  Future<void>(() => TestDefaultBinaryMessengerBinding
          .instance.defaultBinaryMessenger
          .handlePlatformMessage(
        'com.ryanheise.just_audio.events.$id',
        const StandardMethodCodec().encodeSuccessEnvelope(<String, Object?>{
          'processingState': state.index,
          'updateTime': DateTime.now().millisecondsSinceEpoch,
          'updatePosition': 0,
          'bufferedPosition': 0,
          'currentIndex': index,
        }),
        null,
      ));
}

/// يهيّئ المكتبة كاملة في اختبار: مجلد مؤقت بدل مجلد التطبيق، وردّ فارغ من
/// كل إضافة أصلية. يُرجع المجلد المؤقت.
Future<io.Directory> initQuranLibraryForTest() async {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final docs = await io.Directory.systemTemp.createTemp('quran_lib_test_');
  PathProviderPlatform.instance = _TempPathProvider(docs.path);
  binding.defaultBinaryMessenger.allMessagesHandler =
      (channel, handler, message) {
    if (handler != null) return handler(message);
    if (channel.startsWith('flutter/')) {
      return binding.defaultBinaryMessenger.delegate.send(channel, message);
    }
    if (channel.startsWith(_playerMethods)) _simulatePlayer(channel, message);
    // just_audio و audio_service يتوقعان خريطة لا null.
    return SynchronousFuture<ByteData?>(const StandardMethodCodec()
        .encodeSuccessEnvelope(
            channel.startsWith('com.ryanheise.') ? <String, Object?>{} : null));
  };
  // ما يلزم من QuranLibrary.init دون قاعدة بيانات التفسير (sqflite).
  await GetStorage.init();
  Get.put(InternetConnectionService(), permanent: true);
  Get.put(InternetConnectionController(), permanent: true);
  await QuranCtrl.instance.loadQuranDataV3();
  await QuranCtrl.instance.fetchSurahs();
  BookmarksCtrl.instance.initBookmarks();
  TasmeeCtrl.instance;
  // خدمة الصوت الأصلية غائبة في الاختبار، فيُتخطى تجهيزها.
  SurahState.setAudioServiceActive(true);
  return docs;
}

/// يضع في [docs] رواية ورش كأنها نُزّلت: بياناتها الحقيقية وخط صغير مكان خطوط
/// الصفحات، إذ لا يُختبر الرسم.
Future<void> installWarshForTest(io.Directory docs) async {
  final font = io.gzip
      .encode(io.File('assets/fonts/Cairo-Regular.ttf').readAsBytesSync());
  final files = <String, List<int>>{
    'warsh.json.gz': io.File('test/fixtures/warsh.json.gz').readAsBytesSync(),
    for (var i = 1; i <= 50; i++) '${'$i'.padLeft(2, '0')}.ttf.gz': font,
  };
  _install(docs, QuranRecitation.warsh, files);
}

/// يضع في [docs] رواية [r] المرسومة كأنها نُزّلت: بياناتها وثلاث من صفحاتها
/// (1 و3 و106)، وخط صغير مكان خط نصها.
Future<void> installDrawnForTest(io.Directory docs, QuranRecitation r) async {
  List<int> fixture(String name) =>
      io.File('test/fixtures/$name').readAsBytesSync();
  _install(docs, r, {
    '${r.name}.json.gz': fixture('${r.name}.json.gz'),
    '01.ttf.gz': io.gzip
        .encode(io.File('assets/fonts/Cairo-Regular.ttf').readAsBytesSync()),
    'pages01.bin': fixture('${r.name}_pages01.bin'),
    'pages09.bin': fixture('${r.name}_pages09.bin'),
  });
}

void _install(io.Directory docs, QuranRecitation recitation,
    Map<String, List<int>> files) {
  RiwayahFilesService.debugSetFiles(recitation, [
    for (final e in files.entries)
      (
        name: e.key,
        bytes: e.value.length,
        sha256: sha256.convert(e.value).toString(),
      ),
  ]);
  for (final e in files.entries) {
    io.File('${docs.path}/riwayat/${recitation.name}/${e.key}')
      ..createSync(recursive: true)
      ..writeAsBytesSync(e.value);
  }
}

/// يسجّل خطًا من خطوط المكتبة، فبيئة الاختبار لا تحمّل خطوط pubspec.
Future<void> loadPackageFont(String family, String fileName) =>
    (FontLoader('packages/quran_library/$family')
          ..addFont(
              rootBundle.load('packages/quran_library/assets/fonts/$fileName')))
        .load();

/// يرسم [frames] إطارًا مع تشغيل الوقت الحقيقي بينها.
Future<void> pumpFrames(WidgetTester tester, int frames) async {
  for (var i = 0; i < frames; i++) {
    await tester
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 25)));
    await tester.pump(const Duration(milliseconds: 25));
  }
}

/// ينتظر تحقق [condition] مع تشغيل الوقت الحقيقي ورسم الإطارات.
Future<void> pumpUntil(WidgetTester tester, bool Function() condition) async {
  for (var i = 0; i < 200 && !condition(); i++) {
    await tester
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 25)));
    await tester.pump(const Duration(milliseconds: 25));
  }
  expect(condition(), isTrue, reason: 'لم يتحقق الشرط خلال المهلة');
}
