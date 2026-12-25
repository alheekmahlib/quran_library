part of '/quran.dart';

/// رسم أسطر المصحف مسبقًا كصور لمنع التقطيع عند تقليب الصفحات.
///
/// أول رسم لحروف خط QCF4 الملوّن على الشاشة مكلف، ولكل صفحة خطها، فكانت
/// كل صفحة تتقطع عند ظهورها أول مرة. هنا يُصوَّر كل سطر قبل ظهور صفحته
/// (سطر واحد في كل مرة، والأقرب أولًا) ثم تُرسم الصورة بدل الحروف.
///
/// النص الحقيقي يبقى في الشجرة بتخطيطه ولمسه؛ الصورة تحل محل الرسم فقط.
/// وأي سطر بلا صورة صالحة يُرسم نصًا كالمعتاد، ومنه كل صفحة تُمرَّر رأسيًا.
class LineRasterCache {
  LineRasterCache._();

  /// هل الرسم المسبق مفعّل؟ عند تعطيله تعود الأسطر فورًا إلى الرسم المباشر.
  ///
  /// معطّل على الويب: التصوير هناك يعمل على الخيط الرئيسي نفسه.
  static bool get enabled => _enabled;
  static bool _enabled = !kIsWeb;
  static set enabled(bool value) {
    _enabled = value;
    if (!value) _releaseAll();
  }

  /// كل الأسطر الموجودة في الشجرة الآن، بصورة أو بدونها.
  static final Set<_RenderLineRaster> _lines = {};
  static final Set<_RenderLineRaster> _queue = {};
  static final Set<_RenderLineRaster> _holders = {};
  static bool _running = false;
  static bool _recheckScheduled = false;
  static AppLifecycleListener? _lifecycle;
  static _ViewSizeObserver? _viewSize;

  /// عدد الأسطر المعروضة حاليًا من صورة.
  @visibleForTesting
  static int get cachedLines => _holders.length;

  /// لا أسطر تنتظر التصوير.
  @visibleForTesting
  static bool get isIdle => _queue.isEmpty && !_running;

  /// يُستدعى بعد تسجيل رسم السطر وقبل وصول صورته.
  @visibleForTesting
  static VoidCallback? debugOnCapturing;

  static bool get _inBackground {
    final state = WidgetsBinding.instance.lifecycleState;
    return state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached;
  }

  static void _enqueue(_RenderLineRaster line) {
    _lifecycle ??= AppLifecycleListener(onHide: _releaseAll, onShow: _start);
    _viewSize ??= _ViewSizeObserver();
    _queue.add(line);
    _start();
  }

  static void _start() {
    if (!_running && _queue.isNotEmpty && !_inBackground) unawaited(_run());
  }

  /// في الخلفية: حرّر الذاكرة. لا يُسمح باستخدام GPU هناك على iOS، وقد
  /// يفقد أندرويد محتوى الصور.
  static void _releaseAll() {
    for (final line in _holders.toList()) {
      line._invalidate();
    }
  }

