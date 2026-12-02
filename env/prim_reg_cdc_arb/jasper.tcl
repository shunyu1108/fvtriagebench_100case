# fvtriage_bench environment: prim_reg_cdc_arb verified standalone.
#
# No official standalone cfg exists for this module, so it is elaborated
# directly (same pattern as the official prim_max_tree / prim_onehot_check
# cfgs).  It is a genuine two-clock CDC block, so the clock/reset setup names
# both domains explicitly instead of using the shared single-clock helper.
# DstWrReq is set to 1 so that the hardware-write arbitration path -- the thing
# the native assertions are about -- is actually generated.
source $env(FB)/common/fvtriage_bench_lib.tcl
fvtriage_bench_start
analyze -sv09 +define+FPV_ON \
  +incdir+$env(FB)/common/rtl \
  [support prim_util_pkg.sv] \
  [support prim_cdc_rand_delay.sv] \
  [support prim_flop.sv] \
  [support prim_flop_2sync.sv] \
  [support prim_sync_reqack.sv] \
  [dut     prim_reg_cdc_arb.sv] \
  $env(FB)/env/prim_reg_cdc_arb/prim_reg_cdc_arb_env_assume.sv
elaborate -top prim_reg_cdc_arb -disable_auto_bbox -optimize_implication_assert \
  -param DstWrReq 1
clock clk_src_i
clock clk_dst_i -factor 2
reset -expr {!rst_src_ni !rst_dst_ni}
clock -rate -default clk_src_i
fvtriage_bench_prove
fvtriage_bench_dump
exit
