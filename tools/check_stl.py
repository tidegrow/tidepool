#!/usr/bin/env python3
"""Check the STLs: fits the printer bed, watertight mesh, rests on z = 0.

NOTE: LLM-generated, space indented until audited.
"""
import sys
import trimesh

BED = (180.0, 180.0, 180.0)   # Prusa Mini
MARGIN = 3.0                  # brim / skirt allowance per side


def main(paths):
    ok = True
    print(f"{'part':28} {'x':>7} {'y':>7} {'z':>6}  {'cm3':>6}  bed  mesh")
    for p in paths:
        m = trimesh.load(p)
        lo, hi = m.bounds
        ext = hi - lo
        fits_xy = all(e + 2 * MARGIN <= b for e, b in zip(ext[:2], BED[:2]))
        # a quadrant can also be rotated 45 deg on the bed; axis-aligned is enough here
        fits = fits_xy and ext[2] <= BED[2]
        on_bed = abs(lo[2]) < 0.05
        good = fits and m.is_watertight and on_bed
        ok &= good
        name = p.split("/")[-1]
        print(f"{name:28} {ext[0]:7.1f} {ext[1]:7.1f} {ext[2]:6.1f}  {m.volume / 1000:6.1f}  "
              f"{'ok ' if fits else 'NO '}  {'ok' if m.is_watertight else 'LEAKY'}"
              f"{'' if on_bed else '  (not on z=0)'}")
    sys.exit(0 if ok else 1)


if __name__ == "__main__":
    main(sys.argv[1:])
