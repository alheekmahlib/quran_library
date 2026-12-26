import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_library/quran_library.dart';

import 'quran_library_test_env.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await initQuranLibraryForTest();
  });

  /// أكثر لون زاهٍ في البنر كما يُرسم فعلًا.
  Future<Color> drawn(WidgetTester tester, QuranRecitation r,
      {required bool dark, Color? custom}) async {
    QuranCtrl.instance.state.fontsSelected.value = r.recitationIndex;
    final key = GlobalKey();
    await tester.pumpWidget(MaterialApp(
      theme:
          ThemeData(colorScheme: const ColorScheme.light(primary: Colors.teal)),
      home: Center(
        child: RepaintBoundary(
          key: key,
          child: Builder(
            builder: (context) => SurahHeaderWidget(
              2,
              isDark: dark,
              bannerStyle:
                  BannerStyle.downloadFonts(isDark: dark, context: context)
                      .copyWith(svgBannerColor: custom),
              surahNameStyle: SurahNameStyle(surahNameSize: 1),
            ),
          ),
        ),
      ),
    ));
    final counts = <int, int>{};
    await tester.runAsync(() async {
      // تحميل الرسم من الأصول غير متزامن.
      for (var i = 0; i < 100 && counts.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        await tester.pump();
        final image = await (key.currentContext!.findRenderObject()!
                as RenderRepaintBoundary)
            .toImage();
        final data =
            (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
        for (var p = 0; p < data.lengthInBytes; p += 4) {
          final [
            red,
            green,
            blue,
            alpha
          ] = [for (var c = 0; c < 4; c++) data.getUint8(p + c)];
          final color = Color.fromARGB(alpha, red, green, blue);
          if (alpha == 255 && HSVColor.fromColor(color).saturation > .3) {
            counts[color.toARGB32()] = (counts[color.toARGB32()] ?? 0) + 1;
          }
        }
        image.dispose();
      }
    });
    return Color(
        counts.entries.reduce((a, b) => a.value >= b.value ? a : b).key);
  }

  testWidgets('لكل رواية لون بنر يميّزها، ولحفص لون التطبيق', (tester) async {
    addTearDown(() => QuranCtrl.instance.state.fontsSelected.value = 0);
    for (final dark in [false, true]) {
      final colors = <Color>{};
      for (final r in QuranRecitation.values) {
        final color = await drawn(tester, r, dark: dark);
        colors.add(color);
        if (!r.isHafs) expect(color, r.bannerColor, reason: '$r $dark');
      }
      expect(colors, hasLength(QuranRecitation.values.length));
    }
    expect(await drawn(tester, QuranRecitation.hafsMushafTajweed, dark: false),
        Color(Colors.teal.toARGB32()));

    // لون المطوّر يتقدّم على لون الرواية.
    expect(
        await drawn(tester, QuranRecitation.qalun,
            dark: false, custom: const Color(0xFF00AA00)),
        const Color(0xFF00AA00));
  });
}
