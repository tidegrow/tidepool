#!/usr/bin/env python3
"""Draw the animated "how it works" diagram from a simulated cycle.

    python3 tools/diagram.py            # renders/how_it_works.gif and .png

Needs ffmpeg, cairocffi and OpenSCAD. Water levels, flows and the overhead
view come from the model; the section is schematic (it unfolds two
neighbouring quads into one plane and moves the overflow pipes off the seam).

NOTE: LLM-generated, space indented until audited.
"""
import math
import os
import subprocess
import sys
import tempfile
from types import SimpleNamespace

import cairocffi as cairo

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "sim"))
import tidesim  # noqa: E402

OUT = os.path.join(HERE, "..", "renders")
W, H, FPS = 960, 600, 20
INK, SOFT = (.16, .19, .22), (.42, .46, .50)
BG, QUAD, BUCKET = (.965, .97, .972), (.27, .31, .35), (.62, .65, .68)
WATER, DEEP, FLOW = (.45, .73, .90), (.13, .47, .73), (.06, .36, .62)
ORANGE, GREEN, SOIL = (.88, .52, .16), (.36, .62, .27), (.47, .34, .24)

T_ON = 18.0
# (seconds of video, start and end of the simulated time shown)
PLAN = [(1.6, 0, 0), (2.4, 0, 3), (3.4, 3, 11), (3.0, 11, T_ON), (5.0, T_ON, 48), (1.6, 48, 48)]
STEPS = ["Between floods the quads are empty and the roots get air.",
         "The pump starts and fills one quad.",
         "Water crosses the weirs into the next quads. Any excess\nreturns to the bucket through the overflow pipes.",
         "All four quads are flooded.",
         "The pump stops. Every quad drains back into the bucket.",
         "Between floods the quads are empty and the roots get air."]


def simulate():
    P = tidesim.scad_params("5L")
    a = SimpleNamespace(pump_lph=400, pump_hmax=1.2, pump_q=0, drain=P["drain_d"], weep=P["weep_d"] - .4,
                        backflow=4.0, cd=.62, cw=.62, porosity=.92, fill=0)
    m = tidesim.Tidepool(P, a)
    a.fill = m.res_volume(m.floor_z - .030)
    m = tidesim.Tidepool(P, a)
    return P, m, m.run(T_ON, t_end=200, dt=.005, record=True)["rec"]


P, MODEL, REC = simulate()


def state(t):
    """quad depths and reservoir level in mm at simulated time t"""
    k = min(max(t / .1, 0), len(REC) - 1.001)
    i, f = int(k), k - int(k)
    return [1000 * (x + (y - x) * f) for x, y in zip(REC[i][1:], REC[i + 1][1:])]


# --- drawing -------------------------------------------------------------
S = 2.42                 # px per mm in the section
CX, Y0 = 312, 146        # seam, and height of the bucket's top edge
FLOOR = P["pool_z"] + P["floor_t"]
TOP = P["pool_z"] + P["pool_h"]
CREST, SAFE = P["z_crest"] + P["pool_z"], P["z_safe"] + P["pool_z"]
R_IN, TAN = P["r_in"], math.tan(math.radians(P["bucket_taper"]))
FIX, PIPE = 66, 25       # fixture and overflow pipe, mm from the seam


def X(x):
    return CX + x * S


def Y(z):
    return Y0 - z * S


def poly(c, pts, fill=None, line=None, w=1.0, close=True):
    c.new_path()
    for p in pts:
        c.line_to(*p)
    if close:
        c.close_path()
    if fill:
        c.set_source_rgba(*fill)
        c.fill_preserve() if line else c.fill()
    if line:
        c.set_source_rgba(*line)
        c.set_line_width(w)
        c.stroke()


def rect(c, x0, z0, x1, z1, col):
    poly(c, [(X(x0), Y(z0)), (X(x1), Y(z0)), (X(x1), Y(z1)), (X(x0), Y(z1))], col)


