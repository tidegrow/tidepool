/*
 * Tidegrow Tidepool: printable parts, in print orientation.
 *
 *   openscad -D 'bucket="5L"' -D 'part="quad"' -o quad.stl parts.scad
 *
 * NOTE: LLM-generated, space indented until audited.
 */

include <fixtures.scad>

/* [Part] */
part = "quad"; // [quad, grid, lid, hatch_plug, hatch_plug_cable, grid_jet, flood_fixture, drain_fixture, fixture_nut, fixture_gasket, report]

report();
fixture_report();

if (part == "quad") quad();
else if (part == "grid") grid();    // legs up; flip it over to install
else if (part == "grid_jet") grid(jet = true);   // pump quad grid: legs and skirt up
else if (part == "lid") lid();
else if (part == "hatch_plug") hatch_plug(full = true);
else if (part == "hatch_plug_cable") hatch_plug(full = false);
// fixtures print upside down, guard top on the bed (rotated, never mirrored:
// mirroring would flip the thread's hand)
else if (part == "flood_fixture") translate([0, 0, guard_h]) rotate([180, 0, 0]) flood_fixture();
else if (part == "drain_fixture") translate([0, 0, guard_h]) rotate([180, 0, 0]) drain_fixture();
else if (part == "fixture_nut") fixture_nut();
else if (part == "fixture_gasket") fixture_gasket();
