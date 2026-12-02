# fvtriage_bench environment: sysrst_ctrl_detect verified standalone.
# No submodules, no packages beyond prim_util_pkg. 21 native assertions.
source $env(FB)/common/fvtriage_bench_lib.tcl
fvtriage_bench_start
analyze -sv09 +define+FPV_ON \
  +incdir+$env(FB)/common/rtl \
  [support prim_util_pkg.sv] \
  [support sysrst_ctrl_pkg.sv] \
  [dut     sysrst_ctrl_detect.sv]
elaborate -top sysrst_ctrl_detect -disable_auto_bbox -optimize_implication_assert
fvtriage_bench_clock_reset
fvtriage_bench_prove
fvtriage_bench_dump
exit
