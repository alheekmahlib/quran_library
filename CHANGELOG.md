## 6.0.3

* **FIX:**
  * Hafs and Warsh: the text stayed small on portrait windows and tablets. The page now grows to fill the width or the height, on the Mushaf pages and the surah screen.
  * macOS: parts of the surah names, and of some words in Warsh, looked thin or transparent. They are now drawn with the exact shapes of their fonts. The font files are unchanged.

## 6.0.2

* **CHANGED:**
  * Hafs and Warsh: the surah banner is as wide as the text of the page, on the Mushaf pages and the surah screen. The text keeps its size and place.
* **FIX:**
  * Surah names went slightly outside the banner. They are now limited to its height, in every riwayah.

## 6.0.1

* **FIX:**
  * Surah banners overlapped the ayahs around them on the pages of Qālūn, Shuʿbah and al-Dūrī. They now sit in the middle of the printed space between the two lines, at one size on every screen. Users do not need to download these riwayat again.
  * Qālūn: a mark left from the printed surah title showed under the banners of al-Isrāʾ, al-Infiṭār and al-Inshiqāq.

## 6.0.0

* **ADD:**
  * Warsh ʿan Nāfiʿ as a full printed Mushaf (604 pages, 6214 ayahs), offered in the fonts dialog. It is not bundled: it is downloaded once (about 60 MB), can be resumed, cancelled and deleted, and every file is checked against its checksum.
  * Qālūn ʿan Nāfiʿ (6214 ayahs, about 77 MB), Shuʿbah ʿan ʿĀṣim (6236 ayahs, about 72 MB) and al-Dūrī ʿan Abī ʿAmr (6218 ayahs, about 70 MB) as full printed Mushafs, downloaded the same way. Their pages are drawn from the printed Mushaf instead of page fonts.
  * `QuranCtrl.downloadRecitation`, `selectRecitation`, `cancelRecitationDownload` and `deleteRecitation` do the same from code. `RiwayahFilesService.baseUrl` points the download at your own server.
  * Reciters follow the riwayah. Warsh has Abdul Basit, Al-Qari' Yassen, Hicham Lharraz, Laayoun El Kouchi and Ibrahim Al-Dosari (ayahs and surahs) and Al-Husary (surahs only). Qalun has Al-Husary, Al-Dokali Mohammad Al-Alim, Al-Hudhaifi, Ahmad Al-Tarabulsi and Ibrahim Kshidan, Shu'bah has Al-Hudhaifi, Ahmad Deban and Muftah Al-Sultani, al-Douri has Al-Husary, Ahmad Deban, Al-Fateh Mohammad Al-Zubair and Muftah Al-Sultani (all ayahs and surahs).
  * `ReaderInfo.missingSurahs` lists the surahs a reciter has no recording for. They are dimmed in the surah list, skipped by next and previous, and a message replaces playing or downloading them.
  * Each riwayah has its own surah banner color (`QuranRecitation.bannerColor`). Hafs keeps the theme's primary color, and `BannerStyle.svgBannerColor` still replaces them all.
  * Tafsir, translations and bookmarks are matched between the ayah counts of Hafs and the other riwayat. `AyahModel.hafsFirstUQ`, `hafsLastUQ` and `QuranCtrl.getAyahByHafsUq` give the match.
  * A font size slider in the fonts dialog. It starts at the printed Mushaf page and goes up to flowing text at 390%, follows pinch-to-zoom, and the size is now kept between sessions. Its texts are `fontSizeText`, `mushafPageSizeText` and `largerFontText` in `DownloadFontsDialogStyle`; `QuranCtrl.setTextScale` and `saveTextScale` do the same from code.
  * `QuranLibrary.init(appIconPathForPlayAudioInBackground:)` sets the app icon of the media notification for audio started from any screen. Passed to `QuranLibraryScreen` only, the package logo showed until the Mushaf was opened.
* **CHANGED:**
  * Tajweed colors and rules, the ten qirāʾāt, word info and Tasmeeʿ are hidden while a riwayah other than Hafs is shown.
  * `setFontsSelected` switches the whole riwayah and does nothing when it is not downloaded.
