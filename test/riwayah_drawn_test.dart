import 'dart:convert';
import 'dart:io' as io;
import 'dart:typed_data';

import 'package:dio/dio.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart' show SvgPicture;
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' show Get, Inst;
import 'package:quran_library/quran.dart' show LineRaster;
import 'package:quran_library/quran_library.dart';
import 'package:quran_library/src/audio/data/audio_file_fetcher.dart';
import 'package:quran_library/src/audio/data/mp3_piece.dart';

import 'quran_library_test_env.dart';

/// صفحات ملفات الاختبار: الفاتحة، وصفحة عادية، وصفحة تبدأ وسطها المائدة.
const fixturePages = [1, 3, 106];

/// الروايات المرسومة: عدد آياتها، وتلاوتها، وقارئها.
const riwayat = {
  QuranRecitation.qalun: (6214, 'mahmoud-husary/r5', 'محمود الحصري'),
  QuranRecitation.shubah: (6236, 'ali-hudhaifi/r3', 'علي الحذيفي'),
  QuranRecitation.douri: (6218, 'mahmoud-husary/r4', 'محمود الحصري'),
};

RiwayahData readRiwayah(QuranRecitation r) => RiwayahData.parse(
    io.File('test/fixtures/${r.name}.json.gz').readAsBytesSync());

void main() {
  for (final MapEntry(key: r, value: (count, audio, _)) in riwayat.entries) {
    _dataTests(r, count, audio);
  }
  _pieceTests();
  for (final MapEntry(key: r, value: (_, audio, reader)) in riwayat.entries) {
    _pagesTest(r, audio, reader);
  }

  test('الدوري: سورة الملك 31 آية كما في المطبوع', () {
    final mulk = readRiwayah(QuranRecitation.douri).surahs[66].ayahs;
    expect(mulk, hasLength(31));
    expect(mulk[9].ayaTextEmlaey, mulk[8].ayaTextEmlaey);
    expect(mulk[8].hafsFirstUQ, mulk[9].hafsFirstUQ);
  });

  /// ملف صفحة من مثلث واحد بين 10 و20 يُرسم مرة لكل إزاحة في [shifts].
  /// [parts]: عدد المثلثات في الرسم الواحد، بين كل اثنين 50.
  Uint8List pageFile(List<int> shifts, {int parts = 1}) {
    final header = utf8.encode(jsonEncode({
      'box': [0, 0, 100, 100],
      'rows': [
        [0, 100]
      ],
      'paths': [
        [4 * parts, 0, 0]
      ],
      'draws': [
        for (final dy in shifts)
          [
            0,
            0,
            [1, 1, 0, dy],
            0,
            -1
          ],
      ],
      'ayahs': <Object>[],
    }));
    List<int> number(int v) => [
          for (v = v < 0 ? -v * 2 - 1 : v * 2; v > 127; v >>= 7) v & 127 | 128,
          v
        ];
    return Uint8List.fromList(io.gzip.encode([
      ...'QPG1'.codeUnits,
      ...(ByteData(4)..setUint32(0, header.length, Endian.little))
          .buffer
          .asUint8List(),
      ...header,
      for (var i = 0; i < parts; i++) ...[0, 1, 1, 4],
      for (var i = 0; i < parts; i++)
        for (final v in [
          if (i == 0) ...[10000, 10000] else ...[-10000, 40000],
          ...[10000, 0, 0, 10000],
        ])
          ...number(v),
    ]));
  }

  test('ما طُبع خارج حدود الصفحة لا يُرسم', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final page = await DrawnPageData.load(pageFile([0, -15, -60]));
    // الأول داخلها، والثاني على حافتها، والثالث فوقها كترويسة الصفحة.
    expect(page.drawCounts, [2]);
  });

  test('بقية عنوان السورة فوق البسملة لا تُرسم', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final file = pageFile([0], parts: 2);
    expect((await DrawnPageData.load(file)).rowBounds(0),
        const Rect.fromLTRB(10, 10, 20, 70));
    // ما ينتهي في الثلث الأعلى من السطر بقية من العنوان، والباقي كما هو.
    final cleaned = await DrawnPageData.load(file, titleRemainsRow: 0);
    expect(cleaned.rowBounds(0), const Rect.fromLTRB(10, 60, 20, 70));
  });

  test('ملف صفحة تالف يُرفض', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final file = Uint8List.fromList(
        io.gzip.encode([...'QPG1'.codeUnits, 2, 0, 0, 0, ...'{}'.codeUnits]));
    await expectLater(DrawnPageData.load(file), throwsA(anything));
  });
}

