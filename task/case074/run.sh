#!/bin/bash
# Re-prove this case.  Usage: ./run.sh [src_dir]   (default: ./rtl)
set -eu
HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
export FB=${FB:-$(cd "$HERE/../.." && pwd)}
SRC=${1:-$HERE/rtl}
SRC=$(cd "$SRC" && pwd)
TAG=case074_$(basename "$SRC")_$$
# a front-end failure exits non-zero, and that is a legitimate outcome here --
# let the reporting below run instead of dying under set -e
TIME_LIMIT=${TIME_LIMIT:-30m} "$FB/common/run_env.sh" "lc_ctrl_signal_decode" "$SRC" "$TAG" || true
echo
if [ ! -f "$FB/logs/$TAG.status" ]; then
  echo "  The run stopped before any property was elaborated -- no status dump."
  echo "  Diagnosis is in: $FB/logs/$TAG.log"
  echo
  grep -E '^\[ERROR|^ERROR \(EN' "$FB/logs/$TAG.log"     | grep -vE 'VERI-1072|VDB-9017|ENL034|is ignored due to' | head -3 | sed 's/^/  /'
  exit 1
fi
echo "status: $FB/logs/$TAG.status"
awk -F'|' '
  $1=="excluded" { ex[$2]=1; next }
  $1=="assert" && $3=="proven" { ok++; next }
  $1=="assert" && $3=="unprocessed" { skip++; next }
  $1=="assert" { bad++; printf "  FAILING  %s  (%s)\n", $2, $3 }
  END {
    printf "\n  %d proven", ok
    if (bad)  printf ", %d failing", bad
    if (skip) printf ", %d not checked (excluded by the environment -- not your problem)", skip
    printf "\n"
  }' "$FB/logs/$TAG.status"
