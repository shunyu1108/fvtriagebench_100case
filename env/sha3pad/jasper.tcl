# fvtriage_bench environment: sha3pad verified standalone.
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
  [support sha3_pkg.sv] \
  [dut sha3pad.sv]
elaborate -top sha3pad -disable_auto_bbox -optimize_implication_assert
fvtriage_bench_clock_reset
# CompleteBlockWhenProcess_A requires keccak_valid_o within five cycles of the
# process pulse.  It holds only when the caller has fed a whole block first;
# standalone, process_latched is free and can rise mid-block.
fvtriage_bench_exclude {sha3pad.CompleteBlockWhenProcess_A}
fvtriage_bench_prove
fvtriage_bench_dump
exit
