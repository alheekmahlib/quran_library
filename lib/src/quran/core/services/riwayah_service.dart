part of '/quran.dart';

/// محتوى رواية منزّلة بعد قراءة ملف بياناتها.
class RiwayahData {
  const RiwayahData({
    required this.surahs,
    required this.store,
    required this.fontStartPages,
    required this.basmala,
    this.pagesPerFile,
    this.ayahAudio = const {},
  });

  final List<SurahModel> surahs;
  final QpcV4AssetsStore store;

  /// أول صفحة يغطيها كل خط، بالترتيب.
  final List<int> fontStartPages;

  /// البسملة كما تُكتب بالخط الأول.
  final String basmala;

  /// عدد الصفحات في كل ملف إن كانت الصفحات مرسومة، وإلا فهي نص بالخطوط.
  final int? pagesPerFile;

  /// مواضع الآيات في ملفات السور لكل قارئ (`readerNamePath`)، بالبايت: لكل
  /// سورة حجم ملفها، ثم بداية كل آية، ثم نهاية الأخيرة.
  final Map<String, List<List<int>>> ayahAudio;

  /// محارف خط المصحف في نطاق خاص يُرسم من اليسار، فيُفرض اتجاهها. والعلامة
  /// الأخيرة تفصلها عن رقم الآية، وإلا قُلب ترتيبهما فسبق الرقمُ الكلمة.
  static String _rtl(String glyphs) => '\u202E$glyphs\u202C\u200F';

  static Iterable<String> _glyphs(dynamic glyphs) =>
      (glyphs as String).split(' ').map(_rtl);

  /// كلمات نص عربي بخط واحد: المسافة بعد كل كلمة، وعلامة الثمن مع كلمتها.
  static Iterable<String> _words(String text) =>
      text.replaceAll('۞ ', '۞\u00A0').split(' ').map((w) => '$w ');

  static Map<String, dynamic> _decode(Uint8List gz) =>
      jsonDecode(utf8.decode(const GZipDecoder().decodeBytes(gz, verify: true)))
          as Map<String, dynamic>;

  /// يقرأ مواضع الآيات من ملف `<riwayah>_ayah_audio.json.gz`: انظر [ayahAudio].
  static Map<String, List<List<int>>> parseAyahAudio(Uint8List gz) =>
      _ayahAudio(_decode(gz));

  static Map<String, List<List<int>>> _ayahAudio(Map<String, dynamic> json) => {
        for (final MapEntry(:key, :value) in json.entries)
          key: [for (final s in value as List) (s as List).cast<int>()],
      };

  /// يبني المحتوى من ملف `<riwayah>.json.gz`.
  static RiwayahData parse(Uint8List gz) {
    final json = _decode(gz);
    final names = json['names'] as List;
    final pagesPerFile = json['pagesPerFile'] as int?;
    final surahs = <SurahModel>[];
    final words = <int, QpcV4Word>{};
    var uq = 0;
    var wordId = 0;

    for (final (s, rows) in (json['surahs'] as List).indexed) {
      final [name, englishName, type] = (names[s] as List).cast<String>();
      final ayahs = <AyahModel>[];
      for (final (a, row) in (rows as List).indexed) {
        final [text, plain, page, juz, thumn, sajda, first, last, ...glyphs] =
            row as List;
        ayahs.add(AyahModel(
          ayahUQNumber: ++uq,
          ayahNumber: a + 1,
          text: text as String,
          ayaTextEmlaey: plain as String,
          juz: juz as int,
          page: page as int,
          // ثُمنان في كل ربع: تبقى الأرباع 240 كما في بقية المكتبة.
          hizb: ((thumn as int) + 1) ~/ 2,
          sajda: sajda == 1,
          surahNumber: s + 1,
          arabicName: name,
          englishName: englishName,
          hafsFirstUQ: first as int,
          hafsLastUQ: last as int,
        ));
        for (final (w, word)
            in (glyphs.isEmpty ? _words(text) : _glyphs(glyphs.single))
                .indexed) {
          words[++wordId] = QpcV4Word(
            id: wordId,
            surah: s + 1,
            ayah: a + 1,
            wordIndex: w + 1,
            text: word,
          );
        }
        words[++wordId] = QpcV4Word(
          id: wordId,
          surah: s + 1,
          ayah: a + 1,
          wordIndex: words[wordId - 1]!.wordIndex + 1,
          text: '',
        );
      }
      surahs.add(SurahModel(
        surahNumber: s + 1,
        arabicName: name,
        englishName: englishName,
        revelationType: type,
        ayahs: ayahs,
      ));
    }

    final lines = <int, List<QpcV4AyahInfoLine>>{};
    for (final row in json['lines'] as List) {
      final [page, line, type, surah, first, last, centered] =
          (row as List).cast<int>();
      (lines[page] ??= []).add(QpcV4AyahInfoLine(
        pageNumber: page,
        lineNumber: line,
        lineType: QpcV4LineType.values[type],
        isCentered: centered == 1,
        surahNumber: surah == 0 ? null : surah,
        firstWordId: first == 0 ? null : first,
        lastWordId: last == 0 ? null : last,
      ));
    }

    return RiwayahData(
      surahs: surahs,
      store: QpcV4AssetsStore(
        wordsById: words,
        linesByPage: lines,
        marksAyahNumbers: true,
      ),
      fontStartPages: (json['fontStartPages'] as List).cast<int>(),
      basmala: pagesPerFile == null
          ? _rtl(json['basmala'] as String)
          : json['basmala'] as String,
      pagesPerFile: pagesPerFile,
      ayahAudio:
          _ayahAudio(json['ayahAudio'] as Map<String, dynamic>? ?? const {}),
    );
  }
}

