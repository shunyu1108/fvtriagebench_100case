# fvtriage_bench environment: prim_lfsr verified standalone.
# Official FPV target prim_lfsr_fpv (tb/prim_lfsr_tb.sv).
source $env(FB)/common/fvtriage_bench_lib.tcl
fvtriage_bench_start
analyze -sv09 +define+FPV_ON \
  +incdir+$env(FB)/common/rtl \
  [support prim_util_pkg.sv] \
  [support prim_cipher_pkg.sv] \
  [dut     prim_lfsr.sv] \
  $env(FB)/common/fpv/tb/prim_lfsr_tb.sv
elaborate -top prim_lfsr_tb -disable_auto_bbox -optimize_implication_assert
fvtriage_bench_clock_reset
fvtriage_bench_prove
fvtriage_bench_dump
exit
