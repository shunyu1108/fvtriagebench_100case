# Environments

A proof environment is the part of a case that does **not** change between the pristine design, the buggy run and
the golden run: the top module, the files around the design under test, the parameters, and the assumptions that
stand in for the rest of the chip. Only the directory the DUT source is picked from changes between runs, and no
case adds an assumption of its own.

There are 31 environments, driven two ways:

* `common/run_fpv.sh` -- 7 `prim_*` environments built on OpenTitan's official FPV testbenches
  (`common/fpv/tb/`, `common/fpv/vip/`); the top, filelist and parameters are in the driver. They have no
  directory here. `common/fpv/tb/prim_diff_decode_tb.sv` is authored for this benchmark (upstream has no
  standalone FPV target for `prim_diff_decode`); the other testbenches are upstream's.
* `common/run_env.sh <top> <src_dir> <tag>` -- 24 environments, each defined by `env/<top>/jasper.tcl`
  (identical for pristine, buggy and golden runs) plus, where needed, `*_env_assume.sv` files bound into the top.
  `env/<top>/env_notes.md`, where present, records stubs, assumptions and the baseline.

Clock and reset mirror the `else` branch of OpenTitan's `hw/formal/tools/jaspergold/fpv.tcl` in every
environment: `clock clk_i -both_edges`, `reset -expr {!rst_ni}`, `clock -rate -default clk_i`
(`fvtriage_bench_clock_reset` in `common/fvtriage_bench_lib.tcl`, the same three commands in `common/run_fpv.tcl`).
Two source trees are kept apart because
**both ship an assertion header that defines `PRIM_ASSERT_SV`** -- whichever is read first silences the other,
so OpenTitan and common_cells sources are never analysed together.

## All environments

"Assertions" is the number of assertions the golden run checks (a range when cases in the same environment add
or drop one); "excluded" is the number of properties the environment explicitly does not check.

| environment | DUT(s) | source | driver | cases | assertions | excluded | |
|---|---|---|---|---|---|---|---|
| `aes_control_fsm` | `aes_control_fsm` | OpenTitan | `run_env.sh` | 3 | 4 | 0 |  |
| `csrng_cmd_stage` | `csrng_cmd_stage` | OpenTitan | `run_env.sh` | 3 | 20 | 0 | [notes](csrng_cmd_stage/env_notes.md) |
| `edn_ack_sm` | `edn_ack_sm` | OpenTitan | `run_env.sh` | 2 | 2 | 0 | [notes](edn_ack_sm/env_notes.md) |
| `edn_main_sm` | `edn_main_sm` | OpenTitan | `run_env.sh` | 1 | 2 | 0 |  |
| `hmac_core` | `hmac_core` | OpenTitan | `run_env.sh` | 2 | 2-3 | 0 | [notes](hmac_core/env_notes.md) |
| `keymgr_ctrl` | `keymgr_ctrl` | OpenTitan | `run_env.sh` | 6 | 21 | 2 |  |
| `lc_ctrl_fsm` | `lc_ctrl_fsm` | OpenTitan | `run_env.sh` | 6 | 18 | 0 |  |
| `lc_ctrl_signal_decode` | `lc_ctrl_signal_decode` | OpenTitan | `run_env.sh` | 6 | 3 | 0 |  |
| `prim_alert_receiver` | `prim_alert_receiver` | OpenTitan | `run_env.sh` | 4 | 23 | 0 |  |
| `prim_alert_sender` | `prim_alert_sender` | OpenTitan | `run_env.sh` | 1 | 64 | 0 |  |
| `prim_arbiter_fixed` | `prim_arbiter_fixed` | OpenTitan | `run_fpv.sh` | 2 | 10 | 0 |  |
| `prim_arbiter_ppc` | `prim_arbiter_ppc` | OpenTitan | `run_fpv.sh` | 1 | 21 | 0 |  |
| `prim_arbiter_tree` | `prim_arbiter_tree` | OpenTitan | `run_fpv.sh` | 3 | 21 | 0 |  |
| `prim_count` | `prim_count` | OpenTitan | `run_fpv.sh` | 3 | 14 | 0 |  |
| `prim_diff_decode` | `prim_diff_decode` | OpenTitan | `run_fpv.sh` | 3 | 23 | 0 |  |
| `prim_esc_receiver` | `prim_esc_receiver`, `prim_esc_sender` | OpenTitan | `run_env.sh` | 4 | 60 | 0 |  |
| `prim_fifo_sync` | `prim_fifo_sync` | OpenTitan | `run_fpv.sh` | 2 | 195 | 0 |  |
| `prim_lfsr` | `prim_lfsr` | OpenTitan | `run_env.sh` | 2 | 1448 | 0 |  |
| `prim_mubi4_sync` | `prim_mubi4_sync` | OpenTitan | `run_env.sh` | 2 | 1 | 0 |  |
| `prim_packer` | `prim_packer` | OpenTitan | `run_fpv.sh` | 2 | 102 | 0 |  |
| `prim_reg_cdc_arb` | `prim_reg_cdc_arb` | OpenTitan | `run_env.sh` | 2 | 8 | 0 |  |
| `prim_sha2` | `prim_sha2` | OpenTitan | `run_env.sh` | 5 | 3 | 2 |  |
| `rom_ctrl_fsm` | `rom_ctrl_fsm` | OpenTitan | `run_env.sh` | 5 | 14-15 | 0 | [notes](rom_ctrl_fsm/env_notes.md) |
| `sha3pad` | `sha3pad` | OpenTitan | `run_env.sh` | 6 | 19 | 1 |  |
| `sysrst_ctrl_detect` | `sysrst_ctrl_detect` | OpenTitan | `run_env.sh` | 6 | 16 | 0 |  |
| `tlul_adapter_sram` | `tlul_adapter_sram` | OpenTitan | `run_env.sh` | 2 | 9 | 0 |  |
| `tlul_sram_byte` | `tlul_sram_byte` | OpenTitan | `run_env.sh` | 6 | 9 | 3 |  |
| `usbdev_linkstate` | `usbdev_linkstate` | OpenTitan | `run_env.sh` | 5 | 3 | 0 | [notes](usbdev_linkstate/env_notes.md) |
| `cc_fifo` | `cc_fifo` | common_cells | `run_env.sh` | 3 | 9 | 0 | [notes](cc_fifo/env_notes.md) |
| `cc_rr_arb_tree` | `cc_rr_arb_tree` | common_cells | `run_env.sh` | 1 | 7 | 0 | [notes](cc_rr_arb_tree/env_notes.md) |
| `cc_stream_to_mem` | `cc_stream_to_mem` | common_cells | `run_env.sh` | 1 | 5 | 0 |  |