typedef _RiwayahFile = ({String name, int bytes, String sha256});

/// ملفات الروايات التي تُنزَّل عند الطلب: الخطوط والبيانات.
///
/// تُحفظ مضغوطة كما نُزّلت وتُفك في الذاكرة عند الحاجة. تُقارن بصمة كل ملف
/// بقائمة مضمّنة في المكتبة، فلا يُقبل ملف ناقص أو مغاير.
class RiwayahFilesService {
  RiwayahFilesService._();

  /// المجلد الذي يحوي مجلدًا لكل رواية. يمكن للتطبيق توجيهه إلى خادمه.
  static String baseUrl =
      'https://raw.githubusercontent.com/alheekmahlib/data/main/packages/quran_library/riwayat';

  static const int _parallelDownloads = 4;

  static final Map<QuranRecitation, List<_RiwayahFile>> _files = {};

  /// يستبدل قائمة ملفات الرواية في الاختبارات.
  @visibleForTesting
  static void debugSetFiles(QuranRecitation r,
          List<({String name, int bytes, String sha256})> files) =>
      _files[r] = files;

  static String urlOf(QuranRecitation recitation, String name) =>
      '$baseUrl/${recitation.name}/$name';

  static Future<List<_RiwayahFile>> _filesOf(QuranRecitation r) async {
    final known = _files[r];
    if (known != null) return known;
    final json = jsonDecode(await rootBundle.loadString(
        'packages/quran_library/assets/jsons/${r.name}_files.json')) as Map;
    return _files[r] = [
      for (final f in json['files'] as List)
        (name: f['name'], bytes: f['bytes'], sha256: f['sha256']),
    ];
  }

  /// حجم تنزيل الرواية بالبايت.
  static Future<int> sizeOf(QuranRecitation r) async =>
      (await _filesOf(r)).fold<int>(0, (sum, f) => sum + f.bytes);

  static Future<Directory> _folderOf(QuranRecitation r) async => Directory(
      '${(await getApplicationDocumentsDirectory()).path}/riwayat/${r.name}');

  static Future<bool> _isComplete(String path, _RiwayahFile f) async {
    final file = File(path);
    return await file.exists() && await file.length() == f.bytes;
  }

  /// هل نُزّلت كل ملفات الرواية؟ على الويب تُقرأ من الشبكة مباشرة.
  static Future<bool> isDownloaded(QuranRecitation r) async {
    if (r.isHafs || kIsWeb) return true;
    final folder = (await _folderOf(r)).path;
    final found = await Future.wait([
      for (final f in await _filesOf(r)) _isComplete('$folder/${f.name}', f),
    ]);
    return !found.contains(false);
  }

  /// ينزّل ما ينقص من ملفات الرواية، ويُرجع `true` إذا اكتملت. ما نُزّل قبل
  /// انقطاع أو إلغاء يبقى، فتُستأنف المحاولة التالية من بعده.
  static Future<bool> download(
    QuranRecitation r, {
    void Function(double progress)? onProgress,
    CancelToken? cancelToken,
  }) async {
    if (r.isHafs || kIsWeb) return true;
    final files = await _filesOf(r);
    final folder = await _folderOf(r);
    await folder.create(recursive: true);

    final received = <String, int>{};
    final total = files.fold<int>(0, (sum, f) => sum + f.bytes);
    void report(String name, int bytes) {
      received[name] = bytes;
      onProgress?.call(received.values.fold<int>(0, (a, b) => a + b) / total);
    }

    final pending = <_RiwayahFile>[];
    for (final f in files) {
      if (await _isComplete('${folder.path}/${f.name}', f)) {
        report(f.name, f.bytes);
      } else {
        pending.add(f);
      }
    }

    final dio = AudioFileFetcher.newDio();
    var failed = false;
    Future<void> worker() async {
      while (pending.isNotEmpty && !failed) {
        final f = pending.removeAt(0);
        final path = '${folder.path}/${f.name}';
        final part = '$path.part';
        try {
          await dio.download(
            urlOf(r, f.name),
            part,
            cancelToken: cancelToken,
            onReceiveProgress: (n, _) => report(f.name, math.min(n, f.bytes)),
          );
          if (await compute(_sha256OfFile, part) != f.sha256) {
            throw FormatException('checksum mismatch: ${f.name}');
          }
          await File(part).rename(path);
          report(f.name, f.bytes);
        } catch (e) {
          failed = true;
          log('Riwayah file ${f.name} failed: $e', name: 'RiwayahFiles');
          try {
            await File(part).delete();
          } catch (_) {}
        }
      }
    }

    await Future.wait([for (var i = 0; i < _parallelDownloads; i++) worker()]);
    dio.close();
    return !failed;
  }