void _dataTests(QuranRecitation r, int count, String audio) {
  final riwayah = readRiwayah(r);
  final ayahs = [for (final s in riwayah.surahs) ...s.ayahs];
  final uq = {
    for (final a in ayahs) (a.surahNumber!, a.ayahNumber): a.ayahUQNumber
  };
  final renderer = QpcV4PageRenderer(
    store: riwayah.store,
    ayahUqResolver: ({required surahNumber, required ayahNumber}) =>
        uq[(surahNumber, ayahNumber)]!,
  );

  group('بيانات ${r.name}', () {
    test('العدّ، وكل آيات حفص مغطّاة بترتيبها', () {
      expect(riwayah.surahs, hasLength(114));
      expect(ayahs, hasLength(count));
      // بسملة الفاتحة آية في حفص وشعبة.
      var next = r == QuranRecitation.shubah ? 1 : 2;
      for (final a in ayahs) {
        expect(a.hafsFirstUQ, anyOf(next, next - 1),
            reason: '${a.surahNumber}:${a.ayahNumber}');
        expect(HafsNumbering.of(a.hafsFirstUQ).surah, a.surahNumber);
        expect(HafsNumbering.of(a.hafsLastUQ).surah, a.surahNumber);
        next = a.hafsLastUQ + 1;
      }
      expect(next, HafsNumbering.ayahsCount + 1);
      expect(
          (ayahs.last.page, ayahs.last.juz, ayahs.last.hizb), (604, 30, 240));
    });

    test('أسطر الصفحات تحمل نص الآيات كاملًا مرة واحدة', () {
      final drawn = <int, StringBuffer>{};
      final ends = <int>[];
      for (var page = 1; page <= 604; page++) {
        final blocks = renderer.buildPage(pageNumber: page);
        expect(blocks, hasLength(page < 3 ? 8 : 15), reason: 'صفحة $page');
        for (final block in blocks.whereType<QpcV4AyahLineBlock>()) {
          for (final seg in block.segments) {
            (drawn[seg.ayahUq] ??= StringBuffer()).write(seg.glyphs);
            if (seg.isAyahEnd) ends.add(seg.ayahUq);
          }
        }
      }
      expect(ends, [for (final a in ayahs) a.ayahUQNumber]);
      for (final a in ayahs) {
        expect(drawn[a.ayahUQNumber]!.toString().replaceAll('\u00A0', ' '),
            '${a.text} ');
      }
    });

    test('لكل آية موضع في تلاوة السورة', () {
      final surahs = riwayah.ayahAudio[audio]!;
      expect([for (final s in surahs) s.length - 2],
          [for (final s in riwayah.surahs) s.ayahs.length]);
      for (final [size, ...starts] in surahs) {
        expect(starts, [...starts]..sort());
        expect(starts.last, lessThanOrEqualTo(size));
      }
    });
  });
}

void _pieceTests() {
  group('مقطع من ملف سورة', () {
    late io.HttpServer server;
    late io.Directory folder;
    final file = List.generate(1000, (i) => i & 255);

    setUpAll(() async {
      io.HttpOverrides.global = null;
      folder = await io.Directory.systemTemp.createTemp('mp3_piece_');
      server = await io.HttpServer.bind(io.InternetAddress.loopbackIPv4, 0);
      server.listen((request) {
        final range = RegExp(r'bytes=(\d+)-(\d+)')
            .firstMatch(request.headers.value('range') ?? '');
        final response = request.response;
        if (range == null || request.uri.path == '/no-range.mp3') {
          response.add(file);
        } else {
          final from = int.parse(range[1]!), to = int.parse(range[2]!);
          response
            ..statusCode = 206
            ..headers.set('content-range', 'bytes $from-$to/${file.length}')
            ..add(file.sublist(from, to + 1));
        }
        response.close();
      });
    });
    tearDownAll(() async {
      await server.close(force: true);
      await folder.delete(recursive: true);
    });

    String url(String name, {int size = 1000}) => Mp3Piece(
          url: 'http://127.0.0.1:${server.port}/$name.mp3',
          start: 300,
          end: 420,
          fileSize: size,
        ).toString();

    test('يُنزَّل وحده، حتى مع منزّل مخصّص للملفات الكاملة', () async {
      final path = '${folder.path}/002001.mp3';
      AudioFileFetcher.downloader =
          (url, {onProgress, cancelToken}) => throw StateError('ملف كامل');
      addTearDown(() => AudioFileFetcher.downloader = null);
      expect(await AudioFileFetcher.fetch(url('002'), path), isTrue);
      expect(io.File(path).readAsBytesSync(), file.sublist(300, 420));
    });

    test('ملف تغيّر على الخادم أو خادم يرسله كاملًا: لا صوت بدل صوت خاطئ',
        () async {
      final path = '${folder.path}/002002.mp3';
      expect(
          await AudioFileFetcher.fetch(url('002', size: 999), path), isFalse);
      expect(await AudioFileFetcher.fetch(url('no-range'), path), isFalse);
      expect(io.File(path).existsSync(), isFalse);
      expect(folder.listSync().where((f) => f.path.contains('.part')), isEmpty);
      await expectLater(
          Mp3Piece.parse(url('no-range'))!.fetch(Dio()), throwsException);
    });

    test('رابط ملف كامل ليس مقطعًا', () {
      expect(Mp3Piece.parse('https://everyayah.com/data/x/002001.mp3'), isNull);
    });
  });
}

