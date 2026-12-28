#!/usr/bin/env python3
"""Finds where every ayah lies, in bytes, in a reciter's surah mp3 files.

usage: ayah_audio.py --timing DIR --base URL --path PATH --work DIR --out FILE

The ayah times of mp3quran.net (DIR/001.json .. 114.json) are only a start:
some fall a little after the first sound of the ayah. Around every start the
script downloads two seconds, decodes them and moves the start to the nearest
silence. A file with a variable bit rate has no fixed bytes per second, so it
is downloaded whole and its frames are counted.

Output: {"path": PATH, "surahs": [[file size, start 1, start 2, ..., end]]}.
An ayah runs to the start of the next one. A missing surah is an empty list.
Needs ffmpeg.
"""
import argparse
import array
import bisect
import collections
import concurrent.futures
import http.client
import json
import os
import re
import subprocess
import urllib.parse

# MPEG 1 and MPEG 2 layer III: bytes factor, sample rates, bit rates.
KINDS = {
    250: (144000, [44100, 48000, 32000],
          [0, 32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320]),
    242: (72000, [22050, 24000, 16000],
          [0, 8, 16, 24, 32, 40, 48, 56, 64, 80, 96, 112, 128, 144, 160]),
}
AROUND = 1000  # ms on each side of a start
BEFORE, AFTER = 20, 6  # frames in which a start may move to a silence


def frames(data, at=0):
    """(position, size) of the mp3 frames."""
    while at + 4 <= len(data):
        head = data[at:at + 4]
        kind = head[0] == 255 and KINDS.get(head[1] & 254)
        if kind and 0 < head[2] >> 4 < 15 and head[2] >> 2 & 3 < 3:
            factor, samples, rates = kind
            size = (factor * rates[head[2] >> 4] // samples[head[2] >> 2 & 3]
                    + (head[2] >> 1 & 1))
            following = data[at + size:at + size + 2]
            if at + size <= len(data) and (
                    len(following) < 2 or following[0] == 255 and following[1] & 224 == 224):
                yield at, size
                at += size
                continue
        at += 1


