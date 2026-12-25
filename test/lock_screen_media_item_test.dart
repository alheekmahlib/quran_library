import 'dart:async';
import 'dart:io' as io;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_library/quran_library.dart';

import 'quran_library_test_env.dart';

void main() {
  testWidgets('شاشة القفل تعرض الآية الجارية لا آخر سورة', (tester) async {
    final docs = (await tester.runAsync(initQuranLibraryForTest))!;
    final audio = AudioCtrl.instance;
    final handler = AudioHandler.instance;

    late BuildContext context;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(builder: (c) {
          context = c;
          return const SizedBox();
        }),
      ),
    ));
    // آخر سورة استُمع إليها رقمها 61، والآية رقمها الموحد 61 أيضًا: عناصر
    // audio_service تتساوى بالمعرّف وحده، فلا يجوز أن تُحسب الآية تكرارًا.
    const ayahUq = 61;
    audio.state.selectedSurahIndex.value = 60;
    // لا يُنتظر: التشغيل لا يكتمل إلا بانتهاء التلاوة.
    unawaited(audio.changeAudioSource());
    await pumpUntil(
        tester, () => handler.mediaItem.value?.title == audio.mediaItem.title);

    audio.state.currentAyahUniqueNumber.value = ayahUq;
    final file = io.File('${docs.path}/${audio.currentAyahFileName}');
    file.createSync(recursive: true);
    file.writeAsBytesSync(List.filled(4096, 1));

    final ayah = QuranCtrl.instance
        .getSurahDataByAyahUQ(ayahUq)
        .ayahs
        .firstWhere((a) => a.ayahUQNumber == ayahUq);
    unawaited(audio.playAyah(context, ayahUq, playSingleAyah: true));
    await pumpUntil(tester, () => handler.mediaItem.value?.title == ayah.text);
    expect(handler.mediaItem.value!.id, '$ayahUq');

    // تغيير الأيقونة أثناء التلاوة لا يعيد اسم السورة.
    await tester.runAsync(audio.resetAppIconToDefault);
    expect(handler.mediaItem.value!.title, ayah.text);
    unawaited(audio.state.stopAllAudio());
    await pumpFrames(tester, 5);
    await tester.pump(const Duration(seconds: 1));
  });
}
