# FVTriageBench — answer key

> **WARNING / SPOILER**
>
> This file holds the answers to all 100 cases: whether each one is broken in the RTL or
> in an assertion, the defect category, the target assertions, and the reasoning behind
> the design decisions.
>
> **If you are going to solve this benchmark, close this file now.** Reading it
> invalidates your results.
>
> What a solver should read is `common/README_task.md`, or the `README.md` inside any
> `task/<id>/`.

## Master table — case001–case050

Generated from each case's `cases/<id>/meta.json` (the file `common/score.py` grades against). `pair` marks
two cases that break the same assertion in the same environment with opposite root causes.

| case | dut | bug_file | GT | category | target assertion | edits | multipoint | spec | pair | cex_cycle | shallow | failure |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| case001 | prim_count | prim_count.sv | **DUT** | counter_saturation_limit_swap | `IncrUpCnt_A` | 2 | — | — | — | 3 | — | cex |
| case002 | prim_fifo_sync | prim_fifo_sync_cnt.sv | **DUT** | depth_calculation_off_by_one | `depthShallNotExceedParamDepth` | 1 | — | — | A | 10 | — | cex |
| case003 | prim_arbiter_fixed | prim_arbiter_fixed.sv | **SVA** | sva_temporal_operator | `GntImpliesReady_A` | 1 | — | — | — | 2 | yes | cex |
| case004 | prim_count | prim_count.sv | **SVA** | sva_bit_range_mismatch | `CntNext_A` | 1 | — | — | A | 2 | yes | cex |
| case005 | prim_fifo_sync | prim_fifo_sync.sv | **SVA** | sva_missing_guard_term | `OnlyRvalidWhenNotUnderRst_A` | 1 | — | — | — | 2 | yes | cex |
| case006 | prim_arbiter_tree | prim_arbiter_tree.sv | **DUT** | round_robin_pointer_off_by_one | `RoundRobin_A` | 1 | — | — | — | 2 | yes | cex |
| case007 | prim_arbiter_tree | prim_arbiter_tree.sv | **DUT** | valid_o_wrong_source | `ReqImpliesValid_A` | 1 | — | — | — | 3 | — | cex |
| case008 | prim_count | prim_count.sv | **DUT** | clear_forwards_wrong_value | `ClrFwd_A` | 1 | — | — | — | 2 | yes | cex |
| case009 | prim_packer | prim_packer.sv | **DUT** | accumulator_width_truncation | `ExcessiveDataStored_A` | 1 | — | — | — | 3 | — | cex |
| case010 | prim_arbiter_tree | prim_arbiter_tree.sv | **SVA** | sva_past_depth_mismatch | `RoundRobin_A` | 1 | — | — | — | 2 | yes | cex |
| case011 | prim_arbiter_ppc | prim_arbiter_ppc.sv | **SVA** | sva_wrong_signal_referenced | `CheckHotOne_A` | 1 | — | — | — | 2 | yes | cex |
| case012 | prim_packer | prim_packer.sv | **SVA** | sva_unbounded_to_fixed_delay | `FlushFollowedByDone_A` | 1 | — | — | — | 3 | — | cex |
| case013 | prim_diff_decode | prim_diff_decode.sv | **SVA** | sva_wrong_signal_referenced | `SigintFallCheck_A` | 1 | — | — | — | 2 | yes | cex |
| case014 | rom_ctrl_fsm | rom_ctrl_fsm.sv | **DUT** | wrong_last_flag_source | `LastImpliesValid_A` | 1 | — | — | — | 19 | — | cex |
| case015 | rom_ctrl_fsm | rom_ctrl_fsm.sv | **DUT** | counter_valid_relation_broken | `CounterLntImpliesKmacRomVldO_A` | 1 | — | — | — | 10 | — | cex |
| case016 | csrng_cmd_stage | csrng_cmd_stage.sv | **DUT** | error_state_not_sticky | `CsrngCmdStageErrorStStable_A` | 1 | — | — | — | 4 | — | cex |
| case017 | hmac_core | hmac_core.sv | **DUT** | illegal_sel_rdata_value | `ValidSelRdata_A` | 1 | — | — | — | 12 | — | cex |
| case018 | csrng_cmd_stage | csrng_cmd_stage.sv | **SVA** | sva_wrong_state_referenced | `CsrngCmdStageGenbitsFifoFull_A` | 1 | — | — | — | 13 | — | cex |
| case019 | rom_ctrl_fsm | rom_ctrl_fsm.sv | **SVA** | sva_temporal_operator | `LastImpliesValid_A` | 1 | — | — | — | 11 | — | cex |
| case020 | csrng_cmd_stage | csrng_cmd_stage.sv | **SVA** | sva_next_state_vs_current_state | `CsrngCmdStageErrorOutput_A` | 1 | — | — | — | 2 | yes | cex |
| case021 | prim_diff_decode | prim_diff_decode.sv | **DUT** | crossed_edge_detector_drivers | `RiseCheck_A` + `FallCheck_A` | 2 | swap | — | — | 2 | yes | cex |
| case022 | prim_alert_sender | prim_alert_sender.sv | **DUT** | crossed_differential_ack_inputs | `AlertHs_A` | 2 | swap | — | — | 6 | — | cex |
| case023 | prim_esc_receiver | prim_esc_receiver.sv | **DUT** | crossed_differential_esc_inputs | `EscEnCheck_A` | 2 | swap | — | — | 2 | yes | cex |
| case024 | rom_ctrl_fsm | rom_ctrl_fsm.sv + rom_ctrl_counter.sv | **DUT** | top_of_rom_boundary_mismatch | `RelAddrWide_A` | 2 | cross_module | — | — | 18 | — | cex |
| case025 | prim_arbiter_fixed | prim_arbiter_fixed.sv | **SVA** | sva_grant_assumed_registered | `GntImpliesReady_A` + `GntImpliesValid_A` + `ReqImpliesValid_A` | 3 | same_source | — | — | 2 | yes | cex |
| case026 | prim_diff_decode | prim_diff_decode.sv | **SVA** | sva_consequent_negation_dropped | `SigintEventCheck_A` + `SigintRiseCheck_A` + `SigintFallCheck_A` | 3 | same_source | — | — | 2 | yes | cex |
| case027 | prim_esc_receiver | prim_esc_receiver.sv | **SVA** | sva_response_timed_one_cycle_early | `SigIntCheck0_A` + `SigIntCheck1_A` + `SigIntCheck2_A` | 3 | same_source | — | — | 3 | — | cex |
| case028 | rom_ctrl_fsm | rom_ctrl_fsm.sv | **SVA** | sva_contradicts_spec_done_reporting | `DoneReportingPerSpec_A` | 1 | — | yes | — | 30 | — | cex |
| case029 | hmac_core | hmac_core.sv | **SVA** | sva_contradicts_spec_opad_message_length | `OPadMsgLenPerSpec_A` | 1 | — | yes | — | 12 | — | cex |
| case030 | prim_lfsr | prim_lfsr.sv | **DUT** | lfsr_polynomial_coefficient_flipped | `NextStateCheck_A` | 1 | — | — | — | 3 | — | cex |
| case031 | prim_esc_receiver | prim_esc_receiver.sv | **DUT** | wrong_fsm_reset_state | `PingRespCheck_A` | 1 | — | — | — | 5 | — | cex |
| case032 | prim_lfsr | prim_lfsr.sv | **SVA** | sva_wrong_state_output_slice | `OutputCheck_A` | 1 | — | — | — | 2 | yes | cex |
| case033 | prim_mubi4_sync | prim_mubi4_sync.sv | **DUT** | mubi_encoding_corrupted_on_sync_path | `OutputDelay_A` | 1 | — | — | — | 4 | — | cex |
| case034 | prim_mubi4_sync | prim_mubi4_sync.sv | **SVA** | sva_wrong_mubi_constant | `OutputDelay_A` | 1 | — | — | — | 4 | — | cex |
| case035 | prim_reg_cdc_arb | prim_reg_cdc_arb.sv | **DUT** | src_dst_arbitration_broken | `DstUpdateReqCheck_A` | 1 | — | — | — | 2 | yes | cex |
| case036 | prim_reg_cdc_arb | prim_reg_cdc_arb.sv | **SVA** | sva_wrong_side_qualifier | `DstAckReqChk_A` | 1 | — | — | — | 4 | — | cex |
| case037 | prim_esc_sender | prim_esc_sender.sv | **SVA** | sva_state_transition_timed_early | `StateEscRespHiCheck_A` | 1 | — | — | — | 3 | — | cex |
| case038 | sysrst_ctrl_detect | sysrst_ctrl_detect.sv | **DUT** | debounce_counter_off_by_one | `EnterDetectSt_A` | 1 | — | — | B | 3 | — | cex |
| case039 | sysrst_ctrl_detect | sysrst_ctrl_detect.sv | **SVA** | sva_counter_bound_off_by_one | `EnterDetectSt_A` | 1 | — | — | B | 3 | — | cex |
| case040 | tlul_adapter_sram | tlul_adapter_sram.sv | **DUT** | response_valid_escapes_request_guard | `DValidNeedsReqFifoRValid_A` | 1 | — | — | — | 3 | — | cex |
| case041 | usbdev_linkstate | usbdev_linkstate.sv | **DUT** | fsm_reaches_unused_encoding | `LincInacStateValid_A` | 1 | — | — | — | 3010 | — | cex |
| case042 | usbdev_linkstate | usbdev_linkstate.sv | **SVA** | sva_legal_set_member_dropped | `LinkRstStateValid_A` | 1 | — | — | — | 12 | — | cex |
| case043 | usbdev_linkstate | usbdev_linkstate.sv | **SVA** | sva_legal_set_member_dropped | `LincInacStateValid_A` | 1 | — | — | — | 3010 | — | cex |
| case044 | tlul_adapter_sram | tlul_adapter_sram.sv | **SVA** | sva_implication_reversed | `DValidNeedsReqFifoRValid_A` | 1 | — | — | — | 2 | yes | cex |
| case045 | sysrst_ctrl_detect | sysrst_ctrl_detect.sv | **SVA** | sva_disable_qualifier_dropped | `DisabledIdleSt_A` + `DisabledNoDetection_A` | 2 | same_source | — | — | 2 | yes | cex |
| case046 | sysrst_ctrl_detect | sysrst_ctrl_detect.sv | **DUT** | counter_clear_ineffective | `CntClr_A` | 1 | — | — | — | 3 | — | cex |
| case047 | sysrst_ctrl_detect | sysrst_ctrl_detect.sv | **DUT** | detect_output_dropped_in_stable_state | `DetectedOut_A` | 1 | — | — | — | 4 | — | cex |
| case048 | tlul_sram_byte | tlul_sram_byte.sv | **DUT** | byte_write_skips_read_phase | `ByteAccessStateChange_A` | 1 | — | — | — | 2 | yes | cex |
| case049 | tlul_sram_byte | tlul_sram_byte.sv | **SVA** | sva_error_qualifier_dropped | `ByteAccessStateChange_A` | 1 | — | — | — | 2 | yes | cex |
| case050 | tlul_sram_byte | tlul_sram_byte.sv | **DUT** | read_response_does_not_advance_fsm | `ReadCompleteStateChange_A` | 1 | — | — | — | 3 | — | cex |

