import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_library/quran_library.dart';

/// getSurahArtPath و getAllSurahsArtPath كانتا تتشاركان مفتاح تخزين مؤقت واحدًا:
/// الأولى تعيد أول سورة طُلبت دائمًا، واستدعاء القائمة ثم المفرد يسبب خطأ تحويل نوع.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final quran = QuranLibrary();

  String textOf(Widget w) => (w as Text).data!;
  Color? colorOf(Widget w) => (w as Text).style!.color;

  setUp(() => quran.clearCache());

  test('getSurahArtPath returns the requested surah on every call', () {
    expect(textOf(quran.getSurahArtPath(index: 0)), 'surah001');
    expect(textOf(quran.getSurahArtPath(index: 17)), 'surah018');
    expect(textOf(quran.getSurahArtPath(index: 113, withSurahWord: true)),
        'surah114surah-icon');
  });

  test('calling the list then a single surah does not throw', () {
    expect(quran.getAllSurahsArtPath(), hasLength(114));
    expect(textOf(quran.getSurahArtPath(index: 1)), 'surah002');
    expect(quran.getAllSurahsArtPath(), hasLength(114));
  });

  test('the list respects different styles instead of reusing the first', () {
    final red = quran.getAllSurahsArtPath(color: Colors.red);
    final blue = quran.getAllSurahsArtPath(color: Colors.blue);
    expect(colorOf(red.first), Colors.red);
    expect(colorOf(blue.first), Colors.blue);
    expect(textOf(quran.getAllSurahsArtPath(withSurahWord: true).last),
        'surah114surah-icon');
  });

  test('withSurahWord: null is treated as false', () {
    expect(textOf(quran.getSurahArtPath(index: 0, withSurahWord: null)),
        'surah001');
  });

  test('out-of-range indexes throw a RangeError', () {
    expect(() => quran.getSurahArtPath(index: -1), throwsRangeError);
    expect(() => quran.getSurahArtPath(index: 114), throwsRangeError);
  });
}
