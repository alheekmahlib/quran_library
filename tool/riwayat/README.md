# Riwayah files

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
the fonts and checks the result against the text. Three signs still differ
between the fonts and the text (6:91, 7:122, 43:65); the printed font is kept.

After a build, copy `manifest.json` to `assets/jsons/warsh_files.json` and
upload the output folder as `riwayat/warsh/`.
