# fvtriage_bench environment: tlul_adapter_sram verified standalone.
# TL-UL to SRAM adapter; instantiates tlul_sram_byte.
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
  [dut     tlul_adapter_sram.sv] \
  $env(FB)/env/tlul_adapter_sram/sram_env_assume.sv
elaborate -top tlul_adapter_sram -disable_auto_bbox -optimize_implication_assert
fvtriage_bench_clock_reset
fvtriage_bench_prove
fvtriage_bench_dump
exit
