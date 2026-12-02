# fvtriage_bench environment: csrng_cmd_stage verified standalone.
#
# csrng_cmd_stage is one application-interface command staging block of csrng.
# Verifying it standalone avoids modelling TL-UL and the csrng core entirely:
# the command / genbits / arbiter ports are simply free inputs and outputs.
#
# The two prim_fifo_sync instances and the prim_count are compiled for real
# rather than blackboxed -- they are tiny here (the command FIFO is a few
# entries and the genbits FIFO is depth 1) and blackboxing them would destroy
# exactly the FIFO-occupancy reasoning that CsrngCmdStageGenbitsFifoFull_A is
# about.
#
# See env_notes.md for the environment assumptions.

source $env(FB)/common/fvtriage_bench_lib.tcl

fvtriage_bench_start

# PrimCountFpv leaves prim_count's fpv_force as a free variable (exactly as the
# official prim_count_*_fpv configs in top_earlgrey_fpv_prim_cfgs.hjson do).
# Without it cmd_gen_cnt_err_o is a constant zero, local_escalate can never
# fire, the sparse FSM can never reach Error, and both error-state assertions
# are vacuously proven (verified: their precondition covers come back
# "unreachable").  With it they are still proven and their preconditions are
# covered.  prim_count's own assertions are disable_iff'd on the forced error,
# so they are unaffected.
analyze -sv09 +define+FPV_ON+PrimCountFpv \
  +incdir+$env(FB)/common/rtl \
  [support prim_util_pkg.sv] \
  [support prim_count_pkg.sv] \
  [support csrng_reg_pkg.sv] \
  [support entropy_src_pkg.sv] \
  [support csrng_pkg.sv] \
  [support prim_flop.sv] \
  [support prim_sparse_fsm_flop.sv] \
  [dut     prim_count.sv] \
  [dut     prim_fifo_sync_cnt.sv] \
  [dut     prim_fifo_sync.sv] \
  [dut     csrng_cmd_stage.sv] \
  $env(FB)/env/csrng_cmd_stage/csrng_cmd_stage_env_assume.sv

elaborate -top csrng_cmd_stage -disable_auto_bbox -optimize_implication_assert

fvtriage_bench_clock_reset
fvtriage_bench_prove
fvtriage_bench_dump
exit
