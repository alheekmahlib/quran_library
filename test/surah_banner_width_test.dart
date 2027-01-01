import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_svg/flutter_svg.dart' show SvgPicture;
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_library/quran.dart';
import 'package:quran_library/quran_library.dart';

import 'quran_library_test_env.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await initQuranLibraryForTest();
    await loadPackageFont('surahName', 'surah_name_naskh.ttf');
  });

  /// صندوق العنصر كما يظهر على الشاشة.
  List<Rect> rects(WidgetTester tester, Finder finder) => [
        for (final e in finder.evaluate())
          tester.getRect(find.byWidget(e.widget)),
      ];
  Finder inBanner(Type type) => find.descendant(
      of: find.byType(SurahHeaderWidget), matching: find.byType(type));

  testWidgets('بنر السورة بعرض الكلام ولا يلامسه ولا يصغّره', (tester) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;

    Future<void> show(int page) async {
      await tester.runAsync(() async {
        await QuranCtrl.instance.prewarmQpcV4Pages(page - 1);
        await QuranFontsService.ensurePagesLoaded(page, radius: 0);
      });
      await tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) => QuranPagesScreen(
            key: UniqueKey(),
            parentContext: context,
            page: page,
            withPageView: false,
          ),
        ),
      ));
      await pumpUntil(
          tester, () => find.byType(QpcV4RichTextLine).evaluate().isNotEmpty);
      await pumpFrames(tester, 4);
      // خطوط الواجهة غائبة في الاختبار، فقد يفيض شريطها.
      tester.takeException();
    }

    for (final size in const [
      Size(414, 896),
      Size(590, 768),
      Size(820, 1180),
    ]) {
      tester.view.physicalSize = size;
      for (final page in [106, 589, 604]) {
        await show(page);
        final lines = rects(tester, find.byType(QpcV4RichTextLine));
        final banners = rects(tester, inBanner(SvgPicture));
        final widest =
            lines.map((l) => l.width).reduce((a, b) => a > b ? a : b);
        expect(banners, isNotEmpty);
        for (final banner in banners) {
          expect(banner.width, closeTo(widest, 1), reason: '$size $page');
          expect(lines.where((l) => l.overlaps(banner)), isEmpty,
              reason: '$size $page');
        }
        // الكلام يملأ عرض الهاتف كله، فالبنر لم يصغّره.
        if (size.width < 500) expect(widest, closeTo(size.width - 16, .5));
      }
    }

    // شاشة السورة: عمودها أوسع من الكلام على الشاشات العريضة.
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => SurahDisplayScreen(
          parentContext: context,
          surahNumber: 36,
          appLanguageCode: 'ar',
          isShowAudioSlider: false,
          useDefaultAppBar: false,
        ),
      ),
    ));
    await pumpUntil(
        tester, () => find.byType(QpcV4RichTextLine).evaluate().isNotEmpty);
    await pumpFrames(tester, 4);
    tester.takeException();
    final lines = rects(tester, find.byType(QpcV4RichTextLine));
    final widest = lines.map((l) => l.width).reduce((a, b) => a > b ? a : b);
    expect(
        rects(tester, inBanner(SvgPicture)).single.width, closeTo(widest, 1));

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  });

  testWidgets('حبر أسماء السور كلها داخل إطار البنر', (tester) async {
    // الإطار الداخلي 33 من 39 من ارتفاع الزخرفة.
    const height = 78.0, frame = height * 33 / 39;
    for (var surah = 1; surah <= 114; surah++) {
      final key = GlobalKey();
      await tester.pumpWidget(MaterialApp(
        home: Center(
          child: RepaintBoundary(
            key: key,
            child: SurahHeaderWidget(
              surah,
              isDark: false,
              bannerStyle: BannerStyle(
                  bannerSvgHeight: height,
                  svgBannerColor: const Color(0x00000000)),
              surahNameStyle: SurahNameStyle(
                  surahNameSize: 100, surahNameColor: const Color(0xFF00FF00)),
            ),
          ),
        ),
      ));
      await tester.runAsync(() async {
        final image = await (key.currentContext!.findRenderObject()!
                as RenderRepaintBoundary)
            .toImage();
        final data =
            (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
        int? top, bottom;
        for (var p = 0; p < data.lengthInBytes; p += 4) {
          // أخضر الاسم وحده، لا زخرفة البنر.
          if (data.getUint8(p + 1) < 128 || data.getUint8(p) > 60) continue;
          bottom = p ~/ 4 ~/ image.width;
          top ??= bottom;
        }
        final middle = image.height / 2;
        expect(top, isNotNull, reason: '$surah');
        expect(top!, greaterThanOrEqualTo(middle - frame / 2),
            reason: '$surah');
        expect(bottom! + 1, lessThanOrEqualTo(middle + frame / 2),
            reason: '$surah');
        image.dispose();
      });
    }
  });
}
