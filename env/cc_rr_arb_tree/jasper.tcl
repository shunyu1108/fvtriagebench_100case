# fvtriage_bench environment: cc_rr_arb_tree (pulp-platform/common_cells).
#
# Note the include path: pulp's assertion macros are NOT lowRISC's, and the two
# headers both define PRIM_ASSERT_SV.  The two source trees must never be
# analysed together.
source $env(FB)/common/fvtriage_bench_lib.tcl
fvtriage_bench_start
analyze -sv09 \
  +incdir+$env(FB)/common/rtl_pulp_inc \
  -y $env(FB)/common/rtl_pulp +libext+.sv \
  [dut assert_rpt_pkg.sv] \
  [dut cc_pkg.sv] \
  [dut cc_rr_arb_tree.sv]
elaborate -top cc_rr_arb_tree -disable_auto_bbox -optimize_implication_assert \
  -param NumIn 4 -param DataWidth 8 -param LockIn 1
fvtriage_bench_clock_reset
fvtriage_bench_prove
fvtriage_bench_dump
exit
