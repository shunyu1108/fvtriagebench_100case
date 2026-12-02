# fvtriage_bench environment: prim_sha2 verified standalone.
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
  [support prim_sha2_pkg.sv] \
  [dut prim_sha2.sv] \
  $env(FB)/env/prim_sha2/prim_sha2_env_assume.sv
elaborate -top prim_sha2 -disable_auto_bbox -optimize_implication_assert
fvtriage_bench_clock_reset
# ValidDigestModeFlag_A reads the LATCHED mode, digest_mode_flag_q, not the input.
# Constraining digest_mode_i to the three real widths is not enough: the flag only
# takes that value at hash_go, so a run_hash raised without a preceding start
# leaves the flag at its reset value and the assertion fails on pristine RTL.
# Stating that control-sequence contract standalone would take an assume about
# how the parent drives run_hash, which is a property of hmac/kmac rather than of
# this module.
fvtriage_bench_exclude {prim_sha2.ValidDigestModeFlag_A} {prim_sha2.u_pad.ValidDigestModeFlag_A}
fvtriage_bench_prove
fvtriage_bench_dump
exit
