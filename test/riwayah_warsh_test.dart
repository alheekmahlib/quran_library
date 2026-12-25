import 'dart:convert';
import 'dart:io' as io;

import 'package:crypto/crypto.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_storage/get_storage.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:quran_library/quran_library.dart';

class _FakePathProvider extends PathProviderPlatform {
  _FakePathProvider(this.docsPath);

  final String docsPath;

  @override
  Future<String?> getApplicationDocumentsPath() async => docsPath;
}

/// التبديل يعيد بناء الواجهة كلها، ولا واجهة في هذه الاختبارات.
class _Binding extends AutomatedTestWidgetsFlutterBinding {
  @override
  void scheduleWarmUpFrame() {}
}

const warsh = QuranRecitation.warsh;
const hafs = QuranRecitation.hafsMushafTajweed;

void main() {
  _Binding();
  io.HttpOverrides.global = null;

  final data = io.File('test/fixtures/warsh.json.gz').readAsBytesSync();
  final riwayah = RiwayahData.parse(data);
  final ayahs = [for (final s in riwayah.surahs) ...s.ayahs];

  AyahModel at(int surah, int ayah) =>
      riwayah.surahs[surah - 1].ayahs[ayah - 1];

  group('بيانات ورش', () {
    test('العدّ المدني، وكل آيات حفص مغطّاة بترتيبها', () {
      expect(riwayah.surahs, hasLength(114));
      expect(ayahs, hasLength(6214));
      // بسملة الفاتحة آية في حفص وحده.
      var next = 2;
      for (final a in ayahs) {
        // تبدأ الآية بعد سابقتها، أو داخل آية حفص نفسها إذا كانت جزءًا منها.
        expect(a.hafsFirstUQ, anyOf(next, next - 1),
            reason: '${a.surahNumber}:${a.ayahNumber}');
        expect(a.hafsLastUQ, greaterThanOrEqualTo(a.hafsFirstUQ));
        final surah = a.surahNumber!;
        expect(HafsNumbering.of(a.hafsFirstUQ).surah, surah);
        expect(HafsNumbering.of(a.hafsLastUQ).surah, surah);
        next = a.hafsLastUQ + 1;
      }
      expect(next, HafsNumbering.ayahsCount + 1);
    });

    test('الصفحات والأجزاء والأرباع تتزايد إلى نهايتها', () {
      for (var i = 1; i < ayahs.length; i++) {
        expect(ayahs[i].page, greaterThanOrEqualTo(ayahs[i - 1].page));
        expect(ayahs[i].juz, greaterThanOrEqualTo(ayahs[i - 1].juz));
        expect(ayahs[i].hizb, greaterThanOrEqualTo(ayahs[i - 1].hizb!));
      }
      expect(ayahs.last.page, 604);
      expect(ayahs.last.juz, 30);
      expect(ayahs.last.hizb, 240);
    });

    test('كل كلمة تُرسم مرة واحدة في موضعها، وكل آية تنتهي مرة واحدة', () {
      final uq = {
        for (final a in ayahs) (a.surahNumber!, a.ayahNumber): a.ayahUQNumber
      };
      final renderer = QpcV4PageRenderer(
        store: riwayah.store,
        ayahUqResolver: ({required surahNumber, required ayahNumber}) =>
            uq[(surahNumber, ayahNumber)]!,
      );
      final drawn = <(int, int, int)>[];
      final ends = <int>[];
      final basmalas = <int>[];
      for (var page = 1; page <= 604; page++) {
        for (final block in renderer.buildPage(pageNumber: page)) {
          if (block is QpcV4BasmallahBlock) basmalas.add(block.surahNumber);
          if (block is! QpcV4AyahLineBlock) continue;
          for (final seg in block.segments) {
            expect(seg.glyphs, isNot(contains('\u202F')));
            drawn.add((seg.surahNumber, seg.ayahNumber, seg.wordNumber));
            if (seg.isAyahEnd) ends.add(seg.ayahUq);
          }
        }
      }
      final words = [
        for (final w in riwayah.store.wordsById.values)
          if (w.text.isNotEmpty) (w.surah, w.ayah, w.wordIndex)
      ];
      expect(drawn, words);
      expect(ends, [for (final a in ayahs) a.ayahUQNumber]);
      // بسملة قبل كل سورة إلا التوبة، والفاتحة منها لأنها لا تُعدّ آية.
      expect(basmalas, [
        for (var s = 1; s <= 114; s++)
          if (s != 9) s
      ]);
    });

    test('الكلمات من اليمين إلى اليسار ورقم الآية بعد آخرها', () {
      final words = [
        for (var id = 1; id <= 4; id++) riwayah.store.wordsById[id]!.text,
      ];
      final parts = [...words, '١\u202F\u202F', words.first, '٢\u202F\u202F'];
      final painter = TextPainter(
        textDirection: TextDirection.rtl,
        text: TextSpan(children: [for (final p in parts) TextSpan(text: p)]),
      )..layout();
      var offset = 0;
      double? previous;
      for (final part in parts) {
        final boxes = painter.getBoxesForSelection(TextSelection(
            baseOffset: offset, extentOffset: offset + part.trim().length));
        final left = boxes
            .where((b) => b.right > b.left)
            .map((b) => b.left)
            .reduce((a, b) => a < b ? a : b);
        if (previous != null) expect(left, lessThan(previous), reason: part);
        previous = left;
        offset += part.length;
      }
    });

    test('علامات الوقف في النص كما في المطبوع', () {
      List<String> words(int surah, int ayah) =>
          at(surah, ayah).text.split(' ');
      const waqf = '\u08cc';
      // المطبوع: ص على «للعالمين» و«يوم»، ولا علامة على «أهلها».
      expect(words(6, 91)[15], endsWith(waqf));
      expect(words(7, 122)[16], isNot(contains(waqf)));
      expect(words(43, 65)[9], endsWith(waqf));
    });

    test('فاتحة ورش: الحمد لله أولها وتنتهي بسبع آيات', () {
      expect(riwayah.surahs.first.ayahs, hasLength(7));
      // الآية الأولى تقابل الثانية في حفص، والسادسة والسابعة من سابعته.
      expect(at(1, 1).hafsFirstUQ <= 2 && at(1, 1).hafsLastUQ == 2, isTrue);
      expect((at(1, 6).hafsFirstUQ, at(1, 6).hafsLastUQ), (7, 7));
      expect((at(1, 7).hafsFirstUQ, at(1, 7).hafsLastUQ), (7, 7));
      // «الم» آية مستقلة في حفص وحده.
      expect((at(2, 1).hafsFirstUQ, at(2, 1).hafsLastUQ), (8, 9));
    });
  });

  group('التنزيل والتبديل', () {
    late io.Directory docs;
    late io.HttpServer server;
    late Map<String, List<int>> served;
    late QuranCtrl ctrl;
    final requests = <String>[];

    setUpAll(() async {
      docs = await io.Directory.systemTemp.createTemp('riwayah_test_');
      PathProviderPlatform.instance = _FakePathProvider(docs.path);
      await GetStorage.init();

      // خط صغير مكان خطوط الصفحات: يُختبر هنا المسار لا الرسم.
      final font = io.gzip
          .encode(io.File('assets/fonts/Cairo-Regular.ttf').readAsBytesSync());
      served = {
        'warsh.json.gz': data,
        for (var i = 1; i <= 50; i++)
          '${'$i'.padLeft(2, '0')}.ttf.gz': [...font],
      };
      RiwayahFilesService.debugSetFiles(warsh, [
        for (final e in served.entries)
          (
            name: e.key,
            bytes: e.value.length,
            sha256: sha256.convert(e.value).toString(),
          ),
      ]);
      server = await io.HttpServer.bind(io.InternetAddress.loopbackIPv4, 0);
      server.listen((request) {
        final name = request.uri.pathSegments.last;
        requests.add(name);
        final bytes = served[name];
        if (bytes == null) {
          request.response.statusCode = 404;
        } else {
          request.response.contentLength = bytes.length;
          request.response.add(bytes);
        }
        request.response.close();
      });
      RiwayahFilesService.baseUrl = 'http://127.0.0.1:${server.port}';
      ctrl = QuranCtrl.instance;
      await ctrl.loadQuranDataV3();
    });

    tearDownAll(() async {
      await server.close(force: true);
      await docs.delete(recursive: true);
    });

    io.Directory folder() => io.Directory('${docs.path}/riwayat/warsh');

    test('رواية غير منزّلة لا تُعرض', () async {
      expect(await RiwayahFilesService.isDownloaded(warsh), isFalse);
      await ctrl.selectRecitation(warsh);
      expect(ctrl.isHafs, isTrue);
      expect(ctrl.state.allAyahs, hasLength(6236));
    });

    test('ملف مغاير يُرفض ولا يبقى على الجهاز', () async {
      final good = served['07.ttf.gz']!;
      served['07.ttf.gz'] = [...good]..[100] ^= 1;
      expect(await ctrl.downloadRecitation(warsh), isFalse);
      expect(io.File('${folder().path}/07.ttf.gz').existsSync(), isFalse);
      expect(
          folder().listSync().where((f) => f.path.endsWith('.part')), isEmpty);
      served['07.ttf.gz'] = good;
    });

    test('المحاولة التالية تُكمل الناقص وحده', () async {
      final kept = folder().listSync().map((f) => f.uri.pathSegments.last);
      expect(kept, isNotEmpty);
      final before = kept.toSet();
      requests.clear();
      final progress = <double>[];
      final sub = ctrl.state.recitationDownloadProgress.listen(progress.add);
      expect(await ctrl.downloadRecitation(warsh), isTrue);
      await sub.cancel();
      expect(requests.toSet().intersection(before), isEmpty);
      expect(requests.length + before.length, 51);
      expect(progress.last, 1.0);
      expect(ctrl.state.downloadedRecitations, contains(warsh));
    });

    test('ورش: النص والعدّ والخط والقراء، والموضع محفوظ', () async {
      final hafsAyah = ctrl.surahs[17].ayahs[9]; // الكهف ١٠
      ctrl.state.currentPageNumber.value = hafsAyah.page;
      ctrl.toggleAyahSelection(hafsAyah.ayahUQNumber);

      await ctrl.selectRecitation(warsh);

      expect(ctrl.currentRecitation, warsh);
      expect(ctrl.isHafs, isFalse);
      expect(ctrl.isQpcV4Enabled, isTrue);
      expect(ctrl.ayahs, hasLength(6214));
      expect(ctrl.selectedAyahsByUnequeNumber, isEmpty);
      expect(ctrl.state.currentPageNumber.value,
          inInclusiveRange(hafsAyah.page - 1, hafsAyah.page + 1));
      final page = ctrl.state.currentPageNumber.value;
      expect(QuranFontsService.isPageReady(page), isTrue);
      expect(ctrl.getFontPath(page - 1, isDark: true),
          ctrl.getFontPath(page - 1, isDark: false));
      expect(ctrl.getFontPath(0, isDark: false), 'warsh1');
      expect(ctrl.getFontPath(603, isDark: false), 'warsh50');
      expect(ctrl.getQpcLayoutBlocksForPageSync(page), isNotEmpty);
      expect(ReadersConstants.activeAyahReaders.map((r) => r.name),
          ['عبد الباسط']);
      expect(ReadersConstants.activeSurahReaders.map((r) => r.name),
          ['عبد الباسط', 'محمود الحصري']);
    });

    test('ملفات آيات عبد الباسط، ومنها السورتان المختلف ترقيمهما', () {
      final reader = ReadersConstants.activeAyahReaders.single;
      const base =
          'https://everyayah.com/data/warsh/warsh_Abdul_Basit_128kbps/';
      final own = '${RiwayahFilesService.baseUrl}/warsh/audio/';
      String url(String n) => reader.ayahUrl('${reader.readerNamePath}/$n.mp3');
      expect(url('002001'), '${base}002001.mp3');
      expect(url('026209'), '${base}026209.mp3');
      expect(url('026210'), '${own}026210.mp3');
      expect(url('026211'), '${base}026212.mp3');
      expect(url('026226'), '${base}026227.mp3');
      expect(url('067008'), '${base}067008.mp3');
      expect(url('067009'), '${own}067009.mp3');
      expect(url('067010'), '${own}067010.mp3');
      expect(url('067011'), '${base}067010.mp3');
      expect(url('067031'), '${base}067030.mp3');
      expect(ctrl.surahs[25].ayahs, hasLength(226));
      expect(ctrl.surahs[66].ayahs, hasLength(31));
    });

    test('التفسير والترجمة لآيات حفص المقابلة', () {
      final tafsir = TafsirCtrl.instance;
      TafsirTableData row(int uq) {
        final p = HafsNumbering.of(uq);
        return TafsirTableData(
            id: uq,
            tafsirText: 'تفسير $uq',
            ayahNum: p.ayah,
            pageNum: 1,
            surahNum: p.surah);
      }

      final alm = ctrl.surahs[1].ayahs.first;
      expect(tafsir.tafsirOf(alm, row).tafsirText, 'تفسير 8\n\nتفسير 9');
      expect(
          tafsir.tafsirOf(ctrl.surahs[0].ayahs[6], row).tafsirText, 'تفسير 7');

      final joined = tafsir.translationOf(
          alm,
          (s, a) => TranslationModel(
                surahAyah: '$s:$a',
                text: 'T$a<sup foot_note="$s$a">1</sup>',
                footnotes: {'$s$a': 'note $a'},
              ))!;
      expect(joined.cleanText, 'T1 (1) T2 (2)');
      expect(
          joined.orderedFootnotesWithNumbers.map((e) => (e.key, e.value.value)),
          [(1, 'note 1'), (2, 'note 2')]);
    });

    test('الإشارات تنتقل بين العدّين وتعود كما حُفظت', () async {
      final marks = BookmarksCtrl.instance;
      final hafsUq = HafsNumbering.uqOf(2, 255);
      await ctrl.selectRecitation(hafs);
      expect(ctrl.ayahs, hasLength(6236));
      final original = ctrl.getAyahByUq(hafsUq);
      marks.initBookmarks();
      marks.saveBookmark(
        surahName: 'البقرة',
        ayahId: hafsUq,
        ayahNumber: original.ayahNumber,
        page: original.page,
        colorCode: 0xAAFFD354,
      );
      BookmarkModel saved() => marks.bookmarks.values
          .expand((l) => l)
          .firstWhere((b) => b.ayahId > 0);
      String stored() =>
          jsonEncode(GetStorage().read<List<dynamic>>('bookmarks') ?? const []);
      final before = stored();

      await ctrl.selectRecitation(warsh);
      final shown = ctrl.getAyahByUq(saved().ayahId);
      expect(shown.surahNumber, 2);
      expect(shown.hafsFirstUQ <= hafsUq && hafsUq <= shown.hafsLastUQ, isTrue);
      expect(saved().ayahNumber, shown.ayahNumber);
      expect(saved().page, shown.page);
      expect(stored(), before);

      await ctrl.selectRecitation(hafs);
      expect(saved().ayahId, hafsUq);
      expect(saved().ayahNumber, 255);
      expect(saved().page, original.page);
    });

    test('العودة إلى حفص تعيد خطوطه وقراءه', () {
      expect(QuranFontsService.riwayahFonts, isNull);
      expect(ctrl.getFontPath(0, isDark: false), isNot(startsWith('warsh')));
      expect(ReadersConstants.activeAyahReaders.length, greaterThan(5));
      expect(ctrl.getAyahByUq(1).ayaTextEmlaey, contains('بسم'));
    });

    test('حذف الرواية المعروضة يعود إلى حفص', () async {
      await ctrl.selectRecitation(warsh);
      expect(ctrl.isHafs, isFalse);
      await ctrl.deleteRecitation(warsh);
      expect(ctrl.isHafs, isTrue);
      expect(folder().existsSync(), isFalse);
      expect(ctrl.state.downloadedRecitations, [hafs]);
    });
  });
}
