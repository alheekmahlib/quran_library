part of '/quran.dart';

/// يعرض صفحة [PageBuild] من رسمها بدل الخط، بنفس تحديدها وعلاماتها وقائمتها.
///
/// تُرسم سطرًا سطرًا كي يصوّرها [LineRaster] قبل ظهورها كأسطر الخطوط.
class _DrawnPage extends StatefulWidget {
  const _DrawnPage({required this.page, required this.pages});

  final PageBuild page;
  final DrawnPages pages;

  @override
  State<_DrawnPage> createState() => _DrawnPageState();
}

class _DrawnPageState extends State<_DrawnPage> {
  DrawnPageData? _data;

  int get _pageNumber => widget.page.pageIndex + 1;

  /// موضع الضغط، في إحداثيات الصفحة.
  DrawnAyah? _pressed;

  @override
  void didUpdateWidget(_DrawnPage old) {
    super.didUpdateWidget(old);
    if (old.pages != widget.pages ||
        old.page.pageIndex != widget.page.pageIndex) {
      _data = null;
      unawaited(_load());
    }
  }

  /// الصفحات البعيدة تبقى في الشجرة، فتترك رسمها كي لا تمتلئ الذاكرة به.
  void _onVisibility(bool visible) {
    if (!mounted) return;
    if (visible) {
      if (_data == null) unawaited(_load());
    } else if (_data != null) {
      setState(() => _data = null);
    }
  }

