import 'dart:developer' show log;

import 'package:dio/dio.dart';
import 'package:path/path.dart' as p;

import '../../core/platform/io_helpers.dart' show Directory, File;
import 'mp3_piece.dart';

/// منزّل مخصّص يحقنه التطبيق بدل Dio لتنزيل ملفات الصوت (السور والآيات)، مثل
/// خدمة تحميل تعمل في الخلفية فيستمر التنزيل إن خرج المستخدم من التطبيق.
///
/// ينزّل [url] كاملًا ويُرجع مسار الملف المنزّل، ويرمي عند الفشل. عليه أن
/// يراقب [cancelToken] ويوقف التنزيل عند إلغائه. [onProgress] بين 0 و1.
/// إن أُغلق التطبيق قبل انتهاء التنزيل فطلب الرابط نفسه لاحقًا يمكنه أن يُرجع
/// الملف الذي أكملته الخدمة في الخلفية بدل تنزيله من جديد.
///
/// له نفس شكل `TasmeeModelDownloader`، فتصلح دالة واحدة للاثنين.
///
/// Custom downloader injected by the app instead of Dio for audio files
/// (surahs and ayahs), e.g. a background download service. Downloads [url]
/// completely and returns the path of the downloaded file; throws on failure.
/// It should stop when [cancelToken] is cancelled. [onProgress] is 0–1.
typedef AudioFileDownloader = Future<String> Function(
  String url, {
  void Function(double progress)? onProgress,
  CancelToken? cancelToken,
});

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

  /// المنزّل المخصّص لكل ملفات الصوت؛ إن بقي null يُستخدم Dio.
  /// يضبطه التطبيق عبر `QuranLibrary.audioDownloader`.
  ///
  /// Custom downloader for every audio file; Dio is used while it is null.
  static AudioFileDownloader? downloader;

  /// مقياس تحويل نسبة التقدم من المنزّل المخصّص إلى (المستلم، الإجمالي).
  /// Scale used to report a 0–1 progress as (received, total).
  static const int progressScale = 1000000;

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
  /// عند ضبط [downloader] يُستعمل بدل Dio، ويُبلَّغ تقدّمه إلى
  /// [onReceiveProgress] على صورة (نسبة × [progressScale]، [progressScale]).
  ///
  /// Downloads [url] into [path]; returns `true` when [path] holds a complete
  /// file. The temporary file (`path + tempSuffix`) is removed on failure and
  /// on cancellation. Callers that may run concurrently on the same file must
  /// use different [tempSuffix]es. When [downloader] is set it replaces Dio
  /// and its progress reaches [onReceiveProgress] as
  /// (ratio × [progressScale], [progressScale]).
  static Future<bool> fetch(
    String url,
    String path, {
    Dio? dio,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
    String tempSuffix = '.part',
  }) async {
    // المقاطع صغيرة، والمنزّل المخصّص ينزّل ملفات كاملة.
    final Mp3Piece? piece = Mp3Piece.parse(url);
    final AudioFileDownloader? custom = piece == null ? downloader : null;
    final File tempFile = File('$path$tempSuffix');
    // الملف الذي سيُنقل إلى [path]: المؤقت مع Dio، أو ما يُرجعه المنزّل المخصّص.
    File source = tempFile;
    try {
      await Directory(p.dirname(path)).create(recursive: true);
      if (await tempFile.exists()) await tempFile.delete();

      if (piece != null) {
        await tempFile.writeAsBytes(await piece.fetch(
          dio ?? newDio(),
          cancelToken: cancelToken,
          onReceiveProgress: onReceiveProgress,
        ));
      } else if (custom != null) {
        final String downloaded = await custom(
          url,
          cancelToken: cancelToken,
          onProgress: onReceiveProgress == null
              ? null
              : (ratio) => onReceiveProgress(
                    (ratio.clamp(0.0, 1.0) * progressScale).round(),
                    progressScale,
                  ),
        );
        source = File(downloaded);
        if (cancelToken?.isCancelled ?? false) {
          // منزّل لم يحترم الإلغاء: لا نعتبر ملفه تنزيلًا ناجحًا.
          // A downloader that ignored cancellation: drop its file.
          log('Download canceled: $url', name: 'AudioFileFetcher');
          if (source.path != path) await _deleteQuietly(source);
          return false;
        }
      } else {
        await (dio ?? newDio()).download(
          url,
          tempFile.path,
          cancelToken: cancelToken,
          onReceiveProgress: onReceiveProgress,
        );
      }

      if (!await hasContent(source.path)) {
        log('Downloaded file is empty: $url', name: 'AudioFileFetcher');
        await _deleteQuietly(source);
        return false;
      }
      if (source.path == path) return true;

      final File target = File(path);
      try {
        if (await target.exists()) await target.delete();
        await source.rename(path);
      } catch (e) {
        // بعض المنصات لا تدعم إعادة التسمية عبر أنظمة ملفات مختلفة: انسخ.
        // Some platforms cannot rename across filesystems: copy instead.
        log('Rename failed ($e), falling back to copy',
            name: 'AudioFileFetcher');
        try {
          if (await target.exists()) await target.delete();
          await source.copy(path);
        } finally {
          await _deleteQuietly(source);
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
