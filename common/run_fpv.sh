#!/bin/bash
# Shared driver: run one JasperGold FPV proof.
#
#   run_fpv.sh <module> <dut_src_dir> <run_tag>
#
# <module>      one of: prim_arbiter_fixed | prim_count | prim_fifo_sync
# <dut_src_dir> directory holding the DUT .sv under test.  Any of the three
#               DUT files found there override the pristine copy in
#               common/rtl_dut; everything else comes from the pristine tree.
# <run_tag>     name for the log/work directory under fvtriage_bench/logs
#
# The TCL preamble (common/run_fpv.tcl) is identical for every run; only the
# filelist and a couple of env vars differ.
set -u
# JasperGold: use `jg` if it is already on PATH, otherwise JG_BIN_DIR=<install dir>/bin.
if ! command -v jg >/dev/null 2>&1 && [ -n "${JG_BIN_DIR:-}" ]; then
  export PATH="$JG_BIN_DIR:$PATH"
fi
if ! command -v jg >/dev/null 2>&1; then
  echo "jg not found. Put JasperGold on PATH or set JG_BIN_DIR=<jasper install dir>/bin" >&2
  exit 127
fi
# Cadence license: this script does not set one.  Export LM_LICENSE_FILE (or whatever
# your site uses) before calling it.  A missing or wrong license shows up in the log as
# LMC-01902.
FB=${FB:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}
export FB_COMMON=$FB/common

MODULE=$1
DUT_SRC=$2
TAG=$3

WORK=$FB/work/$TAG
LOGDIR=$FB/logs
mkdir -p "$WORK" "$LOGDIR"

# pick DUT file: case copy if present, otherwise pristine
dut() {
  if [ -f "$DUT_SRC/$1" ]; then echo "$DUT_SRC/$1"; else echo "$FB/common/rtl_dut/$1"; fi
}

SCR=$WORK/run.scr
{
  echo "+incdir+$FB/common/rtl"
  echo "$FB/common/rtl/prim_util_pkg.sv"
  case $MODULE in
    prim_arbiter_fixed)
      dut prim_arbiter_fixed.sv
      echo "$FB/common/fpv/tb/prim_arbiter_fixed_tb.sv"
      ;;
    prim_count)
      echo "$FB/common/rtl/prim_count_pkg.sv"
      echo "$FB/common/rtl/prim_flop.sv"
      dut prim_count.sv
      echo "$FB/common/fpv/tb/prim_count_tb.sv"
      ;;
    prim_fifo_sync)
      echo "$FB/common/rtl/prim_count_pkg.sv"
      echo "$FB/common/rtl/prim_flop.sv"
      echo "$FB/common/rtl_dut/prim_count.sv"
      dut prim_fifo_sync_cnt.sv
      dut prim_fifo_sync.sv
      echo "$FB/common/fpv/vip/prim_fifo_sync_assert_fpv.sv"
      echo "$FB/common/fpv/tb/prim_fifo_sync_bind_fpv.sv"
      echo "$FB/common/fpv/tb/prim_fifo_sync_tb.sv"
      ;;
    prim_arbiter_ppc)
      dut prim_leading_one_ppc.sv
      dut prim_arbiter_ppc.sv
      echo "$FB/common/fpv/tb/prim_arbiter_ppc_tb.sv"
      ;;
    prim_arbiter_tree)
      dut prim_arbiter_tree.sv
      echo "$FB/common/fpv/tb/prim_arbiter_tree_tb.sv"
      ;;
    prim_packer)
      echo "$FB/common/rtl/prim_count_pkg.sv"
      echo "$FB/common/rtl/prim_flop.sv"
      echo "$FB/common/rtl_dut/prim_count.sv"
      dut prim_packer.sv
      echo "$FB/common/fpv/tb/prim_packer_tb.sv"
      ;;
    prim_diff_decode)
      echo "$FB/common/rtl/prim_cdc_rand_delay.sv"
      echo "$FB/common/rtl/prim_flop.sv"
      echo "$FB/common/rtl/prim_flop_2sync.sv"
      echo "$FB/common/rtl/prim_xnor2.sv"
      dut prim_diff_decode.sv
      echo "$FB/common/fpv/vip/prim_diff_decode_assert_fpv.sv"
      echo "$FB/common/fpv/tb/prim_diff_decode_bind_fpv.sv"
      echo "$FB/common/fpv/tb/prim_diff_decode_tb.sv"
      ;;
    *) echo "unknown module $MODULE" >&2; exit 1 ;;
  esac
} > "$SCR"

case $MODULE in
  prim_arbiter_fixed) export DUT_TOP=prim_arbiter_fixed_tb; export FPV_DEFINES=""; export PARAMS="" ;;
  # official cfg prim_count_zero_reset_fpv: defines PrimCountFpv, ResetValue 0
  prim_count)         export DUT_TOP=prim_count_tb;         export FPV_DEFINES="PrimCountFpv"; export PARAMS="{ResetValue 0}" ;;
  prim_fifo_sync)     export DUT_TOP=prim_fifo_sync_tb;     export FPV_DEFINES=""; export PARAMS="" ;;
  prim_arbiter_ppc)   export DUT_TOP=prim_arbiter_ppc_tb;   export FPV_DEFINES=""; export PARAMS="" ;;
  prim_arbiter_tree)  export DUT_TOP=prim_arbiter_tree_tb;  export FPV_DEFINES=""; export PARAMS="" ;;
  prim_packer)        export DUT_TOP=prim_packer_tb;        export FPV_DEFINES=""; export PARAMS="" ;;
  prim_diff_decode)   export DUT_TOP=prim_diff_decode_tb;   export FPV_DEFINES=""; export PARAMS="" ;;
esac

export RUN_SCR=$SCR
export TIME_LIMIT=${TIME_LIMIT:-60m}
# A run that dies in the front end never writes a dump.  If a previous run left
# one behind, the stale file makes the failure look like a completed proof --
# delete it first so the dump's presence always means THIS run got that far.
export STATUS_FILE=$LOGDIR/$TAG.status

rm -f "$STATUS_FILE"
cd "$WORK"
jg -batch -tcl "$FB/common/run_fpv.tcl" -proj "$WORK/jgproject" \
   -allow_unsupported_OS > "$LOGDIR/$TAG.log" 2>&1
rc=$?
echo "exit=$rc  log=$LOGDIR/$TAG.log  status=$STATUS_FILE"
exit $rc
