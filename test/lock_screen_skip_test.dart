import 'dart:async';
import 'dart:io' as io;

import 'package:audio_session/audio_session.dart'
    show AudioInterruptionEvent, AudioInterruptionType;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preload_page_view/preload_page_view.dart' show PreloadPageView;
import 'package:quran_library/quran_library.dart';
import 'package:quran_library/src/service/connectivity_service.dart';
import 'package:quran_library/src/service/internet_connection_controller.dart';

import 'quran_library_test_env.dart';

/// زرا التالي والسابق في شاشة القفل: بين الآيات أثناء تلاوتها، وبين السور في
/// وضع السور.
void main() {
  late AudioCtrl audio;
  late AudioHandler handler;
  late BuildContext context;

  // سورة النبأ: 40 آية على صفحتين.
  late List<AyahModel> ayahs;
  late int lastOfPage;
  late io.Directory docs;

  // المشغّل ومعالج شاشة القفل مفردان ثابتان، ومستقبلاتهما مرتبطة بزمن الاختبار
  // الذي أنشأها؛ لذا تجري السيناريوهات كلها متتابعة في اختبار واحد.
  final scenarios = <String, Future<void> Function(WidgetTester)>{};
  void scenario(String name, Future<void> Function(WidgetTester) body) =>
      scenarios[name] = body;

  /// ملفات صوت لآيات [ayahs]، فالاختبار بلا شبكة.
  void createAyahFiles() {
    for (final ayah in ayahs) {
      audio.state.currentAyahUniqueNumber.value = ayah.ayahUQNumber;
      io.File('${docs.path}/${audio.currentAyahFileName}')
        ..createSync(recursive: true)
        ..writeAsBytesSync(List.filled(4096, 1));
    }
  }

  setUpAll(() async {
    docs = await initQuranLibraryForTest();
    audio = AudioCtrl.instance;
    handler = AudioHandler.instance;
    ayahs = QuranCtrl.instance.surahs[77].ayahs;
    lastOfPage = ayahs.lastIndexWhere((a) => a.page == ayahs.first.page);
    createAyahFiles();
  });

  Future<void> pumpMushaf(WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(builder: (c) {
          context = c;
          return PreloadPageView.builder(
            controller: QuranCtrl.instance.quranPagesController,
            itemCount: 604,
            itemBuilder: (_, __) => const SizedBox.expand(),
          );
        }),
      ),
    ));
  }

  /// عنوان الآية في شاشة القفل: نصها في حفص، وموضعها في غيره لأن خطوط النظام
  /// لا ترسم بعض رموز ضبطه.
  String titleOf(int index) => QuranCtrl.instance.isHafs
      ? ayahs[index].text
      : '${ayahs[index].arabicName} - ${ayahs[index].ayahNumber}';

  /// يشغّل الآية ذات الفهرس [index] في السورة وينتظر وصولها إلى شاشة القفل.
  Future<void> play(WidgetTester tester, int index,
      {required bool single}) async {
    QuranCtrl.instance.quranPagesController.jumpToPage(ayahs[index].page - 1);
    unawaited(audio.playAyah(context, ayahs[index].ayahUQNumber,
        playSingleAyah: single));
    await pumpUntil(
        tester,
        () =>
            handler.mediaItem.value?.title == titleOf(index) &&
            audio.state.audioPlayer.playing);
    await pumpFrames(tester, 5);
  }

  /// العنوان والتظليل وصفحة المصحف كلها على الآية ذات الفهرس [index].
  Future<void> expectAyah(WidgetTester tester, int index) async {
    await pumpUntil(
        tester, () => handler.mediaItem.value?.title == titleOf(index));
    await pumpFrames(tester, 5);
    await tester.pump(const Duration(seconds: 1));
    final uq = ayahs[index].ayahUQNumber;
    expect(handler.mediaItem.value!.title, titleOf(index));
    expect(audio.state.currentAyahUniqueNumber.value, uq);
    expect(QuranCtrl.instance.selectedAyahsByUnequeNumber, [uq]);
    expect(QuranCtrl.instance.quranPagesController.page!.round() + 1,
        ayahs[index].page);
  }

  Future<void> finish(WidgetTester tester) async {
    unawaited(audio.state.stopAllAudio());
    await pumpFrames(tester, 5);
    // تنبيهات SnackBar ومؤقتاتها.
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }

  for (final single in [true, false]) {
    final mode = single ? 'آية مفردة' : 'تلاوة متتابعة';

    scenario('$mode: التالي والسابق ينقلان بين الآيات والصفحات',
        (tester) async {
      await pumpMushaf(tester);
      await play(tester, lastOfPage - 1, single: single);
      unawaited(handler.skipToNext());
      await expectAyah(tester, lastOfPage);
      unawaited(handler.skipToNext());
      await expectAyah(tester, lastOfPage + 1);
      unawaited(handler.skipToPrevious());
      await expectAyah(tester, lastOfPage);
      await finish(tester);
    });

    scenario('$mode: السابق يعمل عند أول آية بدأ منها التشغيل', (tester) async {
      await pumpMushaf(tester);
      await play(tester, 5, single: single);
      unawaited(handler.skipToPrevious());
      await expectAyah(tester, 4);
      expect(audio.state.audioPlayer.playing, isTrue);
      unawaited(handler.skipToNext());
      await expectAyah(tester, 5);
      await finish(tester);
    });

    scenario('$mode: لا انتقال قبل أول السورة ولا بعد آخرها', (tester) async {
      await pumpMushaf(tester);
      await play(tester, 0, single: single);
      unawaited(handler.skipToPrevious());
      await pumpFrames(tester, 10);
      await expectAyah(tester, 0);

      await play(tester, ayahs.length - 1, single: single);
      unawaited(handler.skipToNext());
      await pumpFrames(tester, 10);
      await expectAyah(tester, ayahs.length - 1);
      await finish(tester);
    });

    scenario('$mode: ينتقل والتطبيق في الخلفية دون انتظار حركة الصفحة',
        (tester) async {
      await pumpMushaf(tester);
      await play(tester, lastOfPage, single: single);
      for (final s in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(s);
      }
      unawaited(handler.skipToNext());
      // لا تُرسم إطارات في هذه الحالة، فالوقت وحده يتقدم.
      await pumpFrames(tester, 40);
      final next = ayahs[lastOfPage + 1];
      expect(handler.mediaItem.value!.title, next.text);
      expect(
          QuranCtrl.instance.selectedAyahsByUnequeNumber, [next.ayahUQNumber]);
      expect(QuranCtrl.instance.quranPagesController.page, next.page - 1);
      for (final s in [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(s);
      }
      await finish(tester);
    });

    scenario('$mode: تصفّح صفحة أخرى لا يغيّر نقطة الانتقال', (tester) async {
      await pumpMushaf(tester);
      await play(tester, 5, single: single);
      audio.getAyahUQNumber(0); // ما يحدث عند تصفّح الصفحة الأولى.
      expect(audio.state.currentAyahUniqueNumber.value, 1);
      unawaited(handler.skipToNext());
      await expectAyah(tester, 6);
      await finish(tester);
    });
  }

  scenario('الانتقال إلى صفحة الآية الجارية لا يعيدها إلى أول الصفحة',
      (tester) async {
    final uq = ayahs[lastOfPage].ayahUQNumber;
    audio.state.currentAyahUniqueNumber.value = uq;
    audio.getAyahUQNumber(ayahs[lastOfPage].page - 1);
    expect(audio.state.currentAyahUniqueNumber.value, uq);
  });

  scenario('وضع السور: التالي والسابق بين السور كما كانا', (tester) async {
    await pumpMushaf(tester);
    String surahName(int number) =>
        QuranCtrl.instance.surahs[number - 1].arabicName;
    Future<void> expectSurah(int number) async {
      await pumpUntil(
          tester, () => handler.mediaItem.value?.title == surahName(number));
      await pumpFrames(tester, 5);
      expect(handler.mediaItem.value!.title, surahName(number));
      expect(audio.state.currentAudioListSurahNum.value, number);
    }

    // بعد تلاوة آيات، كي لا يبقى أثر لوضعها.
    await play(tester, 5, single: false);
    audio.state.selectedSurahIndex.value = 112;
    unawaited(audio.changeAudioSource());
    await expectSurah(113);
    unawaited(handler.skipToNext());
    await expectSurah(114);
    unawaited(handler.skipToNext());
    await expectSurah(114);
    unawaited(handler.skipToPrevious());
    await expectSurah(113);

    audio.state.selectedSurahIndex.value = 0;
    unawaited(audio.changeAudioSource());
    await expectSurah(1);
    unawaited(handler.skipToPrevious());
    await expectSurah(1);
    await finish(tester);
  });

  scenario('السورة التالية تبدأ دون أن يرى أندرويد التلاوة متوقفة',
      (tester) async {
    await pumpMushaf(tester);
    bool isPlaying(int surah) =>
        handler.mediaItem.value?.title ==
            QuranCtrl.instance.surahs[surah - 1].arabicName &&
        audio.state.audioPlayer.playing &&
        audio.state.audioPlayer.processingState == ProcessingState.ready;

    final connection = InternetConnectionController.instance.connectionStatus;
    connection.value = ConnectivityStatus.connected;
    unawaited(audio.playSurah(context: context, surahNumber: 113));
    await pumpUntil(tester, () => isPlaying(113));
    await pumpFrames(tester, 5);

    // توقف الحالة لحظةً يُنهي خدمة الصوت، ولا تعود والتطبيق في الخلفية.
    final states = <PlaybackState>[];
    final subscription = handler.playbackState.skip(1).listen(states.add);
    completePlayback();
    await pumpUntil(tester, () => isPlaying(114));
    await pumpFrames(tester, 5);
    expect(states, isNotEmpty);
    expect(states.where((s) => !s.playing), isEmpty);
    expect(states.map((s) => s.processingState),
        isNot(contains(AudioProcessingState.idle)));

    // وبعد آخر سورة تنتهي الخدمة وإشعارها.
    await tester
        .runAsync(() => Future<void>.delayed(const Duration(seconds: 1)));
    completePlayback();
    await pumpUntil(tester, () => !handler.playbackState.value.playing);
    await pumpUntil(
        tester,
        () =>
            handler.playbackState.value.processingState ==
            AudioProcessingState.idle);
    unawaited(subscription.cancel());
    connection.value = ConnectivityStatus.disconnected;
    await finish(tester);
  });

  scenario('المكالمة لا تُخرج خدمة الصوت من المقدمة', (tester) async {
    await pumpMushaf(tester);
    await play(tester, 5, single: false);
    // كما في التطبيق بعد تجهيز الخدمة الأصلية.
    audio.state.audioServiceInitialized.value = true;
    final player = audio.state.audioPlayer;
    PlaybackState state() => handler.playbackState.value;
    void call({required bool begin}) => unawaited(handler.onInterruption(
        AudioInterruptionEvent(begin, AudioInterruptionType.pause)));

    // خبر التوقف يسبق خبر المكالمة التي سببته، وكذلك الاستئناف قد يتأخر عنها.
    final states = <PlaybackState>[];
    final subscription = handler.playbackState.skip(1).listen(states.add);
    unawaited(player.pause());
    call(begin: true);
    await pumpFrames(tester, 5);
    expect(player.playing, isFalse);
    expect(state().processingState, AudioProcessingState.buffering);
    call(begin: false);
    unawaited(player.play());
    await pumpFrames(tester, 5);
    expect(states, isNotEmpty);
    expect(states.where((s) => !s.playing), isEmpty);
    expect(state().processingState, AudioProcessingState.ready);
    unawaited(subscription.cancel());

    // الإيقاف أثناء المكالمة إيقاف، ولا يعود بعدها.
    unawaited(player.pause());
    call(begin: true);
    await pumpFrames(tester, 5);
    expect(state().playing, isTrue);
    unawaited(handler.pause());
    await pumpFrames(tester, 5);
    expect(state().playing, isFalse);
    call(begin: false);
    await pumpFrames(tester, 5);
    expect(state().playing, isFalse);
    audio.state.audioServiceInitialized.value = false;
    await finish(tester);
  });

  scenario('playSurah تشغّل السورة المطلوبة لا المحددة في القائمة',
      (tester) async {
    await pumpMushaf(tester);
    Future<void> expectPlaying(int surah) async {
      final name = QuranCtrl.instance.surahs[surah - 1].arabicName;
      await pumpUntil(
          tester,
          () =>
              handler.mediaItem.value?.title == name &&
              audio.state.audioPlayer.playing);
      await pumpFrames(tester, 5);
      expect(audio.state.currentAudioListSurahNum.value, surah);
      expect(audio.state.selectedSurahIndex.value, surah - 1);
    }

    // تسجيل السورة على الشبكة؛ المشغّل البديل لا يطلبه فعلًا.
    final connection = InternetConnectionController.instance.connectionStatus;
    connection.value = ConnectivityStatus.connected;
    audio.state.selectedSurahIndex.value = 0;
    unawaited(audio.playSurah(context: context, surahNumber: 112));
    await expectPlaying(112);
    connection.value = ConnectivityStatus.disconnected;

    // آية متوقفة مؤقتًا لا تُستأنف حين تُطلب السورة نفسها.
    await play(tester, 5, single: false);
    unawaited(audio.pausePlayer());
    await pumpUntil(tester, () => !audio.state.audioPlayer.playing);
    connection.value = ConnectivityStatus.connected;
    unawaited(audio.playSurah(context: context, surahNumber: 112));
    await expectPlaying(112);
    connection.value = ConnectivityStatus.disconnected;
    await finish(tester);
  });

  // الأخير: يبدّل بيانات المصحف كلها إلى رواية ورش.
  scenario('تبديل الرواية أثناء التلاوة ينسى رقم الآية القديم', (tester) async {
    await pumpMushaf(tester);
    await play(tester, 5, single: false);
    expect(audio.state.loadedAyahUq, ayahs[5].ayahUQNumber);

    await tester.runAsync(() async {
      await installWarshForTest(docs);
      await QuranCtrl.instance.selectRecitation(QuranRecitation.warsh);
    });
    expect(QuranCtrl.instance.currentRecitation, QuranRecitation.warsh);
    // رقم آية حفص يدل في ورش على آية أخرى، فلا يجوز أن يبدأ منه الزران.
    expect(audio.state.loadedAyahUq, isNull);
    await pumpUntil(tester, () => !audio.state.audioPlayer.playing);
    await pumpFrames(tester, 20);
    expect(audio.state.loadedAyahUq, isNull);

    // والتلاوة بورش بعده تنتقل بين آيات ورش.
    ayahs = QuranCtrl.instance.surahs[77].ayahs;
    createAyahFiles();
    await play(tester, 5, single: false);
    unawaited(handler.skipToNext());
    await expectAyah(tester, 6);
    unawaited(handler.skipToPrevious());
    await expectAyah(tester, 5);
    await finish(tester);
  });

  testWidgets('أزرار التنقل في شاشة القفل', (tester) async {
    for (final MapEntry(key: name, value: body) in scenarios.entries) {
      printOnFailure('سيناريو: $name');
      await body(tester);
    }
    expect(scenarios, hasLength(16));
  });
}
