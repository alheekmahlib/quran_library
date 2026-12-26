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
            ),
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
                Text(
                  surahNumber.toString(),
                  style: TextStyle(
                    color: surahNameStyle?.surahNameColor ??
                        (AppColors.getTextColor(isDark)),
                    fontFamily: "surahName",
                    fontSize: surahNameStyle?.surahNameSize ?? 120.0,
                    height: 1.3,
                    fontFamilyFallback: const ["surahName"],
                    inherit: false,
                    package: "quran_library",
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
    }
  }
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
