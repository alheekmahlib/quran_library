part of '../audio.dart';

class ReadersConstants {
  ReadersConstants._();
  static const ayahs1stSource = "https://cdn.islamic.network/quran/audio/";
  static const ayahs2ndSource = "https://everyayah.com/data/";
  static const surahUrl1 = "https://download.quranicaudio.com/quran/";
  static const surahUrl2 = "https://server16.mp3quran.net/";
  static const surahUrl3 = "https://server12.mp3quran.net/";
  static const surahUrl4 = "https://server6.mp3quran.net/";
  static const surahUrl5 = "https://server11.mp3quran.net/";
  static const surahUrl6 = "https://audio-cdn.tarteel.ai/quran/surah/";
  static const surahUrl7 = "https://cdn.mp3quran.net/audio/";

  /// قائمة القراء المخصصة (اختيارية) - يمكن للمستخدم تعيينها
  static List<ReaderInfo>? customAyahReaders;
  static List<ReaderInfo>? customSurahReaders;

  /// قراء كل رواية غير حفص. يمكن للتطبيق استبدال القوائم أو الإضافة إليها؛
  /// `index` كل قارئ هو موضعه في قائمته.
  static final Map<QuranRecitation, List<ReaderInfo>> riwayahAyahReaders = {
    QuranRecitation.warsh: [
      const ReaderInfo(
        index: 0,
        name: 'عبد الباسط',
        readerNamePath: 'warsh/warsh_Abdul_Basit_128kbps',
        url: ayahs2ndSource,
        ayahUrlBuilder: _abdulBasitWarshUrl,
      ),
      _pieces(1, 'القارئ ياسين', 'yassen-jazairi/r1'),
      _pieces(2, 'هشام الهراز', 'hicham-lharraz/r1', missingSurahs: {33}),
      _pieces(3, 'العيون الكوشي', 'laayoun-kouchi/r1'),
      _pieces(4, 'إبراهيم الدوسري', 'ibrahim-dosari/r1'),
    ],
    QuranRecitation.qalun: [
      const ReaderInfo(
        index: 0,
        name: 'محمود الحصري',
        readerNamePath: 'mahmoud-husary/r5',
        url: surahUrl7,
        ayahUrlBuilder: _surahPieceUrl,
      ),
      _pieces(1, 'الدوكالي محمد العالم', 'dokali-alim/r1'),
      _pieces(2, 'علي الحذيفي', 'ali-hudhaifi/r2'),
      _pieces(3, 'أحمد الطرابلسي', 'ahmad-tarabulsi/r1'),
      _pieces(4, 'إبراهيم كشيدان', 'ibrahim-kshidan/r1'),
    ],
    QuranRecitation.shubah: [
      const ReaderInfo(
        index: 0,
        name: 'علي الحذيفي',
        readerNamePath: 'ali-hudhaifi/r3',
        url: surahUrl7,
        ayahUrlBuilder: _surahPieceUrl,
      ),
      _pieces(1, 'أحمد ديبان', 'ahmad-deeban/r2'),
      _pieces(2, 'مفتاح السلطني', 'muftah-saltani/r4', missingSurahs: _from78),
    ],
    QuranRecitation.douri: [
      const ReaderInfo(
        index: 0,
        name: 'محمود الحصري',
        readerNamePath: 'mahmoud-husary/r4',
        url: surahUrl7,
        ayahUrlBuilder: _surahPieceUrl,
      ),
      _pieces(1, 'أحمد ديبان', 'ahmad-deeban/r6'),
      _pieces(2, 'الفاتح محمد الزبير', 'fateh-zubair/r1'),
      _pieces(3, 'مفتاح السلطني', 'muftah-saltani/r1'),
    ],
  };
  static final Map<QuranRecitation, List<ReaderInfo>> riwayahSurahReaders = {
    QuranRecitation.warsh: [
      const ReaderInfo(
        index: 0,
        name: 'عبد الباسط',
        readerNamePath: 'abdulbasit-abdulsamad/r2/',
        url: surahUrl7,
      ),
      const ReaderInfo(
        index: 1,
        name: 'محمود الحصري',
        readerNamePath: 'mahmoud-husary/r3/',
        url: surahUrl7,
      ),
      _surahs(2, 'القارئ ياسين', 'yassen-jazairi/r1/'),
      _surahs(3, 'هشام الهراز', 'hicham-lharraz/r1/', missingSurahs: {33}),
      _surahs(4, 'العيون الكوشي', 'laayoun-kouchi/r1/'),
      _surahs(5, 'إبراهيم الدوسري', 'ibrahim-dosari/r1/'),
    ],
    QuranRecitation.qalun: [
      const ReaderInfo(
        index: 0,
        name: 'محمود الحصري',
        readerNamePath: 'mahmoud-husary/r5/',
        url: surahUrl7,
      ),
      _surahs(1, 'الدوكالي محمد العالم', 'dokali-alim/r1/'),
      _surahs(2, 'علي الحذيفي', 'ali-hudhaifi/r2/'),
      _surahs(3, 'أحمد الطرابلسي', 'ahmad-tarabulsi/r1/'),
      _surahs(4, 'إبراهيم كشيدان', 'ibrahim-kshidan/r1/'),
    ],
    QuranRecitation.shubah: [
      const ReaderInfo(
        index: 0,
        name: 'علي الحذيفي',
        readerNamePath: 'ali-hudhaifi/r3/',
        url: surahUrl7,
      ),
      _surahs(1, 'أحمد ديبان', 'ahmad-deeban/r2/'),
      _surahs(2, 'مفتاح السلطني', 'muftah-saltani/r4/', missingSurahs: _from78),
    ],
    QuranRecitation.douri: [
      const ReaderInfo(
        index: 0,
        name: 'محمود الحصري',
        readerNamePath: 'mahmoud-husary/r4/',
        url: surahUrl7,
      ),
      _surahs(1, 'أحمد ديبان', 'ahmad-deeban/r6/'),
      _surahs(2, 'الفاتح محمد الزبير', 'fateh-zubair/r1/'),
      _surahs(3, 'مفتاح السلطني', 'muftah-saltani/r1/'),
    ],
  };

