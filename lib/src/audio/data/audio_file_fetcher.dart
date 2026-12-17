import 'dart:developer' show log;

import 'package:dio/dio.dart';
import 'package:path/path.dart' as p;

import '../../core/platform/io_helpers.dart' show Directory, File;

/// ينزّل ملفًا صوتيًا واحدًا تنزيلًا ذريًا: تُكتب البيانات في ملف مؤقت ولا
/// يظهر الملف النهائي إلا بعد اكتمال التنزيل، فلا يُعتبر ملف مبتور تنزيلًا صالحًا.
///
/// Downloads one audio file atomically: bytes go to a temporary sibling file
/// and the final path only appears once the download is complete, so an
/// interrupted download can never pass for a valid file. Not for web.
class AudioFileFetcher {
  AudioFileFetcher._();

  /// بدون مهلة يبقى الطلب معلّقًا للأبد على شبكة متعثرة.
  /// Without timeouts a stalled connection hangs forever.
  static const Duration connectTimeout = Duration(seconds: 20);

  /// أقصى مدة بين دفعتين من البيانات، لا مدة التنزيل كله.
  /// Longest gap between two chunks, not the whole download.
  static const Duration receiveTimeout = Duration(seconds: 45);

  static Dio newDio() => Dio(BaseOptions(
        connectTimeout: connectTimeout,
        receiveTimeout: receiveTimeout,
      ));

  /// هل الملف موجود وغير فارغ؟ التنزيلات المقطوعة قد تترك ملفات 0 بايت.
  /// Whether [path] exists and is not empty.
  static Future<bool> hasContent(String path) async {
    try {
      final file = File(path);
      return await file.exists() && await file.length() > 0;
    } catch (_) {
      return false;
    }
  }

  /// ينزّل [url] إلى [path] ويعيد `true` إذا صار [path] ملفًا مكتملًا.
  ///
  /// يُحذف الملف المؤقت (`path + tempSuffix`) في كل حالات الفشل والإلغاء.
  /// استخدم [tempSuffix] مختلفًا لكل مستدعٍ قد يعمل بالتوازي على الملف نفسه.
  ///
  /// Downloads [url] into [path]; returns `true` when [path] holds a complete
  /// file. The temporary file (`path + tempSuffix`) is removed on failure and
  /// on cancellation. Callers that may run concurrently on the same file must
  /// use different [tempSuffix]es.
  static Future<bool> fetch(
    String url,
    String path, {
    Dio? dio,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
    String tempSuffix = '.part',
  }) async {
    final Dio client = dio ?? newDio();
    final File tempFile = File('$path$tempSuffix');
    try {
      await Directory(p.dirname(path)).create(recursive: true);
      if (await tempFile.exists()) await tempFile.delete();

      await client.download(
        url,
        tempFile.path,
        cancelToken: cancelToken,
        onReceiveProgress: onReceiveProgress,
      );

      if (!await hasContent(tempFile.path)) {
        log('Downloaded file is empty: $url', name: 'AudioFileFetcher');
        await _deleteQuietly(tempFile);
        return false;
      }

      final File target = File(path);
      try {
        if (await target.exists()) await target.delete();
        await tempFile.rename(path);
      } catch (e) {
        // بعض المنصات لا تدعم إعادة التسمية عبر أنظمة ملفات مختلفة: انسخ.
        // Some platforms cannot rename across filesystems: copy instead.
        log('Rename failed ($e), falling back to copy',
            name: 'AudioFileFetcher');
        try {
          if (await target.exists()) await target.delete();
          await tempFile.copy(path);
        } finally {
          await _deleteQuietly(tempFile);
        }
      }
      return await hasContent(path);
    } catch (e) {
      if (e is DioException && e.type == DioExceptionType.cancel) {
        log('Download canceled: $url', name: 'AudioFileFetcher');
      } else {
        log('Download failed for $url: $e', name: 'AudioFileFetcher');
      }
      await _deleteQuietly(tempFile);
      return false;
    }
  }

  static Future<void> _deleteQuietly(File file) async {
    try {
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }
}
