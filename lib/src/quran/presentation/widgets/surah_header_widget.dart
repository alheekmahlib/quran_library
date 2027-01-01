part of '/quran.dart';

class SurahHeaderWidget extends StatelessWidget {
  SurahHeaderWidget(
    this.surahNumber, {
    super.key,
    this.bannerStyle,
    this.surahNameStyle,
    this.onSurahBannerPress,
    required this.isDark,
  });

  final int surahNumber;
  final BannerStyle? bannerStyle;
  final SurahNameStyle? surahNameStyle;
  final void Function(SurahNamesModel surah)? onSurahBannerPress;
  final bool isDark;

  final quranCtrl = QuranCtrl.instance;

  @override
  Widget build(BuildContext context) {
    // حلّ النمط: استخدام النمط الممرّر إن وجد، وإلا القراءة من الـ Theme، ثم الافتراضي
    final SurahInfoStyle resolvedInfoStyle =
        (SurahInfoTheme.of(context)?.style ??
            SurahInfoStyle.defaults(isDark: isDark, context: context));
    final deviceWidth = MediaQuery.sizeOf(context);
    if (bannerStyle?.isImage ?? false) {
      return GestureDetector(
        onTap: () {
          if (onSurahBannerPress != null) {
            onSurahBannerPress!(quranCtrl.surahsList[surahNumber - 1]);
          } else {
            surahInfoBottomSheetWidget(context, surahNumber - 1,
                surahStyle: resolvedInfoStyle,
                deviceWidth: deviceWidth,
                isDark: isDark);
          }
        },
        child: Container(
          height: bannerStyle?.bannerImageHeight ?? 50.0,
          width: bannerStyle?.bannerImageWidth ?? double.infinity,
          margin: const EdgeInsets.symmetric(vertical: 8.0),
          decoration: BoxDecoration(
            image: DecorationImage(
                image: AssetImage(bannerStyle!.bannerImagePath!),
                fit: BoxFit.fill),
          ),
          alignment: Alignment.center,
          child: Text(
            surahNumber.toString(),
            style: TextStyle(
              color: surahNameStyle?.surahNameColor ?? Colors.black,
              fontFamily: "surahName",
              fontSize: surahNameStyle?.surahNameSize,
              fontFamilyFallback: const ["surahName"],
              inherit: false,
              package: "quran_library",
            ).withFontShapes,
            textAlign: TextAlign.center,
          ),
        ),
      );
    } else {
      final svgPath =
          bannerStyle?.bannerSvgPath ?? AssetsPath.assets.surahSvgBanner;
      final riwayahColor = quranCtrl.currentRecitation.bannerColor;
      // البنر الداكن مرسوم بلون أخضر، فضرب لون آخر فيه يُسوّده: يُستبدل لونه.
      final recolored = riwayahColor != null &&
              bannerStyle?.svgBannerColor == null &&
              svgPath == AssetsPath.assets.surahSvgBannerDark
          ? _DarkBannerColor(riwayahColor)
          : null;
      final nameSize = surahNameStyle?.surahNameSize ?? 120.0;
      final ornament = _BannerOrnament.sizeOf(bannerStyle);
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: 8.0,
            // horizontal: 64.0,
          ),
          child: GestureDetector(
            onTap: () {
              if (onSurahBannerPress != null) {
                onSurahBannerPress!(quranCtrl.surahsList[surahNumber - 1]);
              } else {
                surahInfoBottomSheetWidget(context, surahNumber - 1,
                    surahStyle: resolvedInfoStyle,
                    deviceWidth: deviceWidth,
                    isDark: isDark);
              }
            },
            child: Stack(
              alignment: Alignment.center,
              children: [
                SvgPicture.asset(
                  svgPath,
                  width: bannerStyle?.bannerSvgWidth,
                  height: bannerStyle?.bannerSvgHeight,
                  colorMapper: recolored,
                  colorFilter: recolored != null
                      ? null
                      : ColorFilter.mode(
                          bannerStyle?.svgBannerColor ??
                              riwayahColor ??
                              Theme.of(context).colorScheme.primary,
                          BlendMode.modulate,
                        ),
                ),
                // Text(
                //   ' surah${(surahNumber).toString().padLeft(3, '0')} surah-icon',
                //   style: TextStyle(
                //     color: surahNameStyle?.surahNameColor ??
                //         AppColors.getTextColor(isDark),
                //     letterSpacing: surahNumber == 113 ? 3 : 0,
                //     fontFamily: "surah-name-v4",
                //     fontSize: surahNameStyle?.surahNameSize ?? 120.0,
                //     package: "quran_library",
                //   ),
                // ),
                // يُصغَّر رسمه لا خطه، فيبقى ارتفاع العنوان وما حوله كما هو.
                Transform.scale(
                  scale: ornament == null
                      ? 1
                      : math.min(
                          1,
                          _BannerOrnament.maxNameSize *
                              ornament.height /
                              nameSize),
                  child: Text(
                    surahNumber.toString(),
                    style: TextStyle(
                      color: surahNameStyle?.surahNameColor ??
                          (AppColors.getTextColor(isDark)),
                      fontFamily: "surahName",
                      fontSize: nameSize,
                      height: 1.3,
                      fontFamilyFallback: const ["surahName"],
                      inherit: false,
                      package: "quran_library",
                    ).withFontShapes,
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
  }
}

/// مقاس زخرفة بنر المكتبة.
abstract final class _BannerOrnament {
  static const Size art = Size(373, 39);

  /// أكبر حجم خط لاسم السورة نسبةً إلى ارتفاع الزخرفة: يبقى به حبر الأسماء
  /// كلها داخل إطارها، وأطولها «الجن» و«المزمل».
  static const double maxNameSize = .72;

  /// مقاس الزخرفة الظاهرة بلا الفراغ حولها، أو null لبنر من التطبيق لا يُعرف
  /// تناسبه. الارتفاع وحده يحدد المقاس: [SvgPicture] يحسب العرض من التناسب.
  static Size? sizeOf(BannerStyle? style) {
    if (style?.isImage ?? false) return null;
    final path = style?.bannerSvgPath;
    if (path != null &&
        path != AssetsPath.assets.surahSvgBanner &&
        path != AssetsPath.assets.surahSvgBannerDark) {
      return null;
    }
    final height = style?.bannerSvgHeight ??
        (style?.bannerSvgWidth ?? art.width) / art.aspectRatio;
    return Size(height * art.aspectRatio, height);
  }
}

/// يكبّر عنوان السورة داخل خانته من عمود الصفحة حتى تبلغ زخرفته عرض الكلام.
///
/// حول الزخرفة في خانتها فراغ، فالتكبير في الرسم وحده: لا يتغير مقاس الخانة،
/// فلا يصغر كلام الصفحة ولا يتحرك.
class _WideBanner extends SingleChildRenderObjectWidget {
  const _WideBanner({required this.ornament, required super.child});

  /// [header] مكبَّرًا، أو كما هو إن كان بنره من التطبيق.
  static Widget of(SurahHeaderWidget header) {
    final ornament = _BannerOrnament.sizeOf(header.bannerStyle);
    return ornament == null
        ? header
        : _WideBanner(ornament: ornament, child: header);
  }

  final Size ornament;

  @override
  _RenderWideBanner createRenderObject(BuildContext context) =>
      _RenderWideBanner(ornament);

  @override
  void updateRenderObject(
          BuildContext context, _RenderWideBanner renderObject) =>
      renderObject.ornament = ornament;
}

class _RenderWideBanner extends RenderProxyBox {
  _RenderWideBanner(this._ornament);

  Size _ornament;
  set ornament(Size value) {
    if (value == _ornament) return;
    _ornament = value;
    markNeedsPaint();
  }

  /// عرض الكلام عرض أطول أسطره، ولا يُعرف إلا بعد ترتيبها كلها. والعمود نفسه
  /// قد يكون أوسع منها، وكذلك البسملة لأنها تتوسط عرضه. الآيات وحدها في
  /// [RepaintBoundary]: أسطرًا في صفحة المصحف، وصفحةً كاملة في شاشة السورة.
  Matrix4 get _transform {
    var width = 0.0;
    parent?.visitChildren((child) {
      if (child is RenderRepaintBoundary) {
        width = math.max(width, child.size.width);
      }
    });
    final scale = math.max(
        1.0,
        math.min(
            width / _ornament.width, size.height * .92 / _ornament.height));
    final center = size.center(Offset.zero);
    return Matrix4.translationValues(
        center.dx * (1 - scale), center.dy * (1 - scale), 0)
      ..multiply(Matrix4.diagonal3Values(scale, scale, 1));
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    layer = context.pushTransform(
        needsCompositing, offset, _transform, super.paint,
        oldLayer: layer as TransformLayer?);
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) =>
      transform.multiply(_transform);

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) =>
      result.addWithPaintTransform(
        transform: _transform,
        position: position,
        hitTest: (result, position) =>
            super.hitTest(result, position: position),
      );
}

/// يضع لون الرواية مكان اللون الأخضر في البنر الداكن.
@immutable
class _DarkBannerColor extends ColorMapper {
  const _DarkBannerColor(this.color);

  final Color color;

  @override
  Color substitute(
          String? id, String elementName, String attributeName, Color color) =>
      color == const Color(0xFF008080) ? this.color : color;

  @override
  bool operator ==(Object other) =>
      other is _DarkBannerColor && other.color == color;

  @override
  int get hashCode => color.hashCode;
}
