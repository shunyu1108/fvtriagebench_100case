// fvtriage_bench environment constraint for the standalone EDN state machines.
//
// FpvSecCmErrorStEscalate_A says "state_q == Error |-> local_escalate_i".  The
// FSM latches itself into Error and hangs there, so the assertion only holds if
// local_escalate_i is itself sticky.  In the real EDN the escalation input is a
// latched alert/escalation signal that stays asserted until reset; standalone it
// is a free input that the solver can pulse for a single cycle.
//
// The RTL comment above these assertions notes that the `FpvSecCm`-prefixed ones
// are written for the sec_cm regression, whose environment differs from a plain
// standalone proof -- this assume restores the part of that context that matters.
//
// Applied identically to the baseline, every buggy run and every fixed run.

`include "prim_assert.sv"

module edn_sm_env_assume (
  input logic clk_i,
  input logic rst_ni,
  input logic local_escalate_i
);
  `ASSUME(EscalateSticky_M, local_escalate_i |=> local_escalate_i)
endmodule

module edn_ack_sm_env_bind;
  bind edn_ack_sm edn_sm_env_assume u_env_assume (.clk_i, .rst_ni, .local_escalate_i);
endmodule

module edn_main_sm_env_bind;
  bind edn_main_sm edn_sm_env_assume u_env_assume (.clk_i, .rst_ni, .local_escalate_i);
endmodule