  /// بعد أي تخطيط للصفحة: أعد تصوير ما تغيّر مقاسه أو موضعه على البكسلات،
  /// وصوّر ما صار تصويره ممكنًا (كالعودة من الوضع العرضي).
  static void _scheduleRecheck() {
    if (_recheckScheduled || _lines.isEmpty) return;
    _recheckScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _recheckScheduled = false;
      for (final line in _lines) {
        if (line._image == null) {
          line._requestCapture();
        } else {
          line._recheckGeometry();
        }
      }
    });
  }

  static Future<void> _run() async {
    _running = true;
    try {
      while (_queue.isNotEmpty && !_inBackground) {
        await Future<void>.delayed(Duration.zero);
        // لا تصوير أثناء بناء الإطار: التخطيط قد يكون غير مكتمل.
        if (SchedulerBinding.instance.schedulerPhase != SchedulerPhase.idle) {
          continue;
        }
        final line = _nearest();
        if (line == null) continue;
        _queue.remove(line);
        try {
          await line._capture();
        } catch (e, st) {
          // يبقى السطر نصًا مرسومًا مباشرة.
          log(
            'LineRasterCache: capture failed: $e',
            name: 'LineRasterCache',
            stackTrace: st,
          );
        }
      }
    } finally {
      _running = false;
    }
  }

  /// أقرب سطر إلى الصفحة الحالية، مع تقديم الصفحة التالية على السابقة.
  static _RenderLineRaster? _nearest() {
    final current = GetInstance().isRegistered<QuranCtrl>()
        ? QuranCtrl.instance.state.currentPageNumber.value - 1
        : 0;
    _RenderLineRaster? best;
    var bestDistance = 1 << 30;
    for (final line in _queue) {
      final delta = line.pageIndex - current;
      final distance = delta.abs() * 2 + (delta < 0 ? 1 : 0);
      if (distance < bestDistance) {
        bestDistance = distance;
        best = line;
      }
    }
    return best;
  }
}

/// عند تدوير الجهاز أو تغيير حجم النافذة تُترك الصور قبل رسم أول إطار بالمقاس
/// الجديد، وإلا ظهرت فيه ممدودة.
class _ViewSizeObserver with WidgetsBindingObserver {
  _ViewSizeObserver() {
    WidgetsBinding.instance.addObserver(this);
  }

  List<Size> _sizes = _current();

  static List<Size> _current() => [
        for (final view in WidgetsBinding.instance.platformDispatcher.views)
          view.physicalSize,
      ];

  @override
  void didChangeMetrics() {
    final sizes = _current();
    // لوحة المفاتيح وأشرطة النظام تستدعي هذا أيضًا دون تغيير المقاس.
    if (listEquals(sizes, _sizes)) return;
    _sizes = sizes;
    LineRasterCache._releaseAll();
    LineRasterCache._scheduleRecheck();
  }
}

/// زخرفة خلف كلمات السطر (تحديد، علامة، تسميع) — تُقارن بالقيمة.
typedef LineDecoration = (int kind, int start, int end, Color color);

/// يلفّ سطرًا واحدًا ويعرضه من صورته الجاهزة متى توفرت.
class LineRaster extends SingleChildRenderObjectWidget {
  const LineRaster({
    super.key,
    required this.pageIndex,
    required this.enabled,
    required this.span,
    required this.decorations,
    required super.child,
  });

  final int pageIndex;
  final bool enabled;

  /// محتوى السطر — لا تبطل الصورة إلا إذا تغيّر شكله فعلًا.
  final InlineSpan span;
  final List<LineDecoration> decorations;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderLineRaster(
        pageIndex: pageIndex,
        enabled: enabled,
        span: span,
        decorations: decorations,
        devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
      );

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderLineRaster)._update(
      pageIndex: pageIndex,
      enabled: enabled,
      span: span,
      decorations: decorations,
      devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
    );
  }
}

/// مقياس السطر وموضعه بالبكسل الفعلي عندما تستقر صفحته في مكانها.
typedef _LineGeometry = ({double scale, double dx, double dy});

class _RenderLineRaster extends RenderProxyBox {
  _RenderLineRaster({
    required this.pageIndex,
    required bool enabled,
    required InlineSpan span,
    required List<LineDecoration> decorations,
    required double devicePixelRatio,
  })  : _enabled = enabled,
        _span = span,
        _decorations = decorations,
        _devicePixelRatio = devicePixelRatio;

  static const double _maxImageSide = 4096;

  int pageIndex;
  bool _enabled;
  InlineSpan _span;
  List<LineDecoration> _decorations;
  double _devicePixelRatio;

  ui.Image? _image;
  _LineGeometry? _imageGeometry;
  Offset _imageOrigin = Offset.zero;

  /// يزيد مع كل إبطال كي تُهمل صورة بدأ تصويرها قبل التغيير.
  int _version = 0;
  bool _layoutReady = false;

