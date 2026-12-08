import 'package:flutter_test/flutter_test.dart';
import 'package:quran_library/quran_library.dart';

/// getSurahInfo تستقبل رقم السورة (1–114) والقائمة تبدأ من الصفر.
/// قبل الإصلاح كانت تُرجع السورة التالية (1 ← البقرة)، و114 تسبب RangeError.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  SurahNamesModel surah(int n) => SurahNamesModel(
        number: n,
        name: 'سورة $n',
        englishName: 'Surah $n',
        englishNameTranslation: '',
        revelationType: '',
        ayahsNumber: 0,
        surahInfo: '',
        surahInfoFromBook: '',
        surahNames: '',
        surahNamesFromBook: '',
      );

  late QuranCtrl ctrl;

  setUp(() {
    ctrl = QuranCtrl();
    ctrl.surahsList.addAll(List.generate(114, (i) => surah(i + 1)));
  });

  test('surah number 1 returns Al-Fatihah, not the next surah', () {
    expect(ctrl.getSurahNamesByNumber(1).number, 1);
  });

  test('the last surah (114) is reachable', () {
    expect(ctrl.getSurahNamesByNumber(114).number, 114);
  });

  test('numbers outside 1–114 throw a RangeError', () {
    expect(() => ctrl.getSurahNamesByNumber(0), throwsRangeError);
    expect(() => ctrl.getSurahNamesByNumber(115), throwsRangeError);
  });

  test('throws a StateError when surah data is not loaded', () {
    ctrl.surahsList.clear();
    expect(() => ctrl.getSurahNamesByNumber(1), throwsStateError);
  });
}
