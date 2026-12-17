import 'dart:async';

import 'package:dio/dio.dart' show CancelToken;

/// ينزّل ملف الآية رقم [index] (فهرس داخل السورة) ويعيد نجاح العملية.
/// Downloads the ayah at [index] (within the surah); returns success.
typedef AyahFetch = Future<bool> Function(int index, CancelToken cancelToken);

/// يحفظ آيات السورة الجاري تشغيلها في الخلفية، متقدّمًا على موضع التشغيل.
///
/// ينزّل الآيات الناقصة واحدة تلو الأخرى بترتيب تصاعدي من [start] حتى أعلى
/// فهرس طُلب عبر [requestUpTo]، فتُضاف الآيات القادمة إلى قائمة التشغيل كملفات
/// محلية بدل البث، وتبقى متاحة دون اتصال لاحقًا. يتوقف بعد
/// [maxConsecutiveFailures] إخفاقات متتالية، وعند [cancel].
///
/// Saves the ayahs of the surah being played in the background, ahead of the
/// playback position. Missing ayahs are downloaded one at a time, in
/// ascending order from [start] up to the highest index passed to
/// [requestUpTo], so upcoming ayahs join the playlist as local files instead
/// of streams and stay available offline. Stops after
/// [maxConsecutiveFailures] failures in a row, and on [cancel].
class AyahPrefetcher {
  AyahPrefetcher({
    required this.count,
    required Set<int> available,
    required this.fetch,
    this.onSaved,
    this.start = 0,
    this.maxConsecutiveFailures = 2,
  }) : _available = {...available};

  /// عدد آيات السورة. / Number of ayahs in the surah.
  final int count;
  final AyahFetch fetch;

  /// يُستدعى بعد حفظ كل آية. / Called after each ayah is saved.
  final void Function(int index)? onSaved;

  /// أول فهرس يستحق التنزيل (موضع بدء التشغيل).
  /// First index worth downloading (where playback started).
  final int start;
  final int maxConsecutiveFailures;

  final Set<int> _available;
  final Set<int> _failed = {};
  final CancelToken _cancelToken = CancelToken();
  int _target = -1;
  int _consecutiveFailures = 0;
  bool _cancelled = false;
  bool _running = false;
  Future<void> _current = Future<void>.value();

  bool get isCancelled => _cancelled;

  /// هل توقّف نهائيًا (إلغاء أو إخفاقات متتالية)؟
  /// Whether it has stopped for good (cancelled or too many failures).
  bool get isStopped =>
      _cancelled || _consecutiveFailures >= maxConsecutiveFailures;

  /// هل ملف الآية [index] محفوظ محليًا؟ / Whether ayah [index] is saved.
  bool isAvailable(int index) => _available.contains(index);

  /// اطلب تجهيز الآيات حتى [index] (ضمنًا). يعيد Future تكتمل حين يتوقف العمل.
  /// Asks for the ayahs up to [index] (inclusive); the returned future
  /// completes when the worker goes idle.
  Future<void> requestUpTo(int index) {
    if (_cancelled || count <= 0) return _current;
    final int clamped = index >= count ? count - 1 : index;
    if (clamped > _target) _target = clamped;
    if (!_running) {
      _running = true;
      _current = _pump();
    }
    return _current;
  }

  /// يوقف العمل ويلغي التنزيل الجاري. / Stops and cancels the download.
  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    if (!_cancelToken.isCancelled) {
      _cancelToken.cancel('Ayah prefetch cancelled');
    }
  }

  Future<void> _pump() async {
    try {
      while (!isStopped) {
        final int? next = _nextMissing();
        if (next == null) break;
        bool ok;
        try {
          ok = await fetch(next, _cancelToken);
        } catch (_) {
          ok = false;
        }
        if (_cancelled) break;
        if (ok) {
          _available.add(next);
          _consecutiveFailures = 0;
          onSaved?.call(next);
        } else {
          _failed.add(next);
          _consecutiveFailures++;
        }
      }
    } finally {
      _running = false;
    }
  }

  int? _nextMissing() {
    for (var i = start < 0 ? 0 : start; i <= _target; i++) {
      if (!_available.contains(i) && !_failed.contains(i)) return i;
    }
    return null;
  }
}
