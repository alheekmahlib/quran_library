"""Converts Mushaf pages of quran-ws/quran-svg into compact page files.

Coordinates are kept exactly as they are in the SVG (integers of 1/1000 unit).
Only the notation changes: every curve and point stays. Used by build_drawn.py.

Page (gzip): 'QPG1', u32 header length, JSON header, drawing commands (one
byte each), coordinates (zigzag varints, differences from the last point).
Header: box, rows [[top, height]], ayahs [[surah, ayah, outlines]],
paths [[commands, coordinate bytes, even-odd]] and
draws [[row, path, [sx, sy, tx, ty], kind, ayah]] with kind 0 for writing,
1 for the ornament of an ayah number and 2 for the number inside it.
"""
import collections
import gzip
import json
import re
import struct
from decimal import Decimal

ARGS = {'m': 2, 'l': 2, 'h': 1, 'v': 1, 'c': 6, 's': 4, 'q': 4, 'z': 0}
COMMANDS = 'MLCQZ'


def units(text):
    value = Decimal(text) * 1000
    if value != int(value):
        raise ValueError(f'more than 3 decimals: {text}')
    return int(value)


def parse(d):
    """Path data -> list of subpaths, each a list of (command, x, y, ...)."""
    tokens = re.findall(r'[a-df-zA-DF-Z]|[-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?', d)
    if re.sub(r'[\s,]', '', d) != ''.join(tokens):
        raise ValueError('unknown path data')
    subpaths, i, op, control = [], 0, None, None
    x = y = start_x = start_y = 0
    while i < len(tokens):
        if tokens[i].isalpha():
            op = tokens[i]
            i += 1
        kind, relative = op.lower(), op.islower()
        n = ARGS[kind]
        a = [units(t) for t in tokens[i:i + n]]
        i += n
        if kind == 'z':
            subpaths[-1].append(('Z',))
            x, y, control = start_x, start_y, None
            continue
        if kind == 'h':
            a, kind = [a[0] + (x if relative else 0), y], 'l'
        elif kind == 'v':
            a, kind = [x, a[0] + (y if relative else 0)], 'l'
        elif relative:
            a = [v + (y if k % 2 else x) for k, v in enumerate(a)]
        if kind == 'm':
            subpaths.append([('M', *a)])
            x, y = start_x, start_y = a
            op, control = 'l' if relative else 'L', None
            continue
        if subpaths[-1][-1][0] == 'Z':
            subpaths.append([('M', x, y)])
        if kind == 's':
            first = (2 * x - control[0], 2 * y - control[1]) if control else (x, y)
            a, kind = [*first, *a], 'c'
        control = (a[2], a[3]) if kind == 'c' else None
        subpaths[-1].append((kind.upper(), *a))
        x, y = a[-2:]
    return subpaths


def box(subpath):
    xs = [v for c in subpath for v in c[1::2]]
    ys = [v for c in subpath for v in c[2::2]]
    return min(xs), min(ys), max(xs), max(ys)


def groups(subpaths):
    """Subpaths whose boxes touch stay together (a letter and its counter)."""
    boxes, parent, active = [box(s) for s in subpaths], list(range(len(subpaths))), []

    def root(i):
        while parent[i] != i:
            parent[i] = parent[parent[i]]
            i = parent[i]
        return i

    for i in sorted(parent, key=lambda i: boxes[i][0]):
        active = [j for j in active if boxes[j][2] >= boxes[i][0]]
        for j in active:
            if boxes[j][1] <= boxes[i][3] and boxes[i][1] <= boxes[j][3]:
                parent[root(i)] = root(j)
        active.append(i)
    result = collections.defaultdict(list)
    for i in range(len(subpaths)):
        result[root(i)].append(i)
    return [(g, min(boxes[i][1] for i in g), max(boxes[i][3] for i in g))
            for g in result.values()]


