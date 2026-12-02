#!/bin/bash
# Unpack the per-case archives into dist-style blind trees -- one self-contained,
# answer-free directory per case -- and run the blind leak check over all of them.
#
#   common/make_blind.sh [outdir]       (needs common/package_percase.sh to have run)
#
# A single tree holding all the cases cannot be blind: the proof needs the rest of the
# design, and case A's support tree legitimately contains the pristine source that case B
# injects its defect into.  Per case it works, because only that case's own source has
# to disappear.  Each blind/<id>/ carries no meta.json, no golden_fix.patch, no logs, no
# ANSWER_KEY, and no pristine copy of the file it broke.
set -eu
FB=${FB:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}
# OUTSIDE the master tree by default.  A blind tree sitting next to cases/ is not blind:
# one `ls ..` from inside it reaches the answer key.
OUT=${1:-$(dirname "$FB")/fvtriage_blind}
SRC=$FB/dist/per-case

[ -d "$SRC" ] || { echo "per-case archives missing; run common/package_percase.sh first" >&2; exit 1; }
rm -rf "$OUT"; mkdir -p "$OUT"
n=0
for a in "$SRC"/case*.tar.gz; do
  c=$(basename "$a" .tar.gz)
  mkdir -p "$OUT/$c"
  tar -C "$OUT/$c" -xzf "$a"
  # never hand over a tree that already has run output in it: a status dump names the
  # assertion that failed, which is the answer
  rm -rf "$OUT/$c/fvtriage_bench/logs" "$OUT/$c/fvtriage_bench/work"
  n=$((n+1)); printf '\r  %s' "$c"
done
echo
echo "built $n blind case trees in $OUT"
python3 "$FB/common/leakcheck.py" --blind "$OUT"
