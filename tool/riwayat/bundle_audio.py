#!/usr/bin/env python3
"""Packs outputs of ayah_audio.py into the file that ships with the library.

usage: bundle_audio.py assets/jsons/<riwayah>_ayah_audio.json.gz FILE [FILE ...]
"""
import gzip
import json
import sys

target, *files = sys.argv[1:]
reciters = {}
for name in files:
    found = json.load(open(name))
    reciters[found['path'].rstrip('/')] = found['surahs']
data = json.dumps(reciters, separators=(',', ':')).encode()
with open(target, 'wb') as f:
    f.write(gzip.compress(data, 9, mtime=0))
print(target, len(reciters), 'reciters')
