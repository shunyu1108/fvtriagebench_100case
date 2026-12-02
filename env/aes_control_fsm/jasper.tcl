# fvtriage_bench environment: aes_control_fsm verified standalone.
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
  [support aes_reg_pkg.sv] \
  [support aes_pkg.sv] \
  [support prim_buf.sv] \
  [support prim_sec_anchor_buf.sv] \
  [dut     aes_control_fsm.sv] \
  $env(FB)/env/aes_control_fsm/aes_ctrl_env_assume.sv
elaborate -top aes_control_fsm -disable_auto_bbox -optimize_implication_assert
fvtriage_bench_clock_reset
fvtriage_bench_prove
fvtriage_bench_dump
exit
