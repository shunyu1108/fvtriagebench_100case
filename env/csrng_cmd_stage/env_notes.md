# env/csrng_cmd_stage — environment notes

**Verification top:** `csrng_cmd_stage` (from `hw/ip/csrng/rtl/csrng_cmd_stage.sv`),
elaborated directly as the design top.

**Bring-up wall clock:** ~30 min (missing package deps, then the free
`genbits_vld_i` diagnosis, then the vacuous-Error-state discovery).

## Why standalone works here

`csrng_cmd_stage` is one application-interface command staging block. Verifying
it standalone avoids modelling TL-UL and the csrng core entirely: the command,
genbits and arbiter ports are free inputs and outputs.

## Stubs / blackboxes

**None.** The two `prim_fifo_sync` instances and the `prim_count` are compiled
for real. They are tiny here (the genbits FIFO is depth 1) and blackboxing them
would destroy exactly the FIFO-occupancy reasoning that
`CsrngCmdStageGenbitsFifoFull_A` is about. Their own assertions come along and
are proven too (20 assertions total, of which 4 are the module's own).

Packages compiled to satisfy `csrng_pkg`: `csrng_reg_pkg.sv`,
`entropy_src_pkg.sv`.

## Compile-time switch: `+define+PrimCountFpv`

This leaves `prim_count`'s `fpv_force` as a free variable, exactly as the
official `prim_count_*_fpv` configs in `top_earlgrey_fpv_prim_cfgs.hjson` do.

It is **required for a meaningful baseline**. Without it `cmd_gen_cnt_err_o` is
a constant zero, so `local_escalate` can never fire, the sparse FSM can never
reach `Error`, and both error-state assertions are *vacuously* proven — verified
directly: their precondition covers come back `unreachable`. With the define
they are still proven and their preconditions are covered (at 3 cycles).
`prim_count`'s own assertions are `disable_iff`'d on the forced error, so they
are unaffected. No assertion regressed when the define was added.

## Environment assumptions

One, in `csrng_cmd_stage_env_assume.sv`, bound into `csrng_cmd_stage`.

| id | assumption | provenance |
|---|---|---|
| `GenbitsOnlyWhenRequested_M` | `cs_enable_i && genbits_vld_i` implies `state_q inside {GenCmdChk, CmdAck} && cmd_gen_flag_q` | The csrng core only returns genbits to an application interface that has a generate command in flight — the interface contract spelled out in the comment above `sfifo_genbits_wvld` in `csrng_cmd_stage.sv`. |

Without it, `genbits_vld_i` is free, so the solver pushes unsolicited beats into
the depth-1 genbits FIFO; `CsrngCmdStageGenbitsFifoPushExpected_A` then fails in
1 cycle and `CsrngCmdStageGenbitsFifoFull_A` in 16.

### Consequence: one assertion is documented-as-assumed

`GenbitsOnlyWhenRequested_M` uses the same predicate that
**`CsrngCmdStageGenbitsFifoPushExpected_A`** checks. That assertion is therefore
**assumed, not independently proven**, in this environment. It is a statement
about the core feeding this block, which a standalone proof of this block cannot
establish. The other three assertions — including
`CsrngCmdStageGenbitsFifoFull_A` — are genuinely proven under it.

The bind connects `push_expected` as an expression evaluated in the bound
instance's scope, so `state_q`, `cmd_gen_flag_q` and the enum literals resolve
there; a typo would be an elaboration error rather than a silently dangling net.

## Baseline

Baseline run on pristine RTL (raw log not redistributed).

| | |
|---|---|
| assertions proven | **20 / 20** (4 native + 16 from the instantiated prims) |
| documented-as-assumed | 1 (`CsrngCmdStageGenbitsFifoPushExpected_A`) |
| unreachable covers | 5, all `prim_count` preconditions for actions this instance never uses (incr-and-decr, and the incr-side checks on a counter driven only by set/clr). Benign. |
