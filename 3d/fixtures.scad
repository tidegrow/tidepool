/*
 * Tidegrow Tidepool: floor fixtures for the 22 mm quad socket.
 *
 *   flood_fixture   pump inlet: guard above the floor, 10 mm ID tube below
 *   drain_fixture   drain: guard above the floor, calibrated orifice below
 *   fixture_nut     clamps either fixture to the floor from underneath
 *   fixture_gasket  optional flat seal under the flange (TPU, or leave out)
 *
 * Each fixture drops into the socket from above, its flange on the socket
 * boss, and a hand nut underneath pulls the flange down onto the boss. The
 * guard is a slotted cage that keeps roots, peat and clay pebbles out of the
 * fixture; its solid top turns the pump's jet sideways so the quad floods
 * gently. A plug of filter foam fits inside the cage if wanted.
 *
 * Fixtures print upside down (guard top on the bed): every overhang is 45
 * degrees or less and the flange's sealing face comes out as a flat top
 * surface. The thread is an eccentric-circle thread, no supports.
 *
 * Coordinates: z = 0 is the flange's sealing face, + up into the quad.
 *
 * NOTE: LLM-generated, space indented until audited.
 */

include <tidepool.scad>

/* [Fixtures] */
tube_id = 10;         // pump tube inner diameter
tail_len = 18;        // tube tail length
drain_d = 4;          // drain orifice; drill out to calibrate (up to bore_d; weeps drain too)
guard_d = 2 * fixture_r;   // guard cage outside diameter (fixture_r in tidepool.scad)
guard_h = fixture_h;   // guard top above the boss top (fixture_h in tidepool.scad)
guard_wall = 1.6;
slot_w = 1.2;         // cage slot width: roots and media stay out
slots = 20;
flange_d = 27;        // sits on the 28 mm boss
flange_t = 0.8;       // flat part of the flange (a 45 degree cone rises from it)
thread_d = 21.4;      // major diameter, in the 22 mm socket
thread_p = 4;         // pitch
thread_e = 0.8;       // eccentric offset = half the thread depth
thread_clear = 0.5;   // nut radial clearance
nut_h = 6;
nut_d = 32;
gasket_t = 0.8;
bore_d = 7;           // fixture bore

/* [Hidden] */
grip = floor_t + 1.6;                     // socket depth: floor + boss
thread_len = grip + gasket_t + nut_h + 2.5;
cone_top = flange_t + (flange_d - guard_d) / 2;
assert(floor_t + 1.6 + guard_h < z_shelf - 1, "guard reaches the grid");
assert(thread_d < socket_d - 0.4, "thread too fat for the socket");

// eccentric-circle thread: a circle off the axis, twisted as it is extruded.
// Left-hand (the first fixtures printed that way): the nut tightens turning
// anticlockwise as seen from below. Parts must not be mirrored for printing,
// or the thread changes hand: rotate them instead.
module ecc_thread(d_major, h, clear = 0) {
    r = (d_major - 2 * thread_e) / 2 + clear;
    linear_extrude(h, twist = 360 * h / thread_p, slices = ceil(h / thread_p * 48), convexity = 4)
        translate([thread_e, 0]) circle(r = r, $fn = 64);
}

module guard_cage() {
    difference() {
        union() {
            cylinder(d = flange_d, h = flange_t, $fn = 96);
            translate([0, 0, flange_t]) cylinder(d1 = flange_d, d2 = guard_d, h = cone_top - flange_t, $fn = 96);
            cylinder(d = guard_d, h = guard_h, $fn = 96);
        }
        // chamber: a 45 degree funnel up from the bore, then the cage
        ri = guard_d / 2 - guard_wall;
        translate([0, 0, -0.01]) cylinder(r1 = bore_d / 2, r2 = ri, h = ri - bore_d / 2, $fn = 64);
        translate([0, 0, ri - bore_d / 2 - 0.02]) cylinder(r = ri, h = guard_h - 1.2 - (ri - bore_d / 2), $fn = 64);
        // slots through the cage and the flange cone
        for (i = [0:slots - 1]) rotate([0, 0, i * 360 / slots])
            translate([bore_d / 2 + 0.5, -slot_w / 2, flange_t + 0.4]) cube([flange_d, slot_w, guard_h - 1.2 - flange_t - 0.4]);
    }
}

