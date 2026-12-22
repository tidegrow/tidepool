/*
 * Tidegrow Tidepool: assembly preview (bucket space, bucket top at z = 0).
 * NOTE: LLM-generated, space indented until audited.
 */
include <tidepool.scad>
view = "assembled"; // [assembled, exploded]
ex = view == "exploded";
color([0.86, 0.86, 0.83]) bucket_ref();
for (q = [0:3]) rotate([0, 0, 90 * q]) {
    up = ex && q == 0 ? 70 : 0;
    color(q == 0 ? [0.16, 0.45, 0.55] : [0.30, 0.32, 0.36])
        translate([0, 0, -z_rim + up]) quad();
    if (ex && q == 0)
        color([0.25, 0.62, 0.45]) translate([0, 0, -z_rim + z_shelf + grid_t + up + 45]) mirror([0, 0, 1]) mirror([1, -1, 0]) grid();
}