  static final Set<int> _from78 = {for (var s = 78; s <= 114; s++) s};

  /// تلاوة سور كاملة من mp3quran.net.
  static ReaderInfo _surahs(int index, String name, String path,
          {Set<int> missingSurahs = const {}}) =>
      ReaderInfo(
        index: index,
        name: name,
        readerNamePath: path,
        url: surahUrl7,
        missingSurahs: missingSurahs,
      );

  /// تلاوة آيات مقتطعة من ملفات السور نفسها.
  static ReaderInfo _pieces(int index, String name, String path,
          {Set<int> missingSurahs = const {}}) =>
      ReaderInfo(
        index: index,
        name: name,
        readerNamePath: path,
        url: surahUrl7,
        ayahUrlBuilder: _surahPieceUrl,
        missingSurahs: missingSurahs,
      );

  /// ملفات هذه التلاوة مرقّمة بعدّ ورش إلا في الشعراء والملك: آية ورش 26:210
  /// في ملفين، وآيتاه 67:9 و67:10 في ملف واحد. هذه الثلاث مجهّزة مع ملفات
  /// الرواية، وما بعدها في السورتين يختلف رقم ملفه بواحد.
  static String _abdulBasitWarshUrl(ReaderInfo reader, String fileName) {
    final slash = fileName.lastIndexOf('/') + 1;
    final surah = fileName.substring(slash, slash + 3);
    final ayah = int.parse(fileName.substring(slash + 3, slash + 6));
    var fileNumber = ayah;
    if (surah == '026' && ayah >= 210) {
      fileNumber = ayah == 210 ? 0 : ayah + 1;
    } else if (surah == '067' && ayah >= 9) {
      fileNumber = ayah <= 10 ? 0 : ayah - 1;
    }
    if (fileNumber == 0) {
      return RiwayahFilesService.urlOf(
          QuranRecitation.warsh, 'audio/${fileName.substring(slash)}');
    }
    return '${reader.url}${fileName.substring(0, slash)}$surah'
        '${'$fileNumber'.padLeft(3, '0')}.mp3';
  }

