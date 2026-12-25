// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_library/quran_library.dart';

import 'quran_library_test_env.dart';

/// خط `surahName` يرسم اسم السورة بدمج أرقامها (liga)، ويتعطل الدمج مع أي
/// تباعد حروف، ومنه ما ترثه النصوص من سمة Material.
void main() {
  setUpAll(() async {
    await initQuranLibraryForTest();
    await loadPackageFont('surahName', 'surah_name_naskh.ttf');
  });

  double widthOf(String text, TextStyle style) => (TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: TextDirection.rtl,
      )..layout())
          .width;

  // عرض الاسم المدموج: الخط نفسه بلا أي تباعد.
  double nameWidth(String number, double fontSize) => widthOf(
      number,
      TextStyle(
          fontFamily: 'surahName',
          package: 'quran_library',
          fontSize: fontSize));

  void expectName(WidgetTester tester, Finder finder, String number) {
    final paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(of: finder, matching: find.byType(RichText)).first);
    final style = paragraph.text.style!;
    expect(style.fontFamily, 'packages/quran_library/surahName');
    expect(widthOf(number, style),
        moreOrLessEquals(nameWidth(number, style.fontSize!), epsilon: 0.01));
  }

  test('التباعد يعطّل دمج أرقام السورة', () {
    const spaced = TextStyle(
        fontFamily: 'surahName',
        package: 'quran_library',
        fontSize: 30,
        letterSpacing: 0.25);
    expect(widthOf('61', spaced), lessThan(nameWidth('61', 30) * 0.6));
  });

  testWidgets('المشغّل المصغّر والموسّع يرسمان اسم السورة', (tester) async {
    AudioCtrl.instance.state.selectedSurahIndex.value = 60;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SurahCollapsedPlayWidget(style: SurahAudioStyle()))));
    expectName(tester, find.text('61'), '61');

    await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: PlaySurahsWidget(style: SurahAudioStyle()))));
    expectName(tester, find.text('61'), '61');
  });

  testWidgets('أنماط مدير التحميل ورقائق البحث ترسم اسم السورة',
      (tester) async {
    late TextStyle download, chip;
    await tester.pumpWidget(MaterialApp(
      home: Builder(builder: (context) {
        download =
            AyahDownloadManagerStyle.defaults(isDark: false, context: context)
                .surahTitleStyle!;
        chip = SearchTabStyle.defaults(isDark: false, context: context)
            .surahChipTextStyle!;
        return Scaffold(
          body: Column(children: [
            ListTile(title: Text('61', style: download)),
            Text('114', style: chip),
          ]),
        );
      }),
    ));
    expectName(tester, find.text('61'), '61');
    expectName(tester, find.text('114'), '114');
  });
}
