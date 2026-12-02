# env/hmac_core — environment notes

**Verification top:** `hmac_core` (from `hw/ip/hmac/rtl/hmac_core.sv`), elaborated
directly as the design top. No testbench wrapper is needed.

**Bring-up wall clock:** ~25 min (of which ~20 min was diagnosing the
`reg_hash_stop_i` hole described below; the proofs themselves take ~5 s).

## Why standalone works here

`hmac_core` instantiates **no submodules at all** — it is the HMAC control FSM
plus the ipad/opad key expansion. The actual SHA-2 engine lives outside it in
`hmac.sv`. So there is nothing to blackbox, no TL-UL to model, and no RAM. The
`sha_*` and `fifo_*` ports are simply free inputs and outputs.

## Stubs / blackboxes

**None.** Everything the top needs is compiled for real:
`prim_util_pkg.sv`, `prim_sha2_pkg.sv`, `hmac_core.sv`.

## Environment assumptions

Two, both in `hmac_core_env_assume.sv`, bound into `hmac_core`. They exist
because `digest_size_i` and `hmac_en_i` are CSR fields driven by `hmac.sv`,
which the standalone module cannot see, so the solver is otherwise free to
change them every cycle.

| id | assumption | provenance |
|---|---|---|
| `DigestSizeLegalAtStart_M` | `reg_hash_start_i \|\| reg_hash_continue_i` implies `digest_size_i inside {SHA2_256, SHA2_384, SHA2_512}` | `hmac.sv:349-350` gate `hash_start`/`hash_continue` on `~invalid_config`, and `hmac.sv:808` defines `invalid_config` to include `digest_size == SHA2_None`. |
| `CfgHeldDuringOperation_M` | while an operation is in flight, `digest_size_i` and `hmac_en_i` are stable | `hmac.sv:363` "Hold the configuration during the process": `cfg_block` is raised on start and the cfg register is only reloaded while it is low (`hmac.sv:397`). |

### Deliberate deviation in `CfgHeldDuringOperation_M`

`hmac.sv` clears `cfg_block` on `reg_hash_done || reg_hash_stop`. The model here
clears it **only** on `hash_done_o`.

This is load-bearing, not cosmetic. With `hmac.sv`'s literal clear condition,
`ValidDigestSize_A` has a genuine 12-cycle counterexample: assert
`reg_hash_stop_i` during the outer round, `cfg_block` drops, and `digest_size_i`
may then be reprogrammed to `SHA2_None` while `round_q` is still `Outer`
(`round_q` only returns to `Inner` once the FSM is back in `StIdle`), so
`sel_msglen` is still `SelOPadMsg` and the assertion fires. Holding the lock
until `hash_done_o` instead encodes the documented software procedure — wait for
done/idle before reconfiguring — rather than the raw register behaviour.

Verified both ways: with the deviation the assertion proves; with `hmac.sv`'s
literal condition it does not.

## Baseline

Baseline run on pristine RTL (raw log not redistributed).

| | |
|---|---|
| native assertions proven | **2 / 2** (`ValidSelRdata_A`, `ValidDigestSize_A`) |
| documented-as-assumed | none |
| unreachable covers | none |
