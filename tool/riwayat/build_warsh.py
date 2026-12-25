#!/usr/bin/env python3
"""Builds the downloadable Warsh riwayah files used by quran_library.

Inputs (downloaded beforehand, see README.md in this folder):
  --fonts   folder with QCF4_Warsh_01_W.ttf .. 50 (King Fahd Complex)
  --words   warsh.json from NaifAlsultan/typst-quran-package (glyph per word)
  --text    data/mushaf/warsh.json from quran-ws/quran-text
  --map     data/ayah-map.json from quran-ws/quran-text
  --audio   the Abdul Basit Warsh recordings 026210, 026211 and 067009 (.mp3)
            from everyayah.com, whose files split these ayahs differently
Output (--out): warsh.json.gz, 01.ttf.gz .. 50.ttf.gz, manifest.json (a copy of
it ships in assets/jsons/warsh_files.json) and audio/ with three recordings.

The fonts are only gzipped: their bytes are never modified. The script stops
if anything does not line up, so a finished run means every check passed.
"""
import argparse
import bisect
import gzip
import hashlib
import json
import os
import statistics
import subprocess
import sys
import tempfile

from fontTools.ttLib import TTFont

FONTS = 50
PAGES = 604

# The word list has these ayahs wrong; the fonts are right.
# 54:1 ends with glyph F393 (its number), not F391.
LAST_GLYPH_FIXES = {(54, 1): (44, 0xF393)}
# The mushaf writes this first word as two glyphs.
SPLIT_FIRST_WORD = {(15, 7)}
# The text marks a sajdah here, the printed page (and the Maliki count) does not.
NO_SAJDAH_GLYPH = {(84, 21), (96, 20)}
# The text differs from the printed page (KFGQPC 1442H) in these waqf signs:
# (surah, ayah, word), all counted from 1.
EXTRA_WAQF = {(7, 122, 17)}
MISSING_WAQF = {(43, 65, 10)}

HEADER, BASMALA, AYAH = 0, 1, 2


def check(ok, message):
    if not ok:
        sys.exit(f'FAILED: {message}')


def gz(data):
    return gzip.compress(data, 9, mtime=0)


def read_widths(folder):
    out = {}
    for n in range(1, FONTS + 1):
        font = TTFont(os.path.join(folder, f'QCF4_Warsh_{n:02d}_W.ttf'), lazy=True)
        cmap, hmtx = font.getBestCmap(), font['hmtx'].metrics
        out[n] = {c: hmtx[g][0] for c, g in cmap.items() if 0xF000 <= c < 0xF900}
    return out


def build_audio(source, out):
    """Joins 26:210 and splits 67:9 from 67:10, copying the mp3 frames as is."""
    os.makedirs(out, exist_ok=True)
    src = lambda n: os.path.abspath(os.path.join(source, f'{n}.mp3'))
    run = lambda *a: subprocess.run(
        ['ffmpeg', '-v', 'error', '-y', *a[:-1], '-c', 'copy', '-map_metadata',
         '-1', os.path.join(out, f'{a[-1]}.mp3')], check=True)
    with tempfile.NamedTemporaryFile('w', suffix='.txt') as names:
        names.write(f"file '{src('026210')}'\nfile '{src('026211')}'\n")
        names.flush()
        run('-f', 'concat', '-safe', '0', '-i', names.name, '026210')
    run('-i', src('067009'), '-t', '8.3', '067009')
    run('-ss', '8.3', '-i', src('067009'), '067010')


