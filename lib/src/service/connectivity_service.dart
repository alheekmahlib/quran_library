import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';

// enum لتسهيل التعامل مع حالات الاتصال
enum ConnectivityStatus {
  connected,
  phoneData,
  disconnected,
}

class InternetConnectionService {
  // StreamController لبث التغيرات في حالة الاتصال
  final StreamController<ConnectivityStatus> _connectionStatusController =
      StreamController<ConnectivityStatus>.broadcast();

  // Stream يمكن للـ Controllers الأخرى الاستماع إليه
  Stream<ConnectivityStatus> get connectionStream =>
      _connectionStatusController.stream;

  // متغير للاحتفاظ بآخر حالة اتصال معروفة
  ConnectivityStatus _currentStatus = ConnectivityStatus.disconnected;
  ConnectivityStatus get currentStatus => _currentStatus;

  // اشتراك لمراقبة التغيرات من مكتبة connectivity_plus
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  // عدد الأحداث الواصلة: يمنع نتيجة فحص بدأ قبل حدث أحدث من الكتابة فوقه
  int _receivedEvents = 0;

  // إعادة الفحص إن فشل نداء المنصة، بتأخير يتضاعف حتى السقف
  static const _initialRetryDelay = Duration(seconds: 3);
  static const _maxRetryDelay = Duration(minutes: 1);
  Duration _retryDelay = _initialRetryDelay;
  Timer? _retryTimer;

  AppLifecycleListener? _lifecycleListener;
  bool _isPaused = false;
  bool _isDisposed = false;

  // Timer لتأخير بث حالة الانقطاع (debounce) لتجنب الأحداث المؤقتة الكاذبة
  static const _disconnectDebounce = Duration(seconds: 3);
  Timer? _disconnectTimer;

  // دالة التهيئة الأولية — يجب استدعاؤها مع await قبل استخدام الخدمة.
  // لا ترمي إن فشل فحص الشبكة حتى لا يتعطل إقلاع التطبيق؛ يُعاد الفحص تلقائيًا
  Future<void> init() async {
    // الاستماع للتغيرات في الاتصال
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen(
      (result) {
        _receivedEvents++;
        _cancelRetry();
        _updateConnectionStatus(result);
      },
      onError: (Object error) =>
          debugPrint('Connectivity stream error: $error'),
    );
    _lifecycleListener = AppLifecycleListener(
      onPause: _onAppPaused,
      onResume: _onAppResumed,
    );

    // التحقق من الحالة الحالية عند بدء التشغيل
    await _checkConnectivity();
  }

  Future<void> _checkConnectivity() async {
    final eventsBefore = _receivedEvents;
    try {
      final result = await Connectivity().checkConnectivity();
      if (_isDisposed || eventsBefore != _receivedEvents) return;
      _cancelRetry();
      _updateConnectionStatus(result);
    } on Object catch (error) {
      debugPrint('Connectivity check failed: $error');
      if (_isDisposed || _isPaused || eventsBefore != _receivedEvents) return;
      _retryTimer?.cancel();
      _retryTimer = Timer(_retryDelay, _checkConnectivity);
      final doubled = _retryDelay * 2;
      _retryDelay = doubled < _maxRetryDelay ? doubled : _maxRetryDelay;
    }
  }

  void _cancelRetry() {
    _retryTimer?.cancel();
    _retryTimer = null;
    _retryDelay = _initialRetryDelay;
  }

  // أندرويد لا يوصل تغيّرات الشبكة لتطبيق في الخلفية، فقد تكون آخر حالة
  // معروفة قديمة عند العودة: أعد الفحص بدل الاعتماد عليها
  void _onAppPaused() {
    _isPaused = true;
    _cancelRetry();
    _disconnectTimer?.cancel();
    _disconnectTimer = null;
  }

  void _onAppResumed() {
    if (!_isPaused) return;
    _isPaused = false;
    unawaited(_checkConnectivity());
  }

  // دالة خاصة لتحديث الحالة وبثها عبر الـ Stream
  void _updateConnectionStatus(List<ConnectivityResult> result) {
    final newStatus = _resolveStatus(result);

    if (newStatus != ConnectivityStatus.disconnected) {
      // اتصال فعلي: ألغِ أي timer انقطاع معلّق وحدّث فوراً
      _disconnectTimer?.cancel();
      _disconnectTimer = null;
      _applyStatus(newStatus);
    } else {
      // انقطاع محتمل: انتظر قبل البث لتجنّب الأحداث المؤقتة
      if (_disconnectTimer?.isActive ?? false) return; // timer قيد الانتظار
      _disconnectTimer = Timer(_disconnectDebounce, () {
        _applyStatus(ConnectivityStatus.disconnected);
        _disconnectTimer = null;
      });
    }
  }

  // تحليل قائمة ConnectivityResult إلى حالة واحدة
  // الأولوية: الشبكات غير الخلوية، ثم بيانات الجوال والقمر الصناعي، ثم بقية
  // الواجهات؛ iOS تبلّغ عن VPN بـ other فلا يجوز عدّها انقطاعًا
  ConnectivityStatus _resolveStatus(List<ConnectivityResult> result) {
    if (result.contains(ConnectivityResult.wifi) ||
        result.contains(ConnectivityResult.ethernet) ||
        result.contains(ConnectivityResult.vpn)) {
      return ConnectivityStatus.connected;
    } else if (result.contains(ConnectivityResult.mobile) ||
        result.contains(ConnectivityResult.satellite)) {
      return ConnectivityStatus.phoneData;
    } else if (result.contains(ConnectivityResult.bluetooth) ||
        result.contains(ConnectivityResult.other)) {
      return ConnectivityStatus.connected;
    }
    return ConnectivityStatus.disconnected;
  }

  // بث الحالة الجديدة فقط إذا تغيرت عن الحالة السابقة
  void _applyStatus(ConnectivityStatus newStatus) {
    if (!_isDisposed && newStatus != _currentStatus) {
      _currentStatus = newStatus;
      _connectionStatusController.add(newStatus);
      debugPrint('Connectivity status updated: $newStatus');
    }
  }

  // دالة لإغلاق الـ StreamController والاشتراك عند عدم الحاجة للخدمة
  void dispose() {
    _isDisposed = true;
    _cancelRetry();
    _disconnectTimer?.cancel();
    _lifecycleListener?.dispose();
    _connectivitySubscription?.cancel();
    _connectionStatusController.close();
  }
}
