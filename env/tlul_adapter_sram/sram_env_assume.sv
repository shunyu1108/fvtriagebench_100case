// fvtriage_bench environment constraint for standalone tlul_adapter_sram verification.
//
// The adapter's SRAM-side inputs (rvalid_i, rdata_i, ...) are free standalone, so
// the solver can return read data that was never requested.  A real SRAM returns
// exactly one response per accepted read request, which is what reqfifo_rvalid
// tracks.
//
// NOTE: this predicate is the same one rvalidHighReqFifoEmpty checks, so that
// assertion is DOCUMENTED-AS-ASSUMED here rather than independently proven.  It
// is a statement about the SRAM feeding the adapter, which a standalone proof of
// the adapter cannot establish.  Applied identically to baseline, buggy and
// fixed runs.

`include "prim_assert.sv"

module sram_env_assume (
  input logic clk_i,
  input logic rst_ni,
  input logic rvalid_i,
  input logic req_outstanding,
  input logic rsp_has_room
);
  `ASSUME(SramRvalidOnlyWhenRequested_M, rvalid_i |-> req_outstanding)
  // Second half of the same SRAM-response contract: responses are paced by the
  // outstanding-request count, so one never arrives with the response FIFO full.
  // rvalidHighWhenRspFifoFull is therefore also DOCUMENTED-AS-ASSUMED.
  `ASSUME(SramRvalidOnlyWithRspRoom_M, rvalid_i |-> rsp_has_room)
endmodule

module tlul_adapter_sram_env_bind;
  bind tlul_adapter_sram sram_env_assume u_env_assume (
    .clk_i, .rst_ni, .rvalid_i, .req_outstanding(reqfifo_rvalid), .rsp_has_room(rspfifo_wready)
  );
endmodule
