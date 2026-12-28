# Quran Library

<p align="center">
<img src="https://raw.githubusercontent.com/alheekmahlib/data/main/packages/quran_library/quran_library_banner.png" width="500"/>
</p>

<p align="center">
  <a href="https://pub.dev/packages/quran_library">
    <img alt="pub package" src="https://img.shields.io/pub/v/quran_library.svg?color=2cacbf&labelColor=145261" />
  </a>
  <a href="https://pub.dev/packages/quran_library/score">
    <img alt="pub points" src="https://img.shields.io/pub/points/quran_library?color=2cacbf&labelColor=145261" />
  </a>
  <a href="https://pub.dev/packages/quran_library/score">
    <img alt="likes" src="https://img.shields.io/pub/likes/quran_library?color=2cacbf&labelColor=145261" />
  </a>
  <a href="https://pub.dev/packages/quran_library/score">
    <img alt="Pub Downloads" src="https://img.shields.io/pub/dm/quran_library?color=2cacbf&labelColor=145261" />
  </a>
  <a href="LICENSE">
    <img alt="License: MIT" src="https://img.shields.io/badge/License-MIT-2cacbf.svg?labelColor=145261" />
  </a>
</p>

<p align="center">
  <img alt="Android" src="https://img.shields.io/badge/Android-145261?logo=android&logoColor=white" />
  <img alt="iOS" src="https://img.shields.io/badge/iOS-145261?logo=ios&logoColor=white" />
  <img alt="Web" src="https://img.shields.io/badge/Web-145261?logo=google-chrome&logoColor=white" />
  <img alt="macOS" src="https://img.shields.io/badge/macOS-145261?logo=apple&logoColor=white" />
  <img alt="Windows" src="https://img.shields.io/badge/Windows-145261?logo=Windows&logoColor=white" />
  <img alt="Linux" src="https://img.shields.io/badge/Linux-145261?logo=linux&logoColor=white" />
</p>

<p align="center"><strong>Full documentation is also available in:</strong></p>

<p align="center">
  <a href="https://quran-library.vexaltech.dev/ar/docs/"><img alt="Arabic" src="https://img.shields.io/badge/العربية-2cacbf" height="28" /></a>
  <a href="https://quran-library.vexaltech.dev/en/docs/"><img alt="English" src="https://img.shields.io/badge/English-2cacbf" height="28" /></a>
  <a href="https://quran-library.vexaltech.dev/bn/docs/"><img alt="Bangla" src="https://img.shields.io/badge/বাংলা-2cacbf" height="28" /></a>
  <a href="https://quran-library.vexaltech.dev/id/docs/"><img alt="Bahasa Indonesia" src="https://img.shields.io/badge/Bahasa_Indonesia-2cacbf" height="28" /></a>
  <a href="https://quran-library.vexaltech.dev/ur/docs/"><img alt="Urdu" src="https://img.shields.io/badge/اردو-2cacbf" height="28" /></a>
  <a href="https://quran-library.vexaltech.dev/tr/docs/"><img alt="Türkçe" src="https://img.shields.io/badge/Türkçe-2cacbf" height="28" /></a>
  <a href="https://quran-library.vexaltech.dev/ku/docs/"><img alt="Kurdish" src="https://img.shields.io/badge/Kurdî-2cacbf" height="28" /></a>
  <a href="https://quran-library.vexaltech.dev/ms/docs/"><img alt="Bahasa Malaysia" src="https://img.shields.io/badge/Bahasa_Malaysia-2cacbf" height="28" /></a>
  <a href="https://quran-library.vexaltech.dev/es/docs/"><img alt="Español" src="https://img.shields.io/badge/Español-2cacbf" height="28" /></a>
</p>

A complete Flutter package for displaying the Holy Qur'an, identical to the Madinah Mushaf, in five riwayat (Hafs, Warsh, Qālūn, Shuʿbah and al-Dūrī), with tafsir, translations, audio recitation, word-by-word analysis, and AI-powered recitation checking (tasmeeʿ).

---

## Features

