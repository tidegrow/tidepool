#!/usr/bin/env python3
"""Rewrite OpenSCAD's ASCII STLs as binary, in place (about a fifth of the size).

    python3 tools/stl_bin.py stl/*.stl

NOTE: LLM-generated, space indented until audited.
"""
import re
import struct
import sys

for path in sys.argv[1:]:
    data = open(path, "rb").read()
    if not data.startswith(b"solid"):
        continue
    v = [tuple(map(float, m.split()[1:])) for m in re.findall(rb"vertex[^\n]*", data)]
    n = [tuple(map(float, m.split()[2:])) for m in re.findall(rb"facet normal[^\n]*", data)]
    with open(path, "wb") as f:
        f.write(b"Tidegrow Tidepool".ljust(80, b"\0") + struct.pack("<I", len(n)))
        for i, nn in enumerate(n):
            f.write(struct.pack("<12fH", *nn, *v[3 * i], *v[3 * i + 1], *v[3 * i + 2], 0))
