/*
 * Tidegrow Tidepool: rim test clip.
 *
 * A short straight slice of the quad's rim channel, to get the fit on the
 * real bucket right before printing a full quad. Prints lying on its side
 * (the cross-section flat on the bed): few layers, nothing overhangs, and
 * the lip's layers run along it. Over 15 mm the rim's curve is ~0.3 mm, so a
 * straight piece tests the profile. The label says which version it is.
 *
 *   openscad -o rim_test.stl rim_test.scad
 *
 * Section (x = 0 is the inside face of the bucket wall at the top, + outward;
 * z = 0 is the top of the bucket):
 *
 *        _____/\_____       45 degree peak over the bucket's top edge
 *       |    /  \    |
 *  inner|   | rim|   | lip  inner leg inside the bucket, lip over the band
 *   leg |   |    |___|
 *
 * NOTE: LLM-generated, space indented until audited.
 */

/* [Bucket rim, as measured] */

rim_d = 215.5;        // diameter across the top edge, middle to middle (sets the curvature)
top_w = 2;            // rim thickness at the very top
mid_w = 5;            // rim thickness ...
mid_z = 5;            // ... this far below the top
band_w = 10;          // rim thickness across the band (wall + band), measured at the band
band_top = 11;        // band starts this far below the top
band_bot = 27;        // band ends this far below the top
taper = 5.5;          // bucket wall taper, degrees

/* [Clip] */

version = "R3";
clear = 0.3;          // gap between the inner leg and the bucket wall
clear_out = 0;        // extra gap at the band: channel = band_w + clear_out there
lip_len = 24;         // lip and inner leg reach this far below the top
lip_t = 2.4;
leg_t = 2.0;
roof_t = 3;           // material above the peak
arc_len = 15;         // length of the test piece along the rim (print height)

/* [Hidden] */
$fn = 48;
eps = 0.01;

crest_x = top_w / 2;                      // the rim's highest point
crest_r = top_w / 2;                      // assume a rounded top edge
// apex of the 45 degree roof: the rounded crest touches both slopes
apex_z = -crest_r + crest_r * sqrt(2);
x_in = -clear;                            // inner leg outer face (top)
z_band = (band_top + band_bot) / 2;
band_out = band_w - clear - z_band * tan(taper);  // band outside (model), from the wall's inside face at the top
x_out = (x_in - z_band * tan(taper)) + band_w + clear_out;   // lip inner face: gap at mid-band = band_w + clear_out
dx_taper = lip_len * tan(taper);
z_in = apex_z - (crest_x - x_in);         // roof meets the inner leg
z_out = apex_z - (x_out - crest_x);       // roof meets the lip
top_z = apex_z + roof_t;

function clip_profile() = [
    [x_in - dx_taper - leg_t, -lip_len],
    [x_in - dx_taper, -lip_len],
    [x_in, z_in],
    [crest_x, apex_z],
    [x_out, z_out],
    [x_out, -lip_len],
    [x_out + lip_t, -lip_len],
    [x_out + lip_t, top_z],
    [x_in - leg_t, top_z]
];

// the bucket rim, as modelled (for checks and pictures only): tapered wall,
// rounded top edge, flare to mid_w at mid_z, band out to band_w
function rim_profile() =
    let(d = band_bot + 5, t = 1.5)
    [
        [-d * tan(taper), -d],
        [0, -crest_r],
        [crest_x - crest_r * 0.7, -crest_r * 0.3],
        [crest_x, 0],
        [crest_x + crest_r * 0.7, -crest_r * 0.3],
        [top_w, -crest_r],
        [mid_w, -mid_z],
        [mid_w, -band_top],
        [band_out, -band_top],
        [band_out, -band_bot],
        [band_out - t, -band_bot],
        [band_out - t, -band_top - t],
        [mid_w - t, -band_top - t],
        [mid_w - t, -mid_z - 0.6],
        [top_w - 0.5, -crest_r - 1.6],
        [t - d * tan(taper), -d]
    ];

R = rim_d / 2 - top_w / 2;                // radius of the bucket's inside face
ang = arc_len / R * 180 / PI;

module on_arc(profile) {
    rotate([0, 0, -ang / 2]) rotate_extrude(angle = ang, $fn = 720)
        translate([R, 0]) polygon(profile);
}

module clip() {
    // straight extrusion of the profile; label engraved on the top face
    difference() {
        linear_extrude(arc_len) polygon(clip_profile());
        translate([(x_in - leg_t + x_out + lip_t) / 2, (top_z + apex_z) / 2 + 0.2, arc_len - 0.6])
            linear_extrude(1)
                text(version, size = 2.2, halign = "center", valign = "center",
                     font = "Liberation Sans:style=Bold");
        translate([x_out + lip_t / 2, -lip_len / 2, arc_len - 0.6])
            rotate([0, 0, 90]) linear_extrude(1)
                text(str("c", clear), size = 1.8, halign = "center", valign = "center",
                     font = "Liberation Sans:style=Bold");
    }
}

module report() {
    echo(str("RIMTEST ", version, ": gap at mid-band ", x_out - (x_in - z_band * tan(taper)),
        " mm (rim ", band_w, " mm + ", clear_out, "), gap at the top ", x_out - x_in,
        " mm, peak ", apex_z, " mm above the bucket top, lip ",
        lip_len, " mm, piece ", arc_len, " mm long"));
}

// Quarter template: a solid flat quarter plate the size of a quad, with the
// rim channel all along its arc (shortened to reach just onto the band). Prints upside down (plate on the bed, channel legs up); flip
// it over and hang it on the bucket: the plate lies just above the bucket
// top. Hang two side by side and push them together at the rim: their
// straight edges should meet all the way to the centre point.
seam_gap = 0.4;       // same as the quad
plate_t = 0.6;
tmpl_depth = 16;      // channel depth below the bucket top (the band starts at 11)
module quarter_template() {
    s0 = seam_gap / 2;
    r_band = R + x_in - leg_t;          // plate reaches the inner leg's inside face
    // upside down for printing: the top of the roof on the bed
    mirror([0, 0, 1]) translate([0, 0, -top_z]) difference() {
        union() {
            intersection() {
                rotate_extrude(angle = 90, $fn = 720) translate([R, 0]) difference() {
                    // hollow roof: 1.2 mm shells, legs stay solid
                    polygon(clip_profile());
                    offset(delta = -1.2) polygon(clip_profile());
                }
                translate([s0, s0, -tmpl_depth]) cube(400);   // shorter legs: reach just onto the band
            }
            translate([0, 0, top_z - plate_t]) linear_extrude(plate_t) intersection() {
                translate([s0, s0]) square(400);
                circle(r = r_band + 0.5, $fn = 360);
            }
        }
        // label, readable on the top once flipped
        translate([R * 0.45, R * 0.45, top_z - 0.5]) rotate(45) linear_extrude(1)
            mirror([0, 1, 0]) mirror([1, 0, 0]) rotate(180)
                text(str(version, " d", rim_d), size = 5, halign = "center", valign = "center",
                     font = "Liberation Sans:style=Bold");
    }
}

report();
part = "clip"; // [clip, quarter, check]
if (part == "clip")
    // print orientation: cross-section on the bed
    clip();
else if (part == "quarter")
    quarter_template();
else if (part == "check")
    intersection() { clip(); translate([0, 0, -1]) linear_extrude(arc_len + 2) polygon(rim_profile()); }
