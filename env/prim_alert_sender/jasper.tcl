# fvtriage_bench environment: prim_alert_sender inside the official prim_alert_rxtx
# FPV testbench (dut: prim_alert_rxtx_tb, from top_earlgrey_fpv_prim_cfgs.hjson).
# The sender is verified against a real prim_alert_receiver with sigint error
# injection, exactly as upstream does.  The official after_load script
# (rxtx_after_load.tcl) is sourced too -- it marks the ValidState_A properties
# as helpers and moves the parasitic-state properties into a FreeFsm task with
# stopats.  Both tasks are proven.
source $env(FB)/common/fvtriage_bench_lib.tcl
fvtriage_bench_start
analyze -sv09 +define+FPV_ON \
  +incdir+$env(FB)/common/rtl \
  [support prim_util_pkg.sv] \
  [support prim_mubi_pkg.sv] \
  [support prim_alert_pkg.sv] \
  [support prim_cdc_rand_delay.sv] \
  [support prim_flop.sv] \
  [support prim_flop_2sync.sv] \
  [support prim_buf.sv] \
  [support prim_xnor2.sv] \
  [support prim_sec_anchor_buf.sv] \
  [support prim_sec_anchor_flop.sv] \
  [dut     prim_diff_decode.sv] \
  [dut     prim_alert_sender.sv] \
  [support prim_alert_receiver.sv] \
  $env(FB)/common/fpv/vip/prim_alert_rxtx_assert_fpv.sv \
  $env(FB)/common/fpv/tb/prim_alert_rxtx_bind_fpv.sv \
  $env(FB)/common/fpv/tb/prim_alert_rxtx_tb.sv
elaborate -top prim_alert_rxtx_tb -disable_auto_bbox -optimize_implication_assert
set cov_tasks "<embedded>"
source $env(FB)/common/fpv/tb/rxtx_after_load.tcl
fvtriage_bench_clock_reset
set_proofgrid_per_engine_max_local_jobs 2
get_reset_info -x_value -with_reset_pin
prove -all -time_limit $env(TIME_LIMIT)
prove -task FreeFsm -time_limit $env(TIME_LIMIT)
report
fvtriage_bench_dump
exit
