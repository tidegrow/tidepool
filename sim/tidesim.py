#!/usr/bin/env python3
"""tidesim: lumped flow model of a Tidepool flood/drain cycle.

Five tanks: four quads and the bucket reservoir. The pump feeds one quad;
quads exchange water over the seam weirs (both directions, submerged-weir
aware); the other three drain through their drain fixtures, the pump quad
back through the stopped pump, and all four through their weep holes; a
standpipe in each quad spills straight to the reservoir. Geometry comes from
the OpenSCAD model.

    python3 sim/tidesim.py                    # 5 L defaults, sweep + plot
    python3 sim/tidesim.py --pump-lph 400 --pump-hmax 1.5
    python3 sim/tidesim.py --drain 4 --on 60  # one cycle, no sweep

Coefficients C_d (orifice) and C_w (weir) are textbook guesses until the
bench calibration (calibrate.md) replaces them.

NOTE: LLM-generated, space indented until audited.
"""
import argparse
import json
import math
import os
import re
import subprocess
import sys

G = 9.81
HERE = os.path.dirname(os.path.abspath(__file__))
SCAD = os.path.join(HERE, "..", "3d", "export.scad")


def scad_params(bucket):
    r = subprocess.run(["openscad", "-o", "/dev/null", "--export-format", "csg",
                        "-D", f'bucket="{bucket}"', "-D", 'item="params"', SCAD], capture_output=True, text=True)
    m = re.search(r"PARAMS(\{.*\})PARAMS", r.stderr + r.stdout)
    if not m:
        sys.exit("could not read PARAMS from OpenSCAD")
    return json.loads(m.group(1))


