part of '/quran.dart';

/// صفحة مصحف مرسومة كما طُبعت، لا خط لها: مسارات من ملفات مجمع الملك فهد.
///
/// يصف صيغة الملف `tool/riwayat/svg_pages.py`.
class DrawnPageData {
  DrawnPageData._(this.box, this.rows, this.ayahs, this._draws);

  /// حدود الصفحة في إحداثياتها.
  final Rect box;

  /// أسطر الصفحة بترتيب أسطر النص: لكل سطر أعلاه وارتفاعه.
  final List<({double top, double height})> rows;
  final List<DrawnAyah> ayahs;
  final List<List<_Draw>> _draws;

  /// عدد رسوم كل سطر.
  @visibleForTesting
  List<int> get drawCounts => [for (final row in _draws) row.length];

  /// يفك الملف في خيط مستقل، ثم يبني المسارات هنا لأنها لا تنتقل بين الخيوط.
  static Future<DrawnPageData> load(Uint8List file) async {
    final (header, commands, coords) = await compute(_unpack, file);
    final [left, top, width, height] = _doubles(header['box']);
    final box = Rect.fromLTWH(left, top, width, height);
    final rows = [
      for (final r in header['rows'] as List)
        (top: _doubles(r)[0], height: _doubles(r)[1]),
    ];
    final evenOdd = [for (final p in header['paths'] as List) p[2] == 1];
    final draws = [for (final _ in rows) <_Draw>[]];
    var row = 0;
    for (final d in (header['draws'] as List).cast<List>()) {
      if (d[0] != row) {
        // سطر واحد في كل دورة كي لا يتأخر إطار أثناء التقليب.
        await Future<void>.delayed(Duration.zero);
        row = d[0] as int;
      }
      final index = d[1] as int;
      final path = _path(commands[index], coords[index], _doubles(d[2]))
        ..fillType =
            evenOdd[index] ? PathFillType.evenOdd : PathFillType.nonZero;
      // بقايا الطباعة خارج الصفحة، كترويسة صفحة 580 في قالون ورقمها.
      if (!box.overlaps(path.getBounds())) continue;
      draws[row].add((path: path, ayah: d[4] as int));
    }
    return DrawnPageData._(
      box,
      rows,
      [
        for (final a in (header['ayahs'] as List).cast<List>())
          DrawnAyah._(a[0] as int, a[1] as int, [
            for (final outline in a[2] as List)
              Path()..addPolygon(_points(_doubles(outline)), true),
          ]),
      ],
      draws,
    );
  }

  static List<double> _doubles(dynamic list) =>
      [for (final n in list as List) (n as num).toDouble()];

  static List<Offset> _points(List<double> xy) =>
      [for (var i = 0; i < xy.length; i += 2) Offset(xy[i], xy[i + 1])];

  static (Map<String, dynamic>, List<Uint8List>, List<Float64List>) _unpack(
      Uint8List file) {
    final bytes =
        Uint8List.fromList(const GZipDecoder().decodeBytes(file, verify: true));
    if (String.fromCharCodes(bytes.sublist(0, 4)) != 'QPG1') {
      throw const FormatException('not a page file');
    }
    final headerEnd =
        8 + ByteData.sublistView(bytes).getUint32(4, Endian.little);
    final header =
        jsonDecode(utf8.decode(Uint8List.sublistView(bytes, 8, headerEnd)))
            as Map<String, dynamic>;
    final sizes = (header['paths'] as List).cast<List>();
    var at = headerEnd;
    final commands = [
      for (final s in sizes)
        Uint8List.sublistView(bytes, at, at += s[0] as int),
    ];
    // عدد إحداثيات كل أمر: M L C Q Z
    const counts = [2, 2, 6, 4, 0];
    final coords = <Float64List>[];
    for (final path in commands) {
      final values =
          Float64List(path.fold<int>(0, (sum, c) => sum + counts[c]));
      final last = [0, 0];
      for (var i = 0; i < values.length; i++) {
        var value = 0, shift = 0, byte = 0;
        do {
          byte = bytes[at++];
          value |= (byte & 127) << shift;
          shift += 7;
        } while (byte > 127);
        last[i & 1] += value.isEven ? value >> 1 : -((value + 1) >> 1);
        values[i] = last[i & 1] / 1000;
      }
      coords.add(values);
    }
    if (at != bytes.length) throw const FormatException('damaged page');
    return (header, commands, coords);
  }

