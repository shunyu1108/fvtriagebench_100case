// fvtriage_bench environment constraint for the standalone keymgr_ctrl.
//
// Three facts about the block's software interface, all read off keymgr.sv:
//
//  1. op_start_i is the `start` CSR bit, cleared by HARDWARE only on completion
//         assign hw2reg.start.d  = '0;
//         assign hw2reg.start.de = op_done;
//  2. the operation registers are locked for the duration of an operation
//         // key manager registers cannot be changed once an operation starts
//         keymgr_cfg_en u_cfgen (... .clr_i(op_start), .out_o(cfg_regwen));
//  3. en_i is lc_tx_test_true_strict(lc_keymgr_en[KeyMgrEnCtrl]) -- a life-cycle
//     broadcast, not something that toggles cycle by cycle.
//
// Standalone all of these are free inputs, and that alone falsifies LoadKey_A,
// CntZero_A, DataEnDis_A and DataEn_A on PRISTINE RTL.
//
// Applied identically to the baseline, every buggy run and every fixed run.

`include "prim_assert.sv"

module keymgr_ctrl_env_assume
  import keymgr_pkg::*;
(
  input logic                clk_i,
  input logic                rst_ni,
  input logic                op_start_i,
  input logic                op_done_o,
  input keymgr_ops_e         op_i,
  input logic [CdiWidth-1:0] op_cdi_sel_i,
  input logic                en_i,
  input logic                kmac_done_i,
  input logic                op_req
);
  `ASSUME(OpStartHeldUntilDone_M,  op_start_i && !op_done_o |=> op_start_i)
  `ASSUME(OpStartClearsOnDone_M,   op_start_i &&  op_done_o |=> !op_start_i)
  `ASSUME(OpStableDuringOp_M,      op_start_i && !op_done_o |=> $stable(op_i))
  `ASSUME(CdiSelStableDuringOp_M,  op_start_i && !op_done_o |=> $stable(op_cdi_sel_i))
  `ASSUME(EnStableDuringOp_M,      op_start_i && !op_done_o |=> $stable(en_i))

  // KMAC only reports done against an outstanding request.  keymgr_ctrl itself
  // names the alternative a fault -- kmac_done_err_i is documented as "asserted
  // when kmac unexpectedly toggles done" -- so an unsolicited done is an error
  // condition, not ordinary behaviour.  Standalone it is a free input, and it
  // lets op_done_o pulse while the data-enable FSM is still in StCtrlDataIdle,
  // which is what falsifies DataEnDis_A and DataEn_A on PRISTINE RTL.
  `ASSUME(KmacDoneNeedsRequest_M, kmac_done_i |-> op_req)
endmodule

module keymgr_ctrl_env_bind;
  bind keymgr_ctrl keymgr_ctrl_env_assume u_env_assume (
    .clk_i, .rst_ni, .op_start_i, .op_done_o, .op_i, .op_cdi_sel_i, .en_i,
    .kmac_done_i, .op_req);
endmodule
