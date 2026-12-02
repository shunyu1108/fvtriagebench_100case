# fvtriage_bench environment: prim_alert_receiver verified standalone.
source $env(FB)/common/fvtriage_bench_lib.tcl
fvtriage_bench_start
analyze -sv09 +define+FPV_ON \
  +incdir+$env(FB)/common/rtl \
  -y $env(FB)/common/rtl +libext+.sv \
  [support prim_util_pkg.sv] \
  [support top_pkg.sv] \
  [support prim_mubi_pkg.sv] \
  [support prim_secded_pkg.sv] \
  [support prim_count_pkg.sv] \
  [support lc_ctrl_state_pkg.sv] \
  [support lc_ctrl_reg_pkg.sv] \
  [support lc_ctrl_pkg.sv] \
  [support prim_alert_pkg.sv] \
  [support prim_mubi_pkg.sv] \
  [dut prim_diff_decode.sv] \
  [dut prim_alert_receiver.sv]
elaborate -top prim_alert_receiver -disable_auto_bbox -optimize_implication_assert
fvtriage_bench_clock_reset
fvtriage_bench_prove
fvtriage_bench_dump
exit