  /// لهذه التلاوة ملفات سور فقط: الآية مقطع من ملف سورتها، موضعه مع بيانات
  /// الرواية أو مضمّن في المكتبة ([RiwayahFilesService.load]).
  static String _surahPieceUrl(ReaderInfo reader, String fileName) {
    final slash = fileName.lastIndexOf('/') + 1;
    final surah = fileName.substring(slash, slash + 3);
    final ayah = int.parse(fileName.substring(slash + 3, slash + 6));
    final surahs =
        QuranFontsService.riwayahFonts!.ayahAudio[reader.readerNamePath]!;
    final [size, ...starts] = surahs[int.parse(surah) - 1];
    return Mp3Piece(
      url: '${reader.url}${fileName.substring(0, slash)}$surah.mp3',
      start: starts[ayah - 1],
      end: starts[ayah],
      fileSize: size,
    ).toString();
  }

  /// الحصول على قائمة قراء الآيات للرواية المعروضة (المخصصة أو الافتراضية)
  static List<ReaderInfo> get activeAyahReaders =>
      riwayahAyahReaders[QuranCtrl.instance.currentRecitation] ??
      customAyahReaders ??
      ayahReaderInfo;

  /// الحصول على قائمة قراء السور للرواية المعروضة (المخصصة أو الافتراضية)
  static List<ReaderInfo> get activeSurahReaders =>
      riwayahSurahReaders[QuranCtrl.instance.currentRecitation] ??
      customSurahReaders ??
      surahReaderInfo;

  static final List<ReaderInfo> ayahReaderInfo = [
    const ReaderInfo(
      index: 0,
      name: 'عبد الباسط',
      readerNamePath: 'Abdul_Basit_Murattal_192kbps',
      url: ayahs2ndSource,
    ),
    const ReaderInfo(
      index: 1,
      name: 'محمد المنشاوي',
      readerNamePath: 'Minshawy_Murattal_128kbps',
      url: ayahs2ndSource,
    ),
    const ReaderInfo(
      index: 2,
      name: 'محمود الحصري',
      readerNamePath: 'Husary_128kbps',
      url: ayahs2ndSource,
    ),
    const ReaderInfo(
      index: 3,
      name: 'أحمد العجمي',
      readerNamePath: '128/ar.ahmedajamy',
      url: ayahs1stSource,
    ),
    const ReaderInfo(
      index: 4,
      name: 'ماهر المعيقلي',
      readerNamePath: 'MaherAlMuaiqly128kbps',
      url: ayahs2ndSource,
    ),
    const ReaderInfo(
      index: 5,
      name: 'سعود الشريم',
      readerNamePath: 'Saood_ash-Shuraym_128kbps',
      url: ayahs2ndSource,
    ),
    const ReaderInfo(
      index: 6,
      name: 'عبد الله الجهني',
      readerNamePath: 'Abdullaah_3awwaad_Al-Juhaynee_128kbps',
      url: ayahs2ndSource,
    ),
    const ReaderInfo(
      index: 7,
      name: 'فارس عباد',
      readerNamePath: 'Fares_Abbad_64kbps',
      url: ayahs2ndSource,
    ),
    const ReaderInfo(
      index: 8,
      name: 'محمد أيوب',
      readerNamePath: '128/ar.muhammadayyoub',
      url: ayahs1stSource,
    ),
    const ReaderInfo(
      index: 9,
      name: 'ماهر المعيقلي - مجود',
      readerNamePath: 'MaherAlMuaiqly128kbps',
      url: ayahs2ndSource,
    ),
    const ReaderInfo(
      index: 10,
      name: 'ياسر الدوسري - مجود',
      readerNamePath: 'Yasser_Ad-Dussary_128kbps',
      url: ayahs2ndSource,
    ),
    const ReaderInfo(
      index: 11,
      name: 'علي جابر',
      readerNamePath: 'Ali_Jaber_64kbps',
      url: ayahs2ndSource,
    ),
  ];

