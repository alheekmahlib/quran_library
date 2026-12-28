#!/usr/bin/env python3
"""Finds ayah starts that are wrong in the timings, and corrects them.

usage: check_audio.py [--fix] [--only PATH ...] RIWAYAH ...

Where an ayah is unusually short and the one beside it unusually long compared
to the other reciters, the start between them may be wrong. The two ayahs are
then aligned with two other recordings of the riwayah (MFCC and DTW). The start
is wrong when both alignments agree on another place that also gives both ayahs
a usual length. It moves to the pause there, or to the weakest sound. A repeated
ayah is long without making another one short, so it stays as it is.

Reads test/fixtures/<riwayah>.json.gz and assets/jsons/<riwayah>_ayah_audio.json.gz
and with --fix writes the second one. Needs ffmpeg and numpy.
"""
import argparse
import bisect
import concurrent.futures
import gzip
import json
import math
import os
import statistics
import subprocess

os.environ.setdefault('VECLIB_MAXIMUM_THREADS', '1')
import numpy as np  # noqa: E402

import ayah_audio  # noqa: E402

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
BASE = 'https://cdn.mp3quran.net/audio/'
STEP = .02  # seconds of one feature row


def bundle(riwayah):
    return os.path.join(ROOT, 'assets', 'jsons', f'{riwayah}_ayah_audio.json.gz')


def load(riwayah):
    with gzip.open(os.path.join(ROOT, 'test', 'fixtures', f'{riwayah}.json.gz')) as f:
        found = json.load(f).get('ayahAudio') or {}
    with gzip.open(bundle(riwayah)) as f:
        return {**found, **json.load(f)}


def lengths(row):
    return [b - a for a, b in zip(row[1:], row[2:])]


def ratios(audio, path, surah):
    """The length of every ayah beside the usual one, 1 when it is the same."""
    own = lengths(audio[path][surah])
    others = []
    for p, rows in audio.items():
        if p != path and rows[surah]:
            other = lengths(rows[surah])
            scale = statistics.median(a / b for a, b in zip(own, other))
            others.append([a / b / scale for a, b in zip(own, other)])
    return [statistics.median(v) for v in zip(*others)] if others else [1] * len(own)


def candidates(audio, path):
    for surah, row in enumerate(audio[path]):
        r = ratios(audio, path, surah) if row else []
        for a in range(1, len(r)):
            before, after = math.log(r[a - 1]), math.log(r[a])
            if (before * after < 0 and min(abs(before), abs(after)) > .12
                    and abs(before) + abs(after) > .4):
                yield path, surah, a, r[a - 1], r[a]


def features(mp3):
    pcm = subprocess.run(['ffmpeg', '-v', 'quiet', '-threads', '1', '-f', 'mp3', '-i', '-',
                          '-ac', '1', '-ar', '16000', '-f', 'f32le', '-'],
                         input=mp3, capture_output=True, check=True).stdout
    x = np.frombuffer(pcm, np.float32)
    with np.errstate(all='ignore'):
        windows = np.lib.stride_tricks.sliding_window_view(x, 400)[::int(16000 * STEP)]
        power = abs(np.fft.rfft(windows * np.hanning(400), 512)) ** 2
        mel = np.linspace(2595 * math.log10(1 + 100 / 700), 2595 * math.log10(1 + 7000 / 700), 28)
        edge = 700 * (10 ** (mel / 2595) - 1) / 16000 * 512
        k = np.arange(257)
        bank = np.array([np.clip(np.minimum((k - edge[i]) / (edge[i + 1] - edge[i]),
                                            (edge[i + 2] - k) / (edge[i + 2] - edge[i + 1])), 0, None)
                         for i in range(26)])
        logs = np.log(power @ bank.T + 1e-8)
        dct = np.cos(np.pi / 26 * (np.arange(26) + .5) * np.arange(1, 14)[:, None])
        c = logs @ dct.T
        c = (c - c.mean(0)) / (c.std(0) + 1e-6)
        return np.hstack([c, np.gradient(c, axis=0) * 3]), np.sqrt((windows ** 2).mean(1))


def align(x, y):
    """The row of [y] that matches every row of [x]."""
    n, m = len(x), len(y)
    with np.errstate(all='ignore'):
        cost = np.sqrt(np.maximum(0, (x ** 2).sum(1)[:, None] + (y ** 2).sum(1)[None] - 2 * x @ y.T))
    d = np.full((n + 1, m + 1), np.inf)
    d[0, 0] = 0
    for s in range(2, n + m + 1):
        i = np.arange(max(1, s - m), min(n, s - 1) + 1)
        j = s - i
        d[i, j] = cost[i - 1, j - 1] + np.minimum(np.minimum(d[i - 1, j], d[i, j - 1]), d[i - 1, j - 1])
    i, j, match = n, m, np.zeros(n, int)
    while i and j:
        match[i - 1] = j - 1
        k = np.argmin([d[i - 1, j - 1], d[i - 1, j], d[i, j - 1]])
        i, j = i - (k != 2), j - (k != 1)
    return match