def encode(subpaths):
    ops, coords, x, y = bytearray(), bytearray(), 0, 0

    def number(v):
        v = v << 1 if v >= 0 else (-v << 1) - 1
        while v > 127:
            coords.append(v & 127 | 128)
            v >>= 7
        coords.append(v)

    for command in (c for s in subpaths for c in s):
        ops.append(COMMANDS.index(command[0]))
        for k in range(1, len(command), 2):
            number(command[k] - x)
            number(command[k + 1] - y)
            x, y = command[k], command[k + 1]
    return ops, coords


def decode(data):
    """Page file -> its subpaths, as [parse] returns them. For checking."""
    data = gzip.decompress(data)
    size = struct.unpack('<I', data[4:8])[0]
    header = json.loads(data[8:8 + size])
    at = 8 + size
    commands = []
    for count, _, _ in header['paths']:
        commands.append(data[at:at + count])
        at += count
    paths = []
    for ops in commands:
        x = y = 0
        subpaths = []
        for op in ops:
            values = []
            for k in range(ARGS[COMMANDS[op].lower()]):
                value = shift = 0
                while True:
                    byte, at = data[at], at + 1
                    value |= (byte & 127) << shift
                    shift += 7
                    if byte < 128:
                        break
                value = -((value + 1) >> 1) if value & 1 else value >> 1
                if k % 2:
                    y = value = y + value
                else:
                    x = value = x + value
                values.append(value)
            if op == 0:
                subpaths.append([])
            subpaths[-1].append((COMMANDS[op], *values))
        paths.append(subpaths)
    if at != len(data):
        raise ValueError('damaged page')
    return [s for d in header['draws'] for s in paths[d[1]]]


def multiply(m, n):
    a, b, c, d, e, f = m
    g, h, i, j, k, l = n
    return (a * g + c * h, b * g + d * h, a * i + c * j, b * i + d * j,
            a * k + c * l + e, b * k + d * l + f)


def transform(text):
    result = (1, 0, 0, 1, 0, 0)
    for name, args in re.findall(r'(\w+)\(([^)]*)\)', text or ''):
        v = [float(t) for t in re.split(r'[\s,]+', args.strip())]
        result = multiply(result, {
            'matrix': lambda: tuple(v),
            'translate': lambda: (1, 0, 0, 1, v[0], v[1]),
            'scale': lambda: (v[0], 0, 0, v[-1], 0, 0),
        }[name]())
    return result


def rects(polygon):
    """Ayah area -> rectangles, or one outline (pages 1-2)."""
    parts = polygon.split('Z') if 'M' in polygon else [polygon]
    outlines = [[float(n) for n in re.findall(r'-?\d+(?:\.\d+)?', p)] for p in parts]
    return [o for o in outlines if o]


def inside(outlines, x, y):
    result = False
    for o in outlines:
        points = list(zip(o[::2], o[1::2]))
        for (x1, y1), (x2, y2) in zip(points, points[1:] + points[:1]):
            if (y1 > y) != (y2 > y) and x < (x2 - x1) * (y - y1) / (y2 - y1) + x1:
                result = not result
    return result


def read(svg):
    """SVG -> [(d, matrix, even_odd, kind, mark number)] in drawing order."""
    found, marks = [], -1
    # The colours of the classes do not matter, only how they fill.
    if re.search(r'\.st1\{[^}]*evenodd', svg):
        raise ValueError('unexpected style')
    svg = re.sub(r'<style.*?</style>', '', svg, flags=re.S)
    stack = [((1, 0, 0, 1, 0, 0), 0)]
    for close, tag, attrs in re.findall(r'<(/?)(\w+)([^>]*)>', svg):
        if tag == 'g' and attrs.endswith('/'):
            continue  # an empty group
        if tag == 'g':
            if close:
                stack.pop()
                continue
            matrix, kind = stack[-1]
            name = re.search(r'\bclass="([^"]*)"', attrs)
            name = name and name[1]
            if name == 'ayah-mark':
                marks, kind = marks + 1, 2
            elif name == 'ayah-mark-ornament':
                kind = 1
            t = re.search(r'\btransform="([^"]*)"', attrs)
            stack.append((multiply(matrix, transform(t and t[1])), kind))
        elif tag == 'path' and 'ayahPolygon' not in attrs:
            matrix, kind = stack[-1]
            if 'transform' in attrs or matrix[1] or matrix[2]:
                raise ValueError('unexpected transform')
            found.append((re.search(r'\sd="([^"]*)"', attrs)[1], matrix,
                          'fill-rule="evenodd"' in attrs, kind, marks))
        elif tag not in ('svg', 'xml', 'path'):
            raise ValueError(f'unknown element: {tag}')
    return found