  static final List<ReaderInfo> surahReaderInfo = [
    const ReaderInfo(
      index: 0,
      name: 'عبد الباسط',
      readerNamePath: 'abdulBasit/murattal/mp3/',
      url: surahUrl6,
    ),
    const ReaderInfo(
      index: 1,
      name: 'محمد المنشاوي',
      readerNamePath: 'minshawy/murattal/mp3/',
      url: surahUrl6,
    ),
    const ReaderInfo(
      index: 2,
      name: 'محمود الحصري',
      readerNamePath: 'mahmood_khaleel_al-husaree_iza3a/',
      url: surahUrl1,
    ),
    const ReaderInfo(
      index: 3,
      name: 'أحمد العجمي',
      readerNamePath: 'ahmed_ibn_3ali_al-3ajamy/',
      url: surahUrl1,
    ),
    const ReaderInfo(
      index: 4,
      name: 'ماهر المعيقلي',
      readerNamePath: 'maher_almu3aiqly/year1440/',
      url: surahUrl1,
    ),
    const ReaderInfo(
      index: 5,
      name: 'سعود الشريم',
      readerNamePath: 'saudAlShuraim/murattal/mp3/',
      url: surahUrl6,
    ),
    const ReaderInfo(
      index: 6,
      name: 'سعد الغامدي',
      readerNamePath: 'ghamadi/murattal/mp3/',
      url: surahUrl6,
    ),
    const ReaderInfo(
      index: 7,
      name: 'مصطفى العززاوي',
      readerNamePath: 'mustafa_al3azzawi/',
      url: surahUrl1,
    ),
    const ReaderInfo(
      index: 8,
      name: 'ناصر القطامي',
      readerNamePath: 'nasser_bin_ali_alqatami/',
      url: surahUrl1,
    ),
    const ReaderInfo(
      index: 9,
      name: 'قادر الكردي',
      readerNamePath: 'peshawa/Rewayat-Hafs-A-n-Assem/',
      url: surahUrl2,
    ),
    const ReaderInfo(
      index: 10,
      name: 'شيرزاد طاهر',
      readerNamePath: 'taher/',
      url: surahUrl3,
    ),
    const ReaderInfo(
      index: 11,
      name: 'عبد الرحمن العوسي',
      readerNamePath: 'aloosi/',
      url: surahUrl4,
    ),
    const ReaderInfo(
      index: 12,
      name: 'وديع اليمني',
      readerNamePath: 'wdee3/',
      url: surahUrl4,
    ),
    const ReaderInfo(
      index: 13,
      name: 'ياسر الدوسري',
      readerNamePath: 'yasser_ad-dussary/',
      url: surahUrl1,
    ),
    const ReaderInfo(
      index: 14,
      name: 'عبد الله الجهني',
      readerNamePath: 'abdullaah_3awwaad_al-juhaynee/',
      url: surahUrl1,
    ),
    const ReaderInfo(
      index: 15,
      name: 'فارس عباد',
      readerNamePath: 'fares/',
      url: surahUrl1,
    ),
    const ReaderInfo(
      index: 16,
      name: 'محمد أيوب',
      readerNamePath: 'muhammad_ayyoob_hq/',
      url: surahUrl1,
    ),
    const ReaderInfo(
      index: 17,
      name: 'ماهر المعيقلي - مجود',
      readerNamePath: 'maher/',
      url: surahUrl3,
    ),
    const ReaderInfo(
      index: 18,
      name: 'أحمد النفيس - مجود',
      readerNamePath: 'nufais/Rewayat-Hafs-A-n-Assem/',
      url: surahUrl2,
    ),
    const ReaderInfo(
      index: 19,
      name: 'ياسر الدوسري - مجود',
      readerNamePath: 'yasser/',
      url: surahUrl5,
    ),
    const ReaderInfo(
      index: 20,
      name: 'علي جابر',
      readerNamePath: 'ali_jaber/',
      url: surahUrl1,
    ),
    const ReaderInfo(
      index: 21,
      name: 'بدر التركي',
      readerNamePath: 'badr-turki/r1/',
      url: surahUrl7,
    ),
  ];
}