| Area | What you get |
| --- | --- |
| **Mushaf** | All 604 pages of Hafs ʿan ʿĀṣim rendered with the bundled QPC v4 fonts, with Tajweed colors. No font download needed. |
| **Riwayat** | Warsh and Qālūn ʿan Nāfiʿ, Shuʿbah ʿan ʿĀṣim and al-Dūrī ʿan Abī ʿAmr as full printed Mushafs, each with its own ayah numbers and reciters, downloaded on demand (see [Riwayat](#riwayat)). |
| **Display modes** | Swipeable pages, a vertically scrolling page, two pages side by side, Qur'an + tafsir side panel, and ayahs with inline tafsir. |
| **Auto-scroll** | Hands-free reading with adjustable speed. Stops at the next hizb, the next juzʾ, after N pages, or manually. |
| **Ready-made screens** | `QuranLibraryScreen`, `QuranPagesScreen` (one page or a range), `SurahDisplayScreen`, `GetSingleAyah`, `SurahAudioScreen`. |
| **Navigation & index** | Jump to any page, surah, juzʾ, hizb, ayah, or bookmark. Built-in index, search, and bookmarks tabs. |
| **Search** | Ayah search and surah search (by name, number, or page). |
| **Bookmarks** | Color-grouped bookmarks, stored automatically, with custom bookmark callbacks. |
| **Tafsir & translation** | Downloadable tafsir and translation sources. Bottom sheet, side panel, or inline. |
| **Word info** | Tap any word for recitations (qirāʾāt), morphology (taṣrīf), grammar (iʿrāb), and meanings, downloaded on demand. |
| **Audio** | Ayah-by-ayah and full-surah playback, 12 ayah reciters and 22 surah reciters for Hafs and 3 to 6 for each other riwayah (see [Reciters](#reciters)), offline downloads, background and lock-screen controls, and resume from the last position. |
| **Word audio** | Play a single word, or every word of an ayah in order. |
| **Tasmeeʿ (AI)** | Live recitation checking with tajweed, pronunciation, and tashkeel error detection. Works offline or with a server. |
| **Theming** | Every surface has a style class with `.defaults(...)` and `.copyWith(...)`, plus dark mode. |

---

## Table of Contents

- [Requirements](#requirements)
- [Installation](#installation)
- [Platform Setup](#platform-setup)
- [Initialization](#initialization)
- [Screens & Widgets](#screens--widgets)
  - [QuranLibraryScreen — the full Mushaf](#quranlibraryscreen--the-full-mushaf)
  - [QuranPagesScreen — one page or a range](#quranpagesscreen--one-page-or-a-range)
  - [SurahDisplayScreen — a single surah](#surahdisplayscreen--a-single-surah)
  - [GetSingleAyah — a single ayah](#getsingleayah--a-single-ayah)
  - [SurahAudioScreen — surah player](#surahaudioscreen--surah-player)
- [Display Modes](#display-modes)
- [Riwayat](#riwayat)
- [Auto-Scroll](#auto-scroll)
- [Navigation](#navigation)
- [Qur'an Data](#quran-data)
- [Search](#search)
- [Bookmarks](#bookmarks)
- [Tafsir & Translation](#tafsir--translation)
- [Word Info](#word-info)
- [Word Audio (Word-by-Word)](#word-audio-word-by-word)
- [Tajweed (Ayah-Level)](#tajweed-ayah-level)
- [Audio Playback](#audio-playback)
  - [Reciters](#reciters)
- [Fonts & Text Styles](#fonts--text-styles)
- [Theming & Styles](#theming--styles)
- [AI Recitation Checking (Tasmee)](#ai-recitation-checking-tasmee)
- [Advanced](#advanced)
- [Troubleshooting](#troubleshooting)
- [Sources](#sources)
- [License](#license)

---

## Requirements

| | Minimum |
| --- | --- |
| Dart SDK | `>=3.3.0 <4.0.0` |
| Flutter | `>=3.16.0` |

The package supports Android, iOS, Web, macOS, Windows, and Linux. Its layout is optimized for phones. It adapts to tablets, landscape, and desktop through the dual-page and side-panel display modes.

---

## Installation

Add the dependency to your `pubspec.yaml`:

```yaml
dependencies:
  quran_library: ^6.0.0
```

Then import it:

```dart
import 'package:quran_library/quran_library.dart';
```

> `quran_library` also re-exports `just_audio`, `audio_service`, and `just_audio_media_kit`, so you don't need to add them yourself.

---

## Platform Setup

### Android

The package adds the audio permissions (`WAKE_LOCK`, `FOREGROUND_SERVICE_MEDIA_PLAYBACK`) and the microphone permission (`RECORD_AUDIO`) for you. You don't need to edit `AndroidManifest.xml`.

For system media controls (notification and lock screen), your `MainActivity` must extend `AudioServiceActivity`:

```kotlin
// Kotlin
import com.ryanheise.audioservice.AudioServiceActivity

class MainActivity : AudioServiceActivity()
```

```java
// Java
import com.ryanheise.audioservice.AudioServiceActivity;

public class MainActivity extends AudioServiceActivity {}
```

> Without this change, audio still plays inside the app, but `AudioService.init()` may fail and the system controls won't appear.

### iOS

Add the following to `ios/Runner/Info.plist`:

```xml
<!-- Background audio playback -->
<key>UIBackgroundModes</key>
<array>
  <string>audio</string>
</array>

<!-- Required only if you use Tasmeeʿ (recitation checking) -->
<key>NSMicrophoneUsageDescription</key>
<string>The app uses the microphone to record and check your recitation.</string>
```

### macOS

Add the following to **both** `macos/Runner/DebugProfile.entitlements` and `macos/Runner/Release.entitlements`:

```xml
<!-- Network access (audio, tafsir, word info, Tasmeeʿ model download) -->
<key>com.apple.security.network.client</key>
<true/>

<!-- Required only if you use Tasmeeʿ -->
<key>com.apple.security.device.audio-input</key>
<true/>
```

If you use Tasmeeʿ, also add `NSMicrophoneUsageDescription` to `macos/Runner/Info.plist`, as shown for iOS.

### Web

Everything works on the web except Tasmeeʿ: the offline engine needs `dart:ffi`. The Tasmeeʿ button is hidden automatically on the web.

### Windows / Linux

No extra setup is needed. On Windows, `QuranLibrary.init()` initializes the `just_audio_media_kit` backend for you.

---

## Initialization

Call `QuranLibrary.init()` once, before `runApp`:

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await QuranLibrary.init();

  // Optional: enable word-by-word audio (call after init)
  QuranLibrary.initWordAudio();

  runApp(const MyApp());
}
```

`init` accepts these optional parameters:

| Parameter | Type | Description |
| --- | --- | --- |
| `userBookmarks` | `Map<int, List<BookmarkModel>>?` | Initial bookmarks, grouped by color code (see [Bookmarks](#bookmarks)). |
| `overwriteBookmarks` | `bool` (default `false`) | If `true`, replaces the saved bookmarks with `userBookmarks`. |
| `numberConverter` | `NumberConverterCallback?` | A custom function that converts digits for display (see [Custom number conversion](#custom-number-conversion)). |
| `appIconPathForPlayAudioInBackground` | `String?` | Your app icon for the media notification and lock screen (see [Notification icon](#notification-icon)). |

`init` is idempotent. Calling it again has no effect.

---

## Screens & Widgets

### QuranLibraryScreen — the full Mushaf

The main widget. It includes the Mushaf, the top bar with the index, search, and bookmarks tabs, the audio player, tafsir, word info, display modes, auto-scroll, and Tasmeeʿ.

```dart
class MyQuranPage extends StatelessWidget {
  const MyQuranPage({super.key});

  @override
  Widget build(BuildContext context) {
    return QuranLibraryScreen(
      parentContext: context, // required
    );
  }
}
```

#### Common parameters

| Parameter | Default | Description |
| --- | --- | --- |
| `parentContext` | **required** | The parent `BuildContext`. Used internally for `MediaQuery`, `Theme`, and navigation. |
| `isDark` | `false` | Dark mode. |
| `appLanguageCode` | device locale | Language used for digits and labels (`'ar'`, `'en'`, …). |
| `withPageView` | `true` | Show the swipeable `PageView`. If `false`, shows only the page at `pageIndex`. |
| `pageIndex` | `0` | Page shown when `withPageView` is `false`. |
| `initialDisplayMode` | `null` | Display mode when the screen opens. Takes precedence over the saved mode and is not saved (see [Display Modes](#display-modes)). |
| `useDefaultAppBar` | `true` | Show the built-in top bar. |
| `appBar` | `null` | Custom app bar that replaces the default one. |
| `isShowTabBar` | `true` | Show the index, search, and bookmarks tabs. |
| `isShowAudioSlider` | `true` | Show the bottom audio player. |
| `isShowDisplayModeBar` | `true` | Show the display-mode selector bar. |
| `isShowTasmeeControl` | `true` | Show the built-in Tasmeeʿ control bar. Set it to `false` if you build your own. |
| `enableWordSelection` | `true` | Tapping a word selects it and opens the word-info sheet. |
| `showAyahBookmarkedIcon` | `true` | Show the bookmark icon next to bookmarked ayahs. |
| `backgroundColor`, `textColor` | theme | Page background and Qur'an text color. |
| `ayahSelectedBackgroundColor`, `ayahSelectedFontColor`, `ayahIconColor` | theme | Colors for selected ayahs. |
| `bookmarksColor` | theme | Bookmark highlight color. |
| `customBookmarksColor` | `null` | `Color? Function(AyahModel)`: a color for each ayah's bookmark. |
| `ayahBookmarked` | `[]` | Unique ayah numbers to show as bookmarked. |
| `isAyahBookmarked` | `null` | `bool Function(AyahModel)`: decides the bookmark state. Overrides `ayahBookmarked` and the internal bookmarks. |
| `appIconPathForPlayAudioInBackground` | library logo | Icon shown in the system media notification (see [Notification icon](#notification-icon)). |
| `circularProgressWidget` | `null` | Custom loading indicator. |

#### Callbacks

| Callback | Signature | Fired when |
| --- | --- | --- |
| `onPageChanged` | `Function(int pageIndex)` | The visible page changes. Passes the **zero-based** index: page 1 arrives as `0`, so the page number is `pageIndex + 1`. |
| `onPagePress` | `VoidCallback` | The user taps the page. |
| `onAyahLongPress` | `void Function(LongPressStartDetails, AyahModel)` | The user long-presses an ayah. Replaces the default ayah menu. |
| `onSurahBannerPress` | `void Function(SurahNamesModel)` | The user taps a surah banner. |

#### Fully customized example

<details>
<summary>Expand</summary>

```dart
QuranLibraryScreen(
  parentContext: context,
  isDark: isDark,
  appLanguageCode: 'ar',
  withPageView: true,
  useDefaultAppBar: true,
  isShowAudioSlider: true,
  showAyahBookmarkedIcon: false,
  backgroundColor: Theme.of(context).colorScheme.surface,
  textColor: isDark ? Colors.white : Colors.black,
  ayahSelectedBackgroundColor:
      Theme.of(context).colorScheme.primary.withValues(alpha: .2),
  ayahIconColor: Theme.of(context).colorScheme.primary,
  onPageChanged: (index) => debugPrint('Page: ${index + 1}'), // zero-based index

  basmalaStyle: BasmalaStyle(
    verticalPadding: 0.0,
    basmalaColor: isDark ? Colors.white70 : Colors.black87,
  ),
  surahInfoStyle: SurahInfoStyle.defaults(isDark: isDark, context: context)
      .copyWith(
    ayahCount: 'Ayahs',
    firstTabText: 'Surah names',
    secondTabText: 'About the surah',
    bottomSheetWidth: 500,
  ),
  ayahStyle: AyahAudioStyle.defaults(isDark: isDark, context: context)
      .copyWith(
    dialogWidth: 300,
    readersTabText: 'Reciters',
  ),
  topBarStyle: QuranTopBarStyle.defaults(isDark: isDark, context: context)
      .copyWith(
    showAudioButton: true,
    showFontsButton: false,
    tabIndexLabel: 'Index',
    tabBookmarksLabel: 'Bookmarks',
    tabSearchLabel: 'Search',
  ),
  indexTabStyle: IndexTabStyle.defaults(isDark: isDark, context: context)
      .copyWith(
    tabSurahsLabel: 'Surahs',
    tabJozzLabel: 'Juz',
  ),
  searchTabStyle: SearchTabStyle.defaults(isDark: isDark, context: context)
      .copyWith(searchHintText: 'Search'),
  bookmarksTabStyle:
      BookmarksTabStyle.defaults(isDark: isDark, context: context).copyWith(
    emptyStateText: 'No bookmarks yet',
    greenGroupText: 'Green',
    yellowGroupText: 'Yellow',
    redGroupText: 'Red',
  ),
  ayahMenuStyle: AyahMenuStyle.defaults(isDark: isDark, context: context)
      .copyWith(
    copySuccessMessage: 'Ayah copied',
    showPlayAllButton: false,
  ),
  tafsirStyle: TafsirStyle.defaults(isDark: isDark, context: context).copyWith(
    widthOfBottomSheet: 500,
    heightOfBottomSheet: MediaQuery.sizeOf(context).height * 0.9,
    changeTafsirDialogHeight: MediaQuery.sizeOf(context).height * 0.9,
    changeTafsirDialogWidth: 400,
    tafsirName: 'Tafsir',
    translateName: 'Translation',
    tafsirIsEmptyNote: 'Download the tafsir first',
    footnotesName: 'Footnotes',
  ),
  topBottomQuranStyle:
      TopBottomQuranStyle.defaults(isDark: isDark, context: context).copyWith(
    hizbName: 'Hizb',
    juzName: 'Juz',
    sajdaName: 'Sajda',
  ),
)
```

</details>

---

### QuranPagesScreen — one page or a range

Shows a single page or an inclusive range of pages. Pass either `page`, or `startPage` + `endPage`.

```dart
// A single page
QuranPagesScreen(parentContext: context, page: 6)

// A range of pages (inclusive)
QuranPagesScreen(parentContext: context, startPage: 6, endPage: 11)

// A static view, without PageView
QuranPagesScreen(
  parentContext: context,
  startPage: 6,
  endPage: 7,
  withPageView: false,
)
```

#### Programmatic highlighting

You can combine all of these inputs. They are merged internally and don't replace the user's manual selection.

```dart
QuranPagesScreen(
  parentContext: context,
  startPage: 6,
  endPage: 11,

  // By surah → ayah numbers
  highlightedAyahNumbersBySurah: {
    18: [1, 5, 10], // Al-Kahf: ayahs 1, 5, 10
    36: [3],        // Ya-Sin: ayah 3
  },

  // By page range → ayah numbers within those pages
  highlightedAyahNumbersInPages: [
    (start: 6, end: 11, ayahs: [1, 3, 5]),
  ],

  // By surah:ayah ranges (records)
  highlightedRanges: [
    (startSurah: 2, startAyah: 15, endSurah: 2, endAyah: 25),
  ],

  // By text ranges "surah:ayah-surah:ayah" (Arabic digits are accepted too)
  highlightedRangesText: ['2:30-2:35'],

  // By unique ayah numbers (1–6236)
  highlightedAyahs: [1023, 1024, 1025],
)
```

Turn on multi-select so that long-pressing keeps several ayahs selected:

```dart
QuranPagesScreen(parentContext: context, page: 6, enableMultiSelect: true)
```

`QuranPagesScreen` also accepts most of the styling and callback parameters of `QuranLibraryScreen`.

---

### SurahDisplayScreen — a single surah

Shows one surah with its own pagination.

```dart
SurahDisplayScreen(
  parentContext: context, // required
  surahNumber: 1,         // required: 1–114
  isDark: false,
  onPageChanged: (pageIndex) => debugPrint('Surah page: $pageIndex'), // zero-based, within the surah
  basmalaStyle: BasmalaStyle(
    basmalaColor: Colors.black,
    basmalaFontSize: 24,
  ),
  bannerStyle: BannerStyle.defaults(isDark: false).copyWith(
    isImage: false,
    bannerSvgHeight: 40.0,
    bannerSvgWidth: 150.0,
  ),
)
```

---

### GetSingleAyah — a single ayah

Renders one ayah with the Mushaf font. You can embed it anywhere: cards, lists, or daily-ayah widgets.

```dart
GetSingleAyah(
  surahNumber: 2,   // 1–114
  ayahNumber: 255,  // Ayat al-Kursi
  fontSize: 22,
  textColor: Colors.brown,
  isDark: false,
)
```

| Parameter | Default | Description |
| --- | --- | --- |
| `surahNumber`, `ayahNumber` | **required** | The ayah to render. |
| `fontSize` | auto | Font size. |
| `textColor` | theme | Text color. |
| `isDark` | `false` | Dark mode. |
| `isBold` | `true` | Bold text. |
| `textAlign` | center | Text alignment. |
| `textHeight` | auto | Line height. |
| `showAyahNumber` | `true` | Show the ayah-end number ornament. |
| `enabledTajweed` | current setting | Force Tajweed colors on or off. |
| `enableWordSelection` | `false` | Make the words tappable. |
| `onWordTap` | `null` | `Function(WordRef)`: called when a word is tapped. |
| `selectedWordColor` | theme | Highlight color for a selected word. |
| `externalSelectedWordRef` | `null` | Selects a word from outside the widget. |
| `selectedWordsRange` | `null` | `({int fromWord, int toWord})`: highlights a range of words. |
| `showAyahBookmarkedIcon` | `false` | Show the bookmark icon. |
| `onAyahLongPress` | `null` | Long-press callback. |

<details>
<summary>Example: GetSingleAyah in a list</summary>

```dart
class SingleAyahExample extends StatelessWidget {
  const SingleAyahExample({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Selected Ayahs')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: GetSingleAyah(surahNumber: 2, ayahNumber: 255, fontSize: 20),
            ),
          ),
          const SizedBox(height: 16),
          // The whole of Al-Fatihah
          ...List.generate(
            7,
            (i) => GetSingleAyah(surahNumber: 1, ayahNumber: i + 1, fontSize: 18),
          ),
        ],
      ),
    );
  }
}
```

</details>

---

### SurahAudioScreen — surah player

A standalone, full-screen surah audio player with a surah list, reciter picker, downloads, repeat, and last-listened position.

```dart
Navigator.of(context).push(MaterialPageRoute(
  builder: (_) => SurahAudioScreen(
    isDark: false,
    languageCode: 'ar',
    style: SurahAudioStyle.defaults(isDark: false, context: context),
  ),
));
```

<img src="https://raw.githubusercontent.com/alheekmahlib/thegarlanded/master/Photos/Packages/quran_library/play_surahs_screen.png" width="320"/>

---

## Display Modes

`QuranLibraryScreen` supports five display modes. Users switch between them from the display-mode bar, and the last choice is saved.

| `QuranDisplayMode` | Description | Orientation |
| --- | --- | --- |
| `defaultMode` | Swipeable pages (two pages on wide screens). | Any |
| `singleScrollable` | One page that scrolls vertically; swipe sideways to change page. | Any |
| `dualPage` | Two full pages side by side. | Landscape / large screens |
| `quranWithTafsirSide` | Qur'an page next to a tafsir panel. | Landscape |
| `ayahWithTafsirInline` | Each ayah followed by its tafsir. | Any |

Open the screen in a specific mode with `initialDisplayMode`. It takes precedence over the saved mode and is not saved itself, so users can still switch from the bar:

```dart
QuranLibraryScreen(
  parentContext: context,
  initialDisplayMode: QuranDisplayMode.singleScrollable,
)
```

Switch modes from code (this one is saved):

```dart
QuranCtrl.instance.setDisplayMode(QuranDisplayMode.ayahWithTafsirInline);
```

Customize them with `displayModeBarStyle`, `quranTafsirSideStyle`, and `ayahTafsirInlineStyle`, or hide the bar with `isShowDisplayModeBar: false`.

---

## Riwayat

| Riwayah | `QuranRecitation` | Ayahs | Download | Banner color |
| --- | --- | --- | --- | --- |
| Hafs ʿan ʿĀṣim (default) | `hafsMushafTajweed` | 6236 | Bundled | Theme's primary color |
| Warsh ʿan Nāfiʿ | `warsh` | 6214 | About 60 MB | Blue |
| Qālūn ʿan Nāfiʿ | `qalun` | 6214 | About 77 MB | Red |
| Shuʿbah ʿan ʿĀṣim | `shubah` | 6236 | About 72 MB | Purple |
| Al-Dūrī ʿan Abī ʿAmr | `douri` | 6218 | About 70 MB | Ochre |

Each one is a full printed Mushaf of 604 pages. Users download a riwayah once with its button in the font picker, or you do it from code:

```dart
final ctrl = QuranCtrl.instance;
await ctrl.downloadRecitation(QuranRecitation.warsh);  // resumes if interrupted
await ctrl.selectRecitation(QuranRecitation.warsh);    // needs the download
ctrl.cancelRecitationDownload();
await ctrl.deleteRecitation(QuranRecitation.warsh);    // back to Hafs if shown

ctrl.state.recitationDownloadProgress;                 // RxDouble, 0.0-1.0
RiwayahFilesService.baseUrl = 'https://…/riwayat';     // your own server
```

Choosing a riwayah changes the whole Mushaf: text, page lines, ayah numbers and reciters. Things to know:

- **Ayah numbers follow the riwayah.** The counts differ, so `ayahUQNumber` is not always the Hafs number. `AyahModel.hafsFirstUQ`/`hafsLastUQ` give the matching Hafs ayahs and `QuranCtrl.getAyahByHafsUq` goes the other way. Tafsir, translations and saved bookmarks are matched for you.
- **Reciters are per riwayah.** They are listed in [Reciters](#reciters).
- **Each riwayah has its own surah banner color,** so users can tell which one is open. `BannerStyle.svgBannerColor` replaces them all, and `QuranCtrl.instance.currentRecitation.bannerColor` gives the current one.
- **The pages of Qālūn, Shuʿbah and al-Dūrī are drawings,** because the King Fahd Complex has no page fonts for them. Selection, bookmarks, colors and dark mode work as on the other pages. Zoomed pages, single ayahs and tafsir show the real text in the Complex's font for that riwayah.
- **Hafs only:** Tajweed colors and rules, the ten qirāʾāt tab, word info and Tasmeeʿ are hidden for other riwayat.

---

## Auto-Scroll

Hands-free reading that scrolls the Mushaf at an adjustable speed. Users start it from the top bar. You can also control it from code:

```dart
final autoScroll = AutoScrollCtrl.instance; // available after QuranLibrary.init()

autoScroll.startAutoScroll(QuranLibrary().currentPageNumber);
autoScroll.togglePause();          // pause / resume
autoScroll.updateSpeed(0.5);       // minimum 0.05
autoScroll.updateStopCondition(AutoScrollStopCondition.nextJuz);
autoScroll.updateTargetPageCount(5); // used with AutoScrollStopCondition.pageCount
autoScroll.stopAutoScroll();
```

`AutoScrollStopCondition` values: `nextHizb`, `nextJuz`, `pageCount`, `manual`.

Customize the controls with `autoScrollStyle: AutoScrollStyle.defaults(isDark: isDark, context: context)`.

---

## Navigation

All navigation methods take **numbers starting at 1, not indexes**. If you call them while no Qur'an screen is open, the next Qur'an screen opens at that position.

```dart
final quran = QuranLibrary();

quran.jumpToPage(50);                 // page 1–604
quran.jumpToSurah(18);                // surah 1–114
quran.jumpToJoz(30);                  // juzʾ 1–30
quran.jumpToHizb(10);                 // hizb 1–60
quran.jumpToAyah(293, 2140);          // (pageNumber, ayahUniqueNumber): highlights it for 3 seconds
quran.jumpToBookmark(bookmark);       // BookmarkModel

int current = quran.currentPageNumber; // the page currently shown
```

<img src="https://raw.githubusercontent.com/alheekmahlib/thegarlanded/master/Photos/Packages/quran_library/archive_screen.png" width="320"/>

---

## Qur'an Data

```dart
final quran = QuranLibrary();

// Lists of names
final List<String> joz    = QuranLibrary.allJoz;   // "الجزء 1" … "الجزء 30"
final List<String> hizbs  = QuranLibrary.allHizb;  // "الحزب 1" … "الحزب 60"
final List<String> surahs = QuranLibrary.getAllSurahs();               // Arabic
final List<String> surahsEn = QuranLibrary.getAllSurahs(isArabic: false); // English

// Pages & ayahs
List<AyahModel>  ayahs   = quran.getPageAyahsByPageNumber(pageNumber: 1);
List<SurahModel> inPage  = quran.getAllSurahInPageByPageNumber(pageNumber: 2);
SurahModel bySurahPage   = quran.getCurrentSurahDataByPageNumber(pageNumber: 2);
SurahModel byAyah        = quran.getCurrentSurahDataByAyah(ayah: ayahs.first);
SurahModel byUnique      = quran.getCurrentSurahDataByAyahUniqueNumber(ayahUniqueNumber: 8);
AyahModel  juz           = quran.getJuzByPageNumber(pageNumber: 22);

// Surah info (revelation type, ayah count, description …)
SurahNamesModel info = quran.getSurahInfo(surahNumber: 1); // 1–114, RangeError otherwise
quran.getSurahInfoBottomSheet(context: context, surahNumber: 1, isDark: false);

// Calligraphic surah names (surah-name-v4 font)
Widget name        = quran.getSurahArtPath(index: 0, fontSize: 38); // 0-based index
List<Widget> names = quran.getAllSurahsArtPath(color: Colors.black);
```

---

## Search

```dart
List<AyahModel>  ayahs  = QuranLibrary().search('الرحمن');   // by ayah text or page number
List<SurahModel> surahs = QuranLibrary().surahSearch('الكهف'); // by surah name, number, or page
```

Both methods return an empty list for empty or whitespace-only input, so you don't need to check for blank queries yourself. Results are cached.

```dart
TextField(
  decoration: const InputDecoration(hintText: 'Search'),
  onChanged: (text) => setState(() => results = QuranLibrary().search(text)),
)
```

<img src="https://raw.githubusercontent.com/alheekmahlib/thegarlanded/master/Photos/Packages/quran_library/search_screen.png" width="320"/>

---

## Bookmarks

Bookmarks are **grouped by color code**. The defaults are yellow (`0xAAFFD354`), red (`0xAAF36077`), and green (`0xAA00CD00`). They are saved automatically.

```dart
final quran = QuranLibrary();

// Add a bookmark to a color group
quran.setBookmark(
  surahName: 'الفاتحة',
  ayahNumber: 5,
  ayahId: 5,          // unique ayah number
  page: 1,            // 1–604
  bookmarkId: 0xAAFFD354, // the color code of the group
);

// Read bookmarks
List<BookmarkModel> used = quran.usedBookmarks; // bookmarks placed on ayahs
List<BookmarkModel> all  = quran.allBookmarks;

// Remove one by its id (BookmarkModel.id)
quran.removeBookmark(bookmarkId: used.first.id);

// Navigate to it
quran.jumpToBookmark(used.first);
```

To provide your own initial bookmarks, pass them to `init`:

```dart
await QuranLibrary.init(
  userBookmarks: {
    0xAAFFD354: [], // yellow group, empty
    0xFF2196F3: [   // a custom blue group
      BookmarkModel(id: 1, colorCode: 0xFF2196F3, name: 'البقرة', ayahId: 262, ayahNumber: 255, page: 42),
    ],
  },
  overwriteBookmarks: true,
);
```

<img src="https://raw.githubusercontent.com/alheekmahlib/thegarlanded/master/Photos/Packages/quran_library/bookmark_screen2.png" width="320"/> <img src="https://raw.githubusercontent.com/alheekmahlib/thegarlanded/master/Photos/Packages/quran_library/bookmark_screen.png" width="320"/>

---

## Tafsir & Translation

Tafsir is built into the ayah menu and the tafsir display modes. You can also use it from code:

```dart
final quran = QuranLibrary();

// Available sources
List<TafsirNameModel> sources = quran.tafsirAndTraslationsCollection;
int selected  = quran.selectedTafsirIndex;
bool isTafsir = quran.isTafsir;        // or quran.isTtranslation

// Download and select a source
if (!quran.getTafsirDownloaded(2)) {
  await quran.tafsirDownload(2);
}
quran.changeTafsirSwitch(2, pageNumber: 1);

// Load data for a page
await quran.fetchTafsir(pageNumber: 1);
List<TafsirTableData> tafsir = quran.tafsirList;
await quran.fetchTranslation();
List<TranslationModel> translations = quran.translationList;

// Query the currently selected source directly
final pageTafsir = await quran.getTafsirOfPage(pageNumber: 1); // loads the page
final ayahTafsir = await quran.getTafsirOfAyah(ayahUniqNumber: 1); // reads loaded data

// Ready-made UI
await quran.showTafsir(
  context: context,
  ayahNum: 1,
  ayahNumber: 1,
  ayahUQNum: 1,
  pageIndex: 0,
  ayahTextN: 'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ',
  isDark: false, // optional, defaults to false
);
Widget picker = quran.changeTafsirPopupMenu(
  TafsirStyle.defaults(isDark: false, context: context),
  pageNumber: 1,
  isDark: false, // optional, defaults to false
);
```

> Both `getTafsirOf*` methods read from the **currently selected** source (change it with `changeTafsirSwitch`). `getTafsirOfAyah` only searches tafsir that is already loaded, so call `fetchTafsir` or `getTafsirOfPage` for that page first.

<img src="https://raw.githubusercontent.com/alheekmahlib/thegarlanded/master/Photos/Packages/quran_library/tafsir_screen.png" width="320"/>

---

## Word Info

Tap any word in the Mushaf (when `enableWordSelection` is on) to open a bottom sheet with four tabs. Each tab's data is downloaded the first time it's needed.

| `WordInfoKind` | Content |
| --- | --- |
| `recitations` | The ten qirāʾāt |
| `tasreef` | Morphology (taṣrīf) |
| `eerab` | Grammar (iʿrāb) |
| `meaning` | Word meanings |

```dart
final quran = QuranLibrary();

// Open the sheet
await quran.showWordInfoByNumbers(
  context: context,
  surahNumber: 1,
  ayahNumber: 1,
  wordNumber: 1,
  initialKind: WordInfoKind.recitations,
  isDark: true,
);
// or with a WordRef
await quran.showWordInfo(
  context: context,
  ref: const WordRef(surahNumber: 1, ayahNumber: 1, wordNumber: 1),
);

// Download ahead of time
if (!quran.isWordInfoKindDownloaded(WordInfoKind.eerab)) {
  await quran.downloadWordInfoKind(kind: WordInfoKind.eerab);
}

// Download state
quran.isPreparingDownloadWordInfo;
quran.isDownloadingWordInfo;
quran.downloadingWordInfoKind;   // WordInfoKind?
quran.wordInfoDownloadProgress;  // 0.0 – 1.0
```

Customize the sheet with `wordInfoBottomSheetStyle: WordInfoBottomSheetStyle.defaults(isDark: isDark, context: context)`.

---

## Word Audio (Word-by-Word)

Call `QuranLibrary.initWordAudio()` once after `init()`. It uses a public CDN and needs no authentication. Once initialized, play buttons also appear in the word-info sheet.

```dart
final quran = QuranLibrary();

// A single word (calling it again on the same word stops it)
await quran.playWordAudioByNumbers(surahNumber: 1, ayahNumber: 1, wordNumber: 1);
await quran.playWordAudio(ref: const WordRef(surahNumber: 1, ayahNumber: 1, wordNumber: 1));

// Every word of an ayah, in order
await quran.playAyahWordsAudioByNumbers(surahNumber: 1, ayahNumber: 1);

// Stop
await quran.stopWordAudio();

// State
quran.isWordAudioInitialized;
quran.isWordAudioPlaying;
quran.isWordAudioLoading;
quran.isPlayingAyahWords;
quran.currentPlayingWordRef;  // WordRef?
quran.getAyahWordCount(surahNumber: 1, ayahNumber: 1);
```

---

## Tajweed (Ayah-Level)

Tajweed rulings for each ayah appear as an optional tab in the tafsir bottom sheet. The data is downloaded on demand:

```dart
final quran = QuranLibrary();

if (!quran.isTajweedAyahDownloaded) {
  await quran.downloadTajweedAyah();
}

quran.isPreparingDownloadTajweedAyah;
quran.isDownloadingTajweedAyah;
quran.tajweedAyahDownloadProgress; // 0.0 – 1.0
```

The Tajweed colors on the Mushaf page come from the bundled fonts. Users can toggle them from the top bar, and `tajweedMenuStyle` styles the Tajweed rules menu. Toggle them from code too; the choice is saved like the top-bar button:

```dart
QuranLibrary().setTajweedEnabled(true);
QuranLibrary().isTajweedEnabled; // true
```

---

## Audio Playback

Playback runs in the background with system media controls (see [Platform Setup](#platform-setup)).

### Ayah playback

```dart
final quran = QuranLibrary();

await quran.playAyah(
  context: context,
  currentAyahUniqueNumber: 1,
  playSingleAyah: true,   // false = keep playing the following ayahs
);

await quran.seekNextAyah(context: context, currentAyahUniqueNumber: 5);
await quran.seekPreviousAyah(context: context, currentAyahUniqueNumber: 10);
```

#### How a surah's ayahs are played

When `playSingleAyah` is `false` and the surah is not fully downloaded, `AyahPlaybackMode` decides what happens:

| Mode | Behavior |
|---|---|
| `downloadFirst` (default) | Opens the ayah download manager on the surah. Playback starts by itself when the download finishes, or right away by streaming with **Play now without downloading**. |
| `streamAndSave` | Starts at once, streaming missing ayahs and saving the next 5 in the background so the surah becomes available offline. Saving on mobile data is off unless enabled. |
| `streamOnly` | Starts at once by streaming; nothing is saved. |

Users pick the mode at the top of the ayah download manager, and the choice is saved. On web every mode streams.

```dart
// Defaults for your app; users can still change them unless allowUserToChange is false.
quran.configureAyahPlayback(
  defaultMode: AyahPlaybackMode.streamAndSave,
  defaultSaveOnMobileData: false,
  allowUserToChange: true,
);

quran.setAyahPlaybackMode(AyahPlaybackMode.streamOnly); // e.g. from your settings screen
quran.setSaveAyahsOnMobileData(true);
await quran.showAyahDownloadManager(context);
```

### Surah playback

```dart
await quran.playSurah(context: context, surahNumber: 18);
await quran.seekToNextSurah();      // after An-Nas, wraps around to Al-Fatihah
await quran.seekToPreviousSurah();  // before Al-Fatihah, wraps around to An-Nas
```

### Offline downloads

```dart
await quran.startDownloadSurah(surahNumber: 2); // plays it instead if already downloaded
quran.cancelDownloadSurah();                    // deletes the partial files
```

To keep downloads going when the user leaves the app, plug in a background download service: see [Custom downloader](#custom-downloader-background-downloads).

### Resume

The last position is saved automatically.

```dart
int surah        = quran.currentAndLastSurahNumber;
String asText    = quran.formatLastPositionToTime;      // "05:23"
Duration asTime  = quran.formatLastPositionToDuration;
await quran.playLastPosition();
```

### Reciters

The reciter list follows the riwayah being shown.

#### Hafs

| Ayah-by-ayah (12) | Full surah (22) |
| --- | --- |
| Abdul Basit, Al-Minshawi, Al-Husary, Ahmed Al-Ajmi, Maher Al-Muaiqly, Saud Al-Shuraim, Abdullah Al-Juhany, Fares Abbad, Muhammad Ayyub, Maher Al-Muaiqly (Mujawwad), Yasser Al-Dosari (Mujawwad), Ali Jaber | All ayah reciters, plus Saad Al-Ghamdi, Mustafa Al-Azzawi, Nasser Al-Qatami, Qader Al-Kurdi, Shirzad Taher, Abdulrahman Al-Ousi, Wadee Al-Yamani, Yasser Al-Dosari, Ahmed Al-Nufais (Mujawwad), Badr Al-Turki |

#### Other riwayat

| Riwayah | Reciters (ayah-by-ayah and full surah) |
| --- | --- |
| **Warsh** | Abdul Basit, Al-Qari' Yassen, Hicham Lharraz ¹, Laayoun El Kouchi, Ibrahim Al-Dosari, and Al-Husary (full surah only) |
| **Qālūn** | Al-Husary, Al-Dokali Mohammad Al-Alim, Al-Hudhaifi, Ahmad Al-Tarabulsi, Ibrahim Kshidan |
| **Shuʿbah** | Al-Hudhaifi, Ahmad Deban, Muftah Al-Sultani ² |
| **Al-Dūrī** | Al-Husary, Ahmad Deban, Al-Fateh Mohammad Al-Zubair, Muftah Al-Sultani |

¹ No recording of surah 33. ² Surahs 1 to 77 only. `ReaderInfo.missingSurahs` lists the missing ones; the player dims and skips them.

Except for Abdul Basit, the ayahs of these reciters are cut from the surah files, so each ayah is downloaded before it plays.

#### Custom reciters

Users pick a reciter from the audio player. To use your own list for Hafs, set it **before** opening any Qur'an screen:

```dart
ReadersConstants.customAyahReaders = [
  const ReaderInfo(
    index: 0,
    name: 'My Reciter',
    readerNamePath: 'Reciter_Folder_128kbps', // path segment appended to url
    url: 'https://everyayah.com/data/',
  ),
];
ReadersConstants.customSurahReaders = [ /* … */ ];
```

For the other riwayat, change the lists in `ReadersConstants.riwayahAyahReaders` and `riwayahSurahReaders`. The `index` of each reciter is its position in its list:

```dart
final warsh = ReadersConstants.riwayahSurahReaders[QuranRecitation.warsh]!;
warsh.add(ReaderInfo(
  index: warsh.length,
  name: 'My Reciter',
  readerNamePath: 'reciter_folder/', // 001.mp3 … 114.mp3
  url: 'https://example.com/quran/',
));
```

### Notification icon

The background-playback notification (Android, iOS, macOS) shows the package logo by default. It is bundled, so it works offline. To show your own icon, pass it to `init`, so it is used whichever screen starts the audio:

```dart
await QuranLibrary.init(
  appIconPathForPlayAudioInBackground: 'assets/images/app_icon.png',
);
```

The screens accept it too: `appIconPathForPlayAudioInBackground` on `QuranLibraryScreen`, or `appIconUrlForPlayAudioInBackground` on `QuranPagesScreen` and `SurahDisplayScreen`. It then applies only after that screen has been opened, so audio started from `SurahAudioScreen` or your own player before that shows the package logo. You can also set it from code:

```dart
await AudioCtrl.instance.updateAppIconUrl('assets/images/app_icon.png');
await AudioCtrl.instance.resetAppIconToDefault();
```

Accepted values:

| Form | Example |
| --- | --- |
| Any asset declared in your `pubspec.yaml` | `assets/images/app_icon.png`, `images/logo.png`, `packages/my_pkg/icon.png` |
| `http(s)` URL (needs internet) | `https://example.com/icon.png` |
| `file://` URI or absolute file path | `/data/user/0/…/icon.png` |

If the icon can't be loaded, the package logo is used. Calling `updateAppIconUrl` again with the same value does nothing.

### Audio styles

- `ayahStyle: AyahAudioStyle.defaults(...)`: the ayah player bar and reciter dialog.
- `surahStyle: SurahAudioStyle.defaults(...)`: the surah player.
- `ayahDownloadManagerStyle: AyahDownloadManagerStyle.defaults(...)`: the ayah download manager sheet.

### Complete example

<details>
<summary>Expand</summary>

```dart
class AudioControlExample extends StatelessWidget {
  const AudioControlExample({super.key});

  @override
  Widget build(BuildContext context) {
    final quran = QuranLibrary();
    return Scaffold(
      appBar: AppBar(title: const Text('Qur\'an Audio')),
      body: Column(
        children: [
          Text('Last surah: ${quran.currentAndLastSurahNumber}'),
          Text('Last position: ${quran.formatLastPositionToTime}'),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              IconButton(
                icon: const Icon(Icons.skip_previous),
                onPressed: quran.seekToPreviousSurah,
              ),
              ElevatedButton(
                onPressed: quran.playLastPosition,
                child: const Text('Resume'),
              ),
              ElevatedButton(
                onPressed: () => quran.playSurah(context: context, surahNumber: 1),
                child: const Text('Al-Fatihah'),
              ),
              IconButton(
                icon: const Icon(Icons.skip_next),
                onPressed: quran.seekToNextSurah,
              ),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              ElevatedButton(
                onPressed: () => quran.startDownloadSurah(surahNumber: 2),
                child: const Text('Download Al-Baqarah'),
              ),
              ElevatedButton(
                onPressed: quran.cancelDownloadSurah,
                child: const Text('Cancel'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
```

</details>

---

## Fonts & Text Styles

The Hafs Mushaf fonts (QPC v4 with Tajweed) are **bundled with the package**. Nothing needs to be downloaded, and the Mushaf works offline right away. The other riwayat are downloaded on demand (see [Riwayat](#riwayat)).

```dart
final quran = QuranLibrary();

int selected = quran.currentFontsSelected;   // 0 = Hafs Mushaf (QPC v4 + Tajweed)
await quran.switchFontType(fontIndex: 0);
quran.isFontsDownloaded;                     // fonts are ready to render
```

`getFontsDownloadMethod()` and `getDeleteFontsMethod()` are **deprecated** and do nothing. The font dialog and widget are still available if you want to show the font picker:

```dart
Widget dialog = quran.getFontsDownloadDialog(
  DownloadFontsDialogStyle.defaults(false, context), // (isDarkMode, context)
  'ar',
);
Widget picker = quran.getFontsDownloadWidget(context, languageCode: 'ar');
```

Ready-made text styles that use the bundled fonts:

```dart
QuranLibrary().hafsStyle;   // Uthmanic Hafs: renders all Qur'anic marks correctly
QuranLibrary().naskhStyle;  // Noto Naskh Arabic
QuranLibrary().cairoStyle;  // Cairo
```

<img src="https://raw.githubusercontent.com/alheekmahlib/data/refs/heads/main/packages/quran_library/font_download_screen.png" width="320"/>

---

## Theming & Styles

Every visual surface has its own style class. Each one offers `.defaults(isDark:, context:)`, which derives the style from your `Theme`, and `.copyWith(...)` for selective overrides:

```dart
topBarStyle: QuranTopBarStyle.defaults(isDark: isDark, context: context)
    .copyWith(showTasmeeButton: true),
```

| Style class | `QuranLibraryScreen` parameter | Customizes |
| --- | --- | --- |
| `QuranTopBarStyle` | `topBarStyle` | Top bar, its buttons, and tab labels |
| `IndexTabStyle` | `indexTabStyle` | Surahs / juzʾ index |
| `SearchTabStyle` | `searchTabStyle` | Search tab |
| `BookmarksTabStyle` | `bookmarksTabStyle` | Bookmarks tab |
| `TopBottomQuranStyle` | `topBottomQuranStyle` | Page header and footer (juzʾ, hizb, sajda, page number) |
| `BasmalaStyle` | `basmalaStyle` | Basmala |
| `BannerStyle` | `bannerStyle` | Surah banner (SVG or image) |
| `SurahNameStyle` | `surahNameStyle` | Surah name in the banner |
| `SurahInfoStyle` | `surahInfoStyle` | Surah info bottom sheet |
| `AyahMenuStyle` | `ayahMenuStyle` | Long-press ayah menu (with `customMenuItems`) |
| `TafsirStyle` | `tafsirStyle` | Tafsir sheet and source picker |
| `TajweedMenuStyle` | `tajweedMenuStyle` | Tajweed rules menu |
| `WordInfoBottomSheetStyle` | `wordInfoBottomSheetStyle` | Word-info sheet |
| `AyahAudioStyle` | `ayahStyle` | Ayah audio player |
| `SurahAudioStyle` | `surahStyle` | Surah audio player |
| `AyahDownloadManagerStyle` | `ayahDownloadManagerStyle` | Ayah download manager |
| `DisplayModeBarStyle` | `displayModeBarStyle` | Display-mode bar |
| `QuranTafsirSideStyle` | `quranTafsirSideStyle` | Qur'an + tafsir side panel |
| `AyahTafsirInlineStyle` | `ayahTafsirInlineStyle` | Inline tafsir mode |
| `AutoScrollStyle` | `autoScrollStyle` | Auto-scroll controls |
| `SnackBarStyle` | `snackBarStyle` | Snack bars |
| `DownloadFontsDialogStyle` | `downloadFontsDialogStyle` | Fonts dialog |
| `TasmeeStyle` | via `TasmeeTheme` | Tasmeeʿ UI (see below) |

> **Dynamic page header:** `TopBottomQuranStyle.customChildBuilder(BuildContext, int pageIndex)` lets you build your own top widget for each page.

---

## AI Recitation Checking (Tasmee)

AI-powered memorization checking. Toggle Tasmeeʿ mode from the microphone button in the top bar. The page's words are hidden (the ayah-end numbers stay visible), the audio controls step aside, and a record/stop bar appears.

While the user recites, the words are revealed one by one. The current word is highlighted, and each word turns green (correct) or red (incorrect) once it has been fully pronounced. Stopping opens a results sheet that lists tajweed, pronunciation, and tashkeel errors, with the expected and recited phonemes side by side.

### Engines

| Engine | Live word reveal | Internet |
| --- | --- | --- |
| **Offline (default)**: Quran-Lab Zipformer v3.1 via `sherpa_onnx` | ✅ | Needed once, to download a 73 MB model on first use (never bundled). After that it works fully offline. |
| **Server**: [quran-muaalem](https://github.com/obadx/quran-muaalem) | ❌ (results after stopping) | Always required |

The engine choice, server URL, and model download are managed from the settings sheet (⚙) inside Tasmeeʿ mode and saved automatically.

### Error colors

Each revealed word gets a colored underline drawn by the text engine:

- **Green**: correct.
- **Purple**: tajweed error (madd, shadda, qalqalah, ghunnah, ikhfāʾ).
- **Red**: pronunciation error (wrong, extra, or missing letter).
- **Orange**: tashkeel error.

The colors are classified live during recitation. The final evaluation after stopping takes precedence and refines them.

> **Note:** automatic correction can be wrong and does not replace a qualified teacher. Accuracy is lower for children under 12. (This notice is required by the [Quran-Lab NPL-1.2](https://github.com/alheekmahlib/quran_audio) model license.)

### Quick start

Tasmeeʿ is built into `QuranLibraryScreen`. You only need the [platform permissions](#platform-setup).

```dart
QuranLibraryScreen(parentContext: context);

// Optional: download the offline model ahead of first use
if (!await TasmeeModelService().isModelReady()) {
  await TasmeeModelService().downloadModel(onProgress: (p) => debugPrint('$p'));
}
```

### Programmatic control (`TasmeeCtrl`)

```dart
final tasmee = TasmeeCtrl.instance;

// Mode
await tasmee.enterTasmeeMode();   // hides the words, stops audio and auto-scroll
tasmee.toggleTasmeeMode();
tasmee.exitTasmeeMode();

// Recording
await tasmee.startRecording();    // prepares the engine, then starts live tracking
await tasmee.stopRecording();     // evaluates and opens the results sheet
await tasmee.retryTasmee();       // hides everything again and restarts on the same page

// Show all words temporarily without leaving the mode (the eye button)
tasmee.toggleShowAllWords();

// Engine settings (saved)
tasmee.setEngineMode(TasmeeEngineMode.offline); // default
tasmee.setEngineMode(TasmeeEngineMode.online);
tasmee.setServerUrl('http://localhost:8001');
final ok = await tasmee.testServerConnection();
await tasmee.downloadModelIfNeeded(); // progress in state.modelDownloadProgress
```

#### Reactive state (works inside `Obx`)

```dart
final s = tasmee.state;
s.isTasmeeMode.value;          // bool
tasmee.isRecording;            // bool
tasmee.isProcessing;           // bool: evaluating after stop
s.completedWords.value;        // int
s.totalWords.value;            // int
s.lastResult.value;            // RecitationResult?
s.lastError.value;             // String
s.isModelReady.value;          // bool
s.modelDownloadProgress.value; // 0.0 – 1.0

// The status of each word, keyed by '$ayahUq:$wordNumber' (wordNumber starts at 1)
final status = tasmee.wordStatusOf('12:3'); // hidden | current | correct | incorrect
```

### Reading the result

```dart
final RecitationResult? result = tasmee.state.lastResult.value;

result?.hasMatch;          // was a match found in the Qur'an?
result?.isFullyCorrect;    // no errors at all?
result?.start;             // SurahAyahPosition (suraIdx / ayaIdx)
result?.errors;            // List<RecitationError>
result?.tajweedErrors;
result?.normalErrors;      // wrong-letter pronunciation
result?.tashkeelErrors;
result?.predictedPhonemes; // what was actually recited

for (final e in result?.errors ?? const <RecitationError>[]) {
  e.description;  // a ready-to-show Arabic description
  e.wordText;     // the affected word (or null)
  e.expectedPh;   // expected phoneme
  e.predictedPh;  // recited phoneme
  e.suraIdx; e.ayaIdx;
  e.wordIdx;      // index of the word within the ayah, starting at 0
}
```

### UI surfaces & theming

```dart
// Control bar (replaces the ayah audio bar in Tasmeeʿ mode)
TasmeeControlWidget(isDark: false);

// Sheets (they also open automatically)
await showTasmeeResultSheet(context: context, isDark: false);
await showTasmeeSettingsSheet(context: context, isDark: false);

// Top-bar entry point
QuranTopBarStyle.defaults(isDark: false, context: context)
    .copyWith(showTasmeeButton: true, tasmeeIconPath: 'assets/svg/mic.svg');
```

All Tasmeeʿ visuals (the control bar, the sheets, every label, the hidden-word color, and the verdict colors such as `correctColor`, `tajweedErrorColor`, `normalErrorColor`, and `tashkeelErrorColor`) come from `TasmeeStyle`. To provide one, wrap the screen in a `TasmeeTheme`:

```dart
TasmeeTheme(
  // Start from TasmeeStyle.defaults(isDark: isDark, context: context),
  // or build your own; any color left null falls back to the defaults.
  style: const TasmeeStyle(
    correctColor: Colors.teal,
    tajweedErrorColor: Colors.purple,
    normalErrorColor: Colors.red,
    tashkeelErrorColor: Colors.orange,
  ),
  child: QuranLibraryScreen(parentContext: context),
)
```

If you build your own Tasmeeʿ controls, pass `isShowTasmeeControl: false` to `QuranLibraryScreen`.

<details>
<summary><strong>Low-level engine API</strong> (custom integrations without the UI)</summary>

```dart
// ── Offline (default) ───────────────────────────
await Recitation.initZipformer(); // the model is downloaded separately

// ── Or online ───────────────────────────────────
Recitation.init(serverUrl: 'http://localhost:8001');

final healthy = await Recitation.isEngineHealthy();
final offline = Recitation.isOffline;
final url = Recitation.serverUrl;

// ── Page session (live; offline engine only) ────
final range = TasmeeReferenceStore.instance.buildRange([
  (suraIdx: 1, ayaIdx: 1),
  (suraIdx: 1, ayaIdx: 2),
]);
final session = Recitation.createSession(range: range);
session.onWordDone = (verseIdx, wordIdx, kind, mistake) {
  // kind: TasmeeErrorKind verdict, mistake: TasmeeWordMistake? detail
};
session.onRangeComplete = () => debugPrint('Range completed');
await session.startLive();
final result = await session.stopLive();

// ── Single-ayah session (batch; both engines) ───
final s2 = Recitation.createSession(suraIdx: 1, ayaIdx: 1);
await s2.start();
final r2 = await s2.stop();

// ── Model & reference ───────────────────────────
final model = TasmeeModelService();
await model.isModelReady();   // exists and is valid (> 60 MB)
await model.downloadModel(onProgress: (p) {});
await model.deleteModel();
debugPrint(kZipformerModelUrl);

final store = TasmeeReferenceStore.instance;
await store.load();
final text = store.reference?.getReference(suraIdx: 1, ayaIdx: 1)?.uthmani;

// The pure tracker behind the live word reveal (testable on its own)
final tracker = RangeLiveTracker(
  range: store.buildRange([(suraIdx: 1, ayaIdx: 1)])!,
  onWordDone: (v, w, kind, mistake) {},
  onRangeComplete: () {},
);
```

</details>

---

## Advanced

### Custom number conversion

By default, digits are shown according to `appLanguageCode`. To use your own conversion:

```dart
await QuranLibrary.init(
  numberConverter: (text, {languageCode}) => myConvert(text, languageCode),
);
```

### Custom downloader (background downloads)

Audio files (surahs and ayahs) and the Tasmeeʿ model are downloaded with Dio by default, so a download stops when the app is suspended. To keep downloads going in the background, give the library your own downloader, for example one built on a background download service.

A downloader is a function that downloads `url` completely and returns the path of the downloaded file. The same function works for both:

```dart
Future<String> Function(
  String url, {
  void Function(double progress)? onProgress, // 0.0 to 1.0
  CancelToken? cancelToken,                   // exported by quran_library
})
```

Set it once, before the first playback or model download:

```dart
QuranLibrary.audioDownloader = myDownloader;        // surah and ayah audio
TasmeeModelService.defaultDownloader = myDownloader; // Tasmeeʿ model
```

- Every audio download goes through `audioDownloader`: the surah player, the ayah download manager, single ayahs, and background saving in `AyahPlaybackMode.streamAndSave`.
- The library checks the returned file and moves it into place. An empty file (or, for the model, an incomplete one) is deleted and the download counts as failed.
- Throw when the download fails, and stop when `cancelToken` is cancelled. For audio, a file returned after cancellation is deleted.
- Save the Tasmeeʿ model on the same filesystem as the app's support directory, because it is moved with a rename. Audio files fall back to a copy.
- If the app is closed during a download, the next download of that file calls your downloader with the same URL. Return the file your service finished in the meantime instead of downloading it again.
- Set either one back to `null` to use Dio again. To use a downloader for one `TasmeeModelService` only, pass it as `TasmeeModelService(downloader: ...)`.

An example with the [`background_downloader`](https://pub.dev/packages/background_downloader) package:

```dart
import 'package:background_downloader/background_downloader.dart';
import 'package:flutter/widgets.dart';
import 'package:quran_library/quran_library.dart';

Future<String> backgroundDownload(
  String url, {
  void Function(double progress)? onProgress,
  CancelToken? cancelToken,
}) async {
  final task = DownloadTask(
    url: url,
    // A stable name per URL: several reciters use the same file names.
    filename: Uri.parse(url).pathSegments.join('_'),
    directory: 'quran_downloads',
    baseDirectory: BaseDirectory.applicationSupport,
    updates: Updates.statusAndProgress,
  );
  cancelToken?.whenCancel
      .then((_) => FileDownloader().cancelTaskWithId(task.taskId));

  final result = await FileDownloader().download(
    task,
    // Negative values report states such as failed or paused, not progress.
    onProgress: (p) {
      if (p >= 0) onProgress?.call(p);
    },
  );
  if (result.status != TaskStatus.complete) {
    throw Exception('Download ${result.status.name}: $url');
  }
  return task.filePath();
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  QuranLibrary.audioDownloader = backgroundDownload;
  TasmeeModelService.defaultDownloader = backgroundDownload;
  await QuranLibrary.init();
  runApp(const MyApp());
}
```

Follow the service's own setup for each platform (background modes on iOS, notifications on Android).

### Cache

`QuranLibrary` caches search results and name lists in memory:

```dart
QuranLibrary().clearCache();          // clear everything
QuranLibrary().clearCache('allJoz');  // clear one key
```

### Controllers

The package uses GetX internally. These singletons are public for advanced use cases:

| Controller | Purpose |
| --- | --- |
| `QuranCtrl.instance` | Mushaf state, pages, display mode |
| `AudioCtrl.instance` | Ayah and surah audio |
| `AutoScrollCtrl.instance` | Auto-scroll |
| `TafsirCtrl.instance` | Tafsir and translations |
| `TasmeeCtrl.instance` | Tasmeeʿ |

---

## Troubleshooting

| Problem | Solution |
| --- | --- |
| Layout looks off with Material 3 | Material 3 is supported since 3.2.0. If you still see spacing issues in your theme, try `ThemeData(useMaterial3: false)`, which the example app uses. |
| No notification or lock-screen controls on Android | Make `MainActivity` extend `AudioServiceActivity` ([Android setup](#android)). |
| Audio stops in the background on Android, in release builds only | The resource shrinker removed the notification icons. The package keeps them since the version after 5.3.1; before it, add `res/raw/keep.xml` with `tools:keep="@drawable/audio_service_*"` to your app. |
| Audio stops when the app goes to the background on iOS | Add `UIBackgroundModes → audio` to `Info.plist`. |
| Network requests fail on macOS | Add `com.apple.security.network.client` to both entitlements files. |
| The Tasmeeʿ button is missing | It is hidden on the web by design. On other platforms, check `QuranTopBarStyle.showTasmeeButton`. |
| The microphone doesn't record | Add `NSMicrophoneUsageDescription` (iOS/macOS) and `com.apple.security.device.audio-input` (macOS). |
| `jumpTo…` does nothing | These methods take numbers starting at 1. When no Qur'an screen is open, they take effect the next time one opens. |
| `getTafsirOfAyah` returns an empty list | It only searches loaded tafsir. Call `fetchTafsir(pageNumber: …)` for that page first ([Tafsir](#tafsir--translation)). |

---

## Sources

- **Qur'an text and metadata:** King Fahd Glorious Qur'an Printing Complex, Qur'an Developer Portal: https://qurancomplex.gov.sa/quran-dev/
- **Fonts, tafsir, and translations:** Quranic Universal Library (QUL) by Tarteel: https://qul.tarteel.ai/
- **Text and pages of the other riwayat:** [quran-text](https://github.com/quran-ws/quran-text) and [quran-svg](https://github.com/quran-ws/quran-svg) (CC BY 4.0), from the Mushafs of the King Fahd Complex
- **Recitations of the other riwayat:** [mp3quran.net](https://www.mp3quran.net/), and [EveryAyah](https://everyayah.com/) for the ayahs of Abdul Basit in Warsh
- **Tasmeeʿ model:** Quran-Lab Zipformer v3.1 ([NPL-1.2](https://github.com/alheekmahlib/quran_audio))
- **Server engine:** [quran-muaalem](https://github.com/obadx/quran-muaalem)

## License

The code is licensed under MIT. The QCF fonts are provided through the Quranic Universal Library (QUL). If you distribute an application that includes or bundles these assets, make sure you comply with the QUL terms and any upstream KFGQPC terms.

Read the full license in [LICENSE](LICENSE). For additional terms covering the QCF fonts and QUL resources, see [NOTICE](NOTICE).
