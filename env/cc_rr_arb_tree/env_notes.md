# cc_rr_arb_tree — environment notes

Source: pulp-platform/common_cells @ db42769334b4589b4b3fc671b34513bdb98be565

Baseline: **7/7 proven, no unreachable target preconditions.**

## Parameters

`-param NumIn 4 -param DataWidth 8 -param LockIn 1`

`LockIn` is **1 deliberately**. At its default of 0 the `lock` assertion and the
`lock_req` assume sit in a dead generate branch, and the environment elaborates
6 assertions where the source shows 10 macros. That gap is exactly the dead-
generate-branch trap that cost two cases earlier in this benchmark
(`prim_mubi4_sync`, `tlul_sram_byte`), so the elaborated count is checked against
the macro count for every pulp environment, not assumed.

The remaining gap of 10 → 7+1 is the two `ASSERT_INIT` parameter checks, which
are elaboration-time and never appear as properties.

## Assumes and blackboxes

None. Every assertion proves with all inputs free — unusual for this repo, where
most runtime assertions state an input contract rather than a design guarantee.

## Note on the macros

pulp's `` `ASSERT `` is not lowRISC's. It is guarded by `` `ifdef INC_ASSERT ``
(open under Jasper) and disables on `((__rst) !== '0)` with `__rst` defaulting to
`!rst_ni`. Polarity verified correct.
