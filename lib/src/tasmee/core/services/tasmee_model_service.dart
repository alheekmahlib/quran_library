/// خدمة نموذج Zipformer: فحص الجاهزية وتنزيل النموذج وقت التشغيل.
///
/// Zipformer model service: readiness check + runtime download.
///
/// النموذج (73MB ONNX) **ليس ضمن أصول الحزمة** — يُنزَّل مرة واحدة من
/// GitHub Release إلى مجلد دعم التطبيق، ثم يعمل التسميع دون إنترنت.
///
/// web-safe: عمليات الملفات عبر PlatformIo الشرطي (بلا dart:io مباشر).
library;

import 'dart:developer' show log;

import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

import '../../engine/platform_io.dart';
import '../../engine/zipformer_model.dart';

/// منزّل مخصّص يحقنه التطبيق بدل Dio، مثل خدمة تحميل تعمل في الخلفية
/// فيستمر التنزيل إن خرج المستخدم من التطبيق ويُستأنف من حيث توقف.
///
/// ينزّل [url] كاملًا ويُرجع مسار الملف المنزّل، ويرمي عند الفشل أو الإلغاء.
/// يجب أن يكون الملف على نفس نظام ملفات مجلد دعم التطبيق، لأنه يُنقل إلى
/// مكانه النهائي بإعادة التسمية.
///
/// Custom downloader injected by the app instead of Dio (e.g. a background
/// download service). Returns the path of the fully downloaded file.
typedef TasmeeModelDownloader = Future<String> Function(
  String url, {
  void Function(double progress)? onProgress,
  CancelToken? cancelToken,
});

/// يدير نموذج Zipformer على القرص (فحص/تنزيل/حذف).
class TasmeeModelService {
  TasmeeModelService({
    Dio? dio,
    int minValidBytes = kZipformerMinValidBytes,
    String? modelUrl,
    TasmeeModelDownloader? downloader,
  })  : _dio = dio ?? Dio(),
        _minValidBytes = minValidBytes,
        _modelUrl = modelUrl ?? kZipformerModelUrl,
        _downloader = downloader;

  /// المنزّل المخصّص الافتراضي لكل نسخة لا تمرّر [downloader]. يضبطه التطبيق
  /// مرة واحدة قبل استخدام التسميع؛ إن بقي null يُستخدم Dio.
  ///
  /// Default custom downloader for instances created without one.
  static TasmeeModelDownloader? defaultDownloader;

  final Dio _dio;

  final TasmeeModelDownloader? _downloader;

  /// أقل حجم صالح (قابل لِلحقن لِلاختبارات).
  final int _minValidBytes;

  /// رابط التنزيل (قابل لِلحقن لِلاختبارات).
  final String _modelUrl;

  /// مسار النموذج المتوقع في مجلد دعم التطبيق.
  Future<String> get modelPath async {
    final dir = await getApplicationSupportDirectory();
    return '${dir.path}/$kZipformerModelFileName';
  }

  /// هل النموذج منزّل وصالح (حجمه > الحد الأدنى)؟
  Future<bool> isModelReady() async {
    final p = await modelPath;
    if (!await PlatformIo.fileExists(p)) return false;
    return await PlatformIo.fileLength(p) > _minValidBytes;
  }

  /// ينزّل النموذج بِـ تقدم لحظي — تنزيل ذرّي: ملف مؤقّت ثم إعادة تسمية.
  ///
  /// [onProgress] نسبة 0.0–1.0. يرمي عند الفشل ويحذف الملف الجزئي.
  Future<void> downloadModel({
    void Function(double progress)? onProgress,
    CancelToken? cancelToken,
  }) async {
    final dest = await modelPath;
    if (await isModelReady()) {
      onProgress?.call(1.0);
      return;
    }
    final custom = _downloader ?? defaultDownloader;
    if (custom != null) {
      await _downloadWithCustom(custom, dest, onProgress, cancelToken);
      return;
    }
    final partial = '$dest.part';
    try {
      await PlatformIo.deleteFile(partial);
      log('TasmeeModelService: downloading model…', name: 'TasmeeModel');
      await _dio.download(
        _modelUrl,
        partial,
        cancelToken: cancelToken,
        onReceiveProgress: (received, total) {
          if (total > 0) onProgress?.call(received / total);
        },
      );
      final size = await PlatformIo.fileLength(partial);
      if (size <= _minValidBytes) {
        throw Exception(
            'الملف المنزّل غير مكتمل (${(size / 1024 / 1024).toStringAsFixed(1)}MB)');
      }
      await PlatformIo.renameFile(partial, dest);
      onProgress?.call(1.0);
      log('TasmeeModelService: model ready → $dest', name: 'TasmeeModel');
    } catch (e) {
      // نظّف الجزئي كي لا يُحسب جاهزاً لاحقاً.
      await PlatformIo.deleteFile(partial);
      rethrow;
    }
  }

  Future<void> _downloadWithCustom(
    TasmeeModelDownloader downloader,
    String dest,
    void Function(double progress)? onProgress,
    CancelToken? cancelToken,
  ) async {
    log('TasmeeModelService: downloading model (custom)…',
        name: 'TasmeeModel');
    final downloaded = await downloader(
      _modelUrl,
      onProgress: onProgress,
      cancelToken: cancelToken,
    );
    final size = await PlatformIo.fileLength(downloaded);
    if (size <= _minValidBytes) {
      // ملف ناقص أو تالف: يُحذف كي يُعاد تنزيله في المحاولة التالية.
      await PlatformIo.deleteFile(downloaded);
      throw Exception(
          'الملف المنزّل غير مكتمل (${(size / 1024 / 1024).toStringAsFixed(1)}MB)');
    }
    await PlatformIo.renameFile(downloaded, dest);
    onProgress?.call(1.0);
    log('TasmeeModelService: model ready → $dest', name: 'TasmeeModel');
  }

  /// يحذف النموذج من القرص (تحرير مساحة).
  Future<void> deleteModel() async {
    final p = await modelPath;
    await PlatformIo.deleteFile(p);
    await PlatformIo.deleteFile('$p.part');
  }
}
