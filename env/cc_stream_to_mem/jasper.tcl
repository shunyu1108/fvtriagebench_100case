# fvtriage_bench environment: cc_stream_to_mem (pulp-platform).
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
  [dut cc_stream_to_mem.sv] \
  $env(FB)/env/cc_stream_to_mem/cc_stream_to_mem_env_assume.sv
elaborate -top cc_stream_to_mem -disable_auto_bbox -optimize_implication_assert \
  -param BufDepth 2
fvtriage_bench_clock_reset
fvtriage_bench_prove
fvtriage_bench_dump
exit
