// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' show Get, Inst;
import 'package:get_storage/get_storage.dart';
import 'package:quran_library/quran_library.dart';

import 'quran_library_test_env.dart';

void main() {
  setUpAll(() async {
    await initQuranLibraryForTest();
    Get.put(AutoScrollCtrl());
  });

  testWidgets('سلايدر حجم الخط في إعدادات القرآن', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: FontsDownloadWidget(
          downloadFontsDialogStyle:
              DownloadFontsDialogStyle(mushafPageSizeText: 'الأصل'),
        ),
      ),
    ));
    final ctrl = QuranCtrl.instance;
    double saved() => GetStorage().read('QURAN_TEXT_SCALE');
    final finder = find.descendant(
        of: find.byType(FontSizeSettingsWidget), matching: find.byType(Slider));
    Slider slider() => tester.widget(finder);
    await tester.ensureVisible(finder);
    await tester.pump();

    // أوله صفحة المصحف.
    expect(slider().value, 0);
    expect(find.text('الأصل'), findsNWidgets(2));
    expect(find.text('حجم الخط'), findsOneWidget);

    // أول خطوة تتجاوز الحد الذي تبقى دونه صفحة المصحف.
    slider().onChanged!(1);
    await tester.pump();
    expect(ctrl.state.scaleFactor.value,
        greaterThan(QuranCtrl.pageTextScaleLimit));
    expect(slider().value, 1);

    // السحب إلى آخره يكبّر الخط ويحفظه.
    await tester.drag(finder, const Offset(-2000, 0));
    await tester.drag(finder, const Offset(2000, 0));
    await tester.pump();
    expect(ctrl.state.scaleFactor.value, closeTo(QuranCtrl.maxTextScale, 1e-9));
    expect(slider().value, slider().max);
    expect(saved(), ctrl.state.scaleFactor.value);

    // يتبع التكبير بإصبعين، وما دون الحد صفحة المصحف.
    for (final (scale, position) in [(2.0, 7), (1.2, 0), (9.0, 26), (.5, 0)]) {
      ctrl.setTextScale(scale);
      await tester.pump();
      expect(slider().value, position, reason: '$scale');
    }
    expect(ctrl.state.scaleFactor.value, 1);
    ctrl.saveTextScale();
    expect(saved(), 1);
    await tester.pump(const Duration(seconds: 15));
  });
}
