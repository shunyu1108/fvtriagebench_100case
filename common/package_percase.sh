#!/bin/bash
# Build one self-contained, answer-free archive PER CASE.
#
#   common/package_percase.sh [outdir]          (default: <tree>/dist/per-case)
#
# This is the format to hand to a solver.  Within one case's archive there is no
# pristine copy of the file that case injects its defect into, so the answer is not one
# `diff` away.  Hand the cases out SEPARATELY: a solver holding two archives that share
# an environment can still cross-reference them, because one case's support tree
# legitimately contains another case's DUT.
#
# An archive holds exactly: the drivers and environments needed to run the proof,
# the support RTL, the case's task/ directory, and the specification of its module.
# It is built from an allow-list, so tooling added to common/ later cannot leak into it.
set -eu
FB=${FB:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}
OUT=${1:-$FB/dist/per-case}
mkdir -p "$OUT"
python3 "$FB/common/leakcheck.py" --worktree || exit 1
STAGE=$(mktemp -d); trap 'rm -rf "$STAGE"' EXIT

# files and directories of common/ that a solver needs in order to run a proof
COMMON_KEEP="run_env.sh run_fpv.sh run_fpv.tcl fvtriage_bench_lib.tcl
             jaspergold_common_message_process.tcl rtl rtl_dut rtl_pulp rtl_pulp_inc fpv"

# iterate over the cases that exist, not a hard-coded count
for c in $(ls "$FB/cases" | sort -V); do
  R=$STAGE/$c/fvtriage_bench
  mkdir -p "$R/common"
  cp -r "$FB/env" "$FB/NOTICE" "$FB/LICENSE" "$FB/LICENSE.solderpad-0.51" "$R/"
  for k in $COMMON_KEEP; do cp -r "$FB/common/$k" "$R/common/"; done
  # the environment overview tabulates cases per environment and names the properties that are
  # never a target -- documentation for the benchmark's users, not for a solver
  rm -f "$R/env/README.md"
  # NEVER the project README: it tabulates what the benchmark contains per case.
  cp "$FB/common/README_task.md" "$R/README.md"
  mkdir -p "$R/task"; cp -r "$FB/task/$c" "$R/task/"
  # a solver's attempt is not benchmark content
  rm -rf "$R/task/$c/my_fix"
  # ship only this module's spec, and put it beside the case so a recipient handed one
  # archive does not have to go looking
  DUT=$(python3 -c "import json;print(json.load(open('$FB/cases/$c/meta.json'))['dut'])")
  if [ -d "$FB/common/spec/$DUT" ]; then
    mkdir -p "$R/task/$c/spec"; cp -r "$FB/common/spec/$DUT/." "$R/task/$c/spec/"
  fi
  # Drop the pristine copy of THIS case's own source(s).  rtl_pulp is in this list because
  # it MUST be: the pulp-sourced cases keep their originals there, and leaving one behind
  # hands over the fix as a one-line diff.
  for f in "$FB/task/$c/rtl/"*.sv; do
    b=$(basename "$f")
    rm -f "$R/common/rtl_dut/$b" "$R/common/rtl/$b" "$R/common/rtl_pulp/$b"
  done
  # Leak-check EVERY archive, not a sample.
  python3 "$FB/common/leakcheck.py" "$R" >/dev/null || { echo "LEAK in $c" >&2; exit 1; }
  # no owner names, no file times: the archive is the same bytes on every machine
  tar --sort=name --owner=0 --group=0 --numeric-owner --mtime='2026-01-01 00:00:00 UTC' \
      -C "$STAGE/$c" -cf - fvtriage_bench | gzip -n > "$OUT/$c.tar.gz"
  rm -rf "$STAGE/$c"
  printf '\r  %s' "$c"
done
echo
echo "wrote $(ls "$OUT"/*.tar.gz | wc -l) archives to $OUT"
du -sh "$OUT" | awk '{print "  total: "$1}'
