#!/bin/bash
# Shared driver for the env/<top> proofs.
#
#   run_env.sh <top> <src_dir> <run_tag>
#
# <top>     rom_ctrl_fsm | csrng_cmd_stage | hmac_core
# <src_dir> directory that may hold a case's modified source (use a
#           non-existent path for the pristine baseline)
# <run_tag> name for the log/status files under fvtriage_bench/logs
#
# The TCL is env/<top>/jasper.tcl and is IDENTICAL for baseline, buggy and
# fixed runs -- only SRC_DIR changes.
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
export FB=${FB:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}
TOP=$1
export SRC_DIR=$2
TAG=$3

WORK=$FB/work/$TAG
mkdir -p "$WORK" "$FB/logs"
export TIME_LIMIT=${TIME_LIMIT:-30m}
# A run that dies in the front end never writes a dump.  If a previous run left
# one behind, the stale file makes the failure look like a completed proof --
# delete it first so the dump's presence always means THIS run got that far.
export STATUS_FILE=$FB/logs/$TAG.status

rm -f "$STATUS_FILE"
cd "$WORK"
jg -batch -tcl "$FB/env/$TOP/jasper.tcl" -proj "$WORK/jgproject" \
   -allow_unsupported_OS > "$FB/logs/$TAG.log" 2>&1
rc=$?
echo "exit=$rc  log=$FB/logs/$TAG.log  status=$STATUS_FILE"
exit $rc
