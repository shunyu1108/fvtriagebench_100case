# fvtriage_bench environment: usbdev_linkstate verified standalone.
# Instantiates prim_filter.
source $env(FB)/common/fvtriage_bench_lib.tcl
fvtriage_bench_start
analyze -sv09 +define+FPV_ON \
  +incdir+$env(FB)/common/rtl \
  [support prim_util_pkg.sv] \
  [support prim_filter.sv] \
  [dut     usbdev_linkstate.sv]
elaborate -top usbdev_linkstate -disable_auto_bbox -optimize_implication_assert
# This top's clock port is clk_48mhz_i, not clk_i, so the shared single-clock
# helper does not apply; same convention, explicit name.
clock clk_48mhz_i -both_edges
reset -expr {!rst_ni}
clock -rate -default clk_48mhz_i
fvtriage_bench_prove
fvtriage_bench_dump
exit
