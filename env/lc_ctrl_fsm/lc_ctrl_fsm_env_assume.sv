// fvtriage_bench environment constraint for the standalone lc_ctrl_fsm.
//
// lc_state_i is the life-cycle state read out of OTP:
//
//     lc_ctrl.sv:  .lc_state_i ( lc_state_e'(otp_lc_data_i.state) )
//
// OTP contents are fixed for the lifetime of a power cycle -- the state changes
// only by programming OTP and resetting.  Standalone it is a free input the
// solver may change every cycle, and that alone falsifies
// NoClkBypInProdStates_A on PRISTINE RTL: lc_clk_byp_req is self-latching
// (`lc_clk_byp_req = lc_clk_byp_req_o;`), so the solver raises the bypass
// legitimately in a TEST/RMA state and then flips lc_state_i to Prod while the
// request is still asserted.  That trace cannot occur in the real chip.
//
// Applied identically to the baseline, every buggy run and every fixed run.

`include "prim_assert.sv"

module lc_ctrl_fsm_env_assume
  import lc_ctrl_state_pkg::*;
(
  input logic      clk_i,
  input logic      rst_ni,
  input lc_state_e lc_state_i
);
  `ASSUME(LcStateFromOtpIsStable_M, ##1 $stable(lc_state_i))
endmodule

module lc_ctrl_fsm_env_bind;
  bind lc_ctrl_fsm lc_ctrl_fsm_env_assume u_env_assume (.clk_i, .rst_ni, .lc_state_i);
endmodule