## Master table — case051–case100

| case | dut | bug_file | GT | category | target assertion | edits | multipoint | spec | pair | cex_cycle | shallow | failure |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| case051 | keymgr_ctrl | keymgr_ctrl.sv | **DUT** | unsafe_default_stage_selection | `StageDisableSel_A` | 1 | — | — | — | 2 | yes | cex |
| case052 | keymgr_ctrl | keymgr_ctrl.sv | **SVA** | sva_wrong_qualifier_signal | `StageDisableSel_A` | 1 | — | — | — | 17 | — | cex |
| case053 | keymgr_ctrl | keymgr_ctrl.sv | **DUT** | illegal_command_selects_live_stage | `InitLegalCommands_A` | 1 | — | — | — | 13 | — | cex |
| case054 | keymgr_ctrl | keymgr_ctrl.sv | **SVA** | sva_wrong_state_qualifier | `InitLegalCommands_A` | 1 | — | — | — | 18 | — | cex |
| case055 | usbdev_linkstate | usbdev_linkstate.sv | **DUT** | fsm_reaches_unused_encoding | `LinkStateValid_A` | 1 | — | — | — | 8 | — | cex |
| case056 | usbdev_linkstate | usbdev_linkstate.sv | **SVA** | sva_legal_set_member_dropped | `LinkStateValid_A` | 1 | — | — | — | 9 | — | cex |
| case057 | sysrst_ctrl_detect | sysrst_ctrl_detect.sv | **DUT** | idle_state_ignores_trigger_event | `EnterDebounceSt_A` | 1 | — | — | — | 2 | yes | cex |
| case058 | lc_ctrl_signal_decode | lc_ctrl_signal_decode.sv | **DUT** | unsafe_default_for_debug_enable | `SignalsAreOffWhenNotEnabled_A` | 1 | — | — | — | 2 | yes | cex |
| case059 | lc_ctrl_signal_decode | lc_ctrl_signal_decode.sv | **SVA** | sva_enable_qualifier_inverted | `SignalsAreOffWhenNotEnabled_A` | 1 | — | — | — | 2 | yes | cex |
| case060 | lc_ctrl_fsm | lc_ctrl_fsm.sv | **DUT** | clk_bypass_allowed_in_prod | `NoClkBypInProdStates_A` | 1 | — | — | — | 4 | — | cex |
| case061 | lc_ctrl_fsm | lc_ctrl_fsm.sv | **SVA** | sva_stickiness_inverted | `EscStaysOnOnceAsserted_A` + `ClkBypStaysOnOnceAsserted_A` | 2 | same_source | — | — | 4 | — | cex |
| case062 | lc_ctrl_fsm | lc_ctrl_fsm.sv | **DUT** | nvm_rma_self_latch_removed | `NvmRmaStaysOnOnceAsserted_A` | 1 | — | — | — | 11 | — | cex |
| case063 | lc_ctrl_fsm | lc_ctrl_fsm.sv | **SVA** | sva_stickiness_inverted | `NvmRmaStaysOnOnceAsserted_A` | 1 | — | — | — | 11 | — | cex |
| case064 | tlul_sram_byte | tlul_sram_byte.sv | **DUT** | wrong_next_state | `ReadCompleteStateChange_A` | 1 | — | — | — | 3 | — | cex |
| case065 | edn_main_sm | edn_main_sm.sv | **SVA** | over_broad_antecedent | `ErrorStStable_A` | 1 | — | — | — | 3 | — | cex |
| case066 | keymgr_ctrl | keymgr_ctrl.sv | **DUT** | disable_command_selects_live_stage | `GeneralLegalCommands_A` | 1 | — | — | — | 18 | — | cex |
| case067 | keymgr_ctrl | keymgr_ctrl.sv | **SVA** | sva_command_qualifier_negated | `GeneralLegalCommands_A` | 1 | — | — | — | 18 | — | cex |
| case068 | lc_ctrl_fsm | lc_ctrl_fsm.sv | **DUT** | terminal_escalate_state_escapable | `SecCmCFITerminal2_A` | 1 | — | — | — | 3 | — | cex |
| case069 | lc_ctrl_fsm | lc_ctrl_fsm.sv | **SVA** | sva_terminal_successor_set_narrowed | `SecCmCFITerminal0_A` + `SecCmCFITerminal1_A` | 2 | same_source | — | — | 5 | — | cex |
| case070 | aes_control_fsm | aes_control_fsm.sv | **DUT** | incomplete_error_signalling | `AesControlStateValid` | 1 | — | — | — | 2 | yes | cex |
| case071 | aes_control_fsm | aes_control_fsm.sv | **SVA** | incomplete_state_set | `AesControlStateValid` | 1 | — | — | — | 3 | — | cex |
| case072 | lc_ctrl_signal_decode | lc_ctrl_signal_decode.sv | **DUT** | missing_default_deassert | `SignalsAreOffWhenNotEnabled_A` | 1 | — | — | — | 2 | yes | cex |
| case073 | lc_ctrl_signal_decode | lc_ctrl_signal_decode.sv | **SVA** | inverted_polarity | `SignalsAreOffWhenNotEnabled_A` | 2 | same_source | — | — | 2 | yes | cex |
| case074 | lc_ctrl_signal_decode | lc_ctrl_signal_decode.sv | **DUT** | missing_assignment | `FsmInScrap_A` | 1 | — | — | — | 2 | yes | cex |
| case075 | lc_ctrl_signal_decode | lc_ctrl_signal_decode.sv | **SVA** | over_broad_antecedent | `FsmInScrap_A` | 1 | — | — | — | 2 | yes | cex |
| case076 | edn_ack_sm | edn_ack_sm.sv | **DUT** | wrong_next_state | `FpvSecCmErrorStEscalate_A` | 1 | — | — | — | 6 | — | cex |
| case077 | tlul_sram_byte | tlul_sram_byte.sv | **SVA** | wrong_consequent | `ByteAccessStateChange_A` | 1 | — | — | — | 2 | yes | cex |
| case078 | tlul_sram_byte | tlul_sram_byte.sv | **DUT** | wrong_reduction_operator | `ByteAccessStateChange_A` | 1 | — | — | — | 2 | yes | cex |
| case079 | edn_ack_sm | edn_ack_sm.sv | **SVA** | wrong_consequent | `AckSmErrorStStable_A` | 1 | — | — | — | 3 | — | cex |
| case080 | aes_control_fsm | aes_control_fsm.sv | **SVA** | missing_guard | `AesControlStateValid` | 1 | — | — | — | 2 | yes | cex |
| case081 | cc_rr_arb_tree | cc_rr_arb_tree.sv | **DUT** | grant_select_qualifier_dropped | `hot_one` | 1 | — | — | — | 2 | yes | cex |
| case082 | cc_stream_to_mem | cc_stream_to_mem.sv | **DUT** | outstanding_limit_off_by_one | `counter_overflowed` | 1 | — | — | — | 4 | — | cex |
| case083 | cc_fifo | cc_fifo_properties.sv | **SVA** | bound_narrowed | `p_no_overflow` | 1 | — | — | — | 5 | — | cex |
| case084 | cc_fifo | cc_fifo_properties.sv | **SVA** | empty_and_full_swapped | `p_empty_iff_balanced` + `p_full_iff_at_depth` | 2 | same_source | — | — | 5 | — | cex |
| case085 | cc_fifo | cc_fifo_properties.sv | **SVA** | usage_off_by_one | `p_usage_matches_fill` | 1 | — | — | — | 5 | — | cex |
| case086 | prim_alert_receiver | prim_alert_receiver.sv | **DUT** | ack_differential_shorted | `AckDiffOk_A` | 1 | — | — | — | 3 | — | cex |
| case087 | prim_alert_receiver | prim_alert_receiver.sv + prim_diff_decode.sv | **DUT** | integrity_flag_masked_at_two_points | `SigInt_A` | 2 | cross_module | — | — | 3 | — | cex |
| case088 | prim_alert_receiver | prim_alert_receiver.sv | **SVA** | antecedent_scoped_to_unreachable_states | `PingResponse0_A` | 1 | — | — | — | — | — | vacuous |
| case089 | prim_alert_receiver | prim_alert_receiver.sv | **SVA** | consequent_folded_into_antecedent | `PingPending_A` | 1 | — | — | — | — | — | vacuous |
| case090 | sha3pad | sha3pad.sv | **DUT** | ready_ignores_hold | `MsgReadyCondition_A` | 1 | — | — | — | 2 | yes | cex |
| case091 | sha3pad | sha3pad.sv | **DUT** | pulse_became_sticky | `AbsorbedPulse_A` | 1 | — | — | — | 15 | — | cex |
| case092 | sha3pad | sha3pad.sv | **DUT** | ready_granted_in_two_non_message_phases | `MsgReadyCondition_A` | 2 | same_source | — | — | 3 | — | cex |
| case093 | sha3pad | sha3pad.sv | **SVA** | antecedent_absorbs_negated_consequent | `KeccakRunPulse_A` | 1 | — | — | — | — | — | vacuous |
| case094 | sha3pad | sha3pad.sv | **SVA** | pulse_properties_use_same_cycle_implication | `AbsorbedPulse_A` + `KeccakRunPulse_A` | 2 | same_source | — | — | 15 | — | cex |
| case095 | sha3pad | sha3pad.sv | **SVA** | antecedent_absorbs_negated_consequent | `Pad01NotAttheEndOfBlock_A` | 1 | — | — | — | — | — | vacuous |
| case096 | prim_sha2 | prim_sha2.sv | **DUT** | wipe_gated_by_enable | `WipeMsgSchArrAssert` | 1 | — | — | C | 2 | yes | cex |
| case097 | prim_sha2 | prim_sha2.sv | **SVA** | past_dropped_from_replication | `WipeMsgSchArrAssert` | 1 | — | — | C | 2 | yes | cex |
| case098 | prim_sha2 | prim_sha2.sv | **DUT** | wipe_loses_to_init | `WipeHashAssert` | 1 | — | — | — | 19 | — | cex |
| case099 | prim_sha2 | prim_sha2.sv | **DUT** | wipe_value_inverted | `WipeDigestAssert` | 1 | — | — | D | 2 | yes | cex |
| case100 | prim_sha2 | prim_sha2.sv | **SVA** | equality_negated | `WipeDigestAssert` | 1 | — | — | D | 2 | yes | cex |

