part of '/quran.dart';

/// ويدجت لعرض صفحة واحدة ضمن شاشة "سورة واحدة" فقط.
///
/// الهدف: عرض آيات السورة المحددة فقط حتى لو كانت صفحة المصحف تحتوي على أكثر من سورة.
class SurahPageViewBuild extends StatelessWidget {
  const SurahPageViewBuild({
    super.key,
    required this.userContext,
    required this.surahPage,
    required this.surahPageIndex,
    required this.globalPageIndex,
    required this.surahNumber,
    required this.isDark,
    required this.languageCode,
    this.circularProgressWidget,
    this.bookmarkList,
    this.bookmarksColor,
    this.customBookmarksColor,
    this.textColor,
    this.ayahSelectedFontColor,
    this.ayahSelectedBackgroundColor,
    this.ayahIconColor,
    this.showAyahBookmarkedIcon = true,
    this.ayahBookmarked = const [],
    this.isAyahBookmarked,
    this.onAyahLongPress,
    this.onSurahBannerPress,
    this.bannerStyle,
    this.surahNameStyle,
    this.basmalaStyle,
  });

  final BuildContext userContext;
  final QuranPageModel surahPage;

  /// Index داخل قائمة صفحات السورة (surahCtrl.surahPages)
  final int surahPageIndex;

  /// Index عالمي (0-based) لصفحة المصحف الحقيقي لاستخدامه في Top/Bottom
  final int globalPageIndex;

  final int surahNumber;
  final bool isDark;
  final String? languageCode;

  final Widget? circularProgressWidget;
  final List? bookmarkList;
  final Color? bookmarksColor;
  final Color? Function(AyahModel)? customBookmarksColor;
  final Color? textColor;
  final Color? ayahSelectedFontColor;
  final Color? ayahSelectedBackgroundColor;
  final Color? ayahIconColor;
  final bool showAyahBookmarkedIcon;
  final List<int> ayahBookmarked;
  final bool Function(AyahModel ayah)? isAyahBookmarked;

  final void Function(LongPressStartDetails details, AyahModel ayah)?
      onAyahLongPress;
  final void Function(SurahNamesModel surah)? onSurahBannerPress;

  final BannerStyle? bannerStyle;
  final SurahNameStyle? surahNameStyle;
  final BasmalaStyle? basmalaStyle;

  @override
  Widget build(BuildContext context) {
    final deviceSize = MediaQuery.of(userContext).size;
    // final bookmarksCtrl = BookmarksCtrl.instance;

    final isDrawn = QuranFontsService.riwayahFonts?.drawnPages != null;
    // عرض البنر/البسملة مرة واحدة فقط في أول صفحة للسورة داخل هذا العرض.
    final bool showHeader = surahPage.numberOfNewSurahs > 0;
    // البسملة في الصفحات المرسومة سطر من أسطر السورة.
    final bool showBasmala =
        showHeader && surahNumber != 1 && surahNumber != 9 && !isDrawn;

    final header = SurahHeaderWidget(
      surahNumber,
      bannerStyle: bannerStyle ??
          (isDrawn
              ? BannerStyle(
                  isImage: false,
                  bannerSvgPath: AssetsPath.assets.surahSvgBanner,
                  bannerSvgHeight: Responsive.isDesktop(context)
                      ? 50.0.h.clamp(70, 150)
                      : 35.0.h.clamp(35, 90),
                  bannerSvgWidth: 150.0.w.clamp(150, 250),
                  bannerImagePath: '',
                  bannerImageHeight: 50,
                  bannerImageWidth: double.infinity,
                )
              : _PageHeaderStyles.banner(globalPageIndex, context, isDark)
                  .copyWith(bannerSvgPath: AssetsPath.assets.surahSvgBanner)),
      surahNameStyle: surahNameStyle ??
          (isDrawn
              ? SurahNameStyle(
                  surahNameSize: Responsive.isDesktop(context)
                      ? 40.sp.clamp(40, 80)
                      : 27.sp.clamp(27, 64),
                  surahNameColor: AppColors.getTextColor(isDark),
                )
              : _PageHeaderStyles.name(globalPageIndex, context, isDark)),
      onSurahBannerPress: onSurahBannerPress,
      isDark: isDark,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final isLandscape =
            MediaQuery.orientationOf(context) == Orientation.landscape;
        final column = Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (showHeader) isDrawn ? header : _WideBanner.of(header),
            if (showBasmala)
              BasmallahWidget(
                surahNumber: surahNumber,
                basmalaStyle: basmalaStyle ??
                    _PageHeaderStyles.basmala(globalPageIndex, context, isDark),
              ),
            GetBuilder<BookmarksCtrl>(
              id: 'bookmarks',
              builder: (bookmarksCtrl) => PageBuild(
                pageIndex: globalPageIndex,
                surahNumber: surahNumber,
                surahFilterNumber: surahNumber,
                bannerStyle: bannerStyle,
                isDark: isDark,
                surahNameStyle: surahNameStyle,
                onSurahBannerPress: onSurahBannerPress,
                basmalaStyle: basmalaStyle,
                textColor: ayahSelectedFontColor ?? textColor,
                bookmarks: bookmarksCtrl.bookmarks,
                onAyahLongPress: onAyahLongPress,
                bookmarkList: bookmarkList,
                ayahIconColor: ayahIconColor,
                showAyahBookmarkedIcon: showAyahBookmarkedIcon,
                bookmarksAyahs: bookmarksCtrl.bookmarksAyahs,
                bookmarksColor: bookmarksColor,
                customBookmarksColor: customBookmarksColor,
                ayahSelectedBackgroundColor: ayahSelectedBackgroundColor,
                isFontsLocal: false,
                fontsName: '',
                ayahBookmarked: ayahBookmarked,
                isAyahBookmarked: isAyahBookmarked,
                context: context,
                quranCtrl: QuranCtrl.instance,
              ),
            ),
          ],
        );
        // الصفحات المرسومة تأخذ عرضها من المساحة المتاحة. أما الأسطر فلها
        // مقاسها، ويملأ عمودها الصفحة كما في المصحف. وأقل ارتفاعه خمسة عشر
        // سطرًا كي لا يكبر كلام الصفحة القليلة الأسطر عن غيرها.
        Widget pageBody = RepaintBoundary(
          child: isDrawn
              ? FittedBox(
                  fit: BoxFit.fitWidth,
                  child: SizedBox(
                    width: Responsive.isDesktop(context)
                        ? deviceSize.width - 120.w
                        : deviceSize.width - 20,
                    child: column,
                  ),
                )
              : _FillPage(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: isLandscape
                          ? 0
                          : 15 *
                              QpcV4RichTextLine.lineHeight(
                                  globalPageIndex, context),
                    ),
                    child: column,
                  ),
                ),
        );

        if (isLandscape &&
            (Responsive.isMobile(context) ||
                Responsive.isMobileLarge(context))) {
          pageBody = SingleChildScrollView(child: pageBody);
        }

        return TopAndBottomWidget(
          pageIndex: globalPageIndex,
          isRight: globalPageIndex.isEven,
          languageCode: languageCode,
          isSurah: true,
          surahNumber: surahNumber,
          child: pageBody,
        );
      },
    );
  }
}