void _pagesTest(QuranRecitation r, String audio, String readerName) {
  testWidgets('صفحات ${r.name}: العرض والتحديد والعلامة وعرض السورة',
      (tester) async {
    final riwayah = readRiwayah(r);
    final uq = {
      for (final s in riwayah.surahs)
        for (final a in s.ayahs) (a.surahNumber!, a.ayahNumber): a.ayahUQNumber
    };
    late QuranCtrl ctrl;
    await tester.runAsync(() async {
      final docs = await initQuranLibraryForTest();
      await installDrawnForTest(docs, r);
      ctrl = QuranCtrl.instance;
      ctrl.state.currentPageNumber.value = 3;
      await ctrl.selectRecitation(r);
    });
    expect(ctrl.currentRecitation, r);
    // البسملة آية من الفاتحة في شعبة، فلا تُعرض سطرًا قبلها.
    expect(ctrl.isBasmalahAyah, r == QuranRecitation.shubah);
    expect(ReadersConstants.activeAyahReaders.first.name, readerName);
    expect(ReadersConstants.activeSurahReaders.first.name, readerName);
    final reader = ReadersConstants.activeAyahReaders.first;
    final piece =
        Mp3Piece.parse(reader.ayahUrl('${reader.readerNamePath}/002007.mp3'))!;
    final baqarah = riwayah.ayahAudio[audio]![1];
    expect(piece.url, 'https://cdn.mp3quran.net/audio/$audio/002.mp3');
    expect((piece.start, piece.end, piece.fileSize),
        (baqarah[7], baqarah[8], baqarah[0]));

    tester.view.physicalSize = const Size(828, 1792);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    // كل آيات الصفحات: وسط كل مساحة يخص آيتها وحدها.
    final data = <int, DrawnPageData>{};
    await tester.runAsync(() async {
      for (final page in fixturePages) {
        await ctrl.prewarmQpcV4Pages(page - 1);
        data[page] =
            (await QuranFontsService.riwayahFonts!.drawnPages!.load(page))!;
        expect(data[page]!.rows,
            hasLength(ctrl.getQpcLayoutBlocksForPageSync(page).length));
        expect(
          [
            for (final a in data[page]!.ayahs) uq[(a.surahNumber, a.ayahNumber)]
          ],
          {
            for (final b in ctrl
                .getQpcLayoutBlocksForPageSync(page)
                .whereType<QpcV4AyahLineBlock>())
              for (final s in b.segments) s.ayahUq,
          },
        );
      }
    });

    final pressed = <(int, int)>[];
    var pageTaps = 0;
    Future<void> show(int page, {int? surah, BannerStyle? banner}) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: GestureDetector(
            onTap: () => pageTaps++,
            child: Center(
              child: Builder(
                builder: (context) => PageBuild(
                  pageIndex: page - 1,
                  surahNumber: null,
                  surahFilterNumber: surah,
                  bannerStyle: banner,
                  isDark: false,
                  surahNameStyle: null,
                  onSurahBannerPress: null,
                  basmalaStyle: null,
                  textColor: Colors.black,
                  bookmarks: const {},
                  onAyahLongPress: (_, ayah) =>
                      pressed.add((ayah.surahNumber!, ayah.ayahNumber)),
                  bookmarkList: null,
                  ayahIconColor: Colors.brown,
                  showAyahBookmarkedIcon: true,
                  bookmarksAyahs: const [],
                  bookmarksColor: null,
                  ayahSelectedBackgroundColor: null,
                  isFontsLocal: false,
                  fontsName: '',
                  ayahBookmarked: [uq[(2, 7)]!],
                  context: context,
                  quranCtrl: ctrl,
                ),
              ),
            ),
          ),
        ),
      ));
      await pumpUntil(
          tester, () => find.byType(LineRaster).evaluate().isNotEmpty);
    }

    for (final page in fixturePages) {
      pressed.clear();
      await show(page);
      final paper = tester.getRect(find.descendant(
          of: find.byType(PageBuild), matching: find.byType(AspectRatio)));
      final drawn = data[page]!;
      for (final ayah in drawn.ayahs) {
        final area = ayah.areas.last;
        final bounds = area.getBounds();
        final inside = [
          for (var x = bounds.left + 3; x < bounds.right; x += 5)
            Offset(x, bounds.bottom - 5),
        ].firstWhere(area.contains);
        await tester.longPressAt(paper.topLeft +
            (inside - drawn.box.topLeft) * (paper.width / drawn.box.width));
        await tester.pump();
      }
      expect(pressed,
          [for (final a in drawn.ayahs) (a.surahNumber, a.ayahNumber)]);
      // ضغطة قصيرة تصل إلى الصفحة كما في صفحات الخطوط.
      pageTaps = 0;
      await tester.tapAt(paper.center);
      expect(pageTaps, 1);
    }

    // علامة الآية مكان رقمها، ثم سورة واحدة من صفحة فيها سورتان.
    await show(3);
    expect(find.byType(LineRaster), findsNWidgets(15));
    expect(find.byType(SurahHeaderWidget), findsNothing);
    await show(106);
    expect(find.byType(SurahHeaderWidget), findsOneWidget);
    expect(find.byType(LineRaster), findsNWidgets(14));
    // بنر السورة في الفراغ بين السطرين، أيًّا كانت مقاسات نمطه.
    for (final style in [
      null,
      BannerStyle(bannerSvgWidth: 900, bannerSvgHeight: 90),
      BannerStyle(bannerSvgWidth: 60),
    ]) {
      await show(106, banner: style);
      final ornament = tester.getRect(find.descendant(
          of: find.byType(SurahHeaderWidget),
          matching: find.byType(SvgPicture)));
      final lines = [
        for (final e in find.byType(LineRaster).evaluate())
          tester.getRect(find.byWidget(e.widget)),
      ];
      final title = ctrl
          .getQpcLayoutBlocksForPageSync(106)
          .indexWhere((b) => b is QpcV4SurahHeaderBlock);
      expect(ornament.center.dy,
          closeTo((lines[title - 1].bottom + lines[title].top) / 2, 1));
      expect(ornament.top, greaterThan(lines[title - 1].bottom));
      expect(ornament.bottom, lessThan(lines[title].top));
      // ولا يصغر حتى يخالف حجم السطر.
      final pitch = tester.getSize(find.byType(AspectRatio).first).height / 15;
      expect(ornament.height, closeTo(pitch * .95, pitch * .02));
    }

    final counts = <int>[];
    for (final surah in [4, 5]) {
      await show(106, surah: surah);
      expect(find.byType(SurahHeaderWidget), findsNothing);
      counts.add(find.byType(LineRaster).evaluate().length);
    }
    expect(counts.reduce((a, b) => a + b), 14);

    // اللمس أثناء التمرير التلقائي يوقفه ثم يستأنفه.
    final scroll = Get.put(AutoScrollCtrl())..startAutoScroll(3);
    await tester.pumpWidget(MaterialApp(
      // خط الاختبار أعرض من خطوط رأس الصفحة.
      builder: (_, child) =>
          MediaQuery.withClampedTextScaling(maxScaleFactor: .5, child: child!),
      home: Scaffold(
        body: Builder(
          builder: (context) => AutoScrollPageView(
            quranCtrl: ctrl,
            autoScrollCtrl: scroll,
            isDark: false,
            languageCode: 'ar',
            onPagePress: null,
            circularProgressWidget: null,
            bookmarkList: const [],
            ayahSelectedFontColor: null,
            textColor: Colors.black,
            ayahIconColor: Colors.brown,
            showAyahBookmarkedIcon: true,
            onAyahLongPress: null,
            bookmarksColor: null,
            surahNameStyle: null,
            bannerStyle: null,
            basmalaStyle: null,
            onSurahBannerPress: null,
            surahNumber: null,
            ayahSelectedBackgroundColor: null,
            fontsName: '',
            ayahBookmarked: const [],
            isAyahBookmarked: null,
            parentContext: context,
            isFontsLocal: false,
          ),
        ),
      ),
    ));
    await pumpUntil(
        tester, () => find.byType(LineRaster).evaluate().isNotEmpty);
    for (final isPaused in [true, false]) {
      await tester.tapAt(tester.getCenter(find.byType(LineRaster).at(3)));
      await tester.pump();
      expect(scroll.state.isPaused.value, isPaused);
    }
    scroll.stopAutoScroll();

    // البحث بعدّ الرواية: «الم» آية مستقلة في شعبة وجزء من أول آية في غيره.
    final found = ctrl.search('ذلك الكتاب لا ريب').single;
    expect((found.surahNumber, found.ayahNumber),
        (2, r == QuranRecitation.shubah ? 2 : 1));

    // الحذف يعيد حفصًا.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    await tester.runAsync(() => ctrl.deleteRecitation(r));
    expect(QuranFontsService.riwayahFonts, isNull);
    expect(ctrl.ayahs, hasLength(6236));
  });
}
