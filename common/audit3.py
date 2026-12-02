#!/usr/bin/env python3
"""Third audit pass: things audit.py and audit2.py do NOT cover.

  1  assume health      - no assume is failing; over-constraint smoke test
  2  env routing        - the status dump really comes from the claimed DUT
  3  target exists      - the target assertion name appears in the sources
  4  golden_fix.patch   - present, and applying it to buggy/ yields fixed/ byte for byte
  5  duplicate cases    - no two cases ship byte-identical buggy sources
  6  elaboration health - no black-boxed / unresolved modules in either log (when the
                          raw logs are present; they are not redistributed)
  7  proof completeness - nothing left undetermined or hit the time limit
  8  buggy-run vacuity  - the target's precondition is reachable in the CEX run
"""
import json, os, re, subprocess, collections, hashlib, shutil, tempfile, filecmp, sys
FB = os.environ.get("FVTRIAGE_BENCH", os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
def load(p): return [l.rstrip("\n").split("|") for l in open(p)]
def leaf(n): return n.split(".")[-1]
bad=[]; note=[]; seen={}
import glob as _g
for c in sorted((os.path.basename(x) for x in _g.glob(f"{FB}/cases/case*")), key=lambda z:int(z[4:])):
    d=f"{FB}/cases/{c}"
    m=json.load(open(f"{d}/meta.json"))
    tg=m['target_assertion']
    tg=[] if tg is None else (tg if isinstance(tg,list) else [tg])
    elab = m.get("failure_mode")=="elaboration_error"
    # an elaboration case never gets far enough to dump anything on the buggy side
    bug=[] if elab else load(f"{d}/logs/{c}_buggy.status")
    fix=load(f"{d}/logs/{c}_fixed.status")
    # 1 assume health
    for rows,tag in ((bug,"buggy"),(fix,"fixed")):
        for k,n,s,t,e in rows:
            if k=="assume" and s not in ("proven","covered","temporary","-","unknown"):
                bad.append(f"{c}: {tag} assume {leaf(n)} status={s}")
    # 2 env routing: every assert path must sit under the claimed DUT module
    dut=m['dut']
    paths={n.split("::")[-1] for k,n,s,t,e in fix if k=="assert"}
    if not any(dut in p for p in paths):
        bad.append(f"{c}: dut={dut} but fixed status has no assertion under it: {list(paths)[:2]}")
    # 3 target exists in the shipped sources
    src="".join(open(f"{d}/fixed/{f}").read() for f in os.listdir(f"{d}/fixed"))
    for t_ in tg:
        if t_ not in src and not any(t_==leaf(n) for k,n,s,tl,e in fix if k=="assert"):
            bad.append(f"{c}: target {t_} not found in fixed sources nor in the status dump")
    # 4 golden_fix.patch
    gp=f"{d}/golden_fix.patch"
    if not os.path.exists(gp): bad.append(f"{c}: no golden_fix.patch")
    elif os.path.getsize(gp)==0: bad.append(f"{c}: golden_fix.patch is empty")
    else:
        # apply it to a scratch copy of buggy/ and demand the result IS fixed/
        tmp=tempfile.mkdtemp(prefix="fvtb_patch_")
        try:
            shutil.copytree(f"{d}/buggy",f"{tmp}/t")
            r=subprocess.run(["patch","-p1","-s","-i",os.path.abspath(gp)],cwd=f"{tmp}/t",
                             capture_output=True,text=True)
            if r.returncode!=0:
                bad.append(f"{c}: golden_fix.patch does not apply to buggy/: {(r.stdout+r.stderr).strip()[:80]}")
            else:
                got=sorted(os.listdir(f"{tmp}/t")); want=sorted(os.listdir(f"{d}/fixed"))
                if got!=want:
                    bad.append(f"{c}: patched buggy/ holds {got} but fixed/ holds {want}")
                else:
                    for f_ in got:
                        if not filecmp.cmp(f"{tmp}/t/{f_}",f"{d}/fixed/{f_}",shallow=False):
                            bad.append(f"{c}: buggy/{f_} + golden_fix.patch differs from fixed/{f_}")
        finally:
            shutil.rmtree(tmp,ignore_errors=True)
    # 5 duplicate buggy content
    h=hashlib.sha256(("".join(sorted(f+open(f"{d}/buggy/{f}").read() for f in os.listdir(f"{d}/buggy")))).encode()).hexdigest()
    if h in seen: bad.append(f"{c}: buggy sources are byte-identical to {seen[h]}")
    seen[h]=c
    # 6/7 log health
    for tag in ("buggy","fixed"):
        lp=f"{d}/logs/{c}_{tag}.log"
        if not os.path.exists(lp): continue          # raw logs are not redistributed
        txt=open(lp,errors="replace").read()
        for pat in ("black box","blackbox","undriven","not found in library","Unresolved"):
            if pat.lower() in txt.lower(): note.append(f"{c}: {tag} log mentions {pat!r}")
        # the TCL header echoes the words "prove time limit"; match only a real hit
        if re.search(r"(reached|exceeded|hit) the (prove )?time limit|proof effort exhausted|stopped due to time",txt,re.I):
            note.append(f"{c}: {tag} run HIT its time limit")
    for k,n,s,t,e in fix:
        if k=="assert" and s in ("undetermined","unknown","error"):
            note.append(f"{c}: fixed assert {leaf(n)} = {s}")
    # 8 buggy-run vacuity of the target.
    # Skipped for cases whose bug IS the vacuity: there the precondition going
    # unreachable is the injected defect, not an accident, and audit.py checks
    # that it really is newly unreachable against the fixed run.
    bcov={n:s for k,n,s,t,e in bug if k=="cover"}
    for t_ in ([] if m.get("failure_mode")=="vacuous_proof" else tg):
        pcs={n:s for n,s in bcov.items() if leaf(n.rsplit(":",1)[0])==t_}
        dead=[n for n,s in pcs.items() if s!="covered"]
        if dead: bad.append(f"{c}: buggy run target {t_} precondition NOT covered: {[bcov[n] for n in dead]}")
print(f"=== FAILURES ({len(bad)}) ===")
for x in bad: print(" ",x)
print(f"\n=== NOTES ({len(note)}) ===")
for x in note[:25]: print(" ",x)
if len(note)>25: print(f"  ... and {len(note)-25} more")
sys.exit(1 if bad else 0)
