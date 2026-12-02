// Copyright lowRISC contributors (OpenTitan project).
// Licensed under the Apache License, Version 2.0, see LICENSE for details.
// SPDX-License-Identifier: Apache-2.0
//
// fvtriage_bench-authored testbench for prim_diff_decode.
//
// Upstream OpenTitan has NO standalone FPV target for prim_diff_decode: the
// official lowrisc:fpv:prim_diff_decode_fpv core ships only a bind file plus
// prim_diff_decode_assert_fpv, which are pulled into the prim_alert_rxtx FPV
// environments.  prim_diff_decode_fpv also does not appear in
// top_earlgrey_fpv_prim_cfgs.hjson, so there is no dut/toplevel to reuse.
//
// This tb mirrors the structure of the other prim_*_tb.sv files so that the
// shared fvtriage_bench Jasper preamble can drive it unchanged.  It instantiates both
// parameterisations of the module so that the synchronous and the asynchronous
// assertion sets are both exercised, and the official bind file still applies
// (it binds into every prim_diff_decode instance).

module prim_diff_decode_tb #(
  // number of DUTs instantiated in this FPV testbench
  parameter int unsigned NumDuts = 2
) (
  input               clk_i,
  input               rst_ni,
  input               diff_pi  [NumDuts],
  input               diff_ni  [NumDuts],
  output logic        level_o  [NumDuts],
  output logic        rise_o   [NumDuts],
  output logic        fall_o   [NumDuts],
  output logic        event_o  [NumDuts],
  output logic        sigint_o [NumDuts]
);

  // fully synchronous diff pair
  prim_diff_decode #(
    .AsyncOn(1'b0)
  ) i_sync (
    .clk_i,
    .rst_ni,
    .diff_pi  (diff_pi[0]),
    .diff_ni  (diff_ni[0]),
    .level_o  (level_o[0]),
    .rise_o   (rise_o[0]),
    .fall_o   (fall_o[0]),
    .event_o  (event_o[0]),
    .sigint_o (sigint_o[0])
  );

  // asynchronous diff pair, one cycle of tolerated skew
  prim_diff_decode #(
    .AsyncOn(1'b1),
    .SkewCycles(1)
  ) i_async (
    .clk_i,
    .rst_ni,
    .diff_pi  (diff_pi[1]),
    .diff_ni  (diff_ni[1]),
    .level_o  (level_o[1]),
    .rise_o   (rise_o[1]),
    .fall_o   (fall_o[1]),
    .event_o  (event_o[1]),
    .sigint_o (sigint_o[1])
  );

endmodule : prim_diff_decode_tb