  static Future<String> _sha256OfFile(String path) async =>
      sha256.convert(await File(path).readAsBytes()).toString();

  /// يقرأ ملفًا من الرواية كما هو مضغوطًا.
  static Future<Uint8List> read(QuranRecitation r, String name) async {
    if (!kIsWeb) {
      return File('${(await _folderOf(r)).path}/$name').readAsBytes();
    }
    final file = (await _filesOf(r)).firstWhere((f) => f.name == name);
    final response = await Dio().get<List<int>>(urlOf(r, name),
        options: Options(responseType: ResponseType.bytes));
    final bytes = Uint8List.fromList(response.data!);
    if (sha256.convert(bytes).toString() != file.sha256) {
      throw FormatException('checksum mismatch: $name');
    }
    return bytes;
  }

  /// يقرأ بيانات الرواية (النص والصفحات والأسطر) خارج خيط الواجهة.
  ///
  /// مواضع الآيات عند القراء المضافين بعد رفع ملفات الرواية مضمّنة في المكتبة،
  /// فلا يعيد المستخدم تنزيل الرواية كلما أُضيف قارئ.
  static Future<RiwayahData> load(QuranRecitation r) async {
    final (data, bundled) = await (
      read(r, '${r.name}.json.gz').then((gz) => compute(RiwayahData.parse, gz)),
      rootBundle
          .load('packages/quran_library/assets/jsons/'
              '${r.name}_ayah_audio.json.gz')
          .then((d) => compute(RiwayahData.parseAyahAudio,
              d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes))),
    ).wait;
    data.ayahAudio.addAll(bundled);
    return data;
  }

  /// يحذف ملفات الرواية من الجهاز.
  static Future<void> delete(QuranRecitation r) async {
    if (r.isHafs || kIsWeb) return;
    final folder = await _folderOf(r);
    if (await folder.exists()) await folder.delete(recursive: true);
  }
}

/// خطوط رواية منزّلة: كل خط يغطي نحو 12 صفحة، ويُحمّل عند الاقتراب منها.
class RiwayahFonts {
  RiwayahFonts._(this.recitation, RiwayahData data)
      : _startPages = data.fontStartPages,
        basmala = data.basmala,
        ayahAudio = data.ayahAudio,
        drawnPages = data.pagesPerFile == null
            ? null
            : DrawnPages(recitation, data.pagesPerFile!);

  /// الخطوط المسجّلة تبقى طوال التشغيل، لذا نسخة واحدة لكل رواية.
  factory RiwayahFonts.of(QuranRecitation recitation, RiwayahData data) =>
      _instances[recitation] ??= RiwayahFonts._(recitation, data);

  static final Map<QuranRecitation, RiwayahFonts> _instances = {};

  final QuranRecitation recitation;
  final List<int> _startPages;
  final String basmala;

  /// انظر [RiwayahData.ayahAudio].
  final Map<String, List<List<int>>> ayahAudio;

  /// صفحات الرواية إن كانت مرسومة؛ عندها يُستعمل الخط خارج الصفحة وحده:
  /// التكبير وعرض الآية المفردة والبسملة.
  final DrawnPages? drawnPages;
  final Set<int> _ready = {};
  final Map<int, Future<void>> _loading = {};

  /// يُستدعى إذا تعذّرت قراءة خط، كأن تُحذف ملفات الرواية أثناء العرض.
  static void Function(QuranRecitation recitation)? onFailure;

  int _fontOf(int page) {
    var font = _startPages.length;
    while (font > 1 && _startPages[font - 1] > page) {
      font--;
    }
    return font;
  }

  /// عائلة خط الصفحة (1-based). الخط أحادي اللون فيصلح للفاتح والداكن.
  String familyOf(int page) => '${recitation.name}${_fontOf(page)}';

  /// البسملة مرسومة في الخط الأول وحده.
  String get basmalaFamily => '${recitation.name}1';

  bool isPageReady(int page) =>
      _ready.contains(1) && _ready.contains(_fontOf(page));

  Future<void> ensurePages(int center, int radius) => Future.wait({
        1,
        for (var p = center - radius; p <= center + radius; p++)
          if (p >= 1 && p <= 604) _fontOf(p),
      }.map(_load));

  Future<void> _load(int font) => _loading[font] ??= () async {
        try {
          final name = '${'$font'.padLeft(2, '0')}.ttf.gz';
          final bytes = await compute(QuranFontsService._gunzip,
              await RiwayahFilesService.read(recitation, name));
          await loadFontFromList(bytes, fontFamily: '${recitation.name}$font');
          _ready.add(font);
        } catch (e, st) {
          _loading.remove(font);
          log('Riwayah font $font failed: $e',
              name: 'RiwayahFonts', stackTrace: st);
          onFailure?.call(recitation);
        }
      }();
}