* **FIX:**
  * Lock screen next/previous move between ayahs while ayahs play, and between surahs only in surah mode. The lock screen also shows the ayah being played instead of the last surah.
  * `playSurah` ignored `surahNumber` and played the surah selected in the list.
  * Surah names showed as digits when the app theme set a letter spacing.
  * The surah screen loads the fonts of nearby pages instead of all 604.
  * Tapping the screen during auto-scroll did not pause it on the drawn pages of Qālūn, Shuʿbah and al-Dūrī, nor in the empty space around the lines of any riwayah.
  * Android: background audio did not work in release builds that shrink resources (the default). The notification icons were removed from the app, so the audio service never started. The package now keeps them.
  * Android 12+: playback in the background lost its service, and could be stopped by the system, when one surah ended and the next began, or when it resumed after a phone call. The service now stays while the next surah loads and during the call.
  * The notification went back to the previous icon on the next ayah when the app icon was set while ayahs were playing.
  * Page 580 of Qālūn showed parts of the printed header and page number over its text.

## 5.3.1+1

* **FIX:**
  * pub points.

## 5.3.1

* **FIX:**
  * The library could keep reporting "no internet" after the app returned from the background, because a network change that happened meanwhile was never delivered. The connection is now checked again when the app resumes, and a disconnect that was still being confirmed when the app was paused is dropped.
  * Networks reported as `other`, `bluetooth` or `satellite` were treated as offline; iOS can report a VPN as `other`. `other` and `bluetooth` now count as connected, and `satellite` counts as mobile data, so `streamAndSave` does not save ayahs over it unless saving on mobile data is on.
  * `QuranLibrary.init()` threw when the first network check failed on the device. It now completes, and the check is repeated after 3 seconds, then at growing intervals up to 1 minute.

## 5.3.0

