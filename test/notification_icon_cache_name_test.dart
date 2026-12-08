import 'package:flutter_test/flutter_test.dart';
import 'package:quran_library/quran_library.dart';

/// كان الملف المؤقت لأيقونة الإشعار يُسمّى باسم الأصل الأخير فقط، فأصلان
/// مثل `assets/a/icon.png` و `assets/b/icon.png` يتشاركان رابطًا واحدًا
/// وقد تبقى الصورة القديمة في الإشعار.
void main() {
  test('assets with the same base name get different cache files', () {
    expect(
      AudioCtrl.artCacheFileNameFor('assets/a/icon.png'),
      isNot(AudioCtrl.artCacheFileNameFor('assets/b/icon.png')),
    );
  });

  test('the cache name is stable and a safe single file name', () {
    final name = AudioCtrl.artCacheFileNameFor(
        'packages/quran_library/assets/images/quran_library_logo.png');
    expect(name,
        AudioCtrl.artCacheFileNameFor(
            'packages/quran_library/assets/images/quran_library_logo.png'));
    expect(name, isNot(contains('/')));
    expect(name, endsWith('.png'));
  });

  test('the default icon is the bundled asset, not a remote URL', () {
    expect(SurahState.defaultAppIcon, startsWith('packages/quran_library/'));
  });
}
