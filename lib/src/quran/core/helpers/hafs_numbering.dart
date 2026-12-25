part of '/quran.dart';

/// ترقيم آيات حفص (العدّ الكوفي)، وهو مرجع التفاسير والترجمات والإشارات
/// المحفوظة أيًّا كانت الرواية المعروضة.
class HafsNumbering {
  HafsNumbering._();

  static const int ayahsCount = 6236;

  static const List<int> _ayahsInSurah = [
    7,
    286,
    200,
    176,
    120,
    165,
    206,
    75,
    129,
    109,
    123,
    111,
    43,
    52,
    99,
    128,
    111,
    110,
    98,
    135,
    112,
    78,
    118,
    64,
    77,
    227,
    93,
    88,
    69,
    60,
    34,
    30,
    73,
    54,
    45,
    83,
    182,
    88,
    75,
    85,
    54,
    53,
    89,
    59,
    37,
    35,
    38,
    29,
    18,
    45,
    60,
    49,
    62,
    55,
    78,
    96,
    29,
    22,
    24,
    13,
    14,
    11,
    11,
    18,
    12,
    12,
    30,
    52,
    52,
    44,
    28,
    28,
    20,
    56,
    40,
    31,
    50,
    40,
    46,
    42,
    29,
    19,
    36,
    25,
    22,
    17,
    19,
    26,
    30,
    20,
    15,
    21,
    11,
    8,
    8,
    19,
    5,
    8,
    8,
    11,
    11,
    8,
    3,
    9,
    5,
    4,
    7,
    3,
    6,
    3,
    5,
    4,
    5,
    6,
  ];

  /// الرقم الموحد (1–6236) للآية [ayah] من السورة [surah].
  static int uqOf(int surah, int ayah) {
    var before = 0;
    for (var s = 0; s < surah - 1; s++) {
      before += _ayahsInSurah[s];
    }
    return before + ayah;
  }

  /// السورة والآية لرقم موحد (1–6236).
  static ({int surah, int ayah}) of(int uq) {
    var rest = uq;
    var s = 0;
    while (s < _ayahsInSurah.length - 1 && rest > _ayahsInSurah[s]) {
      rest -= _ayahsInSurah[s];
      s++;
    }
    return (surah: s + 1, ayah: rest);
  }
}