* **ADD:**
  * Three ways to play a surah's ayahs (`playAyah(playSingleAyah: false)`), set with `AyahPlaybackMode`:
    * `downloadFirst` (default, the previous behavior): when the surah is not fully downloaded, the ayah download manager opens on it. Playback now starts by itself once the surah finishes downloading, and a new "Play now without downloading" button streams it right away.
    * `streamAndSave`: playback starts at once; each ayah plays from its local file when there is one and streams otherwise, while the next 5 ayahs are saved in the background so the surah becomes available offline. Saving stops when playback is paused or stopped.
    * `streamOnly`: playback starts at once by streaming and nothing is saved.
  * Users pick the mode at the top of the ayah download manager (also in the reciter dialog's downloads tab). In `streamAndSave` a switch decides whether ayahs are saved on mobile data (off by default). Choices are saved between sessions.
  * `QuranLibrary().configureAyahPlayback(defaultMode:, defaultSaveOnMobileData:, allowUserToChange:)` sets the defaults; `allowUserToChange: false` hides the picker and enforces them. `setAyahPlaybackMode`, `ayahPlaybackMode`, `setSaveAyahsOnMobileData` and `saveAyahsOnMobileData` read or change the values from code.
  * `QuranLibrary().showAyahDownloadManager(context, ...)` (and `AudioCtrl.showAyahDownloadManager`) opens the ayah download manager from code.
  * `AyahDownloadManagerStyle` has text fields for the new picker and banner (`playbackModeTitleText`, `downloadFirstModeText`, `playNowText`, …).
  * Apps can plug in their own downloader (for example a background download service) so downloads continue when the user leaves the app:
    * `QuranLibrary.audioDownloader` for surah and ayah audio: the download manager, single ayahs and the background saving of `streamAndSave` all go through it.
    * `TasmeeModelService.defaultDownloader` (or the `downloader:` constructor parameter) for the tasmee speech model.
    * Both take the same function, `Future<String> Function(String url, {void Function(double progress)? onProgress, CancelToken? cancelToken})` (`AudioFileDownloader` / `TasmeeModelDownloader`): it downloads the URL and returns the path of the finished file, which the library checks and moves into place. Empty or incomplete files are deleted and count as failed downloads, and a file returned after the download was cancelled is discarded. When it is `null` (the default) the library downloads with Dio as before.
    * `CancelToken` is exported from `quran_library`, so a downloader does not need its own `dio` dependency. The README has a full example with `background_downloader`.

* **CHANGED:**
  * Single ayahs (`playSingleAyah: true`) follow the mode too: in `streamOnly`, or in `streamAndSave` on mobile data with saving off, they stream without being downloaded.
  * Offline, `playAyah(playSingleAyah: false)` plays the downloaded ayahs that follow the current one and stops at the first missing ayah, instead of refusing to play.

* **FIX:**
  * Playing a surah's ayahs could stay on a loading state forever: the "is the surah downloaded?" answer was read before the download sheet and reused after it, so playback never started even after downloading.
  * Building the ayah playlist was O(n²): the URL list was rebuilt for every ayah, and every media item looked the surah up twice among all 6236 ayahs. Long surahs such as Al-Baqarah took seconds to start, especially on web.
  * Downloads are atomic: bytes go to a temporary file that is renamed only when complete, so an interrupted or empty download no longer counts as a downloaded file. Downloads time out (20 s to connect, 45 s without data) instead of hanging.
  * `startDownloadSurah` returned only when the surah finished playing or was paused when the file was already downloaded. It now returns as soon as playback starts.
  * Tapping the loading indicator now cancels the download started for that ayah; before, the ayah started playing once the download finished even though the user had stopped it.
  * The loading and downloading states are reset on every exit path, `downloadSurah` no longer reports "playing" before its download succeeds, and a failed download shows a message.
  * The download manager could show ayahs as missing that had just finished downloading, because the startup scan (now run in the background) overwrote them. Empty files are no longer counted as downloaded there either.
  * The progress slider no longer breaks when the file size is unknown.
  * Deleting a surah's ayahs also removes temporary files left by downloads interrupted when the app was closed.

## 5.2.0

* **ADD:**
  * `QuranLibrary().setTajweedEnabled(bool)` and `QuranLibrary().isTajweedEnabled` toggle the Mushaf tajweed colors from code. The choice is saved like the top-bar button.
  * `QuranLibraryScreen(initialDisplayMode:)` opens the screen in a given display mode. It takes precedence over the mode saved from the last session and is not saved itself, so users can still switch from the mode bar.

* **FIX:**
  * Web: a `Null check operator used on a null value` error after switching or rebuilding Quran screens. The screens read the focused widget after every frame even when it had been unmounted, and could request focus on the shared page node while it belonged to a removed screen. Focus handling now lives in one place (`QuranCtrl.requestPageFocusOnWeb`) and checks both.
  * Web: Quran screens no longer take keyboard focus away from the host page. When the app runs in an iframe or is embedded in a site and the user is typing in a field outside it, a screen rebuild used to pull focus back into Flutter.
  * Web: playing a surah from an ayah (`playAyah(playSingleAyah: false)`) froze the page, because it built a playlist of every ayah at once (286 sources for Al-Baqarah). Web now uses the same small, growing playlist window as mobile.

* **DOCS:**
  * `onPageChanged` passes a zero-based page index (page 1 arrives as `0`); the README, parameter names and doc comments now say so for `QuranLibraryScreen`, `QuranPagesScreen` and `SurahDisplayScreen`.
  * Documentation links now point to https://quran-library.vexaltech.dev.

## 5.1.1

* **ADD:**
  * Added reader Badr Al-Turki.

* **FIX:**
  * `getSurahInfo(surahNumber:)` returned the next surah (`1` gave Al-Baqarah) and threw for `114`, because the surah number was used as a zero-based index. It now returns the requested surah and throws a clear `RangeError` outside 1–114. The lookup is available as `QuranCtrl.getSurahNamesByNumber`.
  * `getSurahArtPath` always returned the first surah it was called with, and calling it after `getAllSurahsArtPath` threw a type error, because both shared one cache key. `getSurahArtPath` now builds the requested surah every time, `getAllSurahsArtPath` caches per style (`color`, `fontSize`, `withSurahWord`) and no longer caches an empty list when called before `init`, and `withSurahWord: null` no longer crashes. Out-of-range indexes throw a `RangeError`.
  * Background-playback notification icon (`appIconPathForPlayAudioInBackground` / `appIconUrlForPlayAudioInBackground` / `AudioCtrl.updateAppIconUrl`):
    * No longer reloads the icon, rewrites the temp file, and re-broadcasts the notification on every screen rebuild; repeated calls with the same value are a no-op.
    * Any asset path declared in `pubspec.yaml` now works (e.g. `images/logo.png`), not only paths starting with `assets/` or `packages/`. `file://` URIs are accepted too.
    * The temp file name is derived from the full asset path, so two assets with the same file name no longer share one (cached) artwork.
    * An older, slower icon load can no longer overwrite a newer one.
    * The default icon is now the bundled package logo instead of a remote GitHub URL, so it shows without internet. `currentAppIconUrl` now returns the asset path by default, and `resetAppIconToDefault` also resets `currentAppIconUrl`.
  * `getTafsirOfAyah` and `getTafsirOfPage` no longer crash when `databaseName` is omitted; `showTafsir` and `changeTafsirPopupMenu` no longer crash when `isDark` is omitted (it defaults to `false`).

* **DOCS:**
  * Rewrote the README: every documented API now matches the code, with new sections for display modes, auto-scroll, `SurahAudioScreen`, reciters, styles, and troubleshooting.

## 5.0.2

* **FIX:**
  * Fixed a crash when ayah recitation crosses a page boundary while auto-scroll mode is active: the page flip is skipped (the vertical list keeps scrolling on its own), playback continues to the next ayah, and the highlight moves with it. Previously the error also aborted the playlist-extension logic, stopping recitation entirely.
  * Skip-next/skip-previous ayah buttons no longer crash when crossing a page boundary while auto-scroll is paused; page movement is skipped whenever the horizontal page controller has no attached view.
  * Reduced the Basmala font size in landscape mode from `80.0.sp` to `60.0.sp` so it no longer overflows the screen.
  * Added vertical padding (`6.0`) around the single-ayah text (`GetSingleAyah`) for better visual spacing.

## 5.0.1

* **FIX:**
  * Fix Surah name size.
  * Fix setting RenderFlex overflowed in landscape mode.

## 5.0.0

### Added

- Added AI-powered Quran recitation checking through Tasmee mode.
- Added offline recitation checking with Quran-Lab Zipformer v3.1 through `sherpa_onnx`.
- Added optional server-based recitation checking through the `quran-muaalem` engine.
- Added live word tracking and progressive word reveal during recitation.
- Added detection and highlighting of tajweed, pronunciation, and tashkeel errors.
- Added support for multi-ayah and page-level recitation sessions.
- Added customizable Tasmee colors through `TasmeeStyle`.
- Added the `isShowTasmeeControl` parameter for custom Tasmee controls.
- Added microphone recording support and the required platform permissions.

### Changed

- Updated the Android build configuration to support Android Gradle Plugin 9.
- Updated the ProGuard configuration to use `proguard-android-optimize.txt`.

### Fixed

- Fixed the display of pages containing a surah banner.

## 4.3.0

* **FIX:**
  * `ZipDownloadService` now deletes the downloaded ZIP archive after successful extraction — previously `word_qeraat.zip`, `word_tasreef.zip`, `word_eerab.zip`, `meaning-word-oldv.json.zip`, and `tajweed_aya.zip` lingered in Documents next to their extracted content (~9 MB wasted).
  * Word-info and Tajweed download flags are now verified against the extracted files on disk (once per session). If the files are missing while the flag is set (partial cleanup, migration, …), the flag is cleared automatically so the feature can be re-downloaded instead of silently breaking.
  * QCF4 font disk cache is now versioned via `cache_version.txt` (version 2). Users upgrading from 4.2.x get the updated Tajweed fonts — the old file-existence check never re-extracted updated font assets. Future font asset updates must bump `_cacheVersion` in `QuranFontsService`.

## 4.2.1

* **ADD:**
  * Word meanings (معاني الكلمات) as a new `WordInfoKind.meaning` data source — available as the "المعنى" tab alongside recitations (القراءات), morphology (التصريف), and grammar (الإعراب) in the word-info bottom sheet. No UI or model changes required; reuses the existing shared word-info pipeline.

* **FIX:**
  * `ZipDownloadService` now defensively clears any stale directory squatting on the target ZIP file path, fixing `FileSystemException: Cannot open file ... (OS Error: Is a directory, errno = 21)` on retrying a failed download.
  * Word-info downloads of bundled-file layouts (e.g. `meaning-word-oldv.json.zip`) now split the single large JSON into 114 per-surah `sura_NNN.json` files after extraction, so the lazy per-surah loader works unchanged.
  * Web fallback for `meaning`: corrected the base folder (`meaning_word/`) and switched to fetching the single bundled JSON once and caching all surahs in memory, instead of requesting non-existent per-surah files (previously returned 404).

## 4.2.0

* **BREAKING CHANGES:**
  * Update Tajweed fonts for pages: 4, 7, 8, 15, 17, 19, 35, 41, 42, 101, 102, 103, 104, 106, 109, 110, 111, 119, 123, 124, 130, 143, 148, 153, 156, 162, 166, 174, 202, 209, 210, 216, 218, 227, 230, 231, 233, 235, 236, 294, 295, 296, 297, 298, 311, 324, 328, 334, 354, 390, 391, 402, 403, 409, 416, 432, 466, 467, 473, 474, 479, 506, 511, 518, 536, 541, 543, 565, 569, 575, 589, 601, and 602.

## 4.0.3+1

* **CHANGED:**
  * Updated SDK constraint to `>=3.3.0 <4.0.0` and Flutter to `>=3.16.0` for better pub.dev compatibility.

## 4.0.3

* **ADD:**
  * GitLab fallback URLs for all remote data sources (word info, tajweed, tafsir, and translations) — automatically tries GitLab when GitHub is blocked or unavailable.
  * `customBookmarksColor` parameter — accepts `Color? Function(AyahModel)` for per-ayah bookmark color customization, available in `QuranLibraryScreen` and all display modes.

* **FIX:**
  * `_ExpandableTafsirText` now explicitly sets `overflow: TextOverflow.visible` to prevent inherited `TextOverflow.ellipsis` from app themes causing truncated text in expanded mode.

* **CHANGED:**
  * Minimum auto-scroll speed reduced to 0.05 (was 0.1).
  * `SuraJsonFilesService` now supports optional `webBaseUrlGitLab` with automatic fallback on web.
  * `downloadFile` in tafsir download extension now accepts `fallbackUrl` and retries on GitLab if GitHub fails.
  * Web JSON loading tries GitHub first, then falls back to GitLab raw URLs.

## 4.0.2

* **FIX:**
  * Prevent `AutoScrollCtrl.onClose()` from overwriting the last saved page when auto-scroll was never active. Previously, `stopAutoScroll()` would save page 1 (default) during route disposal, causing the reading progress to reset.

## 4.0.1

* **FIX:**
  * Fix the Ayah shown in the Tafsir.

## 4.0.0

* **BREAKING CHANGES:**
  * Update Tajweed fonts.

* **ADD:**
  * Auto-Scroll Feature.
  * Reader Ali Jaber for Ayahs & Surahs.
  * custom number converter.

* **FIX:**
  * Fix jumpToPage in dual page view.

## 3.2.3

* **FIX:**
  * Jumping to the highlighted Ayas not works #41.
  * Merge text_scale_page with download_fonts_page using QPC V4 font.

* **DELETE:**
  * text_scale_page/text_scale_page.dart.
  * text_scale_page/text_scale_rich_text_build.dart.

## 3.2.2+3

* **ADD:**
  * Notice to README.

## 3.2.2

* **ADD:**
  * `selectedWordsRange` to `GetSingleAyah`

* **FIX:**
  * Surah audio last listen.
  * Check internet connection.
  * Fix screen `AyahWithTafsirInline`.

## 3.2.0

* **ADD:**
  * Multiple display modes for Quran pages:
    * **Default** – the original swipeable PageView.
    * **Single Scrollable** – vertically scrollable page with horizontal swipe.
    * **Dual Page** – two pages side-by-side (large screens / landscape).
    * **Quran + Tafsir Side** – Quran page beside a tafsir panel (landscape).
    * **Ayah with Inline Tafsir** – each ayah followed by its tafsir text (portrait & landscape).
  * `DisplayModeBar` widget that appears/hides with the control overlay on screen tap.
  * Display mode persisted via `GetStorage` (remembers the last chosen mode).
  * Three new customizable style classes: `DisplayModeBarStyle`, `AyahTafsirInlineStyle`, `QuranTafsirSideStyle`.
  * Corresponding `InheritedWidget` theme providers: `DisplayModeBarTheme`, `AyahTafsirInlineTheme`, `QuranTafsirSideTheme`.
  * New optional parameters on `QuranLibraryScreen`: `displayModeBarStyle`, `ayahTafsirInlineStyle`, `quranTafsirSideStyle`.
  * Word-by-word audio playback (single word & full ayah words).
  * Add showAyahNumber parameter to GetSingleAyah widget #34.

* **FIX:**
  * Make the library support `useMaterial3`.
  * Fix some styles.
  * jump to Hizb.
  * Fixed page jump to page 1 when switching display modes — now preserves current page.
  * Fixed `viewportFraction: 0.5` applied to non-default display modes on web/desktop (dual pages shown incorrectly).
  * Fixed `RenderFlex unbounded height` crash in `SingleScrollablePage` when `PageViewBuild` contains a `Column` with `Flexible` inside `SingleChildScrollView`.

## 3.1.0

* **ADD:**
  * Word-by-word audio playback (single word & full ayah words).
  * `QuranLibrary.initWordAudio()` to enable word audio feature.
  * `playWordAudio()` / `playWordAudioByNumbers()` to play a single word.
  * `playAyahWordsAudio()` / `playAyahWordsAudioByNumbers()` to play all words of an ayah sequentially.
  * `stopWordAudio()` to stop word audio playback.
  * `getAyahWordCount()` to get the number of words in an ayah.
  * Audio buttons in Word Info bottom sheet (play word / play ayah words).
  * State getters: `isWordAudioPlaying`, `isWordAudioLoading`, `isPlayingAyahWords`, `currentPlayingWordRef`.
  * Optional `isAyahBookmarked(AyahModel)` callback to determine bookmark state dynamically (overrides `ayahBookmarked` and internal bookmarks UI).
  * `customChildBuilder(BuildContext context, int pageIndex)` in `TopBottomQuranStyle` to build a dynamic top widget per page.

* **FIX:**
  * Fix add `customMenuItems` in `AyahMenuStyle`.
  * Tajweed rules list.
  * jump to Hizb.

## 3.0.1

* **ADD:**
  * Tajweed fonts (hafs).
  * Word-level interaction support for QPC v4 (clickable words).
  * Word Info bottom sheet with on-demand download.
  * New Word Info providers: Recitations, Tasreef, and Eerab.
  * Optional Tajweed (ayah-level) tab inside Tafsir bottom sheet with on-demand download.
  * Add indicatorPadding to QuranTopBarStyle #30.

* **FIX:**
  * Restructuring the code for downloading fonts.
  * Surah number resolution in Tafsir/Tajweed view when using downloaded fonts.
  * Auto-open download UI when switching to Recitations tab and data is missing.
  * Fix adding custom app logo by appIconPathForPlayAudioInBackground.

* **DELETE:**
  * Unused parameters.
  * default fonts.

## 2.3.6

* **FIX:**
  * Ayah highlights display for tablets & iPad.

## 2.3.5

* **FIX:**
  * Make the `viewportFraction` display two pages of the Quran on desktop, web, and landscape display for tablets & iPad.

## 2.3.3

* **FIX:**
  * Organize code in `SurahDisplayScreen`.
  * Organize code in `QuranPagesScreen`.

## 2.3.2

* **DELETE:**
  * Delete flutter_sliding_panel package and replace it with AnimatedSize and AnimatedCrossFade.
* **ADD:**
  * Add Kashida to Tafsir & Surah info text.
  * Add `svgBannerColor` to `BannerStyle` to change SVG banner color.
  * Add possibility of deleting the Tafsir or translation that was previously downloaded by `deleteTafsirOrTranslation(int itemIndex)`.
* **FIX:**
  * Prepare fonts if fonts is local.
  * Dark mode issue in Ayah audio download manager.
  * Custom Tafsir Performance.
  * Download Tafsir & translation icon color in dark mode.
  * Surah last listen.

## 2.3.1

* **CHANGES:**
  * Surah name shape.
  * Ayah icon shape.
* **FIX:**
  * Separating the playing of Ayahs from the playing of Surahs.
  * Audio widget width.
  * Surah skip to previous color.

## 2.3.0

* **BREAKING FIX:**
 `Ayah 19 in Surah 24.`
 `Ayah 28 in Surah 19.`

## 2.2.6

* **Fix: Tafsir widget UI in dark mode.**
* **Add: Scroll to current Surah in Surah list.**
* **Add: Scroll to current Juz in Juz list.**
* **Fix: Some UI issue.**

## 2.2.5

* **Fix: Replace unsupported** `Dialog(constraints: ...)` **with**
 `Dialog(child: ConstrainedBox(...))` **to support older Flutter SDKs. Files:**
 `lib/src/tafsir/widgets/change_tafsir.dart`,
 `lib/src/audio/surah_audio/widgets/surah_change_reader.dart`,
 `lib/src/audio/widgets/ayah_change_reader.dart`.

## 2.2.4+1

* **Fix change Tafsir font size.**
* **Fix support local fonts.**
* **Fix Surah header display issue in default fonts.**
* **Fix selected Ayah color in default fonts.**

## 2.2.4

* **Add more optinos to `AyahAudioStyle`.**
* **Add more optinos to `TafsirStyle`.**
* **Add more optinos to `SurahAudioStyle`.**
* **Add more optinos to `AyahDownloadManagerStyle`.**
* **Add `AyahMenuStyle` to customization Ayah menu style.**
* **Add `IndexTabStyle` to customization Surah & Juz list style.**
* **Add `SearchTabStyle` to customization search tab style.**
* **Add `BookmarksTabStyle` to customization bookmark tab style.**
* **Add `SnackBarStyle` to customization SnackBar style.**
* **Add `AyahDownloadManagerStyle` to customization Ayah download manager style.**
* **Add `TopBottomQuranStyle` to customization top/bottom style for the Quran.**
* **Add new Bismillah.**
* **Ability to add a custom widget to tapbar.**
* **Support for turning pages using the keyboard in the web and desktop.**
* **Ability to change Surah info bottom sheet height & width.**
* **Change Surah banner.**
* **Make the surahs playlist. When the surah ends, the next one begins.**
* **Fix move to next page after the last Ayah in page.**
* **Display Ayah download manager with change reader.**

## 2.2.3+1

* **Fix the way Tafsir texts are displayed.**
* **Add variable to check if the tafsir is currently being downloaded.**

## 2.2.3

* **Fix some UI issue.**
* **Add method to preparing fonts.**

## 2.2.2

* **Fix some UI issue.**
* **Add method to delete old font.**

## 2.2.1

* **Add fontWeight options.**
* **Add getFontsPrepareMethod.**

## 2.2.0

* **Upgrade Quran Mushaf fonts to v4 (replacing the legacy version).**
* **Add Web and Windows platform support.**
* **UI improvements.**
* **Performance improvements.**

## 2.1.4

* **Fix playing Surah in background.**

## 2.1.3

* **Fix Ayah selection.**

## 2.1.2

* **Fix Ayah selection in default fonts.**

## 2.1.1

* **Add `QuranPagesScreen` to display a single page or a range of pages.**
* **Add programmatic ayah highlighting by:**
  * Surah + Ayah numbers (`highlightedAyahNumbersBySurah`)
  * Page range + ayah numbers (`highlightedAyahNumbersInPages`)
  * Direct UQ list (`highlightedAyahs`) for advanced users
* **Optional multi-select mode for ayah selection (long-press to add/remove without clearing).**
* **Update README with usage examples for partial pages and highlighting.**
* **Library UI redesign**
* **Performance improvements**

## 2.1.0

* **BREAKING CHANGE: The Tafsir (interpretation) is now loaded from JSON files only, replacing the previous SQL-based implementation.**
* **Removed dependencies: The drift library has been removed.**
* **Android setup simplified: Users no longer need to add the drift_flutter library to their Android project.**
* **Upgrade Flutter to latest stable version #19**
* **Updated all packages to their latest compatible versions**

## 2.0.16

* **Fix README**
* **Fix SliderWidget rendering exception**

## 2.0.15

* **Fix README**

## 2.0.14+1

* **Fix README**

## 2.0.14

* **Fix README**
* **Fix TafsirStyle**
* **Fix some UI**

## 2.0.13+1

* **Fix README**
* **Fix TafsirStyle**
* **Fix get single Ayah**

## 2.0.13

* **Fix get single Ayah**
* **Fix Page View viewport fraction**

## 2.0.12

* **Fix TafsirStyle**
* **Add GetSingleAyah**

## 2.0.11+9

* **Fix TafsirStyle**

## 2.0.10+8

* **Fix change Tafsir**
* **Add some Tafsirs and translation #18**

## 2.0.9+7

* **Fix first two Surahs font size**
* **Fix Just_audio two streams running at the same time #17**

## 2.0.8+6

* **add top title child**

## 2.0.7+5

* **Remove deprecated PluginRegistry import and registerWith method**
* **Update to use only Android embedding v2 (FlutterPlugin)**
* **Fixes compilation error on newer Flutter versions**

## 2.0.6+4

* **ability to add Custom Tafsirs**

## 2.0.1

* **Fixed some issues**

## 2.0.0

* **Add comprehensive audio playback system for Quran recitation**
* **Implement verse-by-verse audio playback with navigation controls**
* **Add complete surah audio playback functionality**
* **Implement background audio playback support for Android and iOS**
* **Add audio download management for offline playback**
* **Implement resume functionality to continue from last position**
* **Add position tracking and time formatting utilities**
* **Implement seek controls for next/previous ayah and surah navigation**
* **Add comprehensive audio example with complete UI controls**
* **Enhance documentation with detailed Arabic and English comments**
* **Add interactive table of contents to README**
* **Improve code documentation with extensive function explanations**
* **Add audio features summary with all capabilities listed**
* **Implement proper permissions handling for audio playback**

## 1.3.2

* **Fix Surah serach method**
* **Add Surah serach result**
* **View two pages instead of one page, for the desktop**

## 1.3.1

* **Fix page number**

## 1.3.0

* **Restructure `lib` folder**
* **Improvements to `quran.dart`**
* **Improvements to GetX usage**
* **Improvements to Extensions**
* **Improve handling of assets and fonts**
* **Apply SOLID principles**
* **Add documentation comments**
* **Fix Ayah menu dialog**

## 1.2.7

* **Add SurahDisplayScreen widget for displaying individual surahs with custom pagination**
* **Implement dynamic line height calculation for better text distribution**
* **Fix Sajda (prostration) display in surah-only mode**
* **Add enhanced pagination logic for first/last pages in surah display**
* **Improve error handling for RangeError in page access**

## 1.2.6

* **Fix the problem of showing the Tafsir**

## 1.0.3

* **Fix the problem of showing the Tafsir**
* **Fix PageView viewport Fraction**

## 1.0.2

* **Remove GlobalKey**
* **Fix issue #14 RenderFlex overflowed**

## 1.0.1

* **Fix pub points.**

## 1.0.0

* **First major release.**
* **Fix some UI.**

## 0.1.11

* **Merge AyahFontModel with AyahModel.**
* **Fix the issue of opening Tafsir database multiple times.**
* **Fix dark mode.**
* **Fix some UI.**

## 0.1.9

* **BREAKING FIX: Fix the problem for MaterialApp.**
* **fix showing tafsir.**

## 0.1.8

* **add showing tafsir.**
* **fix README.**

## 0.1.7

* **fix Ayah 7 in Surah Ibrahim.**
* **fix Ayah 12 in Surah Fatir.**

## 0.1.6

* **fix get surah art path.**

## 0.1.5

* **Add get surah art path.**

## 0.1.4

* **Add Tafsir & Translations.**
* **Improve scroll.**
* **Fix bookmark color.**
* **Edit download method.**
* **Add jumpToAyah.**
* **Add docs.**
* **General improvements in performance.**

## 0.1.3

* **Modify DownloadFontsDialogStyle.**

## 0.1.2

* **Improvements in the code.**

## 0.1.1

* **dispose QuranState, QuranCtrl, BookmarksCtrl.**
* **some refactoring.**

## 0.1.0

* **Modifications and improvements in the code.**
* **Organizing the imports.**
* **Adding dark mode.**

## 0.0.9

* **fix all null check.**

## 0.0.8

* **Create fonts download widget.**

## 0.0.7

* **remove collection package.**
* **remove intl package.**
* **add getter to find out which font has been selected [currentFontsSelected].**

## 0.0.6

* **make collection package: ^1.18.0.**

## 0.0.5

* **Improve the search and make it also search for the page number and verse number.**
* **Adding a function to search for the name and number of the surah.**
* **You can now search by Arabic and English numbers.**

## 0.0.4

* **add a getter to Surah info dialog.**

## 0.0.3

* **add a widget next to the joz (optional).**

## 0.0.2

* **downgrade intl package to 0.19.0.**
* **add a widget next to the surah name (optional).**

## 0.0.1

* **First and early version of the package.**