class Page:
    """A page split into pieces that touch, each with its place on the page."""

    def __init__(self, svg, ayahs):
        self.box = [float(v) for v in
                    re.search(r'viewBox="([^"]*)"', svg)[1].split()]
        self.ayahs = [[a['surahNumber'], a['ayahNumber'], rects(a['polygon'])]
                      for a in ayahs]
        self.writing, self.marks = [], {}
        for d, m, even_odd, kind, mark in read(svg):
            if kind:
                self.marks.setdefault(mark, []).append((d, m, even_odd, kind))
                continue
            subpaths = parse(d)
            for group, top, bottom in groups(subpaths):
                xs = [v for i in group for v in box(subpaths[i])[::2]]
                self.writing.append({
                    'd': d, 'm': m, 'even_odd': even_odd,
                    'subpaths': [(i, subpaths[i]) for i in sorted(group)],
                    'x': m[0] * (min(xs) + max(xs)) / 2000 + m[4],
                    'y': m[3] * (top + bottom) / 2000 + m[5],
                })
        self.mark_places = []  # (x, y, ayah index)
        for drawings in self.marks.values():
            (d, m, _, _), = [x for x in drawings if x[3] == 1]
            b = box([c for s in parse(d) for c in s])
            x = m[0] * (b[0] + b[2]) / 2000 + m[4]
            y = m[3] * (b[1] + b[3]) / 2000 + m[5]
            owners = [i for i, a in enumerate(self.ayahs) if inside(a[2], x, y)]
            if len(owners) != 1:
                raise ValueError(f'ayah mark inside {len(owners)} ayahs')
            self.mark_places.append((x, y, owners[0]))

    def encode(self, rows, crop):
        """[rows] is [[top, height]]; every piece of writing has its 'row'."""
        paths, draws, seen = [], [], {}

        def draw(row, key, subpaths, m, even_odd, kind, ayah):
            if key not in seen:
                seen[key] = len(paths)
                paths.append((even_odd, *encode(subpaths)))
            draws.append([row, seen[key], [m[0], m[3], m[4], m[5]], kind, ayah])

        collected = collections.defaultdict(list)
        for piece in self.writing:
            collected[piece['row'], piece['d'], piece['m'],
                      piece['even_odd']] += piece['subpaths']
        for (row, d, m, even_odd), subpaths in sorted(
                collected.items(), key=lambda p: p[0][0]):
            draw(row, (row, d), [s for _, s in sorted(subpaths, key=lambda s: s[0])],
                 m, even_odd, 0, -1)
        for (_, y, ayah), drawings in zip(self.mark_places, self.marks.values()):
            row = min(range(len(rows)),
                      key=lambda r: abs(rows[r][0] + rows[r][1] / 2 - y))
            for d, m, even_odd, kind in drawings:
                # The ornament is the same drawing every time.
                draw(row, d, parse(d), m, even_odd, kind, ayah)
        header = json.dumps({
            'box': crop, 'rows': rows, 'ayahs': self.ayahs,
            'paths': [[len(p[1]), len(p[2]), int(p[0])] for p in paths],
            'draws': draws,
        }, separators=(',', ':')).encode()
        body = (b'QPG1' + struct.pack('<I', len(header)) + header
                + b''.join(p[1] for p in paths) + b''.join(p[2] for p in paths))
        return gzip.compress(body, 9, mtime=0)
