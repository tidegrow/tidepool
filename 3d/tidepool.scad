/*
 * Tidegrow Tidepool: the quad. One design for all four.
 *
 * Four quads hang on the bucket rim. Each one:
 *   - rim channel taken from the rim test clip (rim_test.scad): an inner leg
 *     inside the bucket, a 45 degree peak that the bucket's top edge nests in,
 *     and a lip over the band. The floor sits at the bottom of the lip, so
 *     the floor and the lip both start on the print bed (no supports).
 *   - a 40 mm arch in the middle of the lip for the handle pivot; it curves
 *     over like a horizontal hole, so it prints without support
 *   - one floor socket for a plug-in fixture (pump or drain), three weep
 *     holes that empty the last film of water
 *   - an escape hatch over the rim for the pump cable or an air line, with
 *     printed plugs when it is not used
 *   - a ledge for a drop-in grid shelf above the fixture
 *   - weirs on both seams (water crosses either way), an overflow standpipe
 *   - wave/duck seams and an outside flap to keep light out
 *
 * Pool space: z = 0 is the underside of the floor (and the bottom of the
 * lip); the bucket top is at z = z_rim. Quadrant 0 spans +x / +y; its wave
 * lies on the +x seam, its duck on the +y seam.
 *
 * NOTE: LLM-generated, space indented until audited.
 */

/* [Bucket rim (same numbers as rim_test.scad)] */

bucket = "5L"; // [5L, 10L, custom]
custom_rim_d = 215;   // diameter across the top edge (middle of the edge to middle of the edge)
custom_bucket_h = 185;
top_w = 2;            // rim thickness at the very top
mid_w = 5;            // rim thickness ...
mid_z = 5;            // ... this far below the top
band_w = 10;          // rim thickness across the band (wall + band), measured at the band
band_top = 11;        // band starts this far below the top
band_bot = 27;        // band ends this far below the top
taper = 5.5;          // bucket wall taper, degrees

/* [Fit (from the rim test)] */

clear = 0.3;          // gap between the quad wall and the bucket wall
clear_out = 0;        // extra gap at the band (test R1: 12.2 mm measured, 10 wanted)
lip_len = 24;         // lip (and floor) this far below the bucket top
lip_t = 2.0;
handle_cut = 40;      // lip cutout in the middle of the quad, along the rim
handle_top = 3;       // arch crown, above the top of the band

/* [Quad] */

h_above = 20;         // quad top above the bucket top
wall = 1.6;
floor_t = 0.8;
seam_gap = 0.4;
seam_wall = 1.2;
shelf_z = 14;         // grid shelf top, above the floor top
shelf_w = 3;          // ledge width
flood_h = 22;         // weir crest above the floor top
weir_w = 20;
safety_rise = 6;      // standpipe top above the weir crest
standpipe_d = 18;     // overflow standpipe outside diameter (bore = d - 2.4)
socket_d = 22;        // fixture socket (hole) diameter
socket_boss = 3;      // ring around the socket, width
socket_r = 0.5;       // socket position, fraction of the bucket radius
cable_d = 6;          // escape hatch: pump cable or air line
cable_ang = 20;       // hatch position, degrees from the +x seam
weep_d = 2.8;         // backup drain holes (print to about 2.4 mm; 1.2 closed up on the first layer)

/* [Lid] */

lid_t = 1.6;
lid_drop = 2;
ledge_w = 3;
lid_clear = 0.4;
pot_hole_d = 38;
pot_gap = 4;
pot_margin = 3;
pot_h = 40;
fixture_r = 10;       // floor fixture guard radius (fixtures.scad) ...
fixture_h = 7;        // ... and height above the socket boss; pots clear it, or stop above it

/* [Pillar] */

pillar_holes = true;
pillar_hole_d = 3.2;

/* [Hidden] */

$fn = 96;
big = 1000;
eps = 0.01;

// ---------------------------------------------------------------------
// derived
// ---------------------------------------------------------------------

// 5L: 682 mm around the outside of the 1.8 mm top edge -> 217.1 OD, 213.5 ID at the top;
// with top_w = 2 that is rim_d = 213.5 + 2 = 215.5
preset = bucket == "5L" ? [215.5, 185] : bucket == "10L" ? [260, 240] : [custom_rim_d, custom_bucket_h];
rim_d = preset[0];
bucket_h = preset[1];

