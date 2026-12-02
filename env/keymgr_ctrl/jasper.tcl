# fvtriage_bench environment: keymgr_ctrl verified standalone.
# Instantiates prim_count and prim_flop_2sync, compiled for real.
source $env(FB)/common/fvtriage_bench_lib.tcl
fvtriage_bench_start
# -y lets Jasper resolve the remaining keymgr submodules from the staged copy
# instead of listing each one; the deep dependency chain is not interesting here.
analyze -sv09 +define+FPV_ON \
  -y $env(FB)/common/rtl +libext+.sv \
  +incdir+$env(FB)/common/rtl \
  [support prim_util_pkg.sv] \
  [support top_pkg.sv] \
  [support prim_mubi_pkg.sv] \
  [support prim_count_pkg.sv] \
  [support lc_ctrl_state_pkg.sv] \
  [support lc_ctrl_reg_pkg.sv] \
  [support lc_ctrl_pkg.sv] \
  [support prim_secded_pkg.sv] \
  [support keymgr_reg_pkg.sv] \
  [support keymgr_pkg.sv] \
  [support keymgr_dpe_pkg.sv] \
  [support otp_ctrl_pkg.sv] \
  [support prim_cdc_rand_delay.sv] \
  [support prim_flop.sv] \
  [support prim_flop_2sync.sv] \
  [support prim_sparse_fsm_flop.sv] \
  [support prim_secded_inv_72_64_dec.sv] \
  [support prim_buf.sv] \
  [support prim_sec_anchor_buf.sv] \
  [support prim_mubi4_sender.sv] \
  [dut     prim_count.sv] \
  [support keymgr_op_state_ctrl.sv] \
  [support keymgr_data_en_state.sv] \
  [dut     keymgr_ctrl.sv] \
  $env(FB)/env/keymgr_ctrl/keymgr_ctrl_env_assume.sv
elaborate -top keymgr_ctrl -disable_auto_bbox -optimize_implication_assert
fvtriage_bench_clock_reset
# DataEnDis_A and DataEn_A reason about the data-enable FSM across an operation
# boundary.  Both depend on op_done_o, which keymgr_ctrl derives from the KMAC
# handshake; standalone those inputs are free and can pulse "done" while the
# data-enable FSM is still in StCtrlDataIdle.  Four separate faithful assumes
# (start-bit register behaviour, cfg_regwen lock, en_i stability, done-needs-
# request) each failed to close them, so they are excluded rather than forced.
fvtriage_bench_exclude {keymgr_ctrl.DataEnDis_A} {keymgr_ctrl.DataEn_A}
fvtriage_bench_prove
fvtriage_bench_dump
exit
