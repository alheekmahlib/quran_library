import 'dart:async';
import 'dart:io' as io;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_library/quran_library.dart';

import 'quran_library_test_env.dart';

void main() {
  testWidgets('شعار التطبيق يبقى في الإشعار إن تغيّر أثناء تلاوة الآيات',
      (tester) async {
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
    await tester.runAsync(audio.resetAppIconToDefault);

    audio.state.currentAyahUniqueNumber.value = 8;
    for (var uq = 8; uq < 12; uq++) {
      audio.state.currentAyahUniqueNumber.value = uq;
      io.File('${docs.path}/${audio.currentAyahFileName}')
        ..createSync(recursive: true)
        ..writeAsBytesSync(List.filled(4096, 1));
    }
    audio.state.currentAyahUniqueNumber.value = 8;
    unawaited(audio.playAyah(context, 8, playSingleAyah: false));
    await pumpUntil(tester, () => handler.mediaItem.value?.id == '8');

    // المصحف يُبنى والتلاوة جارية، فيمرّر التطبيق شعاره.
    final logo = io.File('${docs.path}/app_logo.png')
      ..writeAsBytesSync([1, 2, 3]);
    await tester.runAsync(() => audio.updateAppIconUrl(logo.path));
    // لا يُنتظر: المشغّل البديل لا يُتم الانتقال إلا مع رسم الإطارات.
    unawaited(audio.state.audioPlayer.seek(Duration.zero, index: 1));
    await pumpUntil(tester, () => handler.mediaItem.value?.id == '9');
    expect(handler.mediaItem.value!.artUri, Uri.file(logo.path));

    unawaited(audio.state.stopAllAudio());
    await pumpFrames(tester, 5);
    await tester.pump(const Duration(seconds: 1));
  });
}
