# fvtriage_bench environment: prim_mubi4_sync verified standalone.
# No official standalone cfg; elaborated directly, same pattern as prim_max_tree/prim_onehot_check.
source $env(FB)/common/fvtriage_bench_lib.tcl
fvtriage_bench_start
analyze -sv09 +define+FPV_ON \
  +incdir+$env(FB)/common/rtl \
  [support prim_util_pkg.sv] \
  [support prim_mubi_pkg.sv] \
  [support prim_flop.sv] \
  [support prim_cdc_rand_delay.sv] \
  [support prim_flop_2sync.sv] \
  [support prim_buf.sv] \
  [support prim_sec_anchor_buf.sv] \
  [support prim_xor2.sv] \
  [dut     prim_mubi4_sync.sv]
elaborate -top prim_mubi4_sync -disable_auto_bbox -optimize_implication_assert
fvtriage_bench_clock_reset
fvtriage_bench_prove
fvtriage_bench_dump
exit
