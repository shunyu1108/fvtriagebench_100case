# fvtriage_bench environment: tlul_sram_byte verified standalone.
# Byte-access helper on the TL-UL to SRAM path.
source $env(FB)/common/fvtriage_bench_lib.tcl
fvtriage_bench_start
analyze -sv09 +define+FPV_ON \
  +incdir+$env(FB)/common/rtl \
  [support prim_util_pkg.sv] \
  [support top_pkg.sv] \
  [support prim_mubi_pkg.sv] \
  [support prim_secded_pkg.sv] \
  [support tlul_pkg.sv] \
  [support prim_count_pkg.sv] \
  [support prim_buf.sv] \
  [support prim_flop.sv] \
  [support prim_sparse_fsm_flop.sv] \
  [support prim_sec_anchor_buf.sv] \
  [support prim_and2.sv] \
  [support prim_secded_inv_39_32_enc.sv] \
  [support prim_secded_inv_39_32_dec.sv] \
  [support prim_secded_inv_64_57_enc.sv] \
  [support prim_secded_inv_64_57_dec.sv] \
  [dut     prim_count.sv] \
  [dut     prim_fifo_sync_cnt.sv] \
  [dut     prim_fifo_sync.sv] \
  [support tlul_data_integ_enc.sv] \
  [support tlul_data_integ_dec.sv] \
  [support tlul_rsp_intg_gen.sv] \
  [support tlul_cmd_intg_chk.sv] \
  [support tlul_err.sv] \
  [dut     tlul_sram_byte.sv] \
  $env(FB)/env/tlul_sram_byte/sram_sink_env_assume.sv
# All 9 native assertions live inside "if (EnableIntg)" / "if (EnableReadback)"
# generate blocks, both of which default to 0.  With the defaults the module
# elaborates with ZERO assertions, so both features are enabled explicitly --
# they are exactly what the assertions are about.
elaborate -top tlul_sram_byte -disable_auto_bbox -optimize_implication_assert \
  -param EnableIntg 1 -param EnableReadback 1
fvtriage_bench_clock_reset
# These three model the attached scrambled SRAM's internal timing, not this
# adapter's logic.  wr_collision_i / write_pending_i / the readback response are
# prim_ram_1p_scr outputs; standalone they are free inputs.  Modelling the write
# contract took the baseline from 8/12 to 9/12 (see sram_sink_env_assume.sv);
# the remaining three need the SRAM's collision and holding-register timing,
# and the assume that forces them true makes ALL twelve prove vacuously.
fvtriage_bench_exclude {tlul_sram_byte.gen_integ_handling.gen_readback_logic.WRCollisionDuringReadBack_A} \
                 {tlul_sram_byte.gen_integ_handling.ReadbackDataImmediatelyAvailable_A} \
                 {tlul_sram_byte.gen_integ_handling.WrReadBackInitPendingTxn_A}
fvtriage_bench_prove
fvtriage_bench_dump
exit