  Future<void> _load() async {
    final pages = widget.pages;
    final page = _pageNumber;
    final data = pages.ready(page) ?? await pages.load(page);
    if (mounted &&
        data != null &&
        page == _pageNumber &&
        pages == widget.pages) {
      setState(() => _data = data);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data ??= widget.pages.ready(_pageNumber);
    return _VisibilityWatcher(
      onChanged: _onVisibility,
      child: data == null
          ? const Center(child: CircularProgressIndicator.adaptive())
          : GetBuilder<QuranCtrl>(
              id: 'selection_page_${widget.page.pageIndex}',
              builder: (_) => _buildPage(context, data),
            ),
    );
  }

  Widget _buildPage(BuildContext context, DrawnPageData data) {
    final page = widget.page;
    final blocks = page.quranCtrl.getQpcLayoutBlocksForPageSync(_pageNumber);
    if (blocks.length != data.rows.length) {
      return const Center(child: CircularProgressIndicator.adaptive());
    }

    // في عرض سورة واحدة تظهر أسطرها وحدها، ومنها بسملتها.
    final filter = page.surahFilterNumber;
    final shown = [
      for (final (i, b) in blocks.indexed)
        if (filter == null ||
            (b is! QpcV4SurahHeaderBlock && _surahOf(b) == filter))
          i,
    ];
    if (shown.isEmpty) return const SizedBox.shrink();
    final Rect area;
    if (filter == null) {
      area = data.box;
    } else {
      final last = data.rows[shown.last];
      area = Rect.fromLTRB(data.box.left, data.rows[shown.first].top,
          data.box.right, last.top + last.height);
    }

    final marks = _markedAyahs(data, filter);
    final textColor = page.textColor ?? AppColors.getTextColor(page.isDark);
    final iconColor =
        page.ayahIconColor ?? Theme.of(context).colorScheme.primary;
    final hidden = page.showAyahBookmarkedIcon && !kIsWeb
        ? {
            for (final (i, m) in marks.indexed)
              if (m.bookmark != null) i,
          }
        : const <int>{};

    // حيث تُمرَّر الصفحة لا حدّ لارتفاعها، فتملأ العرض كصفحات الخطوط.
    return Center(
      child: AspectRatio(
        aspectRatio: area.width / area.height,
        child: LayoutBuilder(builder: (context, constraints) {
          final scale = constraints.maxWidth / area.width;
          DrawnAyah? ayahAt(Offset position) {
            final point = position / scale + area.topLeft;
            return data.ayahs.firstWhereOrNull((a) =>
                (filter == null || a.surahNumber == filter) &&
                a.areas.any((p) => p.contains(point)));
          }

          return RawGestureDetector(
            behavior: HitTestBehavior.opaque,
            gestures: {
              LongPressGestureRecognizer: GestureRecognizerFactoryWithHandlers<
                  LongPressGestureRecognizer>(
                () => LongPressGestureRecognizer(
                    duration: const Duration(milliseconds: 500)),
                (r) => r
                  ..onLongPressDown =
                      ((d) => _pressed = ayahAt(d.localPosition))
                  ..onLongPressStart = _onLongPress,
              ),
            },
            child: CustomPaint(
              painter: _DrawnMarksPainter(data, marks, area.topLeft, scale),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // العناوين أولًا، فاللمس للأسطر حيث يتداخلان.
                  for (final i in shown)
                    if (blocks[i]
                        case QpcV4SurahHeaderBlock(:final surahNumber))
                      _header(context, surahNumber, data, i, area, scale),
                  for (final i in shown)
                    if (blocks[i] is! QpcV4SurahHeaderBlock)
                      ..._row(context, data, i, area, scale, textColor,
                          iconColor, hidden),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  static int _surahOf(QpcV4RenderBlock block) => switch (block) {
        QpcV4BasmallahBlock(:final surahNumber) => surahNumber,
        QpcV4AyahLineBlock(:final segments) => segments.first.surahNumber,
        _ => 0,
      };

  /// لون التحديد والعلامة لكل آية في الصفحة، بترتيبها.
  List<_AyahColors> _markedAyahs(DrawnPageData data, int? filter) {
    final page = widget.page;
    final ctrl = page.quranCtrl;
    return [
      for (final a in data.ayahs)
        if (filter != null && a.surahNumber != filter)
          const (selection: null, bookmark: null)
        else
          () {
            final uq = ctrl.resolveAyahUq(
                surahNumber: a.surahNumber, ayahNumber: a.ayahNumber);
            final selected = ctrl.selectedAyahsByUnequeNumber.contains(uq) ||
                ctrl.externallyHighlightedAyahs.contains(uq);
            return (
              selection: selected
                  ? page.ayahSelectedBackgroundColor ??
                      const Color(0xffCDAD80).withValues(alpha: 0.25)
                  : null,
              bookmark: _bookmarkColor(uq),
            );
          }(),
    ];
  }

  Color? _bookmarkColor(int uq) {
    final page = widget.page;
    final ayah = page.quranCtrl.getAyahByUq(uq);
    final bookmarked = page.isAyahBookmarked?.call(ayah) ??
        (page.ayahBookmarked.contains(uq) || page.bookmarksAyahs.contains(uq));
    if (!bookmarked) return null;
    final custom = page.customBookmarksColor?.call(ayah) ?? page.bookmarksColor;
    if (custom != null) return custom;
    final saved =
        page.customBookmarksColor == null && page.isAyahBookmarked == null
            ? page.bookmarks.values
                .expand((list) => list)
                .toList()
                .firstWhereOrNull((b) => b.ayahId == uq)
            : null;
    return (saved == null ? const Color(0xffCDAD80) : Color(saved.colorCode))
        .withValues(alpha: 0.3);
  }

  void _onLongPress(LongPressStartDetails details) {
    final pressed = _pressed;
    if (pressed == null) return;
    final page = widget.page;
    _onAyahLongPress(
      context: context,
      details: details,
      ayahUq: page.quranCtrl.resolveAyahUq(
          surahNumber: pressed.surahNumber, ayahNumber: pressed.ayahNumber),
      index: 0,
      pageIndex: page.pageIndex,
      isDark: page.isDark,
      bookmarks: page.bookmarks.values.expand((list) => list).toList(),
      onAyahLongPress: page.onAyahLongPress,
    );
  }

  Widget _header(BuildContext context, int surahNumber, DrawnPageData data,
      int row, Rect area, double scale) {
    final page = widget.page;
    final style = page.bannerStyle ??
        BannerStyle.downloadFonts(isDark: page.isDark, context: context);
    // مقاسات النمط تتبع الشاشة لا أسطر الصفحة: يبقى منها تناسب الزخرفة
    // والاسم، ويُكبَّران معًا حتى تملأ الزخرفة سطرها دون أن تلمس ما حولها.
    final banner = _bannerSize(style);
    final factor = math.min(
          data.rows[row].height * .95 / banner.height,
          area.width / banner.width,
        ) *
        scale;
    final space = data.titleSpace(row);
    final height = banner.height * factor;
    return Positioned(
      left: 0,
      right: 0,
      top: ((space.top + space.bottom) / 2 - area.top) * scale - height / 2,
      height: height,
      child: OverflowBox(
        minWidth: 0,
        minHeight: 0,
        // عرض الصورة قد يكون بلا حدّ.
        maxWidth: style.isImage ?? false ? banner.width : double.infinity,
        maxHeight: double.infinity,
        child: Transform.scale(
          scale: factor,
          child: SurahHeaderWidget(
            surahNumber,
            bannerStyle: style.copyWith(bannerSvgHeight: banner.height),
            surahNameStyle: page.surahNameStyle ??
                SurahNameStyle.downloadFonts(
                  isDark: page.isDark,
                  context: context,
                ),
            onSurahBannerPress: page.onSurahBannerPress,
            isDark: page.isDark,
          ),
        ),
      ),
    );
  }

  /// مقاس الزخرفة الظاهرة بلا الفراغ حولها. الارتفاع وحده يحدد مقاس الرسم
  /// ([SvgPicture] يحسب العرض من تناسبه)، فلا بدّ منه.
  static Size _bannerSize(BannerStyle style) {
    const ours = _BannerOrnament.art;
    if (style.isImage ?? false) {
      final width = style.bannerImageWidth ?? double.infinity;
      final height = style.bannerImageHeight ?? 50;
      return Size(width.isFinite ? width : height * ours.aspectRatio, height);
    }
    final height = style.bannerSvgHeight ??
        (style.bannerSvgWidth ?? ours.width) / ours.aspectRatio;
    return Size(height * ours.aspectRatio, height);
  }

  Iterable<Widget> _row(
    BuildContext context,
    DrawnPageData data,
    int row,
    Rect area,
    double scale,
    Color textColor,
    Color iconColor,
    Set<int> hidden,
  ) sync* {
    Widget at(Rect r, Widget child) => Positioned(
          left: (r.left - area.left) * scale,
          top: (r.top - area.top) * scale,
          width: r.width * scale,
          height: r.height * scale,
          child: child,
        );

    final all = data._draws[row];
    final draws = hidden.isEmpty
        ? all
        : [
            for (final d in all)
              if (!hidden.contains(d.ayah)) d,
          ];
    if (draws.isNotEmpty) {
      final bounds = DrawnPageData._boundsOf(draws);
      yield at(
        bounds,
        LineRaster(
          pageIndex: widget.page.pageIndex,
          enabled: true,
          // بصمة السطر: يُعاد تصويره إذا تغيّر لون فيه أو رقم آية.
          span: TextSpan(
            text: '$_pageNumber:$row:${draws.length}',
            style: TextStyle(color: textColor, backgroundColor: iconColor),
          ),
          decorations: const [],
          child: CustomPaint(
            size: Size.infinite,
            painter: _DrawnRowPainter(
                draws, bounds.topLeft, scale, textColor, iconColor),
          ),
        ),
      );
    }
    for (final ayah in hidden) {
      final mark = all.where((d) => d.ayah == ayah);
      if (mark.isNotEmpty) {
        yield at(
          DrawnPageData._boundsOf(mark),
          SvgPicture.asset(AssetsPath.assets.ayahBookmarked),
        );
      }
    }
  }
}

typedef _AyahColors = ({Color? selection, Color? bookmark});

class _DrawnRowPainter extends CustomPainter {
  const _DrawnRowPainter(
      this.draws, this.origin, this.scale, this.color, this.iconColor);

  final List<_Draw> draws;
  final Offset origin;
  final double scale;
  final Color color;
  final Color iconColor;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..scale(scale)
      ..translate(-origin.dx, -origin.dy);
    for (final d in draws) {
      canvas.drawPath(d.path, Paint()..color = d.ayah < 0 ? color : iconColor);
    }
  }

  @override
  bool shouldRepaint(_DrawnRowPainter old) =>
      !listEquals(draws, old.draws) ||
      scale != old.scale ||
      color != old.color ||
      iconColor != old.iconColor;
}

/// يلوّن مساحات الآيات المحددة والمعلّمة خلف الكتابة.
class _DrawnMarksPainter extends CustomPainter {
  const _DrawnMarksPainter(this.data, this.marks, this.origin, this.scale);

  final DrawnPageData data;
  final List<_AyahColors> marks;
  final Offset origin;
  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..scale(scale)
      ..translate(-origin.dx, -origin.dy);
    for (final (i, ayah) in data.ayahs.indexed) {
      for (final color in [marks[i].bookmark, marks[i].selection]) {
        if (color == null) continue;
        for (final area in ayah.areas) {
          canvas.drawPath(area, Paint()..color = color);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_DrawnMarksPainter old) =>
      data != old.data ||
      !listEquals(marks, old.marks) ||
      origin != old.origin ||
      scale != old.scale;
}

/// يُعلم بدخول الصفحة إلى منطقة العرض وخروجها منها إلى الصفحات المحفوظة.
class _VisibilityWatcher extends SingleChildRenderObjectWidget {
  const _VisibilityWatcher({required this.onChanged, required super.child});

  final ValueChanged<bool> onChanged;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderVisibilityWatcher(onChanged);

  @override
  void updateRenderObject(
          BuildContext context, _RenderVisibilityWatcher renderObject) =>
      renderObject.onChanged = onChanged;
}

class _RenderVisibilityWatcher extends RenderProxyBox {
  _RenderVisibilityWatcher(this.onChanged);

  ValueChanged<bool> onChanged;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    // الانتقال إلى الصفحات المحفوظة ومنها يفصل الصفحة ثم يصلها، ولا يُعرف
    // أين استقرت إلا بعد انتهائه.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!attached) return;
      for (RenderObject? node = this; node != null; node = node.parent) {
        final data = node.parentData;
        if (data is KeepAliveParentDataMixin && data.keptAlive) {
          return onChanged(false);
        }
      }
      onChanged(true);
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }
}
