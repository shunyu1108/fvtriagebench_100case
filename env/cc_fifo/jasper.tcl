# fvtriage_bench environment: cc_fifo (pulp-platform).
#
# pulp's assertion macros are not lowRISC's and both define PRIM_ASSERT_SV, so
# this environment reads only common/rtl_pulp -- never the OpenTitan tree.
source $env(FB)/common/fvtriage_bench_lib.tcl
fvtriage_bench_start
analyze -sv09 \
  +incdir+$env(FB)/common/rtl_pulp_inc \
  -y $env(FB)/common/rtl_pulp +libext+.sv \
  [dut assert_rpt_pkg.sv] \
  [dut cc_pkg.sv] \
  [dut cc_fifo_properties.sv] \
  [dut cc_fifo.sv] \
  $env(FB)/env/cc_fifo/cc_fifo_env_assume.sv
elaborate -top cc_fifo -disable_auto_bbox -optimize_implication_assert \
  -param DataWidth 8 -param Depth 4
fvtriage_bench_clock_reset
fvtriage_bench_prove
fvtriage_bench_dump
exit
