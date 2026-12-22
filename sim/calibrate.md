# Calibrating tidesim

tidesim uses textbook coefficients: C_d = 0.62 for the drains and C_w = 0.62
for the weirs. Printed edges and surface tension move these. Pass measured
values as `--cd` and `--cw`.

## Pump flow

Run the pump into a measuring jug for 10 s, from the real bucket, with the
tube's end at the height of the quad's floor. Pass the result in L/h as
`--pump-lph`, with `--pump-hmax` set to the pump's rated maximum head. That
is slightly low, because tidesim takes off the lift again.

## Drain coefficient (C_d)

1. Take one quad with a drain fixture and tape over its weirs and weep holes.
2. Set it level and fill it 20 mm deep.
3. Time how long it takes to fall from 20 mm to 5 mm.
4. C_d = (2 A / a) (√(h0 + d) − √(h1 + d)) / (t √(2g)), with A the quad's
   area that tidesim prints, a the orifice area, h0 and h1 the two depths and
   d the height of the quad's floor above the orifice (12 mm). Use metres.

## Weir coefficient (C_w)

Two neighbouring quads, pump into one, with the far quad draining freely so
its level stays below the weir. Once both levels are steady, measure the
depth above the crest in the pump quad (H) and the flow over the weir (Q):
C_w = 3 Q / (2 b H^1.5 √(2g)), with b the weir width (20 mm).
