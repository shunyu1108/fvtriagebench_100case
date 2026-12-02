#!/usr/bin/env python3
"""Full audit of every case: recorded evidence, CEX, golden fix, vacuity, edit integrity.

The recorded evidence of a case lives in cases/<id>/logs/ as the per-assertion status
dumps (<id>_buggy.status, <id>_fixed.status, ...).  The raw JasperGold logs are NOT
redistributed with the benchmark.  Where they are present (a tree you have re-run
yourself) the log-based checks run as well; where they are absent those checks are
skipped, and the report says how many cases they covered.  The front-end diagnosis of
the elaboration-error cases is kept as <id>_buggy.diagnostic.txt.

Whether the recorded evidence is still what the tool produces today is not decided
here -- file times mean nothing after a clone or an unzip.  Re-prove the cases with
common/verify_all.sh for that.
"""
import json, os, sys, filecmp
FB = os.environ.get("FVTRIAGE_BENCH", os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
def load(p):
    rows=[]
    for line in open(p):
        k,n,s,t,e=line.rstrip("\n").split("|")
        rows.append((k,n,s,t))
    return rows
def leaf(n): return n.split(".")[-1]

fail=[]; warn=[]
IGNORED=("VERI-1072","VDB-9017","ENL034","is ignored due to")   # warnings that share the ERROR prefix
raw_logs=0; no_raw_logs=0
for c in sorted((os.path.basename(x) for x in __import__("glob").glob(f"{FB}/cases/case*")),
                key=lambda z:int(z[4:])):
    d=f"{FB}/cases/{c}"
    def bad(msg): fail.append(f"{c}: {msg}")
    def note(msg): warn.append(f"{c}: {msg}")
    m=json.load(open(f"{d}/meta.json"))
    # The elaboration-error cases are judged on different evidence: the buggy run
    # stops in the front end, so there is no status dump, no counterexample and
    # no target assertion to be vacuous about.  What must hold is that the run
    # stopped with the expected diagnosis and that the fixed side still proves.
    elab = m.get("failure_mode") == "elaboration_error"
    L=f"{d}/logs"
    bs=f"{L}/{c}_buggy.status"; fs=f"{L}/{c}_fixed.status"
    blog=f"{L}/{c}_buggy.log"; flog=f"{L}/{c}_fixed.log"; bdiag=f"{L}/{c}_buggy.diagnostic.txt"
    # A: existence.  The status dumps are the evidence; raw logs are optional.
    need=[fs,f"{d}/buggy",f"{d}/fixed"]
    if elab: need.append(blog if os.path.exists(blog) else bdiag)
    else:    need.append(bs)
    for p in need:
        if not os.path.exists(p): bad(f"MISSING {os.path.relpath(p,FB)}")
    for p in (blog,flog):
        if os.path.exists(p): raw_logs+=1
        else: no_raw_logs+=1
    if elab and os.path.exists(bs):
        bad("elaboration case still produced a buggy status dump")
    if fail and fail[-1].startswith(c+": MISSING"): continue
    # B: (freshness by file time was removed: it means nothing after a clone or unzip.
    #    verify_all.sh re-proves every case and is the freshness check.)
    bug=[] if elab else load(bs)
    fix=load(fs)
    tg=m['target_assertion']; tg=[] if tg is None else (tg if isinstance(tg,list) else [tg])
    # C: target CEX in buggy -- except for vacuity cases, where NOTHING fails by
    # design and the evidence is a cover that goes unreachable instead.
    bcex={leaf(n) for k,n,s,t in bug if k=="assert" and s=="cex"}
    if m.get("failure_mode")=="vacuous_proof":
        # The bar is "nothing failed, and the verdict is identical to the golden
        # run" -- not "all proven".  Some environments legitimately leave a
        # property unprocessed (sha3pad excludes CompleteBlockWhenProcess_A) on
        # correct sources too, and that is not what makes this case vacuous.
        ba={r[1]:r[2] for r in bug if r[0]=="assert"}
        fb_={r[1]:r[2] for r in fix if r[0]=="assert"}
        if not ba: bad("vacuity case: buggy run wrote no assert rows")
        elif any(v=="cex" for v in ba.values()):
            bad("vacuity case: buggy run has a CEX -- nothing may fail")
        elif ba!=fb_:
            bad(f"vacuity case: buggy verdict differs from golden on "
                f"{[leaf(k) for k in ba if ba.get(k)!=fb_.get(k)][:3]}")
        bc={n:s for k,n,s,t in bug   if k=="cover"}
        fc={n:s for k,n,s,t in fix   if k=="cover"}
        cleaf=lambda n: n.split("::")[-1]   # covers keep their module path
        newun={cleaf(k) for k,v in bc.items() if v=="unreachable" and fc.get(k)=="covered"}
        want=set(m.get("newly_unreachable_covers_in_buggy") or [])
        if not want: bad("vacuity case names no newly-unreachable cover")
        missing=want-newun
        if missing: bad(f"vacuity case: {sorted(missing)} not newly unreachable vs fixed")
    else:
        for t_ in tg:
            if t_ not in bcex: bad(f"target {t_} has NO CEX in buggy run")
    # D: fixed proven
    base=m.get('baseline_status')
    if base: base=os.path.basename(base).replace('.status','')
    bmap={}
    if base:
        bmap={n:s for k,n,s,t in load(f"{L}/{base}.status") if k=="assert"}
    excl={n for k,n,s,t in fix if k=="excluded"}
    def is_excl(name): return any(name.endswith(e) or e.endswith(name) for e in excl)
    unp=[(n,s) for k,n,s,t in fix if k=="assert" and s!="proven"
         and not (s=="unprocessed" and is_excl(n))
         and bmap.get(n,"proven")=="proven"]
    if unp: bad(f"fixed run not proven: {unp[:3]}")
    fcex=[(n,s) for k,n,s,t in fix if k=="assert" and s=="cex" and bmap.get(n,"proven")=="proven"]
    if fcex: bad(f"fixed run has CEX: {fcex[:3]}")
    if elab:
        src_=blog if os.path.exists(blog) else bdiag
        txt=open(src_,errors="replace").read() if os.path.exists(src_) else ""
        want=m.get("error_code")
        if not want: bad("elaboration case has no error_code")
        elif want not in txt: bad(f"{os.path.basename(src_)} does not contain {want}")
        lines=[l for l in txt.splitlines()
               if (l.startswith("[ERROR") or l.startswith("ERROR (EN"))
               and not any(x in l for x in IGNORED)]
        if not lines: bad(f"{os.path.basename(src_)} has no ERROR-level diagnosis")
    # E: vacuity - target precondition covers must be reachable in the FIXED run
    fcov={n:s for k,n,s,t in fix if k=="cover"}
    for t_ in tg:
        pcs={n:s for n,s in fcov.items() if leaf(n.rsplit(":",1)[0])==t_}
        if not pcs:
            note(f"target {t_}: no precondition cover dumped (unconditional property?)")
        else:
            dead=[n for n,s in pcs.items() if s!="covered"]
            if dead: bad(f"VACUOUS target {t_}: covers {[ (n.split('.')[-1],fcov[n]) for n in dead]}")
    # E2: env-wide vacuity in the fixed run
    deadall=[(leaf(n),s) for n,s in fcov.items() if s!="covered" and not is_excl(n.rsplit(":",1)[0])]
    if deadall: note(f"{len(deadall)} unreachable/undetermined cover(s) in fixed run: {deadall[:3]}")
    # F: fixed == pristine.  The spec_required cases are the one intended
    # exception: their fixed side is pristine RTL PLUS the spec-derived
    # assertion the case is about, so the diff must be assertion text only.
    import re as _re
    for f_ in os.listdir(f"{d}/fixed"):
        p=f"{FB}/common/rtl_dut/{f_}"
        if not os.path.exists(p) or filecmp.cmp(f"{d}/fixed/{f_}",p,shallow=False): continue
        if not m.get('spec_required'):
            bad(f"fixed/{f_} DIFFERS from pristine common/rtl_dut/{f_}"); continue
        import difflib as _dl
        a=open(p).read().splitlines(); b=open(f"{d}/fixed/{f_}").read().splitlines()
        added=[l for l in _dl.unified_diff(a,b,n=0) if l.startswith("+") and not l.startswith("+++")]
        removed=[l for l in _dl.unified_diff(a,b,n=0) if l.startswith("-") and not l.startswith("---")]
        if removed: bad(f"spec case removes lines from pristine {f_}: {removed[:2]}")
        body=[l[1:].strip() for l in added if l[1:].strip() and not l[1:].strip().startswith("//")]
        if not body or not any(_re.search(r"`(ASSERT|ASSUME)", l) for l in body):
            bad(f"spec case adds non-assertion text to {f_}: {body[:2]}")
        note(f"spec case: fixed/{f_} = pristine + {len(body)} assertion line(s) (by design)")
    # G: buggy differs from fixed
    same=all(filecmp.cmp(f"{d}/buggy/{f_}",f"{d}/fixed/{f_}",shallow=False)
             for f_ in os.listdir(f"{d}/buggy") if os.path.exists(f"{d}/fixed/{f_}"))
    if same: bad("buggy/ is IDENTICAL to fixed/ - no edit applied")
    # H: cex_cycle consistent
    lens=sorted(int(t) for k,n,s,t in bug if k=="assert" and s=="cex" and leaf(n) in tg and t.isdigit())
    if lens and m['cex_cycle']!=lens[0]//2: bad(f"cex_cycle {m['cex_cycle']} != log {lens[0]//2}")
    if m.get('shallow') != (m['cex_cycle'] is not None and m['cex_cycle']<=2): bad("shallow flag inconsistent")
    # I: halffix evidence
    if m.get('multipoint_kind') in ("swap","cross_module"):
        # a cross-module defect has one half-fix PER FILE, so the evidence may be
        # a list of logs rather than a single one; every one of them must still
        # leave the target failing
        hl=m.get("jasper_log_halffix") or f"logs/{c}_halffix.log"
        hl=hl if isinstance(hl,list) else [hl]
        hps=[f"{d}/{x[:-4]}.status" if x.endswith(".log") else f"{d}/{x}" for x in hl]
        if not hps or not all(os.path.exists(x) for x in hps):
            bad("multipoint has no halffix run")
        else:
            for hp in hps:
                hcex={leaf(n) for k,n,s,t in load(hp) if k=="assert" and s=="cex"}
                # "still fails" is the claim, not "still fails the target": a
                # swap half-fix legitimately leaves sibling assertions failing
                # instead.  Only a fully clean half-fix disproves multi-pointness.
                if not hcex:
                    bad(f"halffix PROVED ({os.path.basename(hp)})")
    # J: log sanity (only where the raw log is present)
    for tag in ("buggy","fixed"):
        if elab and tag=="buggy": continue   # by design it never gets that far
        lp=f"{L}/{c}_{tag}.log"
        if not os.path.exists(lp): continue
        txt=open(lp,errors="replace").read()
        if "FVTRIAGE_BENCH_STATUS_WRITTEN" not in txt:
            bad(f"{tag} log: status never written")
        for pat in ("ERROR: (VERI-","Fatal","cannot be resolved","INTERNAL"):
            if pat in txt: note(f"{tag} log contains {pat!r}")

# ---------------------------------------------------------------------------
# task/ must stay in step with cases/.  It does not maintain itself: it is
# regenerated by make_tasks.py from common/case_env_map.json.  A stale task/
# directory can invoke the wrong environment, so a solver would be proving a
# module unrelated to the bug; this check compares task/ with cases/.
import re as _re
_have=sorted((os.path.basename(x) for x in __import__("glob").glob(f"{FB}/cases/case*")),
             key=lambda z:int(z[4:]))
try:
    _MAP=json.load(open(f"{FB}/common/case_env_map.json"))
except Exception as e:
    _MAP={}; fail.append(f"case_env_map.json unreadable: {e}")
for _c in _have:
    if _c not in _MAP:
        fail.append(f"{_c}: absent from case_env_map.json -- make_tasks.py cannot build it"); continue
    _rs=f"{FB}/task/{_c}/run.sh"
    if not os.path.exists(_rs):
        fail.append(f"{_c}: no task/ package (run make_tasks.py)"); continue
    # ...and the sources it hands out must BE the case's buggy sources.  The
    # env check alone is not enough: cases/<id>/buggy can be rebuilt without
    # regenerating task/, and then the solver proves a stale defect while every
    # other check still passes.
    _bd=f"{FB}/cases/{_c}/buggy"; _td=f"{FB}/task/{_c}/rtl"
    _bf=sorted(os.listdir(_bd)) if os.path.isdir(_bd) else []
    _tf=sorted(f for f in os.listdir(_td)) if os.path.isdir(_td) else []
    if _bf!=_tf:
        fail.append(f"{_c}: task/{_c}/rtl holds {_tf} but cases/{_c}/buggy holds {_bf}")
    else:
        for _f in _bf:
            if open(f"{_bd}/{_f}","rb").read()!=open(f"{_td}/{_f}","rb").read():
                fail.append(f"{_c}: task/{_c}/rtl/{_f} differs from cases/{_c}/buggy/{_f} -- task/ is stale")
    _m=_re.search(r'run_(?:env|fpv)\.sh"\s+"([^"]+)"', open(_rs).read())
    if not _m:
        fail.append(f"{_c}: task/{_c}/run.sh names no environment")
    elif _m.group(1)!=_MAP[_c][1]:
        fail.append(f"{_c}: task/ runs env {_m.group(1)!r} but the map says "
                    f"{_MAP[_c][1]!r} -- task/ is stale")
for _c in set(_MAP)-set(_have):
    fail.append(f"{_c}: in case_env_map.json but cases/{_c} does not exist")
for _t in __import__("glob").glob(f"{FB}/task/case*"):
    if os.path.basename(_t) not in _have:
        fail.append(f"{os.path.basename(_t)}: task/ package for a case that no longer exists")

print(f"=== FAILURES ({len(fail)}) ===")
for f_ in fail: print(" ", f_)
print(f"\n=== WARNINGS ({len(warn)}) ===")
for w in warn: print(" ", w)


# --- consistency of the recorded totals and claims with the logs -----------
extra=[]
import glob as _glob
ALL=sorted((os.path.basename(x) for x in _glob.glob(f"{FB}/cases/case*")),
           key=lambda c:int(c[4:]))
for c in ALL:
    m=json.load(open(f"{FB}/cases/{c}/meta.json"))
    if m.get("failure_mode")=="elaboration_error":
        # nothing to re-derive: the buggy run produced no dump at all
        if m['buggy_assert_totals']!={"total":0,"cex":0}:
            extra.append(f"{c}: elaboration case claims buggy assertions")
        continue
    a=[r for r in load(f"{FB}/cases/{c}/logs/{c}_buggy.status") if r[0]=="assert"]
    cex=[r for r in a if r[2]=="cex"]
    t=m['buggy_assert_totals']
    if t['total']!=len(a) or t['cex']!=len(cex):
        extra.append(f"{c}: buggy_assert_totals {t} vs log total={len(a)} cex={len(cex)}")
    tg=m['target_assertion']; tg=set(tg if isinstance(tg,list) else [tg])
    if sorted({leaf(r[1]) for r in cex}-tg)!=m['buggy_collateral_failures']:
        extra.append(f"{c}: buggy_collateral_failures does not match the log")
    fr=load(f"{FB}/cases/{c}/logs/{c}_fixed.status")
    ex={r[1] for r in fr if r[0]=="excluded"}
    f=[r for r in fr if r[0]=="assert"
       and not (r[2]=="unprocessed" and any(r[1].endswith(e) or e.endswith(r[1]) for e in ex))]
    allp=all(r[2]=="proven" for r in f)
    if m['fixed_all_proven']!=allp:
        extra.append(f"{c}: fixed_all_proven={m['fixed_all_proven']} but log says {allp}")
    if m.get('env_partial') and m['fixed_all_proven']:
        extra.append(f"{c}: env_partial yet fixed_all_proven")
    if m.get('env_partial') and 'baseline_status' not in m:
        extra.append(f"{c}: env_partial but no baseline_status recorded")
print(f"\n=== TOTALS/CLAIMS CONSISTENCY ({len(extra)}) ===")
for x in extra: print(" ",x)
print(f"\ncases audited: {len(ALL)}; raw-log checks ran on {raw_logs} log file(s), "
      f"skipped for {no_raw_logs} (not redistributed)")
sys.exit(1 if (fail or extra) else 0)
