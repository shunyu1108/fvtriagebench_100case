# fvtriage_bench environment: edn_ack_sm verified standalone.
# No submodules; pure FSM.
source $env(FB)/common/fvtriage_bench_lib.tcl
fvtriage_bench_start
analyze -sv09 +define+FPV_ON \
  +incdir+$env(FB)/common/rtl \
  [support prim_flop.sv] \
  [support prim_sparse_fsm_flop.sv] \
  [dut     edn_ack_sm.sv] \
  $env(FB)/env/edn_ack_sm/edn_sm_env_assume.sv
elaborate -top edn_ack_sm -disable_auto_bbox -optimize_implication_assert
fvtriage_bench_clock_reset
fvtriage_bench_prove
fvtriage_bench_dump
exit
