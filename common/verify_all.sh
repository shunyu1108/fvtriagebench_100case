#!/bin/bash
# Full end-to-end verification, through the SOLVER-FACING runner.
#
#   for every case:  task/<id>/run.sh              must produce a CEX on the target
#                    task/<id>/run.sh cases/<id>/fixed
#                                                  must prove everything the
#                                                  environment's baseline proves
#
# Writes one line per case to logs/verify_all.tsv and never touches the recorded
# evidence (each run gets its own tag).
set -u
# Refuse to run twice at once.  Two concurrent runs share run tags, work
# directories and the output tsv, so they interleave and silently corrupt each
# other's results -- which happened once and cost a full pass.
LOCK=${TMPDIR:-/tmp}/fvtriage_bench_verify_all.lock
if ! mkdir "$LOCK" 2>/dev/null; then
  echo "another verify_all is already running (lock: $LOCK)" >&2; exit 2
fi
trap 'rmdir "$LOCK" 2>/dev/null' EXIT
FB=${FB:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}
export FB      # the python block below reads it from the environment
OUT=$FB/logs/verify_all.tsv
: > "$OUT"
# iterate over the cases that exist, in numeric order
for c in ${CASES:-$(ls "$FB/cases" | sort -V)}; do
  for variant in buggy fixed; do
    if [ $variant = buggy ]; then SRC=$FB/task/$c/rtl; else SRC=$FB/cases/$c/fixed; fi
    TAG=${c}_verify_${variant}
    STATUS=$FB/logs/$TAG.status
    rm -f "$STATUS" "$FB/logs/$TAG.log"; rm -rf "$FB/work/$TAG"
    # Snapshot the case's logs BEFORE the run and take the one that appears.
    # Picking "newest .status" instead is wrong twice over: an elaboration-error
    # run writes no status at all, so it would grab -- and mv away -- the
    # RECORDED EVIDENCE from an earlier run, destroying it and making the case
    # look as though it had completed a proof.
    BEFORE=$(ls "$FB"/logs/${c}_*_*.log 2>/dev/null | sort)
    ( cd "$FB/task/$c" && FB=$FB TIME_LIMIT=${TIME_LIMIT:-30m} \
        bash -c 'exec "$0" "$1"' "$FB/task/$c/run.sh" "$SRC" ) >/dev/null 2>&1
    AFTER=$(ls "$FB"/logs/${c}_*_*.log 2>/dev/null | sort)
    NEWLOG=$(comm -13 <(printf '%s\n' "$BEFORE") <(printf '%s\n' "$AFTER") | grep . | head -1)
    if [ -n "$NEWLOG" ]; then
      mv "$NEWLOG" "$FB/logs/$TAG.log"
      [ -f "${NEWLOG%.log}.status" ] && mv "${NEWLOG%.log}.status" "$STATUS"
    fi
  done
  python3 - "$c" "$OUT" << 'PY'
import json,os,sys
FB=os.environ.get("FB", os.getcwd())
c,out=sys.argv[1],sys.argv[2]
def load(p):
    return [l.rstrip("\n").split("|") for l in open(p)] if os.path.exists(p) else []
m=json.load(open(f"{FB}/cases/{c}/meta.json"))
mode = m.get("failure_mode","counterexample")
elab = mode=="elaboration_error"
vacmode = mode=="vacuous_proof"   # NOT `vac`: that name is taken below
b=load(f"{FB}/logs/{c}_verify_buggy.status"); f=load(f"{FB}/logs/{c}_verify_fixed.status")
leaf=lambda n:n.split(".")[-1]
if elab:
    # the buggy run must stop in the front end: the expected diagnostic in the
    # log, and NO status dump at all
    import re as _re
    blog=f"{FB}/logs/{c}_verify_buggy.log"
    txt=open(blog,errors="replace").read() if os.path.exists(blog) else ""
    DER=("VERI-1072","VDB-9017","ENL034","is ignored due to")
    diag=None
    for l in txt.splitlines():
        if (l.startswith("[ERROR") or l.startswith("ERROR (EN")) and not any(d in l for d in DER):
            mm=_re.search(r"\((VERI-\d+|EN[A-Z]\d+)\)", l); diag=mm.group(1) if mm else None; break
    hit = (diag == m.get("error_code")) and not os.path.exists(f"{FB}/logs/{c}_verify_buggy.status")
    tg=set()
elif vacmode:
    # NOTHING FAILS.  The buggy run must come back fully proven -- that is the
    # whole point -- while the target's precondition cover goes unreachable.
    # Compared against the FIXED run rather than an absolute count, because many
    # environments carry inherent unreachable covers on pristine sources.
    bc={r[1]:r[2] for r in b if r[0]=="cover"}
    fc={r[1]:r[2] for r in f if r[0]=="cover"}
    newun={k for k,v in bc.items() if v=="unreachable" and fc.get(k)=="covered"}
    want=set(m.get("newly_unreachable_covers_in_buggy") or [])
    ba={r[1]:r[2] for r in b if r[0]=="assert"}
    fb_={r[1]:r[2] for r in f if r[0]=="assert"}
    # nothing may fail, and the verdict must match the golden run -- "all proven"
    # is the wrong bar, some environments legitimately exclude a property
    clean = bool(ba) and not any(v=="cex" for v in ba.values()) and ba==fb_
    hit = clean and want <= {k.split("::")[-1] for k in newun}
    tg=set()
else:
    tg=m['target_assertion']; tg=set(tg if isinstance(tg,list) else [tg])
    cex={leaf(r[1]) for r in b if r[0]=="assert" and r[2]=="cex"}
    hit = tg <= cex
ex={r[1] for r in f if r[0]=="excluded"}
isx=lambda n: any(n.endswith(e) or e.endswith(n) for e in ex)
unp=[leaf(r[1]) for r in f if r[0]=="assert" and r[2]!="proven"
     and not (r[2]=="unprocessed" and isx(r[1]))]
fa=[r for r in f if r[0]=="assert" and not (r[2]=="unprocessed" and isx(r[1]))]
prov=sum(1 for r in fa if r[2]=="proven")
# target must still be checking something on the fixed side
cov={r[1]:r[2] for r in f if r[0]=="cover"}
vac=[t for t in tg for n,s in cov.items()
     if leaf(n.rsplit(":",1)[0])==t and s!="covered"]
nexcl=len(ex)
ok = hit and not unp and not vac and fa
open(out,"a").write(f"{c}\t{'PASS' if ok else 'FAIL'}\t{'elab' if elab else 'vacuous' if vacmode else 'cex'}={'yes' if hit else 'NO'}"
                    f"\tfixed={prov}/{len(fa)}\texcluded={nexcl}"
                    f"\tregressions={len(unp)}\tvacuous={len(vac)}\n")
PY
done
echo "VERIFY_ALL_DONE"
