import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_library/quran.dart';
import 'package:quran_library/quran_library.dart';
import 'package:quran_library/src/core/utils/glyph_shapes.dart';

import 'quran_library_test_env.dart';

void main() {
  setUpAll(() async {
    final docs = await initQuranLibraryForTest();
    await installWarshForTest(docs);
    await loadPackageFont('surahName', 'surah_name_naskh.ttf');
  });
  const style = TextStyle(
      fontFamily: 'surahName',
      package: 'quran_library',
      fontSize: 40,
      color: Color(0xFF123456));

  test('على macOS وحده، ولا يتغير الخط ولا المقاس', () {
    expect(style.withFontShapes, same(style));

    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final drawn = style.withFontShapes;
    expect(drawn.foreground!.shader, isNotNull);
    expect(drawn.fontFamily, style.fontFamily);
    // النمط نفسه في كل بناء، وإلا أُعيد تصوير أسطر المصحف بلا حاجة.
    expect(style.withFontShapes, drawn);

    Size sizeOf(TextStyle s) => (TextPainter(
          text: TextSpan(text: '43', style: s),
          textDirection: TextDirection.rtl,
        )..layout())
            .size;
    expect(sizeOf(drawn), sizeOf(style));
  });

  testWidgets('نص آيات ورش ومقاس أسطره كما هما على macOS', (tester) async {
    Future<List<(String, Size)>> lines(TargetPlatform platform) async {
      debugDefaultTargetPlatformOverride = platform;
      await tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) => QuranPagesScreen(
            key: UniqueKey(),
            parentContext: context,
            page: 603,
            withPageView: false,
          ),
        ),
      ));
      await pumpUntil(
          tester, () => find.byType(QpcV4RichTextLine).evaluate().isNotEmpty);
      await pumpFrames(tester, 4);
      tester.takeException();
      debugDefaultTargetPlatformOverride = null;
      return [
        for (final e in find
            .descendant(
                of: find.byType(QpcV4RichTextLine),
                matching: find.byType(RichText))
            .evaluate())
          ((e.widget as RichText).text.toPlainText(), e.size!),
      ];
    }

    await tester.runAsync(
        () => QuranCtrl.instance.selectRecitation(QuranRecitation.warsh));
    final linux = await lines(TargetPlatform.linux);
    final mac = await lines(TargetPlatform.macOS);
    expect(mac, isNotEmpty);
    expect(mac.map((l) => l.$1), linux.map((l) => l.$1));
    expect(mac.map((l) => l.$2), linux.map((l) => l.$2));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  });
}