class Tidepool:
    def __init__(self, P, a):
        mm = 0.001
        self.P = P
        self.a = a
        self.edge = P["edge"] * mm
        self.floor_t = P["floor_t"] * mm
        self.crest = P["flood_h"] * mm                         # depth above floor top
        self.safe = (P["z_safe"] - P["floor_t"]) * mm
        # pots count as soaked once the water is halfway up the flood depth
        # (or at the pot bottoms, if they hang higher)
        self.wet = max(P["pool_h"] - P["lid_t"] - 2 - P["pot_h"] - P["floor_t"], P["flood_h"] / 2) * mm
        self.weir_b = P["weir_w"] * mm
        self.safe_b = math.pi * P["standpipe_id"] * mm        # standpipe rim acts as a weir
        self.a_drain = math.pi * (a.drain * mm / 2) ** 2
        self.a_back = math.pi * (a.backflow * mm / 2) ** 2
        # bucket
        self.rim_in = P["r_in"] * mm
        self.tan_b = math.tan(math.radians(P["bucket_taper"]))
        self.bucket_h = P["bucket_h"] * mm
        self.floor_z = (P["pool_z"] + P["floor_t"]) * mm       # pool floor top, rim = 0
        self.sill = P["socket_boss_h"] * mm + 0.0012           # fixture slots start here, above the floor
        self.outlet_z = self.floor_z + self.sill
        self.drop = (P["drain_drop"] - P["socket_boss_h"]) * mm   # orifice below the floor top adds head
        self.a_weep = P["weeps"] * math.pi * (a.weep * mm / 2) ** 2
        self.weep_drop = P["floor_t"] * mm
        # outer wall radius against height above the floor top
        self.wall_rz = [((z - P["floor_t"]) * mm, r * mm) for r, z in P["cavity"][1:-1]]

    # geometry ---------------------------------------------------------------
    def pool_area(self, h):
        """water surface area at depth h: the quad widens over the bucket rim."""
        ro = self.wall_rz[-1][1]
        for (z0, r0), (z1, r1) in zip(self.wall_rz, self.wall_rz[1:]):
            if h <= z1:
                ro = r0 + (r1 - r0) * max(h - z0, 0) / (z1 - z0)
                break
        e = self.edge
        area = math.pi / 4 * ro ** 2 - 2 * e * ro + e * e
        return area * self.a.porosity

    def res_r(self, depth_below_rim):
        return self.rim_in - depth_below_rim * self.tan_b

    def res_volume(self, z):
        """volume below level z (bucket coords, rim = 0)."""
        d0 = self.bucket_h
        d1 = max(-z, 0)
        if d1 >= d0:
            return 0.0
        h = d0 - d1
        r0, r1 = self.res_r(d0), self.res_r(d1)
        return math.pi * h / 3 * (r0 * r0 + r0 * r1 + r1 * r1)

    def res_level(self, v):
        lo, hi = -self.bucket_h, 0.0
        for _ in range(40):
            mid = (lo + hi) / 2
            if self.res_volume(mid) < v:
                lo = mid
            else:
                hi = mid
        return lo

    # flows -------------------------------------------------------------------
    def orifice(self, area, head):
        return self.a.cd * area * math.sqrt(2 * G * head) if head > 0 else 0.0

    def drains(self, q, h):
        """(fixture, weep holes) flow out of quad q at depth h; the pump quad has no drain."""
        weep = self.orifice(self.a_weep, h + self.weep_drop) if h > 0 else 0.0
        fix = self.orifice(self.a_drain, h + self.drop) if q != self.a.pump_q and h > self.sill else 0.0
        return fix + weep

    def weir(self, b, h_up, h_dn, crest):
        """flow over a sharp crest, Villemonte correction when submerged."""
        H1 = h_up - crest
        if H1 <= 0:
            return 0.0
        q = self.a.cw * (2 / 3) * b * math.sqrt(2 * G) * H1 ** 1.5
        H2 = h_dn - crest
        if H2 > 0:
            q *= max(0.0, 1 - (H2 / H1) ** 1.5) ** 0.385
        return q

    def pump(self, z_res, h):
        lift = self.outlet_z + h - z_res
        q = self.a.pump_lph / 3.6e6 * (1 - lift / self.a.pump_hmax)
        return max(q, 0.0)

    # simulation ----------------------------------------------------------------
    def run(self, t_on, t_end=2400.0, dt=0.05, record=False):
        a = self.a
        h = [0.0] * 4
        v_res = a.fill
        pq = a.pump_q
        t = 0.0
        out = {"t_flood": None, "wet": [0.0] * 4, "h_max": 0.0, "t_drained": None,
               "z_res_min": 0.0, "spilled": 0.0}
        rec = []
        z_res = self.res_level(v_res)
        out["z_res_min"] = z_res
        while t < t_end:
            z_res = self.res_level(v_res) if int(t / dt) % 20 == 0 else z_res
            q_in = [0.0] * 4
            on = t < t_on
            pumped = siphon = 0.0
            if on:
                pumped = self.pump(z_res, max(0.0, h[pq] - self.sill))
                q_in[pq] += pumped
            elif self.a_back > 0:
                # the tube siphons back through the pump down to the fixture's slots
                if h[pq] > self.sill:
                    siphon = self.orifice(self.a_back, h[pq] + (self.floor_z - z_res))
                    q_in[pq] -= siphon
            # seams: pools q and q+1 share one weir
            for q in range(4):
                n = (q + 1) % 4
                if h[q] >= h[n]:
                    f = self.weir(self.weir_b, h[q], h[n], self.crest)
                    q_in[q] -= f
                    q_in[n] += f
                else:
                    f = self.weir(self.weir_b, h[n], h[q], self.crest)
                    q_in[n] -= f
                    q_in[q] += f
            back = 0.0
            for q in range(4):
                d = self.drains(q, h[q])
                s = self.weir(self.safe_b, h[q], 0, self.safe)
                q_in[q] -= d + s
                out["spilled"] += s * dt
                back += d + s
            v_res += (back + siphon - pumped) * dt
            for q in range(4):
                h[q] = max(0.0, h[q] + q_in[q] / self.pool_area(h[q]) * dt)
                if h[q] >= self.wet:
                    out["wet"][q] += dt
            out["h_max"] = max(out["h_max"], max(h))
            out["z_res_min"] = min(out["z_res_min"], z_res)
            if out["t_flood"] is None and min(h) >= self.crest * 0.97:
                out["t_flood"] = t
            if t > t_on and out["t_drained"] is None and max(h) < 0.002:
                out["t_drained"] = t - t_on
                if not record:
                    break
            if record and out["t_drained"] is not None and t > t_on + out["t_drained"] + 90:
                break
            if record and int(t / dt) % 20 == 0:
                rec.append((t, *h, z_res))
            t += dt
        out["rec"] = rec
        return out