  void _update({
    required int pageIndex,
    required bool enabled,
    required InlineSpan span,
    required List<LineDecoration> decorations,
    required double devicePixelRatio,
  }) {
    this.pageIndex = pageIndex;
    final changed = enabled != _enabled ||
        devicePixelRatio != _devicePixelRatio ||
        !listEquals(decorations, _decorations) ||
        _span.compareTo(span).index >= RenderComparison.paint.index;
    _enabled = enabled;
    _span = span;
    _decorations = decorations;
    _devicePixelRatio = devicePixelRatio;
    if (changed) _invalidate();
  }

  void _invalidate() {
    _version++;
    _dropImage();
    markNeedsPaint();
    _requestCapture();
  }

  void _dropImage() {
    _image?.dispose();
    _image = null;
    LineRasterCache._holders.remove(this);
  }

  void _requestCapture() {
    if (LineRasterCache._enabled && _enabled && _layoutReady && attached) {
      LineRasterCache._enqueue(this);
    }
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    LineRasterCache._lines.add(this);
    // الصفحة المحفوظة (KeepAlive) تُعاد إلى العرض دون تخطيط جديد.
    _requestCapture();
  }

  @override
  void detach() {
    // يُستدعى أيضًا عند ابتعاد الصفحة ودخولها KeepAlive: هنا تُحرَّر الذاكرة.
    _version++;
    LineRasterCache._lines.remove(this);
    LineRasterCache._queue.remove(this);
    _dropImage();
    super.detach();
  }

  @override
  void dispose() {
    _dropImage();
    super.dispose();
  }

  @override
  void markNeedsLayout() {
    _layoutReady = false;
    super.markNeedsLayout();
  }

  @override
  void performLayout() {
    final oldSize = hasSize ? size : null;
    super.performLayout();
    _layoutReady = true;
    // تسجيل أي خط يعيد تخطيط كل النصوص بلا تغيير في شكلها، فلا نبطل
    // الصورة إلا إذا تغيّر المقاس.
    if (oldSize != size) {
      _version++;
      _dropImage();
    }
    if (_image == null) _requestCapture();
  }

  /// null إذا كانت الصفحة محفوظة بعيدًا عن العرض، أو تُمرَّر رأسيًا، أو كان
  /// التحويل غير مدعوم.
  _LineGeometry? _computeGeometry() {
    // موضع السطر داخل عنصر الـ PageView لا على الشاشة، لأن الصفحة تُصوَّر
    // وهي خارج الشاشة أو أثناء السحب.
    RenderObject? item;
    RenderObject? viewport;
    for (RenderObject node = this; node.parent != null; node = node.parent!) {
      final data = node.parentData;
      if (data is KeepAliveParentDataMixin && data.keptAlive) return null;
      if (node.parent is RenderSliver && node is RenderBox) item = node;
      if (node is RenderAbstractViewport) viewport = node;
      if (_scrollsVertically(node.parent!, node)) return null;
    }
    final matrix = getTransformTo(item).storage;
    if (matrix[1] != 0 || matrix[4] != 0 || matrix[0] <= 0) return null;
    var dx = matrix[12], dy = matrix[13];
    if (item != null && viewport != null) {
      final outer = viewport.getTransformTo(null).storage;
      dx += outer[12];
      dy += outer[13];
    }
    return (
      scale: matrix[0] * _devicePixelRatio,
      dx: dx * _devicePixelRatio,
      dy: dy * _devicePixelRatio,
    );
  }

  /// التمرير الرأسي (الوضع العرضي، التمرير التلقائي) يتوقف بين بكسلين
  /// فتبدو الصورة مموّهة، بينما يُرسم النص حادًا في أي موضع.
  static bool _scrollsVertically(RenderObject viewport, RenderObject content) {
    if (viewport is RenderViewportBase) {
      return axisDirectionToAxis(viewport.axisDirection) == Axis.vertical;
    }
    // SingleChildScrollView: لا مشكلة إن كان المحتوى لا يتجاوز الشاشة.
    return viewport is RenderAbstractViewport &&
        viewport is RenderBox &&
        content is RenderBox &&
        content.size.height > (viewport as RenderBox).size.height + 0.01;
  }

