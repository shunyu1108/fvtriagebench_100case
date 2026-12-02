// fvtriage_bench environment constraint for standalone tlul_sram_byte verification.
//
// The readback logic is written against a directly-attached SRAM.  The RTL says
// so itself, right above ReadbackDataImmediatelyAvailable_A:
//
//   "The readback logic assumes the result of a read transaction issues for the
//    readback will get an immediate response. This can be guaranteed when
//    connected to a SRAM, see above comment."
//
// Standalone, tl_sram_i is a free input, so the solver stalls or drops the
// SRAM's response and the readback assertions fail.  These two assumes restore
// exactly the attached-SRAM contract the RTL names: the sink always accepts a
// request, and a response is available in the same cycle.
//
// Applied identically to baseline, buggy and fixed runs.

`include "prim_assert.sv"

module sram_sink_env_assume (
  input logic clk_i,
  input logic rst_ni,
  input logic sram_a_ready,
  input logic sram_d_valid,
  input logic sram_a_ack,
  input logic sram_d_ack,
  input logic sram_a_write,
  input logic wr_collision_i,
  input logic write_pending_i
);
  `ASSUME(SramSinkAlwaysReady_M, sram_a_ready)
  // An accepted request is answered on the next cycle -- ordinary single-cycle
  // SRAM latency.  NOTE: an unconditional "sram_d_valid" assume also makes all
  // twelve assertions prove, but VACUOUSLY: it renders the readback states
  // unreachable, and the five readback preconditions come back "unreachable".
  // Verified both ways; this weaker form keeps every precondition covered.
  `ASSUME(SramSinkRespNextCycle_M, sram_a_ack |=> sram_d_valid)
  // Standard valid/ready hold: a response stays asserted until it is consumed.
  `ASSUME(SramSinkRespHeld_M, sram_d_valid && !sram_d_ack |=> sram_d_valid)

  // ---- the scrambled-SRAM write contract -------------------------------
  // prim_ram_1p_scr drives these two outputs:
  //
  //   assign write_pending_o = macro_write | mubi4_test_true_loose(write_en_buf_d);
  //   assign wr_collision_o  = mubi4_test_true_loose(addr_collision_q);
  //
  // i.e. a write stays "pending" for the extra cycle scrambling costs, and a
  // collision is reported only when a read lands on the address of a write that
  // is still pending.  Standalone both are free inputs, which falsifies
  // NoPendingWriteAfterWrite_A and WRCollisionDuringReadBack_A on PRISTINE RTL.

  // an accepted write is pending on the next cycle -- the extra scrambling cycle
  `ASSUME(WritePendingAfterWrite_M, sram_a_ack && sram_a_write |=> write_pending_i)
  // and it retires after that one cycle unless another write is accepted
  `ASSUME(WritePendingIsOneCycle_M,
      write_pending_i && !(sram_a_ack && sram_a_write) |=> !write_pending_i)
  // a collision is only ever reported against a write that is still pending
  `ASSUME(CollisionNeedsPendingWrite_M, wr_collision_i |-> write_pending_i)
endmodule

module tlul_sram_byte_env_bind;
  bind tlul_sram_byte sram_sink_env_assume u_env_assume (
    .clk_i, .rst_ni,
    .sram_a_ready(tl_sram_i.a_ready),
    .sram_d_valid(tl_sram_i.d_valid),
    .sram_a_ack(tl_sram_o.a_valid && tl_sram_i.a_ready),
    .sram_d_ack(tl_sram_i.d_valid && tl_sram_o.d_ready),
    .sram_a_write(tl_sram_o.a_opcode != tlul_pkg::Get),
    .wr_collision_i,
    .write_pending_i
  );
endmodule