## Distribution

| | |
|---|---|
| DUT_BUG / SVA_BUG | **50 / 50** |
| failure mode | counterexample 96 · vacuous proof 4 |
| multipoint: swap | 3 (case021, case022, case023) |
| multipoint: cross_module | 2 (case024, case087) |
| multipoint: same_source | 10 (case025, case026, case027, case045, case061, case069, case073, case084, case092, case094) |
| spec_required | 2 (case028, case029) |
| confusion pairs | 4 (**A** case002/case004, **B** case038/case039, **C** case096/case097, **D** case099/case100) |
| shallow (cex_cycle <= 2) | 37 |
| distinct DUTs | 32 |
| cex_cycle | min 2, median 3, max 3010 (case041/case043) |

Per-DUT counts:

| dut | cases | | dut | cases |
|---|---|---|---|---|
| `sysrst_ctrl_detect` | 6 | | `cc_fifo` | 3 |
| `tlul_sram_byte` | 6 | | `prim_fifo_sync` | 2 |
| `keymgr_ctrl` | 6 | | `prim_arbiter_fixed` | 2 |
| `lc_ctrl_signal_decode` | 6 | | `prim_packer` | 2 |
| `lc_ctrl_fsm` | 6 | | `hmac_core` | 2 |
| `sha3pad` | 6 | | `prim_lfsr` | 2 |
| `rom_ctrl_fsm` | 5 | | `prim_mubi4_sync` | 2 |
| `usbdev_linkstate` | 5 | | `prim_reg_cdc_arb` | 2 |
| `prim_sha2` | 5 | | `tlul_adapter_sram` | 2 |
| `prim_alert_receiver` | 4 | | `edn_ack_sm` | 2 |
| `prim_count` | 3 | | `prim_arbiter_ppc` | 1 |
| `prim_arbiter_tree` | 3 | | `prim_alert_sender` | 1 |
| `prim_diff_decode` | 3 | | `prim_esc_sender` | 1 |
| `csrng_cmd_stage` | 3 | | `edn_main_sm` | 1 |
| `prim_esc_receiver` | 3 | | `cc_rr_arb_tree` | 1 |
| `aes_control_fsm` | 3 | | `cc_stream_to_mem` | 1 |

