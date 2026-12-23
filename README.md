# Tidegrow Tidepool

Tidegrow Tidepool is a small ebb and flow garden that turns an ordinary
bucket into the reservoir. Four identical printed **quads** hang on the
bucket's rim, flood together from one pump and drain back into the bucket.

![Tidegrow Tidepool](renders/hero_5l.jpg)

- One quad design, printed four times. Each lifts out on its own.
- Fits a Prusa Mini (180 mm bed), no supports, no glue, no screws.
- One pump inlet; water crosses between the quads over weirs in the seams.
- Every quad has its own drain, weep holes and an overflow pipe.
- The quads cover the bucket and overlap at the seams to keep light out.

**Status:** the 5 L quads and fixtures have been printed and tested on one
bucket. The current grids and the lid have not been printed yet. The 10 L preset is
untested: its rim has not been measured. The picture is a render, and its
light and Pillars are a concept that is not in this repo.

## Parts

STLs for the 5 L bucket are in [`stl/`](stl), already in print orientation.

| Part | Print | Notes | Time | Plastic |
| --- | --- | --- | --- | --- |
| `quad` | 4 | The growing tray | 5 h 03 min | 56 g |
| `flood_fixture` | 1 | Pump inlet with root guard, for 10 mm ID tube | 42 min | 5 g |
| `drain_fixture` | 3 | Drain with root guard, 4 mm orifice | 33 min | 4 g |
| `fixture_nut` | 4 | Clamps a fixture from below. **Left-hand thread** | 14 min | 2 g |
| `fixture_gasket` | optional | Seal under a fixture's flange, in TPU | 2 min | 0.3 g |
| `grid` | 3 | Shelf for peat pellets | 1 h 37 min | 14 g |
| `grid_jet` | 1 | Grid for the pump quad, solid above the pump inlet | 1 h 53 min | 17 g |
| `lid` | 4 | Instead of a grid: holds two 38 mm net pots | 57 min | 15 g |
| `hatch_plug` | 3 | Closes an unused cable hatch | 5 min | 1 g |
| `hatch_plug_cable` | 1 | Fills the hatch below the pump cable | 5 min | 1 g |

Times are PrusaSlicer estimates for a Prusa Mini at 0.20 mm QUALITY, PLA, 15%
infill. On 0.20 mm SPEED a quad takes about 4 h 17 min. Use an opaque
filament; the quads have been tested in PLA.

You also need a bucket, 10 mm ID tube, a small submersible pump and something
to switch the pump on a timer.

## Check your bucket first

Buckets differ, and the quads follow the rim closely. The 5 L preset fits a
bucket with these measurements:

| Measurement | 5 L preset | Parameter |
| --- | --- | --- |
| Around the outside of the top edge | 682 mm | sets `rim_d`, see below |
| Thickness of the top edge | 2 mm | `top_w` |
| Thickness 5 mm down | 5 mm | `mid_w`, `mid_z` |
| Thickness across the rim band | 10 mm | `band_w` |
| Band starts / ends below the top | 11 / 27 mm | `band_top`, `band_bot` |
| Wall taper | 5.5° | `taper` |

Measure around the rim with a tape rather than across it: it is far more
accurate. `rim_d` is the diameter from the middle of the top edge to the
middle of the top edge, so `rim_d` = circumference / π − edge thickness.

For another bucket, set `bucket="custom"` and `custom_rim_d` in
[`3d/tidepool.scad`](3d/tidepool.scad), and the same rim numbers in
[`3d/rim_test.scad`](3d/rim_test.scad). Print the rim test (`make rim_test`,
15 min) and hang it on the rim. It checks the rim's shape, not its diameter.

## Assembly

1. Drop the flood fixture into the socket of one quad and a drain fixture into
   each of the others, guard side up.
2. Screw a nut onto each from below. The thread is left-handed: it tightens
   anticlockwise, seen from below. Never run the pump without the nut on the
   flood fixture.
3. Push the pump tube onto the flood fixture and secure it with a cable tie.
4. Hang the quads on the rim, with the arches of two opposite quads over the
   handle's pivots. Pushed together, they meet at the centre.