def text(c, x, y, s, size=15, col=INK, bold=False, align=0):
    c.select_font_face("DejaVu Sans", cairo.FONT_SLANT_NORMAL,
                       cairo.FONT_WEIGHT_BOLD if bold else cairo.FONT_WEIGHT_NORMAL)
    c.set_font_size(size)
    c.move_to(x - align * c.text_extents(s)[4], y)
    c.set_source_rgb(*col)
    c.show_text(s)


def flow(c, pts, clock, w=3.0, col=FLOW, speed=70):
    """moving dashes along a path, in px"""
    c.new_path()
    for p in pts:
        c.line_to(*p)
    c.set_source_rgb(*col)
    c.set_line_width(w)
    c.set_line_cap(cairo.LINE_CAP_ROUND)
    c.set_dash([8, 12], -speed * clock)
    c.stroke()
    c.set_dash([])
    c.set_line_cap(cairo.LINE_CAP_BUTT)


def arrow(c, x0, y0, x1, y1):
    a = math.atan2(y1 - y0, x1 - x0)
    c.set_source_rgb(*FLOW)
    c.set_line_width(3)
    c.move_to(x0, y0)
    c.line_to(x1 - 6 * math.cos(a), y1 - 6 * math.sin(a))
    c.stroke()
    poly(c, [(x1, y1)] + [(x1 - 11 * math.cos(a + s), y1 - 11 * math.sin(a + s)) for s in (.5, -.5)], (*FLOW, 1))


def plant(c, x, k):
    z = P["pool_z"] + 16.8
    c.save()
    c.set_source_rgb(.80, .74, .66)
    c.set_line_width(1.3)
    for d in (-5, 0, 5):                       # roots through the grid
        c.move_to(X(x + d), Y(z))
        c.curve_to(X(x + d * 1.5), Y(z - 5), X(x + d * .8), Y(z - 8), X(x + d * 1.6), Y(z - 12))
        c.stroke()
    c.restore()
    rect(c, x - 9, z, x + 9, z + 15, (*SOIL, 1))
    c.set_source_rgb(*GREEN)
    c.set_line_width(3)
    c.move_to(X(x), Y(z + 15))
    c.line_to(X(x), Y(z + 32 * k))
    c.stroke()
    for s, zz, ln in ((1, 21, 15), (-1, 23, 15), (1, 29, 12), (-1, 31, 12)):
        x0, y0, L = X(x), Y(z + zz * k), ln * S * k
        c.move_to(x0, y0)
        c.curve_to(x0 + s * L * .3, y0 - L * .6, x0 + s * L * .8, y0 - L * .6, x0 + s * L, y0 - L * .25)
        c.curve_to(x0 + s * L * .7, y0 + L * .1, x0 + s * L * .3, y0 + L * .1, x0, y0)
        c.fill()