def loudness(mp3, samples):
    """One value for every frame; [samples] is 1152 times the frames a second."""
    pcm = subprocess.run(['ffmpeg', '-v', 'quiet', '-threads', '1', '-f', 'mp3',
                          '-i', '-', '-ac', '1', '-ar', str(samples), '-f', 's16le', '-'],
                         input=mp3, capture_output=True, check=True).stdout
    samples = array.array('h', pcm[:len(pcm) // 2 * 2])
    result = []
    for i in range(0, len(samples) - 1151, 1152):
        part = samples[i:i + 1152:4]
        result.append((sum(v * v for v in part) / len(part)) ** .5)
    return result


class Source:
    def __init__(self, url):
        u = urllib.parse.urlparse(url)
        self.path = u.path
        self.host = http.client.HTTPSConnection(u.netloc, timeout=30)

    def get(self, first, last):
        for _ in range(4):
            try:
                self.host.request('GET', self.path, headers={
                    'Range': f'bytes={first}-{last}', 'User-Agent': 'Mozilla/5.0'})
                response = self.host.getresponse()
                data = response.read()
                if response.status == 206:
                    self.size = int(response.headers['Content-Range'].split('/')[1])
                    return data
            except (http.client.HTTPException, OSError):
                pass
            self.host.close()
        raise RuntimeError(f'cannot read {self.path}')


def surah_starts(job):
    number, args = job
    if number in args.missing:
        return {'row': [], 'moved': 0, 'unsure': [], 'constant': True}
    cache = os.path.join(args.work, f'{number:03d}.json')
    if os.path.exists(cache):
        return json.load(open(cache))
    source = Source(f'{args.base}{args.path}{number:03d}.mp3')
    head = source.get(0, 199999)
    size = source.size
    tag = 10 + sum((head[6 + i] & 127) << 7 * (3 - i) for i in range(4))
    if head[:3] != b'ID3':
        tag = 0
    rows = [r for r in json.load(open(os.path.join(args.timing, f'{number:03d}.json')))
            if r['ayah']]
    right = {a: t for s, a, t in args.start if s == number}
    times = [right.get(r['ayah'], r['start_time']) for r in rows]
    end = right.get(rows[-1]['ayah'] + 1, rows[-1]['end_time'])
    # Ayahs that the timings join.
    times = sorted(times + [t for s, t in args.split if s == number])

    windows, whole, position = [], None, None
    found = collections.Counter(
        (head[a + 1] & 254, head[a + 2] >> 2 & 3, head[a + 2] >> 4)
        for a, _ in frames(head, tag))
    if not found:
        raise RuntimeError(f'surah {number}: no mp3 frames')
    kind, sampling, rate = found.most_common(1)[0][0]
    if sum(n for f, n in found.items() if f[:2] != (kind, sampling)) > 2:
        raise RuntimeError(f'surah {number}: unknown format {found}')
    factor, samples, rates = KINDS[kind]
    samples = samples[sampling]
    frame = factor * rates[rate] / samples
    # Some encoders leave out the padding byte that makes up the exact rate.
    sizes = [n for _, n in frames(head, tag)]
    if len(set(sizes)) == 1:
        frame = sizes[0]
    samples *= 1 if kind == 250 else 2
    frame_ms = 1152000 / samples
    per_ms = frame / frame_ms
    constant = (len(found) == 1 and b'Xing' not in head[tag:tag + 200]
                and abs(sum(sizes) / len(sizes) - frame) < .01)
    if constant:
        for t in times:
            first = tag + int(max(0, t - AROUND) * per_ms)
            last = min(size, first + int(2 * AROUND * per_ms)) - 1
            windows.append((first, source.get(first, last)))
        # A constant rate gives the same number of frames in every window.
        constant = all(abs(len(list(frames(d))) - len(d) / frame) < 3 for _, d in windows)
        # And the last ayah ends within the file.
        constant &= tag + end * per_ms < size + 1000 * per_ms
    if constant:
        position = lambda t: tag + int(t * per_ms)
    else:
        whole = b''.join(source.get(a, min(size, a + 8000000) - 1)
                         for a in range(0, size, 8000000))
        places = [a for a, _ in frames(whole, tag)]
        position = lambda t: places[min(int(t / frame_ms), len(places) - 1)]
        windows = [(position(max(0, t - AROUND)),
                    whole[position(max(0, t - AROUND)):position(t + AROUND)]) for t in times]

    mp3, spans, count = bytearray(), [], 0
    for t, (first, data) in zip(times, windows):
        kept = [(first + a, n) for a, n in frames(data)]
        start = bisect.bisect_left([a for a, _ in kept], position(t))
        spans.append((count, start, kept))
        count += len(kept)
        for a, n in kept:
            mp3 += data[a - first:a - first + n]
    loud = loudness(bytes(mp3), samples)
    if abs(len(loud) - count) > 3:
        raise RuntimeError(f'surah {number}: decoded {len(loud)} of {count} frames')
    ranked = sorted(loud)
    quiet = .08 * max(ranked[int(len(ranked) * .9)], ranked[int(len(ranked) * .99)] / 2)

    starts, moved, unsure = [], 0, []
    for ayah, (offset, start, kept) in enumerate(spans, 1):
        # The decoder is about one frame late.
        level = lambda k: loud[min(offset + k + 1, len(loud) - 1)]
        around = range(max(1, start - BEFORE), min(len(kept) - 1, start + AFTER))
        silent = [k for k in around if level(k) < quiet and level(k + 1) < quiet]
        if start < len(kept) and level(start) < quiet and level(start - 1) < quiet:
            best = start
        elif silent:
            best = min(silent, key=lambda k: abs(k - start))
        else:
            # Recited without a pause: the weakest sound beside the given time.
            best = min(range(max(1, start - AFTER), start + AFTER), key=level)
            unsure.append([number, ayah, round(level(best) / quiet * .08, 2)])
        moved += best != start
        starts.append(kept[best][0])
    if starts != sorted(set(starts)):
        raise RuntimeError(f'surah {number}: starts out of order')
    result = {'row': [size, *starts, min(size, position(end))], 'moved': moved,
              'unsure': unsure, 'constant': constant}
    json.dump(result, open(cache, 'w'))
    return result


def main():
    p = argparse.ArgumentParser(description=__doc__)
    for a in ('timing', 'base', 'path', 'work', 'out'):
        p.add_argument(f'--{a}', required=True)
    p.add_argument('--split', nargs='*', default=[], metavar='SURAH:MS',
                   type=lambda v: tuple(int(n) for n in v.split(':')),
                   help='the start of an ayah that the timings join to the one before')
    p.add_argument('--start', nargs='*', default=[], metavar='SURAH:AYAH:MS',
                   type=lambda v: tuple(int(n) for n in v.split(':')),
                   help='the right start of an ayah whose timing is wrong; '
                        'the one after the last ayah is the end')
    p.add_argument('--missing', nargs='*', default=[], type=int, metavar='SURAH',
                   help='surahs that the reciter has no file for')
    args = p.parse_args()
    os.makedirs(args.work, exist_ok=True)
    with concurrent.futures.ThreadPoolExecutor(8) as pool:
        found = list(pool.map(surah_starts, [(n, args) for n in range(1, 115)]))
    json.dump({'path': args.path, 'surahs': [f['row'] for f in found]},
              open(args.out, 'w'), separators=(',', ':'))
    print(sum(max(0, len(f['row']) - 2) for f in found), 'ayahs,',
          sum(f['moved'] for f in found), 'starts moved to silence, variable rate:',
          [n + 1 for n, f in enumerate(found) if not f['constant']])
    print('no silence near:', [u for f in found for u in f['unsure']])


if __name__ == '__main__':
    main()
