// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_library/quran_library.dart';

import 'quran_library_test_env.dart';

void main() {
  testWidgets('شاشة السورة تحمّل خطوط الصفحات القريبة وحدها', (tester) async {
    await tester.runAsync(() async {
      await initQuranLibraryForTest();
      await loadPackageFont('surah-name-v4', 'surah-name-v4.ttf');
    });
    tester.view.physicalSize = const Size(828, 1792);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => SurahDisplayScreen(
          parentContext: context,
          surahNumber: 2,
          appLanguageCode: 'ar',
          isShowAudioSlider: false,
          useDefaultAppBar: false,
        ),
      ),
    ));
    final surah = SurahCtrl.instance;
    await pumpUntil(tester, () => QuranFontsService.isPageReady(2));
    // أي تحميل يتجاوز الصفحات القريبة يتقدم مع كل إطار.
    await pumpFrames(tester, 40);

    // الصفحة 2 بنصف قطر 10: من 1 إلى 12.
    expect(QuranFontsService.loadedCount, 12);

    // صفحة أبعد داخل السورة تُحمّل خطها عند بلوغها وتُرسم.
    final farPage = surah.getRealQuranPageNumber(40);
    expect(QuranFontsService.isPageReady(farPage), isFalse);
    surah.pageController.jumpToPage(40);
    await tester.pump();
    await pumpUntil(tester, () => QuranFontsService.isPageReady(farPage));
    await pumpUntil(
        tester, () => find.byType(QpcV4RichTextLine).evaluate().isNotEmpty);
    await pumpFrames(tester, 20);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(QuranFontsService.loadedCount, 12 + 21);
  });
}