def main():
    p = argparse.ArgumentParser(description=__doc__)
    for a in ('fonts', 'words', 'text', 'map', 'hafs', 'audio', 'out'):
        p.add_argument(f'--{a}', required=True)
    args = p.parse_args()

    widths_of = read_widths(args.fonts)
    word_list = json.load(open(args.words))
    text = json.load(open(args.text))
    ayah_map = json.load(open(args.map))['ayahs']
    hafs = json.load(gzip.open(args.hafs))['data']['surahs']

    words, total = text['words'], len(text['words'])
    ayah_start = text['ayah_starts']
    ayah_end = ayah_start[1:] + [total]
    keys = [(s + 1, a + 1) for s, x in enumerate(word_list) for a in range(len(x))]
    check(len(keys) == len(ayah_start) == 6214, 'ayah count')
    check([len(s) for s in word_list] == [s['ayah_count'] for s in text['surahs']],
          'ayahs per surah')

    # 1. Read the glyphs in font order. The word list skips the waqf signs, so
    #    take every mapped code between the first and last one it uses.
    listed = [[(g['p'], g['c']) for g in a] for s in word_list for a in s]
    used = {}
    for a in listed:
        for font, code in a:
            used.setdefault(font, []).append(code)
    sequence = [(f, c) for f in range(1, FONTS + 1) for c in sorted(widths_of[f])
                if min(used[f]) <= c <= max(used[f])]
    position = {g: i for i, g in enumerate(sequence)}
    numbers = [LAST_GLYPH_FIXES.get(k, a[-1]) for k, a in zip(keys, listed)]
    cut = [position[g] + 1 for g in numbers]
    check(cut == sorted(cut) and cut[-1] == len(sequence), 'glyph order')

    kinds = [m['kind'] for m in text['mark_types']]
    marks = {k: {m[0] for m in text['marks'] if kinds[m[1]] == k} for k in kinds}
    word_at = lambda s, a, n: ayah_start[keys.index((s, a))] + n - 1
    for place in EXTRA_WAQF:
        check(word_at(*place) in marks['sah'], f'waqf sign of {place}')
        marks['sah'].remove(word_at(*place))
    for place in MISSING_WAQF:
        check(word_at(*place) not in marks['sah'], f'waqf sign of {place}')
        marks['sah'].add(word_at(*place))
    sign = lambda g: widths_of[g[0]][g[1]] < 20  # waqf signs have no width

    # 2. Give every word its glyphs: [۞] word [sign] [۩].
    glyphs, differences = {}, []
    for i, (a, b) in enumerate(zip(ayah_start, ayah_end)):
        groups = []
        for g in sequence[(cut[i - 1] if i else 0):cut[i] - 1]:
            groups[-1].append(g) if sign(g) else groups.append([g])
        if keys[i] in SPLIT_FIRST_WORD:
            groups[:2] = [groups[0] + groups[1]]
        for w in range(a, b):
            n = 1 + (w in marks['division'])
            n += w in marks['sajdah'] and keys[i] not in NO_SAJDAH_GLYPH
            check(len(groups) >= n, f'too few glyphs in {keys[i]}')
            glyphs[w] = [g for x in groups[:n] for g in x]
            del groups[:n]
            check(len({g[0] for g in glyphs[w]}) == 1, f'two fonts in {keys[i]}')
            if any(map(sign, glyphs[w])) != (w in marks['sah']):
                differences.append((keys[i], words[w]))
        check(not groups, f'glyphs left over in {keys[i]}')
    # The font draws this word and its sign as one glyph; the page has the sign.
    check([k for k, _ in differences] == [(6, 91)],
          f'waqf signs differ from the text: {differences}')

    # 3. Lines and pages.
    page_starts, line_starts = text['page_starts'], text['line_starts']
    check(len(page_starts) == PAGES, 'page count')
    page_of = lambda w: bisect.bisect_right(page_starts, w)
    surah_of_start = {s: n + 1 for n, s in enumerate(text['surah_starts'])}

    word_id, number_id, next_id = {}, {}, 1
    for i, (a, b) in enumerate(zip(ayah_start, ayah_end)):
        for w in range(a, b):
            word_id[w], next_id = next_id, next_id + 1
        number_id[b - 1], next_id = next_id, next_id + 1

    number_of = {b - 1: g for b, g in zip(ayah_end, numbers)}
    width = lambda g: widths_of[g[0]][g[1]]
    lines, widths, font_pages, on_page = [], [], {}, {}
    for a, b in zip(line_starts, line_starts[1:] + [total]):
        page = page_of(a)
        surah = surah_of_start.get(a)
        add = lambda *row: (on_page.__setitem__(page, on_page.get(page, 0) + 1),
                            lines.append([page, on_page[page], *row]))
        if surah:
            add(HEADER, surah, 0, 0, 0)
            if surah == 1:
                check(b == ayah_start[0], 'basmala of Al-Fatihah')
                add(BASMALA, 1, 0, 0, 0)
                continue
            if text['surahs'][surah - 1]['has_basmalah']:
                add(BASMALA, surah, 0, 0, 0)
        w = sum(width(g) for k in range(a, b) for g in glyphs[k])
        w += sum(width(number_of[k]) for k in range(a, b) if k in number_of)
        widths.append((page, w))
        for k in range(a, b):
            font_pages.setdefault(page, set()).update(g[0] for g in glyphs[k])
        add(AYAH, 0, word_id[a], number_id.get(b - 1, word_id[b - 1]), w)
    check({on_page[p] for p in range(3, PAGES + 1)} == {15}, 'fifteen lines a page')
    check(on_page[1] == on_page[2] == 8, 'the two opening pages')
    check(all(len(f) == 1 for f in font_pages.values()), 'one font a page')
    fonts_by_page = [next(iter(font_pages[p])) for p in range(1, PAGES + 1)]
    check(fonts_by_page == sorted(fonts_by_page), 'fonts follow the pages')

    # A wrong line break shows up as one long and one short line.
    middle = {}
    for page, w in widths:
        middle.setdefault(page, []).append(w)
    middle = {p: statistics.median(v) for p, v in middle.items()}
    wide = [(p, w) for p, w in widths if p > 2 and w > middle[p] * 1.045]
    check(not wide, f'lines wider than their page: {wide}')
    for line in lines:  # last column: is this a short, centred line?
        line[-1] = int(line[2] == AYAH and
                       (line[0] < 3 or line[-1] < middle[line[0]] * 0.93))

    # 4. Matching ayahs of Hafs, for tafsir, search and bookmarks.
    hafs_uq, hafs_plain = {}, {}
    for s in hafs:
        for a in s['ayahs']:
            hafs_uq[s['number'], a['numberInSurah']] = a['number']
            hafs_plain[a['number']] = a['aya_text_emlaey']
    matches = {k: [] for k in keys}
    for a in ayah_map:
        t = a['warsh']
        for n in range(t['ayah'], t.get('ayah_last', t['ayah']) + 1):
            if n:
                matches[t['surah'], n].append(hafs_uq[a['surah'], a['ayah']])
    check(all(matches.values()), 'ayahs without a Hafs match')

    juz, thumn = text['juz_starts'], text['thumn_starts']
    check((len(juz), len(thumn)) == (30, 480), 'juz and thumn counts')
    surahs = [[] for _ in range(114)]
    for i, (a, b) in enumerate(zip(ayah_start, ayah_end)):
        m = matches[keys[i]]
        check(m == list(range(m[0], m[-1] + 1)), f'match of {keys[i]}')
        plain = []
        for w in range(a, b):
            t = ('۞ ' if w in marks['division'] else '') + words[w]
            t += '\u08cc' if w in marks['sah'] else ''
            plain.append(t)
        printed_sajdah = keys[i] not in NO_SAJDAH_GLYPH and any(
            w in marks['sajdah'] for w in range(a, b))
        surahs[keys[i][0] - 1].append([
            ' '.join(plain) + ('۩' if printed_sajdah else ''),
            ' '.join(hafs_plain[n] for n in m),
            page_of(a), bisect.bisect_right(juz, a), bisect.bisect_right(thumn, a),
            int(printed_sajdah), m[0], m[-1],
            ' '.join(''.join(chr(g[1]) for g in glyphs[w]) for w in range(a, b)),
        ])

    data = {
        'version': 1,
        'riwayah': 'warsh',
        'basmala': '\uf8d6',  # only in font 1
        'names': [[s['name'], s['englishName'], s['revelationType']] for s in hafs],
        'fontStartPages': [fonts_by_page.index(n) + 1 for n in range(1, FONTS + 1)],
        'surahs': surahs,
        'lines': lines,
    }

    os.makedirs(args.out, exist_ok=True)
    files = {'warsh.json.gz': gz(json.dumps(
        data, ensure_ascii=False, separators=(',', ':')).encode())}
    for n in range(1, FONTS + 1):
        source = open(os.path.join(args.fonts, f'QCF4_Warsh_{n:02d}_W.ttf'), 'rb').read()
        files[f'{n:02d}.ttf.gz'] = gz(source)
        check(gzip.decompress(files[f'{n:02d}.ttf.gz']) == source, 'font bytes')
    manifest = {'version': 1, 'files': []}
    for name, content in files.items():
        open(os.path.join(args.out, name), 'wb').write(content)
        manifest['files'].append({'name': name, 'bytes': len(content),
                                  'sha256': hashlib.sha256(content).hexdigest()})
    json.dump(manifest, open(os.path.join(args.out, 'manifest.json'), 'w'), indent=1)

    build_audio(args.audio, os.path.join(args.out, 'audio'))

    print(f'{len(keys)} ayahs, {len(lines)} lines, {len(sequence)} glyphs, '
          f'{sum(map(len, files.values())) / 1e6:.1f} MB')
    inside = [p + 1 for p, w in enumerate(page_starts) if w not in {0, *ayah_start}]
    print(f'{len(inside)} pages start inside an ayah: {inside[:8]}')


if __name__ == '__main__':
    main()
