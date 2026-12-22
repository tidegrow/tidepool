# Tidegrow Tidepool build
#   make                 STLs into stl/
#   make check           bed fit, watertight meshes, assembly fit and lift-out
#   make rim_test        rim fit test clip into stl/
#   make sim             flood and drain simulation
#   make BUCKET=10L      other bucket preset (10L is untested, see README)

OPENSCAD ?= openscad
PYTHON ?= python3
BUCKET ?= 5L
PARTS = quad grid grid_jet lid hatch_plug hatch_plug_cable flood_fixture drain_fixture fixture_nut fixture_gasket

lc = $(shell echo $(BUCKET) | tr A-Z a-z)
STLS = $(foreach p,$(PARTS),stl/$(p)_$(lc).stl)
SRC = 3d/tidepool.scad 3d/fixtures.scad 3d/parts.scad

all: $(STLS)

stl/%_$(lc).stl: $(SRC)
	@mkdir -p stl
	$(OPENSCAD) -q -D 'bucket="$(BUCKET)"' -D 'part="$*"' -o $@ 3d/parts.scad
	$(PYTHON) tools/stl_bin.py $@

check: all
	$(PYTHON) tools/check_stl.py $(STLS)
	$(PYTHON) tools/check_fit.py $(BUCKET)

rim_test: stl/rim_test.stl

stl/rim_test.stl: 3d/rim_test.scad
	@mkdir -p stl
	$(OPENSCAD) -q -o $@ $<
	$(PYTHON) tools/stl_bin.py $@

sim:
	$(PYTHON) sim/tidesim.py --bucket $(BUCKET)

clean:
	rm -rf stl

.PHONY: all check rim_test sim clean
