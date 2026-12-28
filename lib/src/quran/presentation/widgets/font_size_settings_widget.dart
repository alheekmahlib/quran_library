part of '/quran.dart';

/// حجم الخط — تُضاف داخل FontsDownloadWidget
///
/// [FontSizeSettingsWidget] settings section for the text size.
///
/// أول السلايدر صفحة المصحف كما طُبعت، وأسطرها ثابتة فلا يكبر خطها وحده. وما
/// بعده نص متصل يُقرأ بالتمرير، وهو ما يعرضه التكبير بإصبعين.
class FontSizeSettingsWidget extends StatelessWidget {
  const FontSizeSettingsWidget({
    super.key,
    required this.accent,
    required this.outlineColor,
    required this.textColor,
    this.style,
  });

  final Color accent;
  final Color outlineColor;
  final Color textColor;
  final DownloadFontsDialogStyle? style;

  static const double _step = .1;
  static final int _steps =
      ((QuranCtrl.maxTextScale - QuranCtrl.pageTextScaleLimit) / _step).round();

  /// موضع السلايدر لتكبير [scale]: صفر ما دامت صفحة المصحف هي المعروضة.
  static int _positionOf(double scale) => scale <= QuranCtrl.pageTextScaleLimit
      ? 0
      : ((scale - QuranCtrl.pageTextScaleLimit) / _step)
          .round()
          .clamp(1, _steps);

  static double _scaleAt(int position) =>
      position == 0 ? 1.0 : QuranCtrl.pageTextScaleLimit + position * _step;

  @override
  Widget build(BuildContext context) {
    final quranCtrl = QuranCtrl.instance;
    final pageText = style?.mushafPageSizeText ?? 'صفحة المصحف';

    TextStyle text(double size, Color color, [FontWeight? weight]) => TextStyle(
          fontSize: size,
          fontWeight: weight,
          fontFamily: 'cairo',
          color: color,
          package: 'quran_library',
        );
    final hintStyle = text(11, textColor.withValues(alpha: .5));

    return Obx(() {
      final position = _positionOf(quranCtrl.state.scaleFactor.value);
      String label(int position) => position == 0
          ? pageText
          : '${(_scaleAt(position) * 100).round()}%'
              .convertNumbersAccordingToLang();

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 12),
            Center(
              child: Container(
                width: MediaQuery.sizeOf(context).width * .5,
                height: 1,
                color: outlineColor,
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: Text(
                style?.fontSizeText ?? 'حجم الخط',
                style: text(16, textColor, FontWeight.w700),
              ),
            ),
            const SizedBox(height: 4),
            Center(
              child: Text(
                label(position),
                style: text(14, accent, FontWeight.w700),
              ),
            ),
            SliderTheme(
              data: SliderThemeData(
                activeTrackColor: accent,
                inactiveTrackColor: accent.withValues(alpha: .2),
                thumbColor: accent,
                trackHeight: 3,
                activeTickMarkColor: Colors.transparent,
                inactiveTickMarkColor: Colors.transparent,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
              ),
              child: Slider(
                value: position.toDouble(),
                max: _steps.toDouble(),
                divisions: _steps,
                semanticFormatterCallback: (v) => label(v.round()),
                onChanged: (v) => quranCtrl.setTextScale(_scaleAt(v.round())),
                onChangeEnd: (_) => quranCtrl.saveTextScale(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(pageText, style: hintStyle),
                  Text(style?.largerFontText ?? 'أكبر', style: hintStyle),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }
}
