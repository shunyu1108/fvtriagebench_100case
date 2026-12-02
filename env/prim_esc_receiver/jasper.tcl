# fvtriage_bench environment: prim_esc_receiver AND prim_esc_sender inside the
# official prim_esc_rxtx FPV testbench (dut: prim_esc_rxtx_tb, from
# top_earlgrey_fpv_prim_cfgs.hjson).  Both ends are real, with sigint error
# injection.  The tb narrows the receiver's timeout counter to 6 bits, as
# upstream does, to keep the state space tractable.
source $env(FB)/common/fvtriage_bench_lib.tcl
fvtriage_bench_start
analyze -sv09 +define+FPV_ON \
  +incdir+$env(FB)/common/rtl \
  [support prim_util_pkg.sv] \
  [support prim_count_pkg.sv] \
  [support prim_mubi_pkg.sv] \
  [support prim_esc_pkg.sv] \
  [support prim_cdc_rand_delay.sv] \
  [support prim_flop.sv] \
  [support prim_flop_2sync.sv] \
  [support prim_buf.sv] \
  [support prim_xnor2.sv] \
  [support prim_sec_anchor_buf.sv] \
  [support prim_sec_anchor_flop.sv] \
  [dut     prim_count.sv] \
  [dut     prim_diff_decode.sv] \
  [dut     prim_esc_sender.sv] \
  [dut     prim_esc_receiver.sv] \
  $env(FB)/common/fpv/vip/prim_esc_rxtx_assert_fpv.sv \
  $env(FB)/common/fpv/tb/prim_esc_rxtx_bind_fpv.sv \
  $env(FB)/common/fpv/tb/prim_esc_rxtx_tb.sv
elaborate -top prim_esc_rxtx_tb -disable_auto_bbox -optimize_implication_assert
fvtriage_bench_clock_reset
fvtriage_bench_prove
fvtriage_bench_dump
exit
