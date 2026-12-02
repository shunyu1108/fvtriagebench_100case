# fvtriage_bench environment: lc_ctrl_fsm verified standalone.
# Uses -y so Jasper resolves the remaining lc_ctrl submodules automatically.
source $env(FB)/common/fvtriage_bench_lib.tcl
fvtriage_bench_start
analyze -sv09 +define+FPV_ON \
  -y $env(FB)/common/rtl +libext+.sv \
  +incdir+$env(FB)/common/rtl \
  [support prim_util_pkg.sv] \
  [support top_pkg.sv] \
  [support prim_mubi_pkg.sv] \
  [support prim_secded_pkg.sv] \
  [support lc_ctrl_state_pkg.sv] \
  [support lc_ctrl_reg_pkg.sv] \
  [support lc_ctrl_pkg.sv] \
  [support lc_ctrl_token_pkg.sv] \
  [support prim_flop.sv] \
  [dut     lc_ctrl_signal_decode.sv] \
  [dut     lc_ctrl_fsm.sv] \
  $env(FB)/env/lc_ctrl_fsm/lc_ctrl_fsm_env_assume.sv
elaborate -top lc_ctrl_fsm -disable_auto_bbox -optimize_implication_assert
fvtriage_bench_clock_reset
fvtriage_bench_prove
fvtriage_bench_dump
exit