r_in = rim_d / 2 - top_w / 2;             // bucket inside face at the top (rim_d is measured across the top edge)
tanT = tan(taper);
crest_x = top_w / 2;
crest_r = top_w / 2;
z_rim = lip_len;                          // bucket top, pool space
z_ap = z_rim - crest_r + crest_r * sqrt(2);   // peak of the channel
r_ap = r_in + crest_x;
r_leg_top = r_in - clear;                 // quad wall (inner leg) outer face
z_v_in = z_ap - (r_ap - r_leg_top);       // inner slope meets the leg
z_band = (band_top + band_bot) / 2;
band_out = band_w - clear - z_band * tanT;   // band outside (model), from the wall's inside face at the top
model_slack = 0.15;                       // reference bucket only: facet allowance where the lip touches the band
r_lip_in = r_leg_top - z_band * tanT + band_w + clear_out;   // gap at mid-band = band_w + clear_out
z_v_out = z_ap - (r_lip_in - r_ap);       // outer slope meets the lip
r_out = r_lip_in + lip_t;
pool_h = z_rim + h_above;

function r_leg(z) = r_leg_top - (z_v_in - z) * tanT;   // leg outer face, below z_v_in

t_v = wall * sqrt(2);
cav_out = r_out - wall;                   // cavity radius above the rim
cable_w_ = cable_d + 1;
z_corner = z_ap + t_v - (r_ap - (r_leg_top - wall));
z_trough = z_ap + t_v - (cav_out - r_ap); // cavity floor at the outer wall
edge = seam_gap / 2 + seam_wall;
z_lid = pool_h - lid_drop - lid_t;
z_lc = z_lid - ledge_w;
z_crest = floor_t + flood_h;
z_safe = z_crest + safety_rise;
z_shelf = floor_t + shelf_z;
cav_at = function(z) (z <= z_v_in ? r_leg(z) : r_leg_top) - wall;   // cavity radius low down
r_weir = 0.55 * cav_at(z_crest);

sock_pos = [socket_r * r_in * cos(45), socket_r * r_in * sin(45)];
// overflow standpipe merged into the inner corner: braced by both seam walls
standpipe_inset = 0.6;    // how far the pipe's outside overlaps each wall
standpipe_pos = [edge + standpipe_d / 2 - standpipe_inset, edge + standpipe_d / 2 - standpipe_inset];
a_cut = handle_cut / 2 / r_out * 180 / PI;   // half the cutout, degrees
z_hc = z_rim - band_top + handle_top;          // arch crown

assert(z_lc > z_safe, "standpipe top must sit below the lid ledge");
assert(z_trough < z_lc, "lid ledge must sit above the rim trough");
assert(r_out + 3 <= 180, "quad does not fit a 180 mm bed");
assert(!jet_block || jet_cap_d / 2 - jet_skirt_t >= fixture_r + 2.5, "jet skirt too close to the fixture guard");
assert(standpipe_d / 2 - standpipe_inset - (standpipe_d / 2 - 1.2) >= 0.4, "standpipe bore would open into the seam");
assert(z_hc < z_v_out, "handle cutout would open into the roof over the rim");
assert(a_cut + (cable_w_ / 2 + 2) / r_out * 180 / PI < 45 - cable_ang, "hatch sits inside the handle cutout");
assert(pool_h - lid_drop - pot_h >= floor_t + 1, "net pots would touch the floor; shorten pot_h or raise h_above");

module report() {
    echo(str("QUAD ", bucket, ": gap at mid-band ", r_lip_in - (r_leg_top - z_band * tanT),
        " mm (rim ", band_w, " + ", clear_out, "), lip ", lip_len, " mm, handle arch ", handle_cut, " mm wide x ", z_hc, " mm (middle); ",
        "height ", pool_h, " mm (", lip_len, " below the bucket top, ", h_above, " above); ",
        "floor ", floor_t, ", shelf top ", z_shelf - z_rim, ", weir crest ", z_crest - z_rim,
        ", standpipe ", z_safe - z_rim, " (bucket-top relative); footprint r ", r_out,
        "; pots ", len(pot_positions)));
}

// ---------------------------------------------------------------------
// profiles (r, z)
// ---------------------------------------------------------------------

function envelope() = [
    [0, 0],
    [r_leg(0), 0],
    [r_leg_top, z_v_in],
    [r_ap, z_ap],                         // 45 degree peak over the bucket's top edge
    [r_lip_in, z_v_out],
    [r_lip_in, 0],
    [r_out, 0],
    [r_out, pool_h],
    [0, pool_h]
];