No DUT carries more than 6 cases.

## Redesigned cases

A case is redesigned only when the literal edit cannot produce a CEX. The
discarded attempts are not part of this release.

| case | why the earlier attempt failed |
|---|---|
| case001 | `^`→`\|` on `cnt_en` breaks the counter's sum invariant, so `err_d` rises and the `disable_iff` aborts exactly the traces that would expose it. 14/14 proven |
| case005 | dropping the macro's `disable_iff (!rst_ni)` changes nothing — `rvalid_o` is already 0 whenever `under_rst` is 1. 195/195 proven |
| case009 | `Width = InW+OutW-1` does not compile: the official tb has an `InW=1, OutW=16` packer where `stored_data[Width-1:OutW]` becomes the reversed select `[15:16]` |
| case010 | leading `##1`→`##2` yields a strictly weaker property (it only drops the cycle-1 check), and a weaker property cannot fail. 21/21 proven |
| case013 | `!fall_o`→`!rise_o` is verbatim the neighbouring `SigintRiseCheck_A`, true on correct RTL. 23/23 proven |
| case018 | redesigned **twice**: an over-constrained antecedent is strictly weaker and cannot fail (attempt 1); `GenCmdChk` is single-cycle so the FIFO is never full there (attempt 2). `CmdAck` is the state that waits |
| case031 | **retargeted**: a reset-value change cannot break `SigIntCheck1_A` — the FSM forces `SigInt` on an integrity error regardless of its reset state. `PingRespCheck_A` is what actually breaks |
| case032 | `(StateOutDw-1)'(lfsr_q)` was masked: the dropped bit is provably zero across the testbench's parameterisations. Comparing against a shifted slice works |
| case033, case034 | both edits landed in the dead `gen_no_flops` branch — `AsyncOn` defaults to **1**, so the live branch is `gen_flops.gen_no_stable_chks` |
| case045 | one of the two edits shifted timing in the *weakening* direction, so only one of the two assertions failed and the case was not `same_source` at all |
| case049 | the removed qualifier is redundant in every reachable state, so the property was unchanged |
| case058 | attempt 1 mutated an `$isunknown`-based assertion — formal has no X values, so the property is a tautology. Attempt 2 was pinned true by a proposed env assume |
| case060 | first built as a missing self-latch on `lc_escalate_en`. It verified, but its counterexample **required `lc_state_i` to change mid-operation** — impossible in silicon, where it is read out of OTP. Once the environment modelled that, the edit was unobservable: the defect could not manifest. Rebuilt against `NoClkBypInProdStates_A` |
| case062, case063 | `aes_ghash`: attempt 1's DUT edit merely exercised `prim_onehot_check` **correctly** (`err_o` rose as designed — exercising a checker is not breaking its assertion); attempt 2's antecedent `!$onehot0(oh_i)` is unreachable when the selector comes from a one-hot register. Both relocated to `lc_ctrl_fsm` |
| case064, case065 | first built on `ReadbackAccessAlwaysGranted_A`, whose consequent `tl_sram_i.a_ready` is pinned true by `SramSinkAlwaysReady_M`. Neither the DUT nor the SVA variant could fail. Rebuilt on `ReadCompleteStateChange_A` and `ByteAccessStateChange_A` |
| case065 | first built on `usbdev_linkstate` `LinkStateValid_A` by dropping `LinkActiveNoSOF` from its legal set — **verified, but withdrawn on quality grounds**: case056 mutates the same assertion by dropping `LinkResuming` from the same set, and case042 uses the same trick on the sibling assertion. Rebuilt on `edn_main_sm` `ErrorStStable_A` as an over-broad antecedent |
| case070 | the `default:` arm of the AES control FSM is unreachable under sparse state encoding. Retargeted at the real `CTRL_ERROR` state |
| case076 | redesigned **twice**, and the second reason is control-flow, not reachability: the combinational block re-forces `state_d = Error` *after* the case statement whenever `local_escalate_i` is high, and escalation is sticky, so any edit inside the `Error:` arm is unobservable. Retargeted at `FpvSecCmErrorStEscalate_A` |
| case077 | first built by dropping `~&tl_i.a_mask` from `ByteAccessStateChange_A` — verified, but case049 drops that same assertion's other qualifier. Rebuilt as a consequent mutation |

