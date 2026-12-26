# Riwayah files

Each riwayah has a script that builds the files the app downloads.
Never replace uploaded files of a released version: apps check their checksums.

## Warsh

`build_warsh.py` builds the files that the app downloads when the user picks
Warsh. It needs Python with `fonttools`, and `ffmpeg`.

| Input | Source |
|---|---|
| Page fonts `QCF4_Warsh_NN_W.ttf` (never modified, only gzipped) | King Fahd Complex, from `nuqayah/qpc-fonts` (`mushaf-v4-warsh`) |
| Glyph of every word (`src/warsh.json`) | `NaifAlsultan/typst-quran-package` (MIT) |
| Text, lines, pages, juz, marks and the ayah map | `quran-ws/quran-text` (CC BY 4.0) |
| Recordings of 26:210, 26:211 and 67:9 | everyayah.com `warsh/warsh_Abdul_Basit_128kbps` |

The word list leaves out about 9,900 waqf signs and two words (15:21 `وَإِن`,
54:1 `السَّاعَةُ`). The script restores them from the order of the glyphs in
the fonts and checks the result against the text. It also corrects two waqf
signs of the text (7:122 `أَهْلَهَا`, 43:65 `يَوْمٍ`) to match the printed page.

After a build, copy `manifest.json` to `assets/jsons/warsh_files.json` and
upload the output folder as `riwayat/warsh/`.

## Qalun, Shu'bah and al-Douri

There are no page fonts for these, so the app draws their pages. The scripts
need Python 3 and, for the audio, `ffmpeg`.

| Input | Source |
|---|---|
| Pages (`--pages`) | `quran-ws/quran-svg` `mushafs/{qalon,shubah,douri}/kfqc`, commit `ad3dfc1` |
| Text, ayah map and text font (`--text`, `--map`, `--font`) | `quran-ws/quran-text`, commit `cbd9ac5` |
| Ayah timings (`--timing`: `NNN.json`) | `https://www.mp3quran.net/api/v3/ayat_timing?surah=S&read=R` |
| Recordings (`--base https://cdn.mp3quran.net/audio/`) | see the table below |

| Riwayah | `read` | `--path` | Reciter |
|---|---|---|---|
| Qalun | 270 | `mahmoud-husary/r5/` | Al-Husary |
| Shu'bah | 305 | `ali-hudhaifi/r3/` | Al-Hudhaifi |
| al-Douri | 269 | `mahmoud-husary/r4/` | Al-Husary (add `--split 67:130520`) |

1. `ayah_audio.py` finds the byte where every ayah starts in the surah files and
   moves it to the nearest pause. It lists the ayahs recited without a pause.
2. `build_drawn.py` builds the output folder. `svg_pages.py` stores every page
   in a smaller format and reads it back to check that no point has changed.
   The build stops if the pages and the text differ in lines or ayah numbers.

The printed al-Douri pages count 67:9 `نَذِيرٌ` as the end of an ayah and the
text does not. The build follows the print, which gives 6218 ayahs and not 6217.
Al-Husary recites the two ayahs without a pause, so `--split` gives the start of
the second one. It was found by aligning the recording with his Qalun one.

After a build, copy `manifest.json` to `assets/jsons/<riwayah>_files.json` and
upload the output folder as `riwayat/<riwayah>/`. If a recording changes on the
server, its ayahs stop playing until the positions are built again.