def min_pump_time(model, soak, lo=5, hi=900):
    """shortest pump run that floods every pool to the crest and keeps
    every pot wet for at least `soak` seconds."""
    def good(t):
        r = model.run(t)
        return r["t_flood"] is not None and min(r["wet"]) >= soak, r
    ok, r = good(hi)
    if not ok:
        return None, r
    while hi - lo > 1:
        mid = (lo + hi) / 2
        ok, r_mid = good(mid)
        if ok:
            hi, r = mid, r_mid
        else:
            lo = mid
    return math.ceil(hi), r


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--bucket", default="5L")
    ap.add_argument("--pump-lph", type=float, default=400, help="pump free flow, L/h")
    ap.add_argument("--pump-hmax", type=float, default=1.2, help="pump shut-off head, m")
    ap.add_argument("--pump-q", type=int, default=0, help="quad with the pump inlet")
    ap.add_argument("--fill", type=float, default=None, help="reservoir water, litres")
    ap.add_argument("--drain", type=float, default=None, help="drain fixture orifice, mm")
    ap.add_argument("--backflow", type=float, default=4.0,
                    help="equivalent orifice of the pump when off, mm (0 = check valve)")
    ap.add_argument("--weep", type=float, default=None, help="weep hole diameter, mm")
    ap.add_argument("--cd", type=float, default=0.62)
    ap.add_argument("--cw", type=float, default=0.62)
    ap.add_argument("--porosity", type=float, default=0.92, help="pool volume left after pots")
    ap.add_argument("--soak", type=float, default=15, help="seconds each quad must stay wet")
    ap.add_argument("--every", type=float, default=3, help="hours between pump runs, for the Tasmota rule")
    ap.add_argument("--on", type=float, help="pump run time, s (skip the sweep)")
    ap.add_argument("--plot", default=os.path.join(HERE, "..", "renders", "tidesim_{bucket}.png"))
    a = ap.parse_args()

    P = scad_params(a.bucket)
    a.drain = a.drain or P["drain_d"]
    a.weep = P["weep_d"] - 0.4 if a.weep is None else a.weep   # holes print undersize
    model = Tidepool(P, a)
    # reservoir: given in litres, or filled to 30 mm below the pool floors
    a.fill = a.fill / 1000.0 if a.fill else model.res_volume(model.floor_z - 0.030)
    model = Tidepool(P, a)

    flood_vol = sum(model.pool_area(model.crest / 2) * model.crest for _ in range(4))
    print(f"Tidepool {a.bucket}: pool area {model.pool_area(0) * 1e4:.0f} cm2 each, "
          f"flood volume {flood_vol * 1000:.2f} L, reservoir {a.fill * 1000:.1f} L, "
          f"pump {a.pump_lph:.0f} L/h @ shut-off {a.pump_hmax} m")
    print(f"lift to outlet {(model.outlet_z - model.res_level(a.fill)) * 1000:.0f} mm, "
          f"counted as soaked above {model.wet * 1000:.0f} mm, crest {model.crest * 1000:.0f} mm\n")

    if a.on is None:
        print(f"{'drain mm':>8} {'pump s':>7} {'flood s':>8} {'drain min':>9} "
              f"{'wet min..max s':>15} {'max mm':>7} {'spill mL':>8}")
        d0 = a.drain
        for d in sorted({2.0, 3.0, 4.0, 5.0, 6.0, 7.0, d0}):
            a.drain = d
            model = Tidepool(P, a)
            t_on, r = min_pump_time(model, a.soak)
            mark = "  <- used below" if d == d0 else ""
            if t_on is None:
                print(f"{d:8.1f} {'never floods all four':>40}{mark}")
                continue
            if d == d0:
                a.on = t_on
            dr = r["t_drained"] / 60 if r["t_drained"] else float("inf")
            print(f"{d:8.1f} {t_on:7d} {r['t_flood']:8.0f} {dr:9.1f} "
                  f"{min(r['wet']):7.0f}..{max(r['wet']):<7.0f} {r['h_max'] * 1000:7.1f} "
                  f"{r['spilled'] * 1e6:8.0f}{mark}")
        a.drain = d0
        if a.on is None:
            sys.exit(f"\n{d0} mm drains never flood all four quads: use a stronger pump or smaller drains")
        print()
    model = Tidepool(P, a)
    r = model.run(a.on, record=True, t_end=3600)
    print(f"cycle: flooded all four at {r['t_flood'] or float('nan'):.0f} s, "
          f"drained {((r['t_drained'] or 0) / 60):.1f} min after pump off, "
          f"wet time {', '.join(f'{w:.0f}' for w in r['wet'])} s")
    top = P["pool_h"] - P["floor_t"]
    margin = top - r["h_max"] * 1000
    where = f"{margin:.0f} mm below" if margin >= 0 else "OVER"
    print(f"highest water {r['h_max'] * 1000:.0f} mm, {where} the top of the quads"
          + ("" if margin > 5 else "   WARNING: too close, use a weaker pump"))
    print(f"\nExample Tasmota rule (pump on relay 2, every {a.every:g} h):")
    print(f"Rule1 ON Time#Minute|{a.every * 60:.0f} DO Backlog Power2 on; RuleTimer1 {int(a.on)} ENDON "
          f"ON Rules#Timer=1 DO Power2 off ENDON")
    plot(r, model, a, a.plot.format(bucket=a.bucket.lower()))