def section(c, h, clock, pump):
    zr = h[4]
    # reservoir
    zb = -P["bucket_h"]
    r = lambda z: R_IN + z * TAN
    poly(c, [(X(-r(zr)), Y(zr)), (X(r(zr)), Y(zr)), (X(r(zb)), Y(zb)), (X(-r(zb)), Y(zb))], (*WATER, 1))
    # bucket
    poly(c, [(X(-r(0)), Y(0)), (X(-r(zb)), Y(zb)), (X(r(zb)), Y(zb)), (X(r(0)), Y(0))], None, (*BUCKET, 1), 6, False)
    for s in (-1, 1):
        rect(c, s * (r(-11) + 1), -11, s * (r(-11) + 7), -24, (*BUCKET, 1))
    # tube and pump
    c.set_source_rgb(.80, .84, .87)
    c.set_line_width(15)
    c.move_to(X(-FIX), Y(FLOOR - 14))
    c.line_to(X(-FIX), Y(zb + 26))
    c.stroke()
    rect(c, -FIX - 16, zb + 2, -FIX + 16, zb + 26, (*INK, 1))
    text(c, X(-FIX), Y(zb + 10.5), "pump", 14, (1, 1, 1), True, .5)
    if pump:
        flow(c, [(X(-FIX), Y(zb + 27)), (X(-FIX), Y(FLOOR + 2))], clock, 5, speed=130)
    for side, q in ((-1, 0), (1, 1)):
        d = h[q]
        if d > .15:                            # water in the quad
            z = FLOOR + d
            w = lambda zz: r(zz) - 2
            pts = [(X(side * .8), Y(FLOOR)), (X(side * .8), Y(z))]
            if z > 1.2:                        # up over the rim to the outer wall
                pts += [(X(side * 114.5), Y(z)), (X(side * 114.5), Y(-4)), (X(side * (R_IN + 1)), Y(1.2)),
                        (X(side * w(0)), Y(0))]
            else:
                pts += [(X(side * w(min(z, 0))), Y(z))]
            poly(c, pts + [(X(side * w(FLOOR)), Y(FLOOR))], (*WATER, 1))
        for k, x in enumerate((44, 90)):
            plant(c, side * x, (1, .86)[(k + (side > 0)) % 2])
        # grid
        c.set_source_rgb(*GREEN)
        c.set_line_width(4)
        c.set_dash([11, 5])
        c.move_to(X(side * 33), Y(P["pool_z"] + 15.8))
        c.line_to(X(side * 101), Y(P["pool_z"] + 15.8))
        c.stroke()
        c.set_dash([])
        # floor, wall over the rim, lip
        rect(c, side * .8, FLOOR - 1.6, side * r(FLOOR), FLOOR, (*QUAD, 1))
        c.set_line_join(cairo.LINE_JOIN_ROUND)
        poly(c, [(X(side * (r(FLOOR) - 1)), Y(FLOOR - .8)), (X(side * (R_IN - 1)), Y(-1)), (X(side * (R_IN + 1)), Y(1.2)),
                 (X(side * (R_IN + 8.5)), Y(-4))], None, (*QUAD, 1), 4, False)
        rect(c, side * 114, -24, side * 116.6, TOP, (*QUAD, 1))
        rect(c, side * .5, FLOOR - 1.6, side * 1.8, CREST, (*QUAD, 1))   # seam wall up to the weir
        # overflow pipe
        rect(c, side * PIPE - 6.5, FLOOR - 1.6, side * PIPE + 6.5, SAFE, (.86, .89, .91, 1))
        for e in (-7.5, 6):
            rect(c, side * PIPE + e, FLOOR - 1.6, side * PIPE + e + 1.5, SAFE, (*QUAD, 1))
        if d > SAFE - FLOOR + .3:
            for e in (-4.5, 4.5):
                x = X(side * PIPE + e)
                flow(c, [(x + e * 2.2, Y(FLOOR + d) + 1), (x, Y(SAFE) + 6), (x, Y(zr))], clock, 3, speed=150)
        # fixture
        fx = side * FIX
        rect(c, fx - 8, FLOOR - 9, fx + 8, FLOOR - 1.6, (*ORANGE, 1))
        rect(c, fx - 10, FLOOR + .2, fx + 10, FLOOR + 2, (*ORANGE, 1))
        for k in range(5):
            rect(c, fx - 9 + k * 4.2, FLOOR + 1, fx - 7.8 + k * 4.2, FLOOR + 8, (*ORANGE, 1))
        rect(c, fx - 9.5, FLOOR + 7.4, fx + 9.5, FLOOR + 9, (*ORANGE, 1))
        if side < 0:
            rect(c, fx - 4.2, FLOOR - 22, fx + 4.2, FLOOR - 9, (*ORANGE, 1))
            if pump:
                for s in (-1, 1):
                    flow(c, [(X(fx + s * 3), Y(FLOOR + 4.5)), (X(fx + s * 17), Y(FLOOR + 4.5))], clock, 4, speed=90)
            elif d > 2.8:
                flow(c, [(X(fx), Y(FLOOR - 24)), (X(fx), Y(zb + 27))], clock, 5, speed=80)
        elif d > 2.8:
            flow(c, [(X(fx), Y(FLOOR - 9)), (X(fx), Y(zr))], clock, 4, speed=150)
        for x in (51, 81):                     # weep holes
            rect(c, side * x - 1, FLOOR - 1.7, side * x + 1, FLOOR + .1, (*(WATER if d > .15 else BG), 1))
            if d > .4:
                flow(c, [(X(side * x), Y(FLOOR - 2)), (X(side * x), Y(zr))], clock, 2, speed=150)
    if FLOOR + h[0] > CREST + .5 and pump:      # over the weir
        z = CREST + 2.5
        flow(c, [(X(-9), Y(z)), (X(4), Y(z)), (X(10), Y(min(z, max(FLOOR + h[1], FLOOR + 1))))], clock, 4, speed=80)