## Assumptions

The bar for an assumption is strict: it must stand in for something the surrounding chip really guarantees,
and it must not make the properties it protects vacuous. Where an environment needs none, none is added.
The assumptions of the OpenTitan environments, with the reason for each:

| top | assumptions | why |
|---|---|---|
| `rom_ctrl_fsm` | **none** | every native assertion proves with all inputs free |
| `hmac_core` | `DigestSizeLegalAtStart_M`, `CfgHeldDuringOperation_M` | `digest_size_i`/`hmac_en_i` are CSR fields driven by `hmac.sv`; standalone they are free. Contains one deliberate deviation -- see `env/hmac_core/env_notes.md` |
| `csrng_cmd_stage` | `GenbitsOnlyWhenRequested_M`, plus `+define+PrimCountFpv` | the csrng core only returns genbits for an in-flight generate command. The define is required or the `Error` state is unreachable and two assertions are *vacuously* proven |
| `prim_reg_cdc_arb` | `DstReqPacedByParent_M` | `prim_reg_cdc` paces `dst_req_i`; standalone it is free |
| all `prim_*` testbench envs | none | the official testbenches already carry the upstream `ASSUME`s |
| `edn_ack_sm`, `edn_main_sm` | `EscalateSticky_M` | `local_escalate_i` is a latched alert in the real EDN; standalone the solver can pulse it for one cycle, which the `FpvSecCm`-prefixed assertions do not expect |
| `tlul_adapter_sram` | `SramRvalidOnlyWhenRequested_M`, `SramRvalidOnlyWithRspRoom_M` | the SRAM response contract: responses only arrive for outstanding requests and are paced so the response FIFO never overflows |
| `tlul_sram_byte` | `SramSinkAlwaysReady_M`, `SramSinkRespNextCycle_M`, `SramSinkRespHeld_M`, plus `-param EnableIntg 1 -param EnableReadback 1` | models the SRAM sink. The params are required or the readback logic is a dead generate branch |
| `aes_control_fsm` | `ModeLegal_M`, `OpLegal_M` | `mode_i`/`op_i` come from the control register, whose write path rejects illegal encodings. Without these two assumes `AesModeValid` and `AesOpValid` fail on **pristine** RTL -- they are properties of the register, not of this FSM |
| `lc_ctrl_fsm` | `LcStateFromOtpIsStable_M` | `lc_state_i` is `otp_lc_data_i.state`, constant for a power cycle. Free standalone, it falsified `NoClkBypInProdStates_A` on pristine RTL |
| `keymgr_ctrl` | none, but two properties are **excluded** | see below |
| `usbdev_linkstate`, `sysrst_ctrl_detect`, `lc_ctrl_signal_decode` | **none** | every native assertion proves with all inputs free |