module fixture_body() {
    guard_cage();
    // threaded spigot through the floor
    translate([0, 0, -thread_len]) difference() {
        ecc_thread(thread_d, thread_len);
        translate([0, 0, -1]) cylinder(d = bore_d, h = thread_len + 2, $fn = 48);
    }
}

module flood_fixture() {
    tail_od = tube_id + 0.6;
    ridge = 0.5;
    difference() {
        union() {
            fixture_body();
            // tube tail with two push-on ridges (sharp side towards the floor)
            translate([0, 0, -thread_len - tail_len]) {
                cylinder(d = tail_od, h = tail_len + 0.01, $fn = 64);
                for (k = [0, 1]) translate([0, 0, 2 + k * 6])
                    cylinder(d1 = tail_od - 0.4, d2 = tail_od + 2 * ridge, h = 3.5, $fn = 64);
            }
            // 45 degree shoulder from the tail to the thread
            translate([0, 0, -thread_len - 0.01]) mirror([0, 0, 1])
                cylinder(d1 = thread_d - 2 * thread_e - 2, d2 = tail_od, h = (thread_d - 2 * thread_e - 2 - tail_od) / 2, $fn = 64);
        }
        translate([0, 0, -thread_len - tail_len - 1]) cylinder(d = bore_d, h = tail_len + thread_len + 1, $fn = 48);
    }
}

module drain_fixture() {
    tip = 4;
    difference() {
        union() {
            fixture_body();
            translate([0, 0, -thread_len - tip]) cylinder(d = bore_d + 3, h = tip + 0.01, $fn = 48);
        }
        // bore narrows at 45 degrees to the orifice, which runs 1 mm straight
        cone = (bore_d - drain_d) / 2;
        translate([0, 0, -thread_len - tip + 1]) cylinder(d1 = drain_d, d2 = bore_d, h = cone, $fn = 48);
        translate([0, 0, -thread_len - tip + 1 + cone - 0.01]) cylinder(d = bore_d, h = thread_len + tip, $fn = 48);
        if (drain_d > 0) translate([0, 0, -thread_len - tip - 1]) cylinder(d = drain_d, h = 3, $fn = 24);
    }
}

module fixture_nut() {
    difference() {
        union() {
            cylinder(d = nut_d - 2, h = nut_h, $fn = 96);
            // grip ribs
            for (i = [0:17]) rotate([0, 0, i * 20]) translate([nut_d / 2 - 1.5, 0, 0])
                cylinder(d = 3, h = nut_h, $fn = 16);
        }
        translate([0, 0, -1]) ecc_thread(thread_d, nut_h + 2, thread_clear);
        // lead-in chamfers
        translate([0, 0, -0.01]) cylinder(d1 = thread_d + 1, d2 = thread_d - 2 * thread_e, h = 1.4, $fn = 64);
        translate([0, 0, nut_h - 1.4 + 0.01]) cylinder(d1 = thread_d - 2 * thread_e, d2 = thread_d + 1, h = 1.4, $fn = 64);
    }
}

module fixture_gasket() {
    difference() {
        cylinder(d = flange_d, h = gasket_t, $fn = 96);
        translate([0, 0, -1]) cylinder(d = thread_d + 0.6, h = gasket_t + 2, $fn = 96);
    }
}

// installed in a quad (pool space), for checks and pictures
module fixture_installed(kind = "flood") {
    translate([sock_pos[0], sock_pos[1], floor_t + 1.6]) {
        if (kind == "flood") flood_fixture(); else drain_fixture();
        translate([0, 0, -grip - nut_h]) fixture_nut();
    }
}

module fixture_report() {
    a_slots = slots * slot_w * (guard_h - 1.2 - flange_t - 0.4);
    echo(str("FIXTURES: thread ", thread_d, "x", thread_p, " (", thread_len, " mm), guard top ",
        floor_t + 1.6 + guard_h, " mm above the floor bottom (grid at ", z_shelf, "), slot area ",
        a_slots, " mm2 vs bore ", PI * bore_d * bore_d / 4, " mm2, drain orifice ", drain_d, " mm"));
}