function cavity() = [
    [0, floor_t],
    [r_leg(floor_t) - wall, floor_t],
    [r_leg_top - wall, z_corner],
    [r_ap, z_ap + t_v],
    [cav_out, z_trough],
    [cav_out, z_lc + eps],
    [0, z_lc + eps]
];

// quarter sector of radius rr, cut back from both seams, shrunk by s
module sector2d(rr, s = 0) {
    offset(delta = -s) intersection() {
        circle(r = rr);
        translate([edge, edge]) square(big);
    }
}

module quarter(profile, e = 0) {
    intersection() {
        rotate_extrude(angle = 90) polygon(profile);
        translate([e, e, -big / 2]) cube(big);
    }
}

// ---------------------------------------------------------------------
// features
// ---------------------------------------------------------------------

module lid_pocket() {
    steps = 6;
    s = ledge_w / steps;
    for (k = [0:steps - 1])
        translate([0, 0, z_lc + k * s]) linear_extrude(s + eps) sector2d(cav_out, (k + 1) * s);
    translate([0, 0, z_lid]) linear_extrude(pool_h - z_lid + 1) sector2d(cav_out);
}

// grid shelf: a 45 degree ledge round the cavity, top at z_shelf
module shelf() {
    steps = 6;
    s = shelf_w / steps;
    for (k = [0:steps - 1]) {
        z = z_shelf - shelf_w + k * s;
        translate([0, 0, z]) linear_extrude(s + eps)
            difference() {
                sector2d(cav_at(z + s) + 0.5);
                sector2d(cav_at(z + s), (k + 1) * s);
            }
    }
}

// wave: lies over the neighbour's duck along the top of the +x seam
wave_cover = seam_wall / 2 - 0.2;   // reach onto the neighbour's wall; its duck keeps the other half
wave_t = 1.2;
wave_clear = 0.2;
flap_w = 3;
flap_t = 0.8;

function wave_poly(g = 0) = [
    [seam_gap / 2 + 0.5 + g, pool_h + (g > 0 ? 1 : 0)],
    [-(seam_gap / 2 + wave_cover + g), pool_h + (g > 0 ? 1 : 0)],
    [-(seam_gap / 2 + wave_cover + g), pool_h - wave_t - g],
    [seam_gap / 2 + 0.5 + g, pool_h - wave_t - g - (seam_gap + wave_cover + 0.5)]
];

module wave(g = 0) {
    rotate([90, 0, 90]) linear_extrude(r_out + 1) polygon(wave_poly(g));
}

module seam_flap() {
    translate([r_out + 0.2, -(seam_gap / 2 + flap_w), 0])
        cube([flap_t, seam_gap / 2 + flap_w + seam_gap / 2 + 1.5, pool_h]);
    translate([r_out - 1, seam_gap / 2, 0])
        cube([1.2 + flap_t, 1.5, pool_h]);
}

// weirs: peaked window + sill tongue on the +x seam, open notch on +y
weir_rise = 4;
tongue_t = 1.2;

module weir_window2d() {
    polygon([
        [r_weir - weir_w / 2, z_crest], [r_weir + weir_w / 2, z_crest],
        [r_weir + weir_w / 2, z_crest + weir_rise],
        [r_weir, z_crest + weir_rise + weir_w / 2],
        [r_weir - weir_w / 2, z_crest + weir_rise]
    ]);
}

module weir_openings() {
    d = edge + ledge_w + 2;
    translate([0, d - 1, 0]) rotate([90, 0, 0]) linear_extrude(d) weir_window2d();
    translate([-1, r_weir - weir_w / 2, z_crest]) cube([d, weir_w, big]);
}

function tongue_poly(g = 0) = [
    [seam_gap / 2 + 0.5 + g, z_crest + (g > 0 ? 1 : 0)],
    [-(seam_gap / 2 + wave_cover + g), z_crest + (g > 0 ? 1 : 0)],
    [-(seam_gap / 2 + wave_cover + g), z_crest - tongue_t - g],
    [seam_gap / 2 + 0.5 + g, z_crest - tongue_t - g - (seam_gap + wave_cover + 0.5)]
];

module sill_tongue(g = 0) {
    translate([r_weir - weir_w / 2 - g, 0, 0]) rotate([90, 0, 90])
        linear_extrude(weir_w + 2 * g) polygon(tongue_poly(g));
}

