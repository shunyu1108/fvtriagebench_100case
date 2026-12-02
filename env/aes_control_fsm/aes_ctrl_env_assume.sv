// fvtriage_bench environment constraint for the standalone aes_control_fsm.
//
// AesModeValid and AesOpValid are pure INPUT-validity properties: they say that
// while no control-register storage error is flagged, mode_i and op_i carry one
// of their legal encodings.  In the full AES block those inputs come from the
// control register, whose write path rejects illegal encodings and raises
// ctrl_err_storage.  Standalone they are free inputs, so the solver can drive an
// illegal encoding with ctrl_err_storage_i low and both assertions fail on the
// PRISTINE RTL -- they are properties of the register, not of this FSM.
//
// These assumes restore that context.  Without them every case built in this
// environment carries two permanent baseline failures as noise.
//
// Applied identically to the baseline, every buggy run and every fixed run.

`include "prim_assert.sv"

module aes_ctrl_env_assume
  import aes_pkg::*;
(
  input logic     clk_i,
  input logic     rst_ni,
  input logic     ctrl_err_storage_i,
  input aes_mode_e mode_i,
  input ciph_op_e  op_i
);
  `ASSUME(ModeLegal_M, !ctrl_err_storage_i |->
      mode_i inside {AES_ECB, AES_CBC, AES_CFB, AES_OFB, AES_CTR, AES_GCM, AES_NONE})
  `ASSUME(OpLegal_M, !ctrl_err_storage_i |-> op_i inside {AES_ENC, AES_DEC})
endmodule

module aes_control_fsm_env_bind;
  bind aes_control_fsm aes_ctrl_env_assume u_env_assume (
    .clk_i, .rst_ni, .ctrl_err_storage_i, .mode_i, .op_i);
endmodule