  /// [m]: مقياس x وy ثم إزاحتهما.
  static Path _path(Uint8List commands, Float64List c, List<double> m) {
    double x(int i) => c[i] * m[0] + m[2];
    double y(int i) => c[i] * m[1] + m[3];
    final path = Path();
    var i = 0;
    for (final command in commands) {
      switch (command) {
        case 0:
          path.moveTo(x(i), y(i + 1));
          i += 2;
        case 1:
          path.lineTo(x(i), y(i + 1));
          i += 2;
        case 2:
          path.cubicTo(x(i), y(i + 1), x(i + 2), y(i + 3), x(i + 4), y(i + 5));
          i += 6;
        case 3:
          path.quadraticBezierTo(x(i), y(i + 1), x(i + 2), y(i + 3));
          i += 4;
        default:
          path.close();
      }
    }
    return path;
  }
}

/// مسار من سطر. [ayah] ترتيب الآية التي يخصها رقمها وزخرفته، أو -1 للكتابة.
typedef _Draw = ({Path path, int ayah});

/// آية على صفحة مرسومة ومساحتها.
class DrawnAyah {
  const DrawnAyah._(this.surahNumber, this.ayahNumber, this.areas);

  final int surahNumber;
  final int ayahNumber;
  final List<Path> areas;
}

/// الصفحات المرسومة لرواية منزّلة. كل ملف يجمع عددًا من الصفحات المتتالية،
/// وتبقى في الذاكرة أقرب الصفحات استعمالًا وحدها.
class DrawnPages {
  DrawnPages(this.recitation, this.pagesPerFile);

  /// تكفي الصفحات التي يجهزها التقليب حول الصفحة، في عرض الصفحتين أيضًا.
  static const int _keptPages = 14;
  static const int _keptFiles = 2;

  final QuranRecitation recitation;
  final int pagesPerFile;
  final Map<int, DrawnPageData> _ready = {};
  final Map<int, Future<DrawnPageData?>> _loading = {};
  final Map<int, Future<Uint8List>> _files = {};

  /// الصفحة (1-based) إن كانت جاهزة.
  DrawnPageData? ready(int page) {
    final data = _ready.remove(page);
    // آخر المفاتيح أحدثها استعمالًا.
    if (data != null) _ready[page] = data;
    return data;
  }

  /// يجهّز الصفحة، أو يُرجع null إذا تعذّرت قراءة ملفها.
  Future<DrawnPageData?> load(int page) async =>
      ready(page) ?? await (_loading[page] ??= _load(page));

  Future<DrawnPageData?> _load(int page) async {
    final file = (page - 1) ~/ pagesPerFile;
    try {
      final data = await DrawnPageData.load(
          _slice(await _read(file), (page - 1) % pagesPerFile));
      _ready[page] = data;
      while (_ready.length > _keptPages) {
        _ready.remove(_ready.keys.first);
      }
      return data;
    } catch (e, st) {
      _files.remove(file);
      log('Page $page of ${recitation.name} failed: $e',
          name: 'DrawnPages', stackTrace: st);
      RiwayahFonts.onFailure?.call(recitation);
      return null;
    } finally {
      _loading.remove(page);
    }
  }

  Future<Uint8List> _read(int file) {
    final bytes = _files.remove(file) ??
        RiwayahFilesService.read(
            recitation, 'pages${'${file + 1}'.padLeft(2, '0')}.bin');
    _files[file] = bytes;
    while (_files.length > _keptFiles) {
      _files.remove(_files.keys.first);
    }
    return bytes;
  }

  /// يبدأ الملف بأحجام صفحاته، ثم الصفحات متتالية.
  Uint8List _slice(Uint8List file, int index) {
    final sizes = ByteData.sublistView(file);
    var start = pagesPerFile * 4;
    for (var i = 0; i < index; i++) {
      start += sizes.getUint32(i * 4, Endian.little);
    }
    return file.sublist(
        start, start + sizes.getUint32(index * 4, Endian.little));
  }
}
