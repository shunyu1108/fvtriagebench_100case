# env/rom_ctrl_fsm — environment notes

**Verification top:** `rom_ctrl_fsm` (from `hw/ip/rom_ctrl/rtl/rom_ctrl_fsm.sv`),
elaborated directly as the design top.

**Bring-up wall clock:** ~10 min. This top came up clean on the first attempt.

## Why standalone works here

`rom_ctrl_fsm` is the ROM checker FSM inside `rom_ctrl`. Verifying it standalone
avoids TL-UL, the scrambled ROM and the real KMAC block: the `kmac_*` and `rom_*`
ports are simply free inputs and outputs.

## Parameters

Module defaults: `RomDepth = 16`, `TopCount = 8`. These keep the state space
small. The real `rom_ctrl` instantiates a much larger ROM, but the FSM logic
under test is parameter-independent.

## Stubs / blackboxes

**None.** Both submodules (`rom_ctrl_counter`, `rom_ctrl_compare`) are compiled
for real, because both target assertions are about the relationship between the
counter outputs and the KMAC handshake — blackboxing the counter would make them
vacuous. `rom_ctrl_compare` pulls in `prim_count` and `prim_mubi4_sender`, which
are also compiled for real.

## Environment assumptions

**None.** This top needs no constraints at all: every
native assertion proves with all inputs completely free.

## Baseline

Baseline run on pristine RTL (raw log not redistributed).

| | |
|---|---|
| assertions proven | **14 / 14** (4 native + 10 from `rom_ctrl_compare`'s `prim_count`) |
| documented-as-assumed | none |
| unreachable covers | 2, both `prim_count` incr-stability preconditions on a counter that never saturates in this instance. Benign; neither target assertion is affected. |

Native assertions: `SecCmCFILinear_A`, `RelAddrWide_A`, `LastImpliesValid_A`,
`CounterLntImpliesKmacRomVldO_A` — all four proven with covered preconditions.