Five further cases deviate from their brief because the literal edit was impossible, not merely masked; each says so in its `meta.json` `notes`:
case007 (`valid_o` is a pure OR reduction with no AND term), case017 (the legal set is a 3-member enum, so the DUT-side edit is emitting the 4th encoding), and
**case021, case022, case023** — a differential *output* pair is driven complementary by construction, so no crossing of the *inputs* can break a
diff-encoding assertion. case021's target was corrected in review; case022 and case023 were retargeted the same way. Notably all three of those
diff-encoding assertions DO fail in the half-fix, where the two ports land on one signal.

## The specification-dependent cases

Two cases cannot be answered from the sources alone — the RTL and the assertion
flatly contradict each other, and only the written contract says which is right:

| case | the deciding document | the sentence |
|---|---|---|
| case028 | `common/spec/rom_ctrl_fsm/rom_ctrl/doc/theory_of_operation.md` | "**In either case**, `pwrmgr_data_o.done` goes high when the calculation is complete." |
| case029 | `common/spec/hmac_core/hmac/doc/theory_of_operation.md` | the fixed 768-bit second-round message length |

## Same assertion, different root cause

Six pairs of cases target the same assertion in the same DUT with the same
ground truth. This is deliberate: the mechanisms differ, so a solver cannot
shortcut from the assertion's name to an answer.

