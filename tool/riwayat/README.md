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

On pages 282, 587 and 589 of Qalun the kasra of the printed surah title is
stored with the basmala below it. The app leaves it out
(`DrawnPages._titleRemains`), because the uploaded files cannot be replaced.

After a build, copy `manifest.json` to `assets/jsons/<riwayah>_files.json` and
upload the output folder as `riwayat/<riwayah>/`.

## More reciters

The ayah positions of reciters added later ship with the library, so users do
not download their riwayah again. Run `ayah_audio.py` for each of them, pack the
outputs with `bundle_audio.py` into `assets/jsons/<riwayah>_ayah_audio.json.gz`
(always all of them, it replaces the file), run `check_audio.py --fix <riwayah>`,
and add the reciter to `ReadersConstants.riwayahAyahReaders` and
`riwayahSurahReaders`.

| Riwayah | `read` | `--path` | Reciter | Options |
|---|---|---|---|---|
| Warsh | 14 | `yassen-jazairi/r1/` | Al-Qari' Yassen | |
| Warsh | 317 | `hicham-lharraz/r1/` | Hicham Lharraz | `--missing 33` |
| Warsh | 16 | `laayoun-kouchi/r1/` | Laayoun El Kouchi | |
| Warsh | 178 | `ibrahim-dosari/r1/` | Ibrahim Al-Dosari | |
| Qalun | 208 | `dokali-alim/r1/` | Al-Dokali Mohammad Al-Alim | |
| Qalun | 75 | `ali-hudhaifi/r2/` | Al-Hudhaifi | `--start 2:46:834050` |
| Qalun | 199 | `ahmad-tarabulsi/r1/` | Ahmad Al-Tarabulsi | |
| Qalun | 291 | `ibrahim-kshidan/r1/` | Ibrahim Kshidan | |
| Shu'bah | 276 | `ahmad-deeban/r2/` | Ahmad Deban | `--split 1:600` |
| Shu'bah | 195 | `muftah-saltani/r4/` | Muftah Al-Sultani | `--missing 78 ... 114` |
| al-Douri | 285 | `ahmad-deeban/r6/` | Ahmad Deban | `--split 67:104580` |
| al-Douri | 211 | `fateh-zubair/r1/` | Al-Fateh Mohammad Al-Zubair | `--split 67:88600` |
| al-Douri | 129 | `muftah-saltani/r1/` | Muftah Al-Sultani | `--split 67:115250` |
| al-Douri | 269 | `mahmoud-husary/r4/` | Al-Husary | see below |

Ahmad Deban's Shu'bah timings leave out the basmala of al-Fatiha, which is ayah
1 there. The three al-Douri splits of 67:9 were found by aligning the recordings
with the Qalun ones of Al-Dokali and Al-Hudhaifi, whose timings have it.

Some timings of mp3quran.net are wrong. `check_audio.py` finds them by comparing
the reciters of a riwayah; most were in Al-Dokali's recording, where starts were
two to five seconds early. Al-Husary's al-Douri positions are also inside the
uploaded `douri.json.gz`. The copy that ships with the library replaces them,
because the last four ayahs of surah 39 and the start of 2:257 were wrong
(`--start 39:69:1754100 39:70:1772300 39:71:1809600 39:72:1836600 39:73:1869600`).

If a recording changes on the server, its ayahs stop playing until the positions
are built again.
