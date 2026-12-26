#!/usr/bin/env python3
"""Builds the downloadable files of a riwayah whose pages are drawn.

Inputs (downloaded beforehand, see README.md in this folder):
  --riwayah qalun, shubah or douri
  --pages   folder with svg/001.svg .. 604.svg and json/001.json .. 604.json
            (mushafs/*/kfqc of quran-ws/quran-svg)
  --text    data/mushaf/*.json from quran-ws/quran-text
  --map     data/ayah-map.json from quran-ws/quran-text
  --font    data/fonts/Uthmanic*.ttf from quran-ws/quran-text
  --hafs    assets/jsons/quranV4.json.gz of this package
  --audio   the ayah positions in the recording, from ayah_audio.py

Output (--out): <riwayah>.json.gz, 01.ttf.gz (the font as it is, only gzipped),
pages01.bin .. pages51.bin with 12 drawn pages each, and manifest.json (a copy
of it ships in assets/jsons/<riwayah>_files.json).

The script stops if anything does not line up, so a finished run means every
check passed: among them that each printed line ends the same ayahs as the
same line of the text.
"""
import argparse
import bisect
import collections
import concurrent.futures
import gzip
import hashlib
import json
import os
import re
import struct
import sys

import svg_pages

PAGES = 604
PAGES_PER_FILE = 12
HEADER, BASMALA, AYAH = 0, 1, 2

# Name of the riwayah in the sources, its ayah count, and the top and the height
# of the seven lines on the two opening pages.
RIWAYAT = {
    'qalun': ('qalun', 6214, 6, 32),
    'shubah': ('shubah', 6236, 15.7, 29.6),
    'douri': ('duri', 6218, 18.8, 29.4),
}


def follow_print(text, ayah_map):
    """Two places where the printed Douri pages differ from the text's tables."""
    # 54:54: the third line of page 531 ends one word after the ayah before.
    lines = text['line_starts']
    words = [re.sub('[^ء-ي]', '', w) for w in text['words']]
    line = lines.index(68535)
    check(words[68532].startswith('جن'), 'line 4 of page 531')
    lines[line] = 68532
    # 67:9: the print counts the first 'nadhir' as the end of an ayah (as
    # Shayba does), so the surah has 31 ayahs.
    starts = text['ayah_starts']
    surah = text['surahs'][66]
    ninth = sum(s['ayah_count'] for s in text['surahs'][:66]) + 8
    split = next(w for w in range(starts[ninth], starts[ninth + 1])
                 if words[w].startswith('فكذبن'))
    starts.insert(ninth + 1, split)
    surah['ayah_count'] += 1
    check(surah['ayah_count'] == 31, 'ayahs of Al-Mulk')
    for a in ayah_map:
        t = a['duri']
        if t['surah'] == 67 and t['ayah'] >= 9:
            check('ayah_last' not in t, 'match of 67:9')
            t['ayah_last'] = t['ayah'] + 1
            if t['ayah'] > 9:
                t['ayah'] += 1


def check(ok, message):
    if not ok:
        sys.exit(f'FAILED: {message}')


def gz(data):
    return gzip.compress(data, 9, mtime=0)


def middle_of_gap(values, near, reach=14):
    """The middle of the widest empty strip around [near]."""
    around = [near - reach, *sorted(v for v in values if abs(v - near) < reach),
              near + reach]
    gap, middle = max((b - a, (a + b) / 2) for a, b in zip(around, around[1:]))
    check(gap > 10, f'surah title too close to the text ({gap:.1f})')
    return middle


