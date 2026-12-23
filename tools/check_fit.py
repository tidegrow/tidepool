#!/usr/bin/env python3
"""Assembly check: quads vs the modelled bucket rim and each other, lid and
grid inside the quad, and a quad lifting straight out past its wave-side
neighbour.

    python3 tools/check_fit.py [5L|10L]

NOTE: LLM-generated, space indented until audited.
"""
import os
import subprocess
import sys
import tempfile

import trimesh

HERE = os.path.dirname(os.path.abspath(__file__))
SCAD = os.path.join(HERE, "..", "3d", "export.scad")


def export(tmp, bucket, item, **kw):
    name = item + "".join(f"_{k}{v}" for k, v in kw.items())
    out = os.path.join(tmp, name + ".stl")
    defs = ["-D", f'bucket="{bucket}"', "-D", f'item="{item}"']
    for k, v in kw.items():
        defs += ["-D", f"{k}={v}"]
    subprocess.run(["openscad", "-q", "-o", out, *defs, SCAD], check=True)
    return trimesh.load(out)


def overlap(a, b):
    i = a.intersection(b)
    return 0.0 if i.is_empty else abs(i.volume)


def main(bucket="5L"):
    ok = True
    with tempfile.TemporaryDirectory() as tmp:
        quads = [export(tmp, bucket, "quad", q=q) for q in range(4)]
        cup = export(tmp, bucket, "bucket")
        lid = export(tmp, bucket, "lid", q=0)
        # the grids rest on their ledge: test just above contact
        grid = export(tmp, bucket, "grid", q=0, lift=0.05)
        grid_jet = export(tmp, bucket, "grid_jet", q=0, lift=0.05)
        flood = export(tmp, bucket, "flood_fixture", q=0)
        drain = export(tmp, bucket, "drain_fixture", q=0)
        nut = export(tmp, bucket, "fixture_nut", q=0)
        print(f"Tidepool {bucket}")
        rows = [(f"quad {q} vs quad {(q + 1) % 4}", overlap(quads[q], quads[(q + 1) % 4])) for q in range(4)]
        rows += [(f"quad {q} vs bucket", overlap(quads[q], cup)) for q in range(4)]
        rows += [("lid vs quad 0", overlap(lid, quads[0])), ("grid vs quad 0", overlap(grid, quads[0])),
                 ("jet grid vs quad 0", overlap(grid_jet, quads[0])),
                 ("jet grid vs flood", overlap(grid_jet, flood)),
                 ("grid vs drain", overlap(grid, drain)),
                 ("grid vs flood", overlap(grid, flood)),
                 ("flood vs quad 0", overlap(flood, quads[0])),
                 ("drain vs quad 0", overlap(drain, quads[0])),
                 ("nut vs flood thread", overlap(nut, flood)),
                 ("nut vs drain thread", overlap(nut, drain))]
        for name, v in rows:
            bad = v > 1
            ok &= not bad
            print(f"  {name:22} {v:8.1f} mm3   {'OVERLAP' if bad else 'ok'}")
        # everything that drops into a quad must also get there: past the lid
        # ledge, the overflow pipe and the cable housing
        for item in ("grid", "grid_jet", "lid"):
            m = export(tmp, bucket, item, q=0, lift=0.05)
            worst = 0.0
            for dz in range(0, 45):
                up = m.copy()
                up.apply_translation([0, 0, dz])
                worst = max(worst, overlap(up, quads[0]))
            ok &= worst <= 1
            print(f"  {item + ' dropping in':22} {worst:8.1f} mm3   {'BLOCKED' if worst > 1 else 'ok'}")
        worst = 0.0
        for dz in (2, 6, 12, 20, 30, 45, 60):
            lifted = export(tmp, bucket, "quad", q=0, lift=dz)
            worst = max(worst, overlap(lifted, quads[3]), overlap(lifted, cup))
        free = worst <= 1
        ok &= free
        print(f"  lift quad 0 straight out: {'free' if free else f'BLOCKED ({worst:.0f} mm3)'}")
    sys.exit(0 if ok else 1)


if __name__ == "__main__":
    main(*sys.argv[1:])