module duck() {
    rotate([0, 0, 90]) {
        wave(wave_clear);
        sill_tongue(wave_clear);
        translate([r_out + 0.2 - wave_clear, -(seam_gap / 2 + flap_w) - wave_clear, -1])
            cube([flap_t + 2 * wave_clear, flap_w + seam_gap / 2 + wave_clear, pool_h + 2]);
    }
}

// handle cutout: an elliptical arch in the middle of the lip, vertical at
// the lip bottom and curving over to its crown just above the band. Like a
// horizontal hole, each layer reaches a little further in than the one below;
// only the last few millimetres at the crown bridge. Built from thin radial
// slices hulled pairwise, so the arch follows the rim's curve.
module handle_cut() {
    ri = r_lip_in - 1;                    // the channel is empty there
    rf = r_out + 5;
    n = 48;
    w = handle_cut / 2;
    function zt(i) = let(sx = -w + 2 * w * i / n) z_hc * sqrt(max(0, 1 - pow(sx / w, 2)));
    function ang(i) = 45 + (-w + 2 * w * i / n) / r_out * 180 / PI;
    module slice(i) rotate([0, 0, ang(i)]) translate([ri, -0.01, -1]) cube([rf - ri, 0.02, zt(i) + 1]);
    for (i = [0:n - 1]) hull() { slice(i); slice(i + 1); }
}

weep_pos = [for (p = [[0.82, 45], [0.6, 18], [0.6, 72]])
    [p[0] * cav_at(0) * cos(p[1]), p[0] * cav_at(0) * sin(p[1])]];

module weep_holes() {
    for (p = weep_pos) translate([p[0], p[1], -1]) cylinder(d = weep_d, h = floor_t + 2, $fn = 24);
}

module socket_boss() {
    translate([sock_pos[0], sock_pos[1], floor_t - eps])
        cylinder(d = socket_d + 2 * socket_boss, h = 1.6);
}

module standpipe(hollow = false) {
    if (hollow)
        translate([standpipe_pos[0], standpipe_pos[1], -1]) cylinder(d = standpipe_d - 2 * 1.2, h = z_safe + 1);
    else
        // the pipe joined solid to the corner: no pocket behind it
        translate([0, 0, floor_t - eps]) hull() {
            translate(standpipe_pos) cylinder(d = standpipe_d, h = z_safe - floor_t);
            translate([edge - eps, edge - eps, 0]) cube([1, 1, z_safe - floor_t]);
        }
}

// pump cable: a groove up the quad wall (against the bucket wall), a tunnel
// over the bucket's top edge, a slot down the lip. Open outside: lay it in.
cable_w = cable_d + 1;
z_tun = z_rim + cable_d + cable_w / 2;

module cable_section2d(z0) {
    zs = z_tun - cable_w / 2;
    polygon([[-cable_w / 2, z0], [cable_w / 2, z0], [cable_w / 2, zs],
             [0, z_tun], [-cable_w / 2, zs]]);
}

module cable_boss() {
    r0 = r_leg_top - cable_d - wall - 1;
    rotate([0, 0, cable_ang])
        translate([r0, -(cable_w / 2 + wall), 0])
            cube([r_out - r0, cable_w + 2 * wall, z_tun + wall * 1.5]);
}

module cable_path() {
    r0 = r_leg_top - cable_d - 0.5;
    rotate([0, 0, cable_ang]) {
        translate([r0, -cable_w / 2, -1]) cube([r_leg_top - r0 + 3, cable_w, z_v_in + 1]);
        translate([r0, 0, 0]) rotate([90, 0, 90])
            linear_extrude(r_out - r0 + 1) cable_section2d(z_v_in - 1);
        translate([r_lip_in - 1, 0, 0]) rotate([90, 0, 90])
            linear_extrude(lip_t + 2) cable_section2d(-1);
    }
}

// hatch plugs: push into the lip slot from outside. "full" closes an
// unused hatch; "cable" fills the slot below a cable or air line.
module hatch_plug(full = true) {
    c = 0.15;
    top = full ? z_tun : z_rim - 0.5;
    linear_extrude(1.2) offset(delta = 1.5) intersection() {
        cable_section2d(0); translate([-big / 2, 0]) square([big, top]);
    }
    linear_extrude(1.2 + lip_t) offset(delta = -c) intersection() {
        cable_section2d(0); translate([-big / 2, 0]) square([big, top]);
    }
}

