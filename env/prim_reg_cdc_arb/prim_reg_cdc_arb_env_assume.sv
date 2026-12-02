// fvtriage_bench environment constraint for standalone prim_reg_cdc_arb verification.
//
// prim_reg_cdc_arb is always instantiated inside prim_reg_cdc, which drives
// dst_req_i from a prim_pulse_sync fed by src_req.  prim_reg_cdc holds off a
// new src_req until the previous transaction has been acknowledged, so the
// arbiter never sees a fresh dst_req_i while it still has one parked in
// dst_req_q.  Standalone, dst_req_i is a free input and that contract is lost.
//
// This is the ONLY environment assumption for this top.  It is applied
// identically to the baseline, every buggy run and every fixed run.

`include "prim_assert.sv"

module prim_reg_cdc_arb_env_assume (
  input logic clk_dst_i,
  input logic rst_dst_ni,
  input logic dst_req_i,
  input logic dst_req_q
);
  // NOTE: this predicate is the same one the native assertion
  // Not_Dst_req_q_while_dst_req_i_A checks, so that assertion is
  // DOCUMENTED-AS-ASSUMED here rather than independently proven.  It is a
  // statement about prim_reg_cdc's request pacing, which a standalone proof of
  // the arbiter cannot establish.  The RTL comment above it says as much: it
  // exists to record that the (dst_req_i && dst_req_q) branch is unreachable.
  `ASSUME(DstReqPacedByParent_M, dst_req_i |-> !dst_req_q, clk_dst_i, !rst_dst_ni)
endmodule

module prim_reg_cdc_arb_env_bind;
  bind prim_reg_cdc_arb prim_reg_cdc_arb_env_assume u_env_assume (
    .clk_dst_i,
    .rst_dst_ni,
    .dst_req_i,
    .dst_req_q(gen_wr_req.dst_req_q)
  );
endmodule
