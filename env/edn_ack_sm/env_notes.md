# env/edn_ack_sm and env/edn_main_sm — environment notes

Both EDN state machines are elaborated directly as the design top. No stubs or
blackboxes: neither instantiates anything beyond `prim_sparse_fsm_flop`, which is
compiled for real.

Packages compiled for `edn_main_sm`: `prim_util_pkg`, `csrng_reg_pkg`,
`entropy_src_pkg`, `csrng_pkg`, `edn_pkg` (in that order — `entropy_src_pkg`
references `prim_util_pkg`).

## Environment assumption (one, shared by both)

`EscalateSticky_M` in `edn_sm_env_assume.sv`: `local_escalate_i |=> local_escalate_i`.

`FpvSecCmErrorStEscalate_A` states `state_q == Error |-> local_escalate_i`. The
FSM latches itself into Error and hangs, so the assertion only holds if the
escalation input is itself sticky. In the real EDN it is a latched
alert/escalation signal held until reset; standalone the solver may pulse it for
one cycle and the assertion fails at once. The RTL comment above these assertions
notes that the `FpvSecCm`-prefixed ones are written for the sec_cm regression,
whose environment differs from a plain standalone proof.

## Baselines

| top | proven |
|---|---|
| `edn_ack_sm` | 2/2 |
| `edn_main_sm` | 2/2 |

Bring-up: ~15 min for the pair (missing package deps, then the escalation
diagnosis).