pillar_z = z_lc - 4;
module pillar_holes() {
    if (pillar_holes)
        rotate([0, 0, 45])
            for (y = [-10, 10])
                translate([cav_out - 1, y, pillar_z]) rotate([90, 0, 90])
                    linear_extrude(wall + 3) hull() {
                        circle(d = pillar_hole_d, $fn = 20);
                        rotate(45) square(pillar_hole_d / 2);
                    }
}

// ---------------------------------------------------------------------
// quad
// ---------------------------------------------------------------------

module quad() {
    difference() {
        union() {
            difference() {
                union() {
                    quarter(envelope(), seam_gap / 2);
                    wave();
                    seam_flap();
                    intersection() {
                        cable_boss();
                        rotate_extrude() polygon(envelope());
                    }
                }
                difference() {
                    union() {
                        quarter(cavity(), edge);
                        lid_pocket();
                    }
                    cable_boss();
                }
                weir_openings();
            }
            sill_tongue();
            shelf();
            socket_boss();
            standpipe();
        }
        duck();
        handle_cut();
        weep_holes();
        standpipe(hollow = true);
        translate([sock_pos[0], sock_pos[1], -1]) cylinder(d = socket_d, h = 10);
        cable_path();
        pillar_holes();
    }
}

// ---------------------------------------------------------------------
// lid (net pots) and grid (peat pellets): use one or the other
// ---------------------------------------------------------------------

pot_edge = edge + lid_clear + pot_margin;
pot_low = pool_h - lid_drop - pot_h;

function rot2(p, a) = [p[0] * cos(a) - p[1] * sin(a), p[0] * sin(a) + p[1] * cos(a)];

function pot_ok(p) =
    let(r = norm(p), h = pot_hole_d / 2)
    r + h <= cav_out - pot_margin &&
    r + 0.72 * h <= cav_at(pot_low) - 1 &&
    p[0] - h >= pot_edge && p[1] - h >= pot_edge &&
    norm(p - standpipe_pos) >= h + standpipe_d / 2 + 2 &&
    (norm(p - sock_pos) >= 0.8 * h + fixture_r + 1 || pot_low >= floor_t + 1.6 + fixture_h + 1) &&
    norm(p - [r_leg_top * cos(cable_ang), r_leg_top * sin(cable_ang)]) >= h + cable_d + 6;

function hex_pts(ox, oy, a) =
    let(p = pot_hole_d + pot_gap, h = p * sqrt(3) / 2, n = ceil(cav_out / h) + 2)
    [for (j = [-1:1:n]) for (i = [-2:1:n])
        let(q = rot2([ox + i * p + (abs(j) % 2) * p / 2, oy + j * h], a))
        if (pot_ok(q)) q];

function pot_layout() =
    let(p = pot_hole_d + pot_gap, h = p * sqrt(3) / 2,
        cands = [for (a = [0, 15, 30, 45]) for (u = [0:5]) for (v = [0:5])
            [u * p / 6, v * h / 6, a]],
        sets = [for (c = cands) hex_pts(c[0], c[1], c[2])],
        counts = [for (s = sets) len(s)],
        best = search(max(counts), counts)[0])
    sets[best];

pot_positions = pot_layout();

module lid() {
    linear_extrude(lid_t)
        difference() {
            sector2d(cav_out, lid_clear);
            for (p = pot_positions) translate(p) circle(d = pot_hole_d);
        }
}

grid_t = 2;
grid_slot = 5;        // slot width (roots go through, pellets stay on top)
grid_bar = 3;
grid_clear = 0.7;     // gap to the walls, and to the lid ledge on the way in
// legs as [along, across] the diagonal: clear of the fixture, weep holes and overflow pipe
grid_legs = [for (l = [[30, 12], [64, 36], [76, 12]], m = [-1, 1]) [l[0], m * l[1]]];
jet_block = false;    // pump quad grid: solid cap with a skirt over the flood fixture
jet_cap_d = 34;       // cap diameter (outside of the skirt)
jet_skirt_t = 1.6;
jet_skirt_z = 6;      // skirt bottom above the floor bottom: clears the fixture flange