def build_page(job):
    folder, number, kinds, ends, opening = job
    svg = open(os.path.join(folder, 'svg', f'{number:03d}.svg')).read()
    ayahs = json.load(open(os.path.join(folder, 'json', f'{number:03d}.json')))
    page = svg_pages.Page(svg, ayahs)
    x, y, width, height = page.box
    if number > 2:
        rows = [[y + i * height / 15, height / 15] for i in range(15)]
        crop = page.box
    else:
        # The title of the opening pages is far above, where the print has its
        # frame. The app shows it right above the seven lines.
        top, pitch = opening
        rows = [[top - 40, 40]] + [[round(top + i * pitch, 2), pitch] for i in range(7)]
        crop = [-12, top - 40, 260, round(40 + 7 * pitch, 2)]
    tops = [r[0] for r in rows]
    middles = [w['y'] for w in page.writing]
    if number > 2:
        for i, kind in enumerate(kinds):
            if kind != HEADER:
                continue
            for edge in (i, i + 1):
                if 0 < edge < len(rows):
                    tops[edge] = middle_of_gap(middles, tops[edge])
    for w in page.writing:
        w['row'] = max(0, bisect.bisect_right(tops, w['y']) - 1)
    check({w['row'] for w in page.writing} == set(range(len(kinds))),
          f'lines of page {number}')

    # Only the title is on its line: the app shows its own title there.
    centre = x + width / 2 if number > 2 else 118
    for w in page.writing:
        if kinds[w['row']] == HEADER:
            check(abs(w['x'] - centre) < 75, f'title line of page {number}: {w["x"]}')

    # The ayahs that end on each line, in reading order, against the text.
    printed = collections.defaultdict(list)
    for mx, my, ayah in page.mark_places:
        row = min(range(len(rows)),
                  key=lambda r: abs(rows[r][0] + rows[r][1] / 2 - my))
        printed[row].append((-mx, tuple(page.ayahs[ayah][:2])))
    printed = {r: [a for _, a in sorted(v)] for r, v in printed.items()}
    check(printed == ends, f'ayah numbers of page {number}: {printed} {ends}')
    data = page.encode(rows, crop)

    # Read the file back: the drawing must be the original one, point by point.
    original = collections.Counter(
        tuple(s) for d, *_ in svg_pages.read(svg) for s in map(tuple, svg_pages.parse(d)))
    copy = collections.Counter(tuple(s) for s in svg_pages.decode(data))
    check(original == copy, f'drawing of page {number}')
    return number, data


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--riwayah', choices=RIWAYAT, required=True)
    for a in ('pages', 'text', 'map', 'font', 'hafs', 'audio', 'out'):
        p.add_argument(f'--{a}', required=True)
    p.add_argument('--jobs', type=int, default=4)
    args = p.parse_args()
    source, count, *opening = RIWAYAT[args.riwayah]

    text = json.load(open(args.text))
    ayah_map = json.load(open(args.map))['ayahs']
    hafs = json.load(gzip.open(args.hafs))['data']['surahs']
    if args.riwayah == 'douri':
        follow_print(text, ayah_map)
    words, total = text['words'], len(text['words'])
    ayah_start = text['ayah_starts']
    ayah_end = ayah_start[1:] + [total]
    keys = [(s['number'], a + 1) for s in text['surahs']
            for a in range(s['ayah_count'])]
    check(len(keys) == len(ayah_start) == count, 'ayah count')
    key_of_end = {b - 1: k for k, b in zip(keys, ayah_end)}

    # 1. Lines and pages.
    page_starts, line_starts = text['page_starts'], text['line_starts']
    check(len(page_starts) == PAGES, 'page count')
    page_of = lambda w: bisect.bisect_right(page_starts, w)
    surah_of_start = {s: n + 1 for n, s in enumerate(text['surah_starts'])}
    word_id, number_id, next_id = {}, {}, 1
    for a, b in zip(ayah_start, ayah_end):
        for w in range(a, b):
            word_id[w], next_id = next_id, next_id + 1
        number_id[b - 1], next_id = next_id, next_id + 1

    lines, kinds = [], collections.defaultdict(list)
    ends = collections.defaultdict(dict)
    for a, b in zip(line_starts, line_starts[1:] + [total]):
        page = page_of(a)

        def add(kind, *row):
            kinds[page].append(kind)
            lines.append([page, len(kinds[page]), kind, *row])

        surah = surah_of_start.get(a)
        if surah:
            add(HEADER, surah, 0, 0, 0)
            if surah == 1 and ayah_start[0]:  # the basmala is not an ayah
                check(b == ayah_start[0], 'basmala of Al-Fatihah')
                add(BASMALA, 1, 0, 0, 0)
                continue
            if surah > 1 and text['surahs'][surah - 1]['has_basmalah']:
                add(BASMALA, surah, 0, 0, 0)
        add(AYAH, 0, word_id[a], number_id.get(b - 1, word_id[b - 1]), int(page < 3))
        ended = [key_of_end[w] for w in range(a, b) if w in key_of_end]
        if ended:
            ends[page][len(kinds[page]) - 1] = ended
    check({len(kinds[p]) for p in range(3, PAGES + 1)} == {15}, 'fifteen lines a page')
    check(len(kinds[1]) == len(kinds[2]) == 8, 'the two opening pages')

    # 2. The drawn pages.
    jobs = [(args.pages, n, kinds[n], ends[n], opening) for n in range(1, PAGES + 1)]
    with concurrent.futures.ProcessPoolExecutor(args.jobs) as pool:
        drawn = dict(pool.map(build_page, jobs, chunksize=8))

    # 3. Text, with its marks, and the matching ayahs of Hafs.
    before, after = collections.defaultdict(str), collections.defaultdict(str)
    sajdahs, divisions = set(), set()
    for w, kind, *_ in text['marks']:
        mark = text['mark_types'][kind]
        if mark['side'] == 'before':
            before[w] += mark['sign'] + ' '
        else:
            after[w] += mark['sign']
        if mark['kind'] == 'sajdah':
            sajdahs.add(w)
        if mark['kind'] == 'division':
            divisions.add(w)
    check(not any(re.search(r'\s', w) for w in words), 'spaces inside words')
    hafs_uq, hafs_plain = {}, {}
    for s in hafs:
        for a in s['ayahs']:
            hafs_uq[s['number'], a['numberInSurah']] = a['number']
            hafs_plain[a['number']] = a['aya_text_emlaey']
    matches = {k: [] for k in keys}
    for a in ayah_map:
        t = a[source]
        for n in range(t['ayah'], t.get('ayah_last', t['ayah']) + 1):
            if n:
                matches[t['surah'], n].append(hafs_uq[a['surah'], a['ayah']])
    check(all(matches.values()), 'ayahs without a Hafs match')

    hizb = text['hizb_starts']
    # A quarter of a hizb is written as its second eighth where the print has no
    # eighths.
    eighths = 'thumn_starts' in text
    parts = text['thumn_starts' if eighths else 'rubu_al_hizb_starts']
    thumn = lambda w: bisect.bisect_right(parts, w) * (1 if eighths else 2)
    juz = hizb[::2]  # as printed, see layers.derived.divisions of the source
    check((len(juz), len(parts)) == (30, 480 if eighths else 240), 'juz and thumn counts')
    surahs = [[] for _ in range(114)]
    for k, a, b in zip(keys, ayah_start, ayah_end):
        m = matches[k]
        check(m == list(range(m[0], m[-1] + 1)), f'match of {k}')
        surahs[k[0] - 1].append([
            ' '.join(before[w] + words[w] + after[w] for w in range(a, b)),
            ' '.join(hafs_plain[n] for n in m),
            page_of(a), bisect.bisect_right(juz, a), thumn(a),
            int(any(w in sajdahs for w in range(a, b))), m[0], m[-1],
        ])

    # 4. Where every ayah starts in the surah recordings, in bytes.
    audio = json.load(open(args.audio))
    check([len(x) - 2 for x in audio['surahs']]
          == [x['ayah_count'] for x in text['surahs']], 'ayahs of the recording')
    check(all(x[1:] == sorted(set(x[1:])) and x[-1] <= x[0]
              for x in audio['surahs']), 'positions in the recording')

    data = {
        'version': 1,
        'riwayah': args.riwayah,
        'basmala': ' '.join(words[:4]),
        'names': [[s['name'], s['englishName'], s['revelationType']] for s in hafs],
        'fontStartPages': [1],
        'pagesPerFile': PAGES_PER_FILE,
        'surahs': surahs,
        'lines': lines,
        'ayahAudio': {audio['path'].rstrip('/'): audio['surahs']},
    }
    font = open(args.font, 'rb').read()
    check(hashlib.sha256(font).hexdigest() == text['font']['sha256'], 'font file')
    os.makedirs(args.out, exist_ok=True)
    files = {f'{args.riwayah}.json.gz': gz(json.dumps(
        data, ensure_ascii=False, separators=(',', ':')).encode()),
        '01.ttf.gz': gz(font)}
    for i, first in enumerate(range(1, PAGES + 1, PAGES_PER_FILE)):
        pages = [drawn[n] for n in range(first, min(first + PAGES_PER_FILE, PAGES + 1))]
        # Sizes of the pages (u32 each, 0 after the last page), then the pages.
        sizes = [len(x) for x in pages] + [0] * (PAGES_PER_FILE - len(pages))
        files[f'pages{i + 1:02d}.bin'] = (
            struct.pack(f'<{PAGES_PER_FILE}I', *sizes) + b''.join(pages))
    manifest = {'version': 1, 'files': []}
    for name, content in files.items():
        open(os.path.join(args.out, name), 'wb').write(content)
        manifest['files'].append({'name': name, 'bytes': len(content),
                                  'sha256': hashlib.sha256(content).hexdigest()})
    json.dump(manifest, open(os.path.join(args.out, 'manifest.json'), 'w'), indent=1)
    print(f'{len(keys)} ayahs, {len(lines)} lines, {len(drawn)} pages, '
          f'{len(files)} files, {sum(map(len, files.values())) / 1e6:.1f} MB')


if __name__ == '__main__':
    main()
