// fvtriage_bench environment constraint for the standalone prim_sha2.
//
// ValidDigestModeFlag_A says the latched digest mode is one of the three legal
// SHA-2 widths whenever a hash is running.  digest_mode_i is a CSR field in the
// parent (hmac / kmac), whose write path rejects illegal encodings; standalone
// it is a free input, so the solver starts a hash with a nonsense mode and the
// assertion fails on PRISTINE RTL.
//
// DOCUMENTED-AS-ASSUMED: no case targets it.  Note SHA2_None is excluded: it is
// a legal encoding of the field but not a legal mode to run a hash in, and the
// assertion only tolerates the three real widths.
`include "prim_assert.sv"

module prim_sha2_env_assume
  import prim_sha2_pkg::*;
(
  input logic         clk_i,
  input logic         rst_ni,
  input digest_mode_e digest_mode_i
);
  `ASSUME(DigestModeLegal_M, digest_mode_i inside {SHA2_256, SHA2_384, SHA2_512})
endmodule

module prim_sha2_env_bind;
  // The assertion appears twice: once in prim_sha2 and once in its prim_sha2_pad
  // submodule, which carries its own copy.  Binding only the outer module leaves
  // the inner one failing, which is what a first attempt did.
  bind prim_sha2     prim_sha2_env_assume u_env_assume (.clk_i, .rst_ni, .digest_mode_i);
  bind prim_sha2_pad prim_sha2_env_assume u_env_assume (.clk_i, .rst_ni, .digest_mode_i);
endmodule
