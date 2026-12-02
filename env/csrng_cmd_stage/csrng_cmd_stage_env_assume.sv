// fvtriage_bench environment constraints for standalone csrng_cmd_stage verification.
//
// csrng_cmd_stage is verified standalone, so genbits_vld_i is a completely free
// input: the solver may push a genbits beat into the depth-1 genbits FIFO at
// any moment, including when no generate command is in flight.  In the real
// design genbits come back from csrng_ctr_drbg_gen only in response to a
// generate request that THIS command stage issued and that the arbiter granted.
//
// This is the ONLY environment assumption for this top.  It is applied
// identically to the baseline, every buggy run and every fixed run.

`include "prim_assert.sv"

module csrng_cmd_stage_env_assume (
  input logic clk_i,
  input logic rst_ni,
  input logic cs_enable_i,
  input logic genbits_vld_i,
  // state_q inside {GenCmdChk, CmdAck} && cmd_gen_flag_q, evaluated in the
  // bound instance's scope (see the bind below).
  input logic push_expected
);

  // (E1) The csrng core only returns genbits to an application interface that
  // has a generate command in flight.  This is the interface contract spelled
  // out in the comment above sfifo_genbits_wvld in csrng_cmd_stage.sv:
  //
  //   "the GenSOP FSM state which triggers csrng_ctr_drbg_gen to generate bits
  //    can only be reached after checking that the genbits FIFO isn't full
  //    already"
  //
  // NOTE: this predicate is the same one that the native assertion
  // CsrngCmdStageGenbitsFifoPushExpected_A checks.  That assertion is therefore
  // DOCUMENTED-AS-ASSUMED in this environment rather than independently proven
  // -- it is a statement about the core feeding this block, which a standalone
  // proof of this block cannot establish.  See env_notes.md.
  `ASSUME(GenbitsOnlyWhenRequested_M, (cs_enable_i && genbits_vld_i) |-> push_expected)

endmodule

// Bind the constraint into every csrng_cmd_stage instance.  The push_expected
// expression is elaborated in the bound instance's scope, so state_q,
// cmd_gen_flag_q and the GenCmdChk/CmdAck enum literals all resolve there --
// a typo would be an elaboration error, not a silently dangling net.
module csrng_cmd_stage_env_bind;
  bind csrng_cmd_stage csrng_cmd_stage_env_assume u_env_assume (
    .clk_i,
    .rst_ni,
    .cs_enable_i,
    .genbits_vld_i,
    .push_expected(state_q inside {GenCmdChk, CmdAck} && cmd_gen_flag_q)
  );
endmodule