def pair(path, row, surah, a):
    """Ayahs [a] and [a] + 1: features, loudness, frame positions and the start between."""
    first, middle, last = row[a:a + 3]
    data = ayah_audio.Source(f'{BASE}{path}/{surah + 1:03d}.mp3').get(first, last - 1)
    places = [p for p, _ in ayah_audio.frames(data)]
    x, loud = features(data)
    frame = len(x) * STEP / len(places)
    return x, loud, places, frame, bisect.bisect_left(places, middle - first) * frame


def check(job):
    (path, surah, a, before, after), rows, others = job
    row = rows[surah]
    x, loud, places, frame, start = pair(path, row, surah, a)
    expected = []
    for other, theirs in others:
        if not theirs[surah] or len(expected) == 2:
            continue
        y, _, _, _, middle = pair(other, theirs[surah], surah, a)
        if len(x) * len(y) > 3e7:
            return None
        expected.append(align(y, x)[min(int(middle / STEP), len(y) - 1)] * STEP)
    if len(expected) < 2 or abs(expected[0] - expected[1]) > 1.2:
        return None
    middle = sum(expected) / 2
    if abs(middle - start) < 1:
        return None
    # The pause that ends beside the expected start, or the weakest sound.
    quiet = loud < .12 * np.percentile(loud, 90)
    ends = [i for i in range(8, len(quiet)) if not quiet[i] and quiet[i - 8:i].all()
            and abs(i * STEP - middle) < 1.2]
    if ends:
        place = min(ends, key=lambda i: abs(i * STEP - middle)) * STEP - .08
    elif quiet[max(0, int(start / STEP) - 4):int(start / STEP) + 4].any():
        return None  # In a pause already, and no other pause is better.
    else:
        low, high = max(0, int((middle - .4) / STEP)), int((middle + .4) / STEP)
        smooth = np.convolve(loud, np.ones(3) / 3, 'same')
        place = (low + int(np.argmin(smooth[low:high]))) * STEP
    total = len(x) * STEP
    now_before, now_after = before * place / start, after * (total - place) / (total - start)
    # Still long: he repeats a part, and the other recordings cannot tell where.
    if min(now_before, now_after) <= 0 or max(now_before, now_after) > 1.35:
        return None
    spread = lambda *r: sum(abs(math.log(v)) for v in r)
    if spread(before, after) - spread(now_before, now_after) < .25:
        return None
    byte = row[a] + places[min(int(place / frame), len(places) - 1)]
    return (path, surah, a + 1, byte, round(place - start, 1), bool(ends),
            [round(v, 2) for v in (before, after, now_before, now_after)])


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('riwayah', nargs='+')
    p.add_argument('--fix', action='store_true')
    p.add_argument('--only', nargs='*')
    args = p.parse_args()
    for riwayah in args.riwayah:
        audio = load(riwayah)
        # Recitations with few doubts are the best to compare with.
        doubts = {path: list(candidates(audio, path)) for path in audio}
        order = sorted(audio, key=lambda path: len(doubts[path]))
        jobs = [(job, audio[path], [(o, audio[o]) for o in order if o != path])
                for path in order if not args.only or path in args.only
                for job in doubts[path]]
        print(riwayah, {path: len(d) for path, d in doubts.items()}, flush=True)
        with concurrent.futures.ProcessPoolExecutor(5) as pool:
            wrong = [w for w in pool.map(check, jobs, chunksize=2) if w]
        for path, surah, ayah, byte, moved, pause, r in wrong:
            print(f'{path} {surah + 1}:{ayah} {moved:+} s', 'pause' if pause else 'joined', r)
            audio[path][surah][ayah] = byte
        for path, rows in audio.items():
            assert all(row[1:] == sorted(set(row[1:])) for row in rows), path
        if args.fix and wrong:
            with gzip.open(bundle(riwayah)) as f:
                keep = set(json.load(f)) | {w[0] for w in wrong}
            data = json.dumps({k: v for k, v in audio.items() if k in keep},
                              separators=(',', ':')).encode()
            with open(bundle(riwayah), 'wb') as f:
                f.write(gzip.compress(data, 9, mtime=0))
        print(riwayah, len(wrong), 'starts', 'corrected' if args.fix else 'wrong', flush=True)


if __name__ == '__main__':
    main()
