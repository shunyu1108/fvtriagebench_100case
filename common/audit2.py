#!/usr/bin/env python3
"""Ground-truth integrity: does each case's diff touch what its label claims?

A line counts as ASSERTION TEXT when it lies inside `ifdef INC_ASSERT / FPV_ON,
inside an "// Assertions //" trailer, or inside a `ASSERT/`ASSUME/`COVER macro
call (tracked by paren balance so multi-line bodies are covered).
Everything else is RTL.
"""
import json, os, re, difflib
import os
FB = os.environ.get("FVTRIAGE_BENCH", os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
MACRO=re.compile(r"(`(ASSERT|ASSUME|COVER)\w*\s*\(|^\s*(\w+\s*:\s*)?(assert|assume|cover)\s+property\b)")

def assertion_mask(lines, fname=""):
    """True where the line is assertion-only text.

    Two source conventions are in play.  OpenTitan wraps everything in `ASSERT
    macros inside `ifdef INC_ASSERT.  pulp-platform writes bare
    `assert property (...)` and keeps whole property MODULES in
    common_cells/formal/*_properties.sv -- those files are assertion harness end
    to end, auxiliary counters included, so editing any line of one is an
    assertion-side change by definition."""
    if fname.endswith("_properties.sv"):
        return [True] * len(lines)
    return _macro_mask(lines)


def _macro_mask(lines):
    """Return a list of bools: True where the line is assertion-only text."""
    mask=[False]*len(lines); depth=0; ifdef=0; trailer=False
    for i,l in enumerate(lines):
        s=l.strip()
        if re.match(r"`ifdef\s+(INC_ASSERT|FPV_ON|ASSERTS_ON)", s) or \
           re.match(r"`ifndef\s+(SYNTHESIS|VERILATOR)", s): ifdef+=1
        elif s.startswith("`endif") and ifdef: ifdef-=1
        if re.match(r"//\s*Assertions", s) or re.match(r"//\s*Assumptions", s): trailer=True
        m=MACRO.search(l)
        was_open = depth>0
        if m: depth = l.count("(")-l.count(")")
        elif was_open: depth += l.count("(")-l.count(")")
        # a macro call's CLOSING line is still assertion text, so test the state
        # as it was on entry to this line, not after the update
        mask[i] = bool(ifdef) or trailer or bool(m) or was_open
    return mask

def main():
    bad=[]; ok=0
    import glob as _g
    for c in sorted((os.path.basename(x) for x in _g.glob(f"{FB}/cases/case*")), key=lambda z:int(z[4:])):
        d=f"{FB}/cases/{c}"
        m=json.load(open(f"{d}/meta.json")); gt=m['ground_truth']
        ta=False; trtl=False; nfiles=set()
        for f in sorted(os.listdir(f"{d}/buggy")):
            fp=f"{d}/fixed/{f}"
            if not os.path.exists(fp): bad.append(f"{c}: buggy/{f} has no fixed/ counterpart"); continue
            a=open(fp).read().splitlines(); b=open(f"{d}/buggy/{f}").read().splitlines()
            if a==b: continue
            nfiles.add(f); ma=assertion_mask(a,f); mb=assertion_mask(b,f)
            for tag,i1,i2,j1,j2 in difflib.SequenceMatcher(None,a,b,autojunk=False).get_opcodes():
                if tag=="equal": continue
                reg=[(l,ma[k]) for k,l in enumerate(a) if i1<=k<i2]+[(l,mb[k]) for k,l in enumerate(b) if j1<=k<j2]
                for l,is_a in reg:
                    if not l.strip() or l.strip().startswith("//"): continue
                    if is_a: ta=True
                    else: trtl=True
        if not nfiles: bad.append(f"{c}: no file differs between buggy/ and fixed/"); continue
        if gt=="BOTH" and not (ta and trtl):
            bad.append(f"{c}: BOTH case but the diff touches only "
                       f"{'assertion text' if ta else 'plain RTL'} -- it needs one defect on each side")
        if gt=="DUT_BUG" and ta:  bad.append(f"{c}: DUT_BUG but diff touches assertion text")
        if gt=="SVA_BUG" and trtl: bad.append(f"{c}: SVA_BUG but diff touches plain RTL")
        if gt=="SVA_BUG" and not ta: bad.append(f"{c}: SVA_BUG but no assertion text changed")
        bf=[x.strip() for x in m['bug_file'].replace("+",",").split(",")]
        if set(bf)!=nfiles: bad.append(f"{c}: bug_file {sorted(bf)} != diffed files {sorted(nfiles)}")
        if not any(x.startswith(c+":") for x in bad[-4:]): ok+=1
    print(f"clean: {ok}/{len(list(_g.glob(f'{FB}/cases/case*')))}")
    print(f"=== GROUND-TRUTH FAILURES ({len(bad)}) ===")
    for x in bad: print(" ",x)
    return 1 if bad else 0


if __name__ == "__main__":
    import sys
    sys.exit(main())
