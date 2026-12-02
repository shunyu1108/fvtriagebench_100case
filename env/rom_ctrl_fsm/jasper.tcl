# fvtriage_bench environment: rom_ctrl_fsm verified standalone.
#
# rom_ctrl_fsm is the ROM checker FSM inside rom_ctrl.  Verifying it standalone
# avoids TL-UL, the scrambled ROM and the real KMAC block: the kmac_* and rom_*
# ports are simply free inputs and outputs.
#
# Its two submodules (rom_ctrl_counter, rom_ctrl_compare) are compiled for real
# rather than blackboxed, because both target assertions are about the
# relationship between the counter outputs and the KMAC handshake -- blackboxing
# the counter would make them vacuous.
#
# Default parameters are used: RomDepth = 16, TopCount = 8.  These are the
# module's own defaults and keep the state space small; the real rom_ctrl
# instantiates a much larger ROM, but the FSM logic under test is
# parameter-independent.
#
# See env_notes.md for the environment assumptions.

source $env(FB)/common/fvtriage_bench_lib.tcl

fvtriage_bench_start

analyze -sv09 +define+FPV_ON \
  +incdir+$env(FB)/common/rtl \
  [support prim_util_pkg.sv] \
  [support prim_mubi_pkg.sv] \
  [support prim_count_pkg.sv] \
  [support rom_ctrl_pkg.sv] \
  [support prim_buf.sv] \
  [support prim_sec_anchor_buf.sv] \
  [support prim_flop.sv] \
  [support prim_sparse_fsm_flop.sv] \
  [support prim_mubi4_sender.sv] \
  [dut     prim_count.sv] \
  [dut     rom_ctrl_counter.sv] \
  [support rom_ctrl_compare.sv] \
  [dut     rom_ctrl_fsm.sv]

elaborate -top rom_ctrl_fsm -disable_auto_bbox -optimize_implication_assert

fvtriage_bench_clock_reset
fvtriage_bench_prove
fvtriage_bench_dump
exit