def callouts(c):
    c.set_source_rgb(*SOFT)
    c.set_line_width(1.2)
    for x, z in ((0, CREST + 1), (-PIPE, SAFE + 1)):
        c.move_to(X(x), Y(z))
        c.line_to(X(x), 64)
        c.stroke()
    text(c, X(0) - 6, 56, "weir", 14, SOFT)
    text(c, X(-PIPE) + 18, 56, "overflow pipe", 14, SOFT, False, 1)
    text(c, X(14), Y(-P["bucket_h"] + 14), "bucket = reservoir", 15, DEEP, True, .33)


def overhead(c, h, clock, pump):
    cx, cy, s = 786, 208, 1.17
    text(c, cx, 40, "From above", 15, INK, True, .5)
    crest = CREST - FLOOR
    # quad k's angle, clockwise from the pump quad at the lower left
    ang = [90, 0, 270, 180]
    names = ["pump quad", "", "", ""]
    for q in range(4):
        c.save()
        c.translate(cx, cy)
        c.rotate(math.radians(ang[q]))
        c.scale(s, s)
        c.new_path()
        c.move_to(1.2, 1.2)
        c.arc(0, 0, 116.6, .0103, math.pi / 2 - .0103)
        c.close_path()
        c.set_source_rgb(*QUAD)
        c.fill()
        f = min(h[q] / 30, 1)
        c.move_to(2.6, 2.6)
        c.arc(0, 0, 113, .023, math.pi / 2 - .023)
        c.close_path()
        dry = (.86, .88, .89)
        if h[q] < .3:
            c.set_source_rgb(*dry)
        else:
            a = .35 + .65 * f
            c.set_source_rgb(*[u + (v - u) * a for u, v in zip(dry, (.27, .60, .84))])
        c.fill()
        rs = 1.4 + 9 - .6
        c.set_source_rgb(*QUAD)
        c.arc(rs, rs, 9, 0, 7)
        c.fill()
        c.set_source_rgb(*((.95, .96, .97) if h[q] < SAFE - FLOOR + .3 else FLOW))
        c.arc(rs, rs, 7.3, 0, 7)
        c.fill()
        k = R_IN / 2 * math.cos(math.pi / 4)
        c.set_source_rgb(*ORANGE)
        c.arc(k, k, 10, 0, 7)
        c.fill()
        c.set_source_rgb(*QUAD)
        for fr, an in ((.82, 45), (.6, 18), (.6, 72)):
            c.arc(fr * 102.7 * math.cos(math.radians(an)), fr * 102.7 * math.sin(math.radians(an)), 1.7, 0, 7)
            c.fill()
        rw = .55 * 104.6
        c.set_source_rgb(*WATER if h[q] > crest else (.95, .96, .97))   # weir on both seams
        for x, y, w2, h2 in ((rw - 10, -.2, 20, 3.2), (-.2, rw - 10, 3.2, 20)):
            c.rectangle(x, y, w2, h2)
            c.fill()
        c.restore()
    rw = .55 * 104.6 * s
    if pump:                                   # arrows where the model has flow
        for src, dst, x, y, dx, dy in ((0, 1, 0, 1, 1, 0), (0, 3, -1, 0, 0, -1),
                                       (1, 2, 1, 0, 0, -1), (3, 2, 0, -1, 1, 0)):
            if h[src] > crest + .3 and h[src] > h[dst] + .1:
                px, py = cx + x * rw, cy + y * rw
                arrow(c, px - dx * 17, py - dy * 17, px + dx * 19, py + dy * 19)
    text(c, cx - 88, cy + 153, "pump quad", 14, SOFT, False, .5)
    y = 386
    for col, lab in ((ORANGE, "flood or drain fixture"), (None, "overflow pipe"), (QUAD, "weep hole")):
        c.new_path()
        if col is None:
            c.set_source_rgb(*QUAD)
            c.arc(680, y, 7.5, 0, 7)
            c.fill()
            c.set_source_rgb(.95, .96, .97)
            c.arc(680, y, 5.8, 0, 7)
        else:
            c.set_source_rgb(*col)
            c.arc(680, y, 7.5 if col == ORANGE else 2.6, 0, 7)
        c.fill()
        text(c, 696, y + 5, lab, 14, SOFT)
        y += 24