def plot(r, model, a, path):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    if not r["rec"]:
        return
    t = [x[0] / 60 for x in r["rec"]]
    fig, ax = plt.subplots(figsize=(8, 4.2), dpi=150)
    names = ["A", "B", "C", "D"]
    order = [(a.pump_q + i) % 4 for i in range(4)]
    for i, q in enumerate(order):
        lab = names[i] + (" (pump)" if q == a.pump_q else "")
        ax.plot(t, [x[1 + q] * 1000 for x in r["rec"]], lw=1.6, label=lab,
                ls=(0, (4, 2)) if i == 3 else "-")
    ax.axhline(model.crest * 1000, color="0.5", ls="--", lw=0.8)
    ax.text(t[-1], model.crest * 1000 + 0.6, "weir crest", ha="right", va="bottom", fontsize=8, color="0.4")
    ax.axhline(model.wet * 1000, color="0.7", ls=":", lw=0.8)
    ax.text(t[-1], model.wet * 1000 + 0.6, "soaked above", ha="right", va="bottom", fontsize=8, color="0.5")
    ax.axvspan(0, a.on / 60, color="0.92", zorder=0)
    ax.text(a.on / 60 + 0.05, 1, "pump off", ha="left", fontsize=8, color="0.4")
    ax.set_xlabel("minutes")
    ax.set_ylabel("water depth in quad (mm)")
    ax.set_title(f"Tidepool {a.bucket}: {a.drain} mm drains, {a.on:.0f} s pump run", fontsize=10)
    ax.spines[["top", "right"]].set_visible(False)
    ax.legend(frameon=False, fontsize=8)
    ax.set_xlim(0, t[-1])
    ax.set_ylim(0, max(model.safe * 1000, max(max(x[1:5]) for x in r["rec"]) * 1000) + 3)
    fig.tight_layout()
    os.makedirs(os.path.dirname(path), exist_ok=True)
    fig.savefig(path)
    print("plot:", os.path.normpath(path))


if __name__ == "__main__":
    main()
