/*
 * Tidegrow Tidepool: items placed in bucket space (bucket top at z = 0),
 * for the fit check, the simulator and renders.
 *
 *   openscad -D 'item="quad"' -D 'q=0' -o quad0.stl export.scad
 *   openscad -D 'item="params"' -o params.csg export.scad   # PARAMS{...}PARAMS on stderr
 *
 * NOTE: LLM-generated, space indented until audited.
 */

include <fixtures.scad>

item = "quad"; // [params, quad, lid, grid, grid_jet, flood_fixture, drain_fixture, fixture_nut, bucket, water_pool, water_res]
q = 0;               // quadrant 0..3
lift = 0;            // raise a part (fit checks)
explode = 0;         // 0..1
cut = false;         // half-section (renders)
res_level = 0.55;    // reservoir fill, fraction of the depth below the quads

module cut_away() {
    if (cut) rotate([0, 0, 45]) translate([-big / 2, -big, -big / 2]) cube(big);
}

module place(dz = 0) {
    rotate([0, 0, 90 * q]) translate([explode * 45, explode * 45, -z_rim + lift + dz]) children();
}

module emit() {
    if (item == "quad")
        place(explode * 10) quad();
    else if (item == "lid")
        place(explode * 95 + z_lid) lid();
    else if (item == "flood_fixture" || item == "drain_fixture" || item == "fixture_nut")
        place(explode * 10) translate([sock_pos[0], sock_pos[1], floor_t + 1.6]) {
            if (item == "flood_fixture") flood_fixture();
            if (item == "drain_fixture") drain_fixture();
            // turned so its thread meets the spigot's
            if (item == "fixture_nut") translate([0, 0, -grip - nut_h])
                rotate([0, 0, -360 * (thread_len - grip - nut_h - 1) / thread_p]) fixture_nut();
        }
    else if (item == "grid" || item == "grid_jet")
        // installed upside down: legs on the floor, grid top at the shelf + grid_t
        place(explode * 60 + z_shelf + grid_t) mirror([0, 0, 1]) mirror([1, -1, 0]) grid(jet = item == "grid_jet");
    else if (item == "bucket")
        translate([0, 0, -explode * 70]) bucket_ref();
    else if (item == "water_pool")
        place(explode * 10) intersection() {
            linear_extrude(z_crest - 0.3) sector2d(cav_at(0) - 0.2, edge + 0.2);
            translate([0, 0, floor_t]) cylinder(r = big, h = big);
        }
    else if (item == "water_res") {
        d_tray = z_rim;                                 // quad floor depth below the rim
        top_d = d_tray + (bucket_h - d_tray) * (1 - res_level);
        r_at = function(d) r_in - d * tanT - 0.3;
        rotate_extrude($fn = 160) polygon([
            [0, -bucket_h + 2], [r_at(bucket_h - 2), -bucket_h + 2],
            [r_at(top_d), -top_d], [0, -top_d]]);
    }
}

difference() {
    emit();
    cut_away();
}

if (item == "params")
    echo(str("PARAMS{",
        "\"rim_r\":", rim_d / 2, ",\"r_in\":", r_in, ",\"bucket_h\":", bucket_h,
        ",\"pool_h\":", pool_h, ",\"pool_z\":", -z_rim, ",\"z_lid\":", z_lid,
        ",\"lid_t\":", lid_t, ",\"floor_t\":", floor_t, ",\"z_crest\":", z_crest,
        ",\"r_out\":", r_out, ",\"edge\":", edge, ",\"cav_out\":", cav_out,
        ",\"pot_hole_d\":", pot_hole_d, ",\"pot_h\":", pot_h,
        ",\"flood_h\":", flood_h, ",\"weir_w\":", weir_w,
        ",\"bucket_taper\":", taper, ",\"pillar_ang\":", 45, ",\"pillar_z\":", pillar_z,
        ",\"cavity\":", cavity(), ",\"z_safe\":", z_safe, ",\"standpipe_id\":", standpipe_d - 2 * 1.2,
        ",\"socket_boss_h\":", 1.6, ",\"drain_d\":", drain_d, ",\"drain_drop\":", thread_len + 4 - grip,
        ",\"weep_d\":", weep_d, ",\"weeps\":", len(weep_pos),
        ",\"pots\":", pot_positions, "}PARAMS"));