def frame(tv, surface=None):
    acc = 0
    for step, (dur, t0, t1) in enumerate(PLAN):
        if tv < acc + dur or step == len(PLAN) - 1:
            break
        acc += dur
    t = t0 + (t1 - t0) * min((tv - acc) / dur, 1)
    # the loop's last frames ease back to the exact starting state
    h = [0, 0, 0, 0, state(0)[4]] if t1 == 0 or t0 == 48 else state(t)
    pump = 0 < step < 4
    surf = surface or cairo.ImageSurface(cairo.FORMAT_RGB24, W, H)
    c = cairo.Context(surf)
    c.set_source_rgb(*BG)
    c.paint()
    section(c, h, tv, pump)
    callouts(c)
    overhead(c, h, tv, pump)
    # caption
    c.set_source_rgb(1, 1, 1)
    c.rectangle(640, 452, 296, 128)
    c.fill()
    on = (.13, .55, .33) if pump else SOFT
    c.set_source_rgb(*on)
    c.arc(660, 474, 6, 0, 7)
    c.fill()
    text(c, 674, 479, "Pump on" if pump else "Pump off", 15, on, True)
    words, line, y = STEPS[step].replace("\n", " ").split(), "", 503
    c.set_font_size(15)
    c.select_font_face("DejaVu Sans")
    for wd in words + [None]:
        if wd is None or c.text_extents(line + " " + wd)[4] > 268:
            text(c, 654, y, line, 15)
            c.select_font_face("DejaVu Sans")
            y += 21
            line = wd or ""
        else:
            line = (line + " " + wd).strip()
    return surf


def main():
    total = sum(p[0] for p in PLAN)
    os.makedirs(OUT, exist_ok=True)
    if "--still" not in sys.argv:
        n = round(total * FPS)
        with tempfile.TemporaryDirectory() as tmp:
            raw = os.path.join(tmp, "a.mkv")
            ff = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "bgr0", "-s", f"{W}x{H}",
                                   "-r", str(FPS), "-i", "-", "-c:v", "ffv1", raw], stdin=subprocess.PIPE)
            for i in range(n):
                surf = frame(i / FPS)          # keep it alive while its pixels are written
                ff.stdin.write(bytes(surf.get_data()))
            ff.stdin.close()
            if ff.wait():
                sys.exit("ffmpeg failed")
            subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", raw, "-filter_complex",
                            "split[a][b];[a]palettegen=max_colors=96:stats_mode=full[p];[b][p]paletteuse=dither=none:diff_mode=rectangle",
                            os.path.join(OUT, "how_it_works.gif")], check=True)
    # four stills in one picture
    sheet = cairo.ImageSurface(cairo.FORMAT_RGB24, 2 * W + 8, 2 * H + 8)
    c = cairo.Context(sheet)
    c.set_source_rgb(.8, .82, .84)
    c.paint()
    for k, tv in enumerate((3.4, 5.6, 9.6, 11.6)):
        x, y = (k % 2) * (W + 8), (k // 2) * (H + 8)
        c.set_source_surface(frame(tv), x, y)
        c.paint()
        c.new_path()
        c.set_source_rgb(*INK)
        c.arc(x + 34, y + 34, 17, 0, 7)
        c.fill()
        text(c, x + 34, y + 40, str(k + 1), 18, (1, 1, 1), True, .5)
    sheet.write_to_png(os.path.join(OUT, "how_it_works.png"))


if __name__ == "__main__":
    main()
