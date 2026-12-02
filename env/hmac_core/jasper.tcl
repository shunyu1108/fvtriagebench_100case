# fvtriage_bench environment: hmac_core verified standalone.
#
# hmac_core instantiates NO submodules -- it is the HMAC control FSM plus the
# ipad/opad key expansion, and the actual SHA-2 engine sits outside it in
# hmac.sv.  So there is nothing to blackbox and no TL-UL to model: the module's
# sha_* / fifo_* ports are simply free inputs/outputs.
#
# See env_notes.md for the environment assumptions.

source $env(FB)/common/fvtriage_bench_lib.tcl

fvtriage_bench_start

analyze -sv09 +define+FPV_ON \
  +incdir+$env(FB)/common/rtl \
  [support prim_util_pkg.sv] \
  [support prim_sha2_pkg.sv] \
  [dut     hmac_core.sv] \
  $env(FB)/env/hmac_core/hmac_core_env_assume.sv

elaborate -top hmac_core -disable_auto_bbox -optimize_implication_assert

fvtriage_bench_clock_reset
fvtriage_bench_prove
fvtriage_bench_dump
exit