  void _recheckGeometry() {
    final old = _imageGeometry;
    if (_image == null || old == null || !_layoutReady) return;
    final now = _computeGeometry();
    if (now == null) {
      _invalidate();
      return;
    }
    // بالبكسل: فرق أصغر من هذا لا يُرى.
    const tolerance = 0.02;
    double phase(double a, double b) => ((a - b) - (a - b).round()).abs();
    if ((now.scale - old.scale).abs() * size.width > tolerance ||
        phase(now.dx, old.dx) > tolerance ||
        phase(now.dy, old.dy) > tolerance) {
      _invalidate();
    }
  }

  Future<void> _capture() async {
    final child = this.child;
    if (child == null ||
        !attached ||
        !LineRasterCache._enabled ||
        !_enabled ||
        !_layoutReady ||
        _image != null ||
        size.isEmpty) {
      return;
    }
    final geometry = _computeGeometry();
    if (geometry == null) return;
    final (:scale, :dx, :dy) = geometry;

    // حواف الصورة على شبكة البكسلات تمامًا كي تطابق النص المرسوم مباشرة،
    // مع هامش لما يخرج من الحروف عن صندوق السطر.
    final pad = size.height * 0.15;
    final left = ((dx - pad * scale).floorToDouble() - dx) / scale;
    final top = ((dy - pad * scale).floorToDouble() - dy) / scale;
    final width = ((size.width + pad - left) * scale).ceilToDouble();
    final height = ((size.height + pad - top) * scale).ceilToDouble();
    if (width > _maxImageSide || height > _maxImageSide) return;
    // toImage يقرّب الأبعاد إلى الأعلى؛ هامش ضئيل يمنع زيادة بكسل.
    final bounds = Rect.fromLTWH(
      left,
      top,
      (width - 0.001) / scale,
      (height - 0.001) / scale,
    );

    final version = _version;
    final layer = OffsetLayer();
    final ui.Image image;
    try {
      _LinePaintingContext(layer, bounds)
        ..paintChild(child, Offset.zero)
        ..finish();
      final pending = layer.toImage(bounds, pixelRatio: scale);
      LineRasterCache.debugOnCapturing?.call();
      image = await pending;
    } finally {
      layer.dispose();
    }

    if (version != _version || !attached) {
      image.dispose();
      return;
    }
    _image = image;
    _imageGeometry = geometry;
    _imageOrigin = Offset(left, top);
    LineRasterCache._holders.add(this);
    markNeedsPaint();
    // ربما تغيّر تخطيط الصفحة أثناء انتظار الصورة (كظهور أيقونة علامة).
    _recheckGeometry();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final image = _image;
    if (image == null) {
      super.paint(context, offset);
      return;
    }
    final scale = _imageGeometry!.scale;
    final width = image.width.toDouble(), height = image.height.toDouble();
    context.canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, width, height),
      (offset + _imageOrigin) & Size(width / scale, height / scale),
      Paint()..filterQuality = FilterQuality.low,
    );
  }
}

/// سياق رسم مستقل لتسجيل السطر خارج إطار العرض.
class _LinePaintingContext extends PaintingContext {
  _LinePaintingContext(super.containerLayer, super.estimatedBounds);

  void finish() => stopRecordingIfNeeded();
}

/// يراقب تخطيط الصفحة ليُعاد تصوير الأسطر عند تغيّر مقاسها (كتدوير الجهاز).
class LineRasterPage extends SingleChildRenderObjectWidget {
  const LineRasterPage({super.key, required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderLineRasterPage();
}

class _RenderLineRasterPage extends RenderProxyBox {
  @override
  void performLayout() {
    super.performLayout();
    LineRasterCache._scheduleRecheck();
  }
}
