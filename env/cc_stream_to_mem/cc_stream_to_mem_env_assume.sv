// fvtriage_bench environment constraint for the standalone cc_stream_to_mem.
//
// memory_response_lost says the attached memory must not answer when the
// response buffer has no room:
//
//   `ASSERT(memory_response_lost, mem_resp_valid_i |-> buf_ready, ...)
//
// That is the memory's obligation, not this module's.  With mem_resp_valid_i
// free the solver answers into a full buffer and the assertion fails on
// pristine RTL.  DOCUMENTED-AS-ASSUMED: no case targets it.
//
// counter_underflowed needs the same kind of obligation: the memory answers
// only requests it accepted (a response with nothing outstanding drives the
// outstanding-request counter below zero), and clr_i is not raised while
// responses are in flight (it zeroes the counter but not the response buffer).
// Both are the surrounding system's contract.  DOCUMENTED-AS-ASSUMED: no case
// targets them.
`include "common_cells/assertions.svh"

module cc_stream_to_mem_env_assume (
  input logic clk_i,
  input logic rst_ni,
  input logic clr_i,
  input logic mem_req_valid_o,
  input logic mem_req_ready_i,
  input logic mem_resp_valid_i,
  input logic buf_ready
);
  `ASSUME(RespOnlyWhenRoom_M, mem_resp_valid_i |-> buf_ready, clk_i, !rst_ni)

  // memory requests accepted and not yet answered
  logic [3:0] mem_outstanding_q;
  always_ff @(posedge clk_i or negedge rst_ni) begin
    if (!rst_ni) mem_outstanding_q <= '0;
    else mem_outstanding_q <= mem_outstanding_q
                              + (mem_req_valid_o && mem_req_ready_i)
                              - (mem_resp_valid_i && buf_ready);
  end
  `ASSUME(RespOnlyWhenRequested_M, mem_resp_valid_i |-> mem_outstanding_q != '0, clk_i, !rst_ni)
  `ASSUME(NoClear_M, !clr_i, clk_i, !rst_ni)
endmodule

module cc_stream_to_mem_env_bind;
  bind cc_stream_to_mem cc_stream_to_mem_env_assume u_env_assume (
    .clk_i, .rst_ni, .clr_i, .mem_req_valid_o, .mem_req_ready_i, .mem_resp_valid_i, .buf_ready);
endmodule