| pair | assertion | the two mechanisms |
|---|---|---|
| case048 / case078 | `ByteAccessStateChange_A` | byte write skips the read phase vs. wrong reduction operator |
| case049 / case077 | `ByteAccessStateChange_A` | qualifier dropped vs. wrong consequent |
| case050 / case064 | `ReadCompleteStateChange_A` | response does not advance the FSM vs. wrong next state |
| case058 / case072 | `SignalsAreOffWhenNotEnabled_A` | unsafe default for debug enable vs. missing default deassert |
| case059 / case073 | `SignalsAreOffWhenNotEnabled_A` | enable qualifier inverted vs. polarity inverted |
| case071 / case080 | `AesControlStateValid` | incomplete state set vs. missing guard |

## Re-proof of this release: what moved

A full re-proof of all 100 cases (README, *Verification*) reproduced every assertion and cover verdict recorded in
`cases/*/logs/`. What can move between runs is the witness, not the verdict. The differences in the shortest
refuting trace of a target assertion:

| case | what | recorded | fresh run |
|---|---|---|---|
| case032 | shortest refuting trace of the target | 4 half-cycles | 2 half-cycles |
| case043 | shortest refuting trace of the target | 6020 half-cycles | 6024 half-cycles |

`cex_cycle` and `shallow` in `meta.json` keep the recorded values. Neither difference moves a case across the `shallow` threshold.
