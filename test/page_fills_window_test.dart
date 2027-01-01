// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_library/quran.dart';
import 'package:quran_library/quran_library.dart';

import 'quran_library_test_env.dart';

void main() {
  setUpAll(() async {
    await initQuranLibraryForTest();
    await loadPackageFont('surahName', 'surah_name_naskh.ttf');
  });

  Future<void> show(WidgetTester tester, int page, Widget screen) async {
    await tester.runAsync(() async {
      await QuranCtrl.instance.prewarmQpcV4Pages(page - 1);
      await QuranFontsService.ensurePagesLoaded(page, radius: 0);
    });
    await tester.pumpWidget(MaterialApp(home: screen));
    await pumpUntil(
        tester, () => find.byType(QpcV4RichTextLine).evaluate().isNotEmpty);
    await pumpFrames(tester, 4);
    // خطوط الواجهة غائبة في الاختبار، فقد يفيض شريطها.
    tester.takeException();
  }

  double widest(WidgetTester tester) => [
        for (final e in find.byType(QpcV4RichTextLine).evaluate())
          tester.getRect(find.byWidget(e.widget)).width,
      ].reduce((a, b) => a > b ? a : b);

  testWidgets('صفحة المصحف تملأ النافذة العمودية عرضًا أو ارتفاعًا',
      (tester) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    // الهاتف يملؤه عرض الكلام، والنوافذ والأجهزة اللوحية يملؤها الارتفاع.
    for (final size in const [
      Size(414, 896),
      Size(590, 768),
      Size(630, 852),
      Size(820, 1180),
    ]) {
      tester.view.physicalSize = size;
      final widths = <double>[];
      for (final page in [3, 489, 603]) {
        await show(
          tester,
          page,
          Builder(
            builder: (context) => QuranPagesScreen(
              key: UniqueKey(),
              parentContext: context,
              page: page,
              withPageView: false,
            ),
          ),
        );
        final column = tester.getSize(find.byType(PageBuild));
        final text = tester.getRect(find
            .descendant(
                of: find.byType(PageBuild), matching: find.byType(Column))
            .first);
        expect(
            (text.width - column.width).abs() < 1 ||
                (text.height - column.height).abs() < 1,
            isTrue,
            reason: '$size $page: $text في $column');
        expect(text.width, lessThan(column.width + 1));
        expect(text.height, lessThan(column.height + 1));
        widths.add(widest(tester));
      }
      // الصفحات الكثيرة العناوين لا يصغر كلامها كثيرًا عن غيرها.
      expect(widths.last, greaterThan(widths.first * .85), reason: '$size');
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  });

  testWidgets('شاشة السورة: كلام السورة القصيرة بحجم كلام الطويلة',
      (tester) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(820, 1180);
    final heights = <double>[];
    for (final (surah, page) in [(36, 440), (110, 603)]) {
      await show(
        tester,
        page,
        Builder(
          builder: (context) => SurahDisplayScreen(
            key: UniqueKey(),
            parentContext: context,
            surahNumber: surah,
            appLanguageCode: 'ar',
            isShowAudioSlider: false,
            useDefaultAppBar: false,
          ),
        ),
      );
      heights.add(tester.getRect(find.byType(QpcV4RichTextLine).first).height);
      expect(widest(tester), greaterThan(550), reason: '$surah');
    }
    expect(heights.last, closeTo(heights.first, heights.first * .03));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  });
}