module grid(jet = jet_block) {
    // Drops in past the lid ledge, so along the seams it is narrower than the
    // shelf: it rests on the shelf along the rim side and on six legs. Slots
    // run along the quad's diagonal, two cross bars tie them together.
    rr = cav_at(z_shelf) - grid_clear;
    e0 = max(shelf_w, ledge_w) + grid_clear;       // inset from the seam walls
    p = grid_slot + grid_bar;
    difference() {
        union() {
            linear_extrude(grid_t) difference() {
                union() {
                    difference() {
                        sector2d(rr + e0, e0);
                        intersection() {
                            sector2d(rr + e0, e0 + 3);     // 3 mm frame all round (the inset applies to the arc too)
                            rotate(-45) for (i = [-ceil(rr / p):ceil(rr / p)])
                                translate([i * p - grid_slot / 2, 0]) square([grid_slot, 2 * rr]);
                        }
                    }
                    intersection() {
                        sector2d(rr + e0, e0);
                        union() {
                            // the frame continues round every cutout, so no bar ends loose
                            offset(delta = 3) grid_cuts2d();
                            for (u = [30, 76]) rotate(45) translate([u - 1.5, -big / 2]) square([3, big]);
                            for (l = grid_legs) rotate(45) translate(l) circle(d = 15, $fn = 48);
                        }
                    }
                }
                grid_cuts2d();
            }
            for (l = grid_legs) rotate([0, 0, 45]) translate([l[0], l[1], 0]) grid_leg();
            // jet blocker: a solid cap over the flood fixture and a skirt round
            // it, so a jet from a cracked or loose fixture hits plastic and
            // runs back down. Printed legs up, so the skirt prints upward.
            if (jet) translate([sock_pos[0], sock_pos[1], 0]) difference() {
                cylinder(d = jet_cap_d, h = grid_t + z_shelf - jet_skirt_z, $fn = 96);
                translate([0, 0, grid_t]) cylinder(d = jet_cap_d - 2 * jet_skirt_t, h = big, $fn = 96);
            }
        }
        translate([0, 0, -1]) linear_extrude(big) grid_cuts2d();
    }
}

// a cross of two ribs on a solid pad: wide at the root, where a round pin
// snaps off along a layer line
module grid_leg() {
    h = z_shelf - floor_t;
    for (a = [0, 90]) rotate([0, 0, a]) hull() {
        translate([-6.5, -1.2, grid_t - 0.5]) cube([13, 2.4, 1]);
        translate([-4, -1.2, grid_t + h - 1]) cube([8, 2.4, 1]);
    }
    translate([0, 0, grid_t]) cylinder(d1 = 12, d2 = 4, h = 4, $fn = 32);
}

// what the grid must clear: the standpipe and its web to the corner, and the
// cable housing (both sides: the grid flips over)
module grid_cuts2d() {
    hull() {
        translate(standpipe_pos) circle(d = standpipe_d + 2 * grid_clear + 0.6, $fn = 64);
        translate([-1, -1]) square(1);
    }
    for (a = [cable_ang, 90 - cable_ang])
        rotate(a) translate([r_leg_top - cable_d - wall - 2.5, -(cable_w / 2 + wall + 1)])
            square([big, cable_w + 2 * wall + 2]);
}

// ---------------------------------------------------------------------
// reference bucket (never printed), bucket space: top at z = 0
// ---------------------------------------------------------------------

function rim_profile() =
    let(d = band_bot + 5, t = 1.5)
    [
        [-d * tanT, -d], [0, -crest_r],
        [crest_x - crest_r * 0.7, -crest_r * 0.3], [crest_x, 0],
        [crest_x + crest_r * 0.7, -crest_r * 0.3], [top_w, -crest_r],
        [mid_w, -mid_z], [mid_w, -band_top], [band_out - model_slack, -band_top], [band_out - model_slack, -band_bot],
        [band_out - model_slack - t, -band_bot], [band_out - model_slack - t, -band_top - t], [mid_w - t, -band_top - t],
        [mid_w - t, -mid_z - 0.6], [top_w - 0.5, -crest_r - 1.6], [t - d * tanT, -d]
    ];

module bucket_ref() {
    t = 1.5;
    rb = r_in - bucket_h * tanT;
    rotate_extrude($fn = 180) {
        translate([r_in, 0]) polygon(rim_profile());
        polygon([[r_in - (band_bot + 5) * tanT, -(band_bot + 5)],
                 [r_in - (band_bot + 5) * tanT + t, -(band_bot + 5)],
                 [rb + t, -bucket_h], [0, -bucket_h], [0, -bucket_h + t], [rb, -bucket_h + t]]);
    }
}
