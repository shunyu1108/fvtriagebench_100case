// fvtriage_bench environment constraint for the standalone cc_fifo.
//
// full_write and empty_read are not properties of the FIFO -- they are the
// contract its USER must honour:
//
//   `ASSERT(full_write,  full_o  |-> ~push_i, ...)
//   `ASSERT(empty_read,  empty_o |-> ~pop_i,  ...)
//
// With push_i and pop_i free, the solver simply pushes into a full queue and
// the assertion fails on pristine RTL.  These assumes restore the contract, and
// the two properties are therefore DOCUMENTED-AS-ASSUMED: no case targets them.
//
// Applied identically to the baseline, every buggy run and every fixed run.
`include "common_cells/assertions.svh"

module cc_fifo_env_assume (
  input logic clk_i,
  input logic rst_ni,
  input logic full_o,
  input logic empty_o,
  input logic push_i,
  input logic pop_i
);
  `ASSUME(NoPushWhenFull_M, full_o  |-> ~push_i, clk_i, !rst_ni)
  `ASSUME(NoPopWhenEmpty_M, empty_o |-> ~pop_i,  clk_i, !rst_ni)
endmodule

module cc_fifo_env_bind;
  bind cc_fifo cc_fifo_env_assume u_env_assume (
    .clk_i, .rst_ni, .full_o, .empty_o, .push_i, .pop_i);
endmodule