Two native assertions are **documented-as-assumed** rather than independently proven, because each is a
statement about the block feeding the DUT: `CsrngCmdStageGenbitsFifoPushExpected_A` and
`Not_Dst_req_q_while_dst_req_i_A`.

## Excluded properties

8 native assertions cannot hold at their block's boundary standalone, because they depend on
integration context the environment does not model. They are **disabled explicitly**, each with its reason in
`env/<top>/jasper.tcl`, and the exclusion is visible in the evidence: every golden status dump carries
`excluded|<name>` rows and the affected cases carry `excluded_assertions` in their `meta.json`.
**No case targets an excluded property.**

| env | excluded | why |
|---|---|---|
| `keymgr_ctrl` | `DataEnDis_A`, `DataEn_A` | both reason about the data-enable FSM across an operation boundary via `op_done_o`, which `keymgr_ctrl` derives from the KMAC handshake. Standalone those inputs are free and can pulse "done" while the data-enable FSM is still in `StCtrlDataIdle` |
| `tlul_sram_byte` | `WRCollisionDuringReadBack_A`, `ReadbackDataImmediatelyAvailable_A`, `WrReadBackInitPendingTxn_A` | all three model `prim_ram_1p_scr`'s internal timing -- `wr_collision_i` and `write_pending_i` are its outputs, free inputs here |
| `sha3pad` | `CompleteBlockWhenProcess_A` | relates the padding FSM to the Keccak round controller's block accounting; `keccak_complete_i` is a free input standalone and can assert mid-block |
| `prim_sha2` | `ValidDigestModeFlag_A` | (both the top-level instance and `u_pad`'s) requires `digest_mode_flag_q` to match a mode that only the enclosing HMAC register file can hold stable across a message; standalone, `digest_mode_i` is free and may change between blocks |

The alternative was rejected in every case. Four faithful assumes were tried on `keymgr_ctrl` (the `start`-bit
register behaviour, the `cfg_regwen` lock, `en_i` stability, and done-needs-request) and took the baseline from
19/23 to 21/23 without closing the last two. On `tlul_sram_byte`, modelling the scrambled-SRAM write contract
took it from 8/12 to 9/12 -- and the stronger assume that *does* force the rest true was measured to make **all
twelve prove vacuously**, with five preconditions coming back `unreachable`. A vacuous proof is worse than a
visible exclusion. Contrast `lc_ctrl_fsm`, which was **fixed** rather than excluded: its `NoClkBypInProdStates_A`
failed only because `lc_state_i` was a free input, when in silicon it is `otp_lc_data_i.state`. One stability
assume took that environment from 17/18 to 18/18 with no new unreachable covers. An exclusion is the last
resort, not the first.

## Assertions that prove with an unreachable precondition

Every golden run dumps cover status next to assertion status; the auto-generated `<assert>:precondition1` cover is
how a vacuous assertion shows. A target assertion's cover is required to be `covered` in the golden run
(`audit.py`). Outside the targets, 23 assertions in 4 environments still prove with an
unreachable precondition in a golden run. **No case targets any of them**, and each is inherent to the
instantiating design rather than to this benchmark: every one is a `prim_count` sub-module check for a counting
direction the parent never uses.

| env | assertions |
|---|---|
| `csrng_cmd_stage` | 5: `DnCntIncrStable_A`, `IncrDecrUpDnCnt_A`, `IncrDnCnt_A`, `IncrUpCnt_A`, `UpCntIncrStable_A` |
| `keymgr_ctrl` | 8: `DecrDnCnt_A`, `DecrUpCnt_A`, `DnCntDecrStable_A`, `DnCntIncrStable_A`, `IncrDecrUpDnCnt_A`, `SetFwd_A`, `UpCntDecrStable_A`, `UpCntIncrStable_A` |
| `rom_ctrl_fsm` | 2: `DnCntIncrStable_A`, `UpCntIncrStable_A` |
| `sha3pad` | 8: `DecrDnCnt_A`, `DecrUpCnt_A`, `DnCntDecrStable_A`, `DnCntIncrStable_A`, `IncrDecrUpDnCnt_A`, `SetFwd_A`, `UpCntDecrStable_A`, `UpCntIncrStable_A` |

In one environment (`cc_fifo`) one `_assume_` precondition is unreachable, which makes that
assume inert; no assertion is vacuous because of it.

## Environment notes

Per-environment notes live next to the environment: `env/<top>/env_notes.md` (7 files). The
cc_* environments bind pulp-platform's property modules, which are shipped in `common/rtl_pulp/` with each
property given a label (the property expressions are byte-identical to upstream) and, for `cc_counter`, with the
stale upstream `bind` repaired.
