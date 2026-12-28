import 'dart:async';
import 'dart:io' as io;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_library/quran_library.dart';

import 'quran_library_test_env.dart';

const _riwayat = [
  QuranRecitation.warsh,
  QuranRecitation.qalun,
  QuranRecitation.shubah,
  QuranRecitation.douri,
];

RiwayahData _data(QuranRecitation r) => RiwayahData.parse(
    io.File('test/fixtures/${r.name}.json.gz').readAsBytesSync());

void main() {
  for (final r in _riwayat) {
    test('${r.name}: لكل آية عند كل قارئ موضع في ملف سورتها', () {
      final riwayah = _data(r);
      final positions = {
        ...riwayah.ayahAudio,
        ...RiwayahData.parseAyahAudio(
            io.File('assets/jsons/${r.name}_ayah_audio.json.gz')
                .readAsBytesSync()),
      };
      final readers = ReadersConstants.riwayahAyahReaders[r]!;
      // قارئ ورش الأول له ملف لكل آية.
      final cut = readers.skip(r == QuranRecitation.warsh ? 1 : 0);
      expect(positions.keys, unorderedEquals(cut.map((x) => x.readerNamePath)));
      for (final reader in cut) {
        final surahs = positions[reader.readerNamePath]!;
        expect(surahs, hasLength(114));
        for (final (i, row) in surahs.indexed) {
          final where = '${reader.name} ${i + 1}';
          if (!reader.hasSurah(i + 1)) {
            expect(row, isEmpty, reason: where);
            continue;
          }
          final [size, ...starts] = row;
          expect(starts, hasLength(riwayah.surahs[i].ayahs.length + 1),
              reason: where);
          for (var a = 1; a < starts.length; a++) {
            expect(starts[a], greaterThan(starts[a - 1]), reason: where);
          }
          expect(starts.last, lessThanOrEqualTo(size), reason: where);
        }
      }
    });

    test('${r.name}: القراء مرقّمون بترتيبهم، وتلاوتهم للسور هي نفسها', () {
      final ayahs = ReadersConstants.riwayahAyahReaders[r]!;
      final surahs = ReadersConstants.riwayahSurahReaders[r]!;
      for (final list in [ayahs, surahs]) {
        expect([for (final x in list) x.index],
            [for (var i = 0; i < list.length; i++) i]);
        expect(
            {for (final x in list) x.readerNamePath}, hasLength(list.length));
      }
      for (final x in ayahs.skip(1)) {
        final same = surahs
            .singleWhere((s) => s.readerNamePath == '${x.readerNamePath}/');
        expect(same.name, x.name);
        expect(same.missingSurahs, x.missingSurahs);
      }
    });
  }

  testWidgets('سورة لا تسجيل لها: رسالة بدل التشغيل، ويتجاوزها التالي',
      (tester) async {
    late BuildContext context;
    late AudioCtrl audio;
    await tester.runAsync(() async {
      final docs = await initQuranLibraryForTest();
      await installWarshForTest(docs);
      audio = AudioCtrl.instance;
      await QuranCtrl.instance.selectRecitation(QuranRecitation.warsh);
    });
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: Builder(builder: (c) {
        context = c;
        return const SizedBox.expand();
      })),
    ));
    final reader = ReadersConstants.activeSurahReaders
        .singleWhere((x) => x.missingSurahs.contains(33));
    audio.state.surahReaderIndex.value = reader.index;
    audio.state.ayahReaderIndex.value = ReadersConstants.activeAyahReaders
        .singleWhere((x) => x.name == reader.name)
        .index;
    final message = find.textContaining('لا يوجد تسجيل لها بصوت');
    Future<void> dismiss() async {
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(seconds: 2));
      }
      expect(message, findsNothing);
    }

    audio.state.selectedSurahIndex.value = 31;
    unawaited(audio.playSurah(context: context, surahNumber: 33));
    await pumpFrames(tester, 5);
    expect(message, findsOneWidget);
    expect(audio.state.selectedSurahIndex.value, 31);
    expect(audio.state.audioPlayer.playing, isFalse);
    await dismiss();

    final ahzab = QuranCtrl.instance.surahs[32].ayahs.first.ayahUQNumber;
    unawaited(audio.playAyah(context, ahzab, playSingleAyah: false));
    await pumpFrames(tester, 5);
    expect(message, findsOneWidget);
    expect(audio.state.audioPlayer.playing, isFalse);
    expect(audio.state.isAudioPreparing.value, isFalse);
    await dismiss();

    unawaited(audio.playNextSurah());
    await pumpFrames(tester, 20);
    expect(audio.state.selectedSurahIndex.value, 33);
    unawaited(audio.playPreviousSurah());
    await pumpFrames(tester, 20);
    expect(audio.state.selectedSurahIndex.value, 31);

    unawaited(audio.state.stopAllAudio());
    await pumpFrames(tester, 5);
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