5. Lead the pump cable out through the hatch and close the hatches with plugs.
6. Put in the grids, legs down, with `grid_jet` in the pump quad.
7. Run the pump and watch a full flood and drain before you leave it alone.

![Quads over the bucket](renders/exploded_5l.jpg)

### Water and electricity

- Power the pump and any light through a 30 mA RCD (GFCI).
- Leave a drip loop in every cable.
- Do not put a light directly above the pump quad.
- Too strong a pump can overflow the quads. See the simulator below, and test
  with yours.

## Pump and timer

Any small submersible pump and any timer that suits it will do. No particular
controller is needed.

- **Pump:** about 400 to 800 L/h, delivered through the tube. By simulation,
  weaker pumps are slow to reach the far quad and stronger ones come close to
  the top of the pump quad.
- **Schedule:** the prototype runs for 15 s every 3 h. Set yours by watching:
  all four quads should fill, and drain again afterwards.
- **Timer:** one that can be set in seconds or minutes is best. A plug-in
  timer with 15 minute steps should also work, because extra water returns
  through the overflow pipes for as long as the pump runs.
- **Low-voltage pumps** can be slowed down with PWM if they are too strong.
  The prototype runs at 75%, after 1 s at full power so the pump starts
  reliably.
- **Keep the bucket topped up:** most small pumps must not run dry.

## How it works

![Animation of one flood and drain cycle](renders/how_it_works.gif)

*One cycle, sped up. Water levels come from the simulator at 400 L/h; the
section is schematic.*

**Rim.** An inner leg sits 0.3 mm off the bucket wall, the bucket's top edge
nests in a 45° peak, and a 24 mm lip reaches down over the band. The arch in
the lip clears the handle pivot.

**Flooding.** The pump fills one quad. At 22 mm deep, water crosses the weirs
into its neighbours. If the level keeps rising, an overflow pipe in each
quad's inner corner returns water to the bucket.

**Draining.** With the pump off, three quads empty through their drain
fixtures and the pump quad empties back through the pump, so do not fit a
check valve. Three weep holes per quad let out the last film of water. To
drain faster, drill the 4 mm orifice out, up to 7 mm.

**Fixtures.** The guard's 1.2 mm slots keep roots and media out, and a plug of
filter foam fits inside. Its solid top turns the pump's jet sideways. The cap
and skirt on `grid_jet` are a second barrier if a fixture cracks or comes
loose.

![Section through the flood fixture and jet grid](renders/flood_fixture_section.png)

## Build

Needs OpenSCAD, Python 3 and make. The checks also need the packages in
`requirements.txt`.

```
make                # STLs into stl/
make check          # bed fit, watertight meshes, overlaps, lift-out
make rim_test       # rim test clip
make sim            # flood and drain simulation
```

| File | Contents |
| --- | --- |
| `3d/tidepool.scad` | Quad, grids, lid, hatch plugs and all shared parameters |
| `3d/fixtures.scad` | Flood and drain fixtures, nut, gasket |
| `3d/parts.scad` | Every part in print orientation: open this one to export |
| `3d/assembly.scad` | Preview on the bucket |
| `3d/export.scad` | Parts in their installed position, for the checks |
| `3d/rim_test.scad` | Rim test clip, and a quarter template for the diameter |

## Simulator

`sim/tidesim.py` models a flood and drain cycle. It prints the shortest pump
run that keeps every quad wet for `--soak` seconds, the highest water level,
and an example rule for a Tasmota switch such as the Tidegrow Curator:

```
python3 sim/tidesim.py --pump-lph 400 --pump-hmax 1.2 --soak 15
```

![Simulated cycle](renders/tidesim_5l.png)

Its flow coefficients are textbook values and have not been calibrated
against the real thing; [`sim/calibrate.md`](sim/calibrate.md) explains how.

## LLM-generated code

This project makes use of LLMs for code and documentation.

## License

The contents of this repo are released under the
[Lone Dynamics Open License](LICENSE.md).
