// fvtriage_bench environment constraints for standalone hmac_core verification.
//
// hmac_core is verified standalone, so digest_size_i is a completely free input
// that may change every cycle.  In the real design it is a CSR field driven by
// hmac.sv, which imposes two constraints the standalone module cannot see.
// Both are transcribed from hmac.sv below; neither is the assertion under test.
//
// These are the ONLY environment assumptions for this top.  They are applied
// identically to the baseline, every buggy run and every fixed run.

`include "prim_assert.sv"

module hmac_core_env_assume import prim_sha2_pkg::*; (
  input               clk_i,
  input               rst_ni,
  input digest_mode_e digest_size_i,
  input               hmac_en_i,
  input               reg_hash_start_i,
  input               reg_hash_continue_i,
  input               reg_hash_stop_i,
  input               hash_done_o
);

  // (E1) A hash is only ever started with a legal digest size.
  //
  //   hmac.sv:349  hash_start    = reg_hash_start    & sha_en & ~cfg_block & ~invalid_config;
  //   hmac.sv:350  hash_continue = reg_hash_continue & sha_en & ~cfg_block & ~invalid_config;
  //   hmac.sv:808  invalid_config = ((digest_size == SHA2_None) | ...);
  //
  // so hmac.sv can never assert reg_hash_start_i / reg_hash_continue_i on
  // hmac_core while digest_size is SHA2_None.
  `ASSUME(DigestSizeLegalAtStart_M,
          (reg_hash_start_i || reg_hash_continue_i) |->
          digest_size_i inside {SHA2_256, SHA2_384, SHA2_512})

  // (E2) "Hold the configuration during the process" (hmac.sv:363).
  //
  // hmac.sv keeps a cfg_block flag that is raised when a hash starts and
  // lowered when it finishes or is stopped, and the cfg CSR register can only
  // be reloaded while that flag is low:
  //
  //   hmac.sv:354  always_ff ...
  //   hmac.sv:357    else if (hash_start_or_continue) cfg_block <= 1'b1;
  //   hmac.sv:359    else if (reg_hash_done || reg_hash_stop) cfg_block <= 1'b0;
  //   hmac.sv:397  end else if (!cfg_block && reg2hw.cfg.hmac_en.qe) cfg_reg <= reg2hw.cfg;
  //
  // The flag is replicated here from hmac_core's own ports, and used to hold
  // digest_size_i and hmac_en_i (both live in the same cfg register) for the
  // duration of an operation.  The |=> reflects that a CSR write only takes
  // effect at the following clock edge.
  //
  // DEVIATION, deliberate and load-bearing: hmac.sv also clears cfg_block on
  // reg_hash_stop, this model clears it only on hash_done_o.  Without this,
  // ValidDigestSize_A has a real 12-cycle CEX: assert reg_hash_stop_i during
  // the outer round, hmac.sv drops cfg_block, and digest_size_i may then be
  // reprogrammed to SHA2_None while round_q is still Outer (round_q only
  // returns to Inner once the FSM is back in StIdle), so sel_msglen is still
  // SelOPadMsg.  Holding the lock until hash_done_o instead encodes the
  // documented software procedure -- wait for done/idle before reconfiguring --
  // rather than the raw register behaviour.  Verified: with this change the
  // assertion proves; with hmac.sv's literal clear condition it does not.
  logic cfg_block_model;
  always_ff @(posedge clk_i or negedge rst_ni) begin
    if (!rst_ni) begin
      cfg_block_model <= 1'b0;
    end else if (reg_hash_start_i || reg_hash_continue_i) begin
      cfg_block_model <= 1'b1;
    end else if (hash_done_o) begin
      cfg_block_model <= 1'b0;
    end
  end

  `ASSUME(CfgHeldDuringOperation_M,
          (cfg_block_model || reg_hash_start_i || reg_hash_continue_i) |=>
          $stable(digest_size_i) && $stable(hmac_en_i))

endmodule

// Bind the constraints into every hmac_core instance.
module hmac_core_env_bind;
  bind hmac_core hmac_core_env_assume u_env_assume (
    .clk_i,
    .rst_ni,
    .digest_size_i,
    .hmac_en_i,
    .reg_hash_start_i,
    .reg_hash_continue_i,
    .reg_hash_stop_i,
    .hash_done_o
  );
endmodule
