// الرسم المسبق لأسطر المصحف: الصورة يجب ألا تختلف عن النص، وألا تبقى قديمة.
import 'dart:async' show unawaited;
import 'dart:typed_data';
import 'dart:ui' show Color, ImageByteFormat;

import 'package:flutter/gestures.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_library/quran.dart';

void main() {
  final boundaryKey = GlobalKey();

  Widget page({
    Color color = Colors.black,
    double width = 333.3,
    double top = 0,
    bool enabled = true,
    List<LineDecoration> decorations = const [],
    GestureRecognizer? recognizer,
  }) {
    final span = TextSpan(children: [
      TextSpan(
        text: 'abc',
        recognizer: recognizer,
        style: TextStyle(fontSize: 41, color: color),
      ),
      TextSpan(text: ' de', style: TextStyle(fontSize: 41, color: color)),
    ]);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: RepaintBoundary(
        key: boundaryKey,
        child: ColoredBox(
          color: Colors.white,
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: width,
              child: LineRasterPage(
                child: FittedBox(
                  child: LineRasterPage(
                    child: Column(children: [
                      SizedBox(height: top),
                      LineRaster(
                        pageIndex: 0,
                        enabled: enabled,
                        span: span,
                        decorations: decorations,
                        child: RichText(text: span),
                      ),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> waitForCapture(WidgetTester tester) async {
    for (var i = 0; i < 200; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
      if (LineRasterCache.isIdle) break;
    }
    await tester.pump();
  }

  Future<Uint8List> pixels(WidgetTester tester) async {
    final boundary = boundaryKey.currentContext!.findRenderObject()!
        as RenderRepaintBoundary;
    final image =
        await boundary.toImage(pixelRatio: tester.view.devicePixelRatio);
    final data = await image.toByteData(format: ImageByteFormat.rawRgba);
    image.dispose();
    return data!.buffer.asUint8List();
  }

  /// يقارن المعروض الآن (من الصورة) بالرسم المباشر للحالة نفسها.
  Future<void> expectMatchesLive(WidgetTester tester) async {
    expect(LineRasterCache.cachedLines, 1);
    final cached = await pixels(tester);
    LineRasterCache.enabled = false;
    await tester.pump();
    expect(LineRasterCache.cachedLines, 0);
    final live = await pixels(tester);
    LineRasterCache.enabled = true;
    var maxDiff = 0;
    for (var i = 0; i < live.length; i++) {
      final d = (live[i] - cached[i]).abs();
      if (d > maxDiff) maxDiff = d;
    }
    // إزاحة 0.02 بكسل على حافة سوداء/بيضاء ≈ 5 درجات من 255.
    expect(maxDiff, lessThanOrEqualTo(8));
  }

  setUp(() => LineRasterCache.enabled = true);

  testWidgets('الصورة تطابق النص المرسوم مباشرة', (tester) async {
    await tester.runAsync(() async {
      await tester.pumpWidget(page());
      expect(LineRasterCache.cachedLines, 0);
      await waitForCapture(tester);
      await expectMatchesLive(tester);
    });
  });

  testWidgets('اللمس يصل إلى النص والصورة معروضة', (tester) async {
    var taps = 0;
    final recognizer = TapGestureRecognizer()..onTap = () => taps++;
    addTearDown(recognizer.dispose);
    await tester.runAsync(() async {
      await tester.pumpWidget(page(recognizer: recognizer));
      await waitForCapture(tester);
      expect(LineRasterCache.cachedLines, 1);
      final box = tester.getRect(find.byType(RichText));
      await tester.tapAt(box.centerLeft + const Offset(20, 0));
      await tester.pump();
      expect(taps, 1);
    });
  });

  testWidgets('إعادة البناء دون تغيير في الشكل لا تبطل الصورة', (tester) async {
    await tester.runAsync(() async {
      await tester.pumpWidget(page());
      await waitForCapture(tester);
      final recognizer = TapGestureRecognizer();
      addTearDown(recognizer.dispose);
      await tester.pumpWidget(page(recognizer: recognizer));
      expect(LineRasterCache.cachedLines, 1);
    });
  });

  testWidgets('تغيّر اللون أو الزخرفة يبطل الصورة ثم تُصوَّر من جديد',
      (tester) async {
    await tester.runAsync(() async {
      await tester.pumpWidget(page());
      await waitForCapture(tester);

      await tester.pumpWidget(page(color: Colors.red));
      expect(LineRasterCache.cachedLines, 0);
      await waitForCapture(tester);
      await expectMatchesLive(tester);

      await tester.pumpWidget(page(color: Colors.blue));
      await waitForCapture(tester);
      expect(LineRasterCache.cachedLines, 1);
      await tester.pumpWidget(
          page(color: Colors.blue, decorations: [(0, 0, 3, Colors.amber)]));
      expect(LineRasterCache.cachedLines, 0);
    });
  });

  testWidgets('تغيّر مقاس الصفحة يعيد التصوير بالمقياس الجديد', (tester) async {
    await tester.runAsync(() async {
      await tester.pumpWidget(page());
      await waitForCapture(tester);
      await tester.pumpWidget(page(width: 251.7));
      await waitForCapture(tester);
      await expectMatchesLive(tester);
    });
  });

  testWidgets('تغيّر موضع السطر أثناء تصويره لا يترك صورة مزاحة',
      (tester) async {
    await tester.runAsync(() async {
      // حرّك السطر كسرًا من بكسل بعد تسجيل رسمه وقبل وصول صورته.
      var moved = false;
      LineRasterCache.debugOnCapturing = () {
        if (moved) return;
        moved = true;
        unawaited(tester.pumpWidget(page(top: 3.37)));
      };
      addTearDown(() => LineRasterCache.debugOnCapturing = null);
      await tester.pumpWidget(page());
      await waitForCapture(tester);
      expect(moved, isTrue);
      await expectMatchesLive(tester);
    });
  });

  testWidgets('السطر المستثنى يبقى نصًا', (tester) async {
    await tester.runAsync(() async {
      await tester.pumpWidget(page(enabled: false));
      await waitForCapture(tester);
      expect(LineRasterCache.cachedLines, 0);
    });
  });

  testWidgets('الصفحة تبقى نصًا ما دامت تُمرَّر رأسيًا، وتُصوَّر بعد زوال ذلك',
      (tester) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    Future<void> resize(double width, double height) async {
      tester.view.physicalSize = Size(width, height);
      await tester.pump();
      // أول إطار بعد تغيّر المقاس لا يعرض الصور القديمة.
      expect(LineRasterCache.cachedLines, 0);
      await waitForCapture(tester);
    }

    await tester.runAsync(() async {
      tester.view.physicalSize = const Size(400, 800);
      await tester.pumpWidget(Directionality(
        textDirection: TextDirection.rtl,
        child: SingleChildScrollView(child: page()),
      ));
      // المحتوى أقصر من الشاشة: لا تمرير، فتُستخدم الصورة.
      await waitForCapture(tester);
      expect(LineRasterCache.cachedLines, 1);
      // الشاشة أقصر من المحتوى.
      await resize(400, 30);
      expect(LineRasterCache.cachedLines, 0);
      await resize(400, 800);
      await expectMatchesLive(tester);
    });
  });

  testWidgets('السطر داخل قائمة رأسية يبقى نصًا وداخل أفقية يُصوَّر',
      (tester) async {
    await tester.runAsync(() async {
      for (final axis in Axis.values) {
        await tester.pumpWidget(Directionality(
          textDirection: TextDirection.rtl,
          child: PageView(
            key: ValueKey(axis),
            scrollDirection: axis,
            children: [page()],
          ),
        ));
        await waitForCapture(tester);
        expect(LineRasterCache.cachedLines, axis == Axis.horizontal ? 1 : 0);
      }
    });
  });

  testWidgets('إزالة السطر تحرر صورته', (tester) async {
    await tester.runAsync(() async {
      await tester.pumpWidget(page());
      await waitForCapture(tester);
      expect(LineRasterCache.cachedLines, 1);
      await tester.pumpWidget(const SizedBox());
      expect(LineRasterCache.cachedLines, 0);
    });
  });
}
