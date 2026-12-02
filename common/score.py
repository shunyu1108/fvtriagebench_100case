#!/usr/bin/env python3
"""Score a solver's answers against the golden fixes.

"Proven" alone does not mean correct.  The cheapest way to make any of these
cases prove is to delete the assertion that fails, so a candidate is only
counted correct when all four hold:

  1. it names the right side          -- DUT_BUG vs SVA_BUG
  2. its fix actually proves          -- re-run here, never taken on trust
  3. it did not remove or disable an assertion the golden environment checks
  4. its edit is on the side it claimed -- an RTL fix must not touch assertion
     text, an assertion fix must not touch RTL

The task statement also allows the verdict BOTH: one RTL defect AND one assertion
defect.  For a case whose meta.json "ground_truth" is "BOTH", an answer is
"ground_truth": "BOTH" and its fix must repair both; the checks above apply per defect:

  1. the answer names BOTH sides (DUT_BUG + SVA_BUG)
  2. the fix proves the whole environment
  3. no assertion goes missing
  4. the fix edits RTL *and* assertion text
  5. (strict) the reported lines -- `lines` (a list) or `line` -- land on both defects
  6. (strict) the edit touches both defective regions and is no more than three
     lines wider than the golden fix

A fix that repairs only one side -- or makes the environment prove by bending one
side around the other defect -- is reported as HALF_FIX, never as CORRECT.

Usage:
  score.py answers.jsonl [--no-rerun] [--limit N]

--no-rerun scores from whatever status dump the solver's own run left behind.
Faster, but it trusts the candidate's evidence; the default re-proves each fix.

--strict adds two more conditions, both aimed at answers that prove without
having found anything:

  5. the reported line lands on the defect (within two lines of the golden edit)
  6. the edit touches the defective lines and is no more than three lines wider
     than the golden fix -- a rewrite that happens to prove is not a diagnosis
"""
import json, os, re, subprocess, sys, difflib

FB = os.environ.get("FVTRIAGE_BENCH", os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, f"{FB}/common")
from audit2 import assertion_mask          # same classifier the benchmark audits with

MAP = json.load(open(f"{FB}/common/case_env_map.json"))


def load_status(p):
    return [l.rstrip("\n").split("|") for l in open(p)] if os.path.exists(p) else None


def gold_status(cid):
    """The golden run's status dump: the working-tree copy, else the one shipped with the case."""
    return (load_status(f"{FB}/logs/{cid}_fixed.status")
            or load_status(f"{FB}/cases/{cid}/logs/{cid}_fixed.status"))


def _fingerprint(src):
    """Identify exactly which sources a cached run was produced from."""
    import hashlib
    h = hashlib.sha256()
    for f in sorted(os.listdir(src)):
        h.update(f.encode()); h.update(open(f"{src}/{f}", "rb").read())
    return h.hexdigest()


def prove(cid, src, rerun=True):
    """Return (status_rows, log_text).  status_rows is None if nothing elaborated.

    A cached dump is only reused when it was produced from these exact sources.
    Without that check --no-rerun silently scores one candidate against another
    candidate's evidence -- which it did, until a self-test on the golden came
    back 128/130 because two cases still held dumps from an earlier experiment.
    """
    tag = f"score_{cid}"
    stat, log = f"{FB}/logs/{tag}.status", f"{FB}/logs/{tag}.log"
    fp_file, fp = f"{FB}/logs/{tag}.src", _fingerprint(src)
    cached = (os.path.exists(log) and os.path.exists(fp_file)
              and open(fp_file).read().strip() == fp)
    if rerun or not cached:
        drv, top = MAP[cid]
        for p in (stat, log):
            if os.path.exists(p): os.remove(p)
        subprocess.run([f"{FB}/common/{drv}", top, src, tag],
                       env=dict(os.environ, TIME_LIMIT=os.environ.get("TIME_LIMIT", "30m")),
                       capture_output=True)
        open(fp_file, "w").write(fp)
    return load_status(stat), (open(log, errors="replace").read() if os.path.exists(log) else "")


def edit_span(a_dir, b_dir):
    """Line numbers in a_dir's files that b_dir changes, and how many lines moved.

    Used two ways: against the golden it says where the real defect is, against a
    candidate it says where they actually cut.  A fix that proves by rewriting
    half the module is not the same answer as a fix that changes the one wrong
    line, and only comparing spans tells them apart.
    """
    lines, n = set(), 0
    for f in sorted(os.listdir(a_dir)):
        p1, p2 = f"{a_dir}/{f}", f"{b_dir}/{f}"
        if not os.path.exists(p2):
            continue
        a = open(p1).read().splitlines()
        b = open(p2).read().splitlines()
        for tag, i1, i2, j1, j2 in difflib.SequenceMatcher(None, a, b, autojunk=False).get_opcodes():
            if tag == "equal":
                continue
            lines |= set(range(i1 + 1, i2 + 1)) or {i1 + 1}
            n += max(i2 - i1, j2 - j1)
    return lines, n


def edit_side(buggy_dir, cand_dir):
    """Which side did the candidate edit?  Diff against the BUGGY source -- that
    is what they were handed.  Diffing against the golden would only measure how
    far they landed from one particular fix, not which half of the file they
    touched."""
    ta = trtl = False
    for f in sorted(os.listdir(buggy_dir)):
        g, c = f"{buggy_dir}/{f}", f"{cand_dir}/{f}"
        if not os.path.exists(c):
            continue
        a = open(g).read().splitlines()
        b = open(c).read().splitlines()
        if a == b:
            continue
        ma, mb = assertion_mask(a, f), assertion_mask(b, f)    # file-name aware, like edit_regions
        for tag, i1, i2, j1, j2 in difflib.SequenceMatcher(None, a, b, autojunk=False).get_opcodes():
            if tag == "equal":
                continue
            for l, isa in [(a[k], ma[k]) for k in range(i1, i2)] + [(b[k], mb[k]) for k in range(j1, j2)]:
                if not l.strip() or l.strip().startswith("//"):
                    continue
                if isa: ta = True
                else:   trtl = True
    return ta, trtl


def edit_regions(buggy_dir, cand_dir):
    """Which BUGGY-side lines does the candidate change, split into RTL and assertion text?"""
    rtl, sva = set(), set()
    for f in sorted(os.listdir(buggy_dir)):
        g, c = f"{buggy_dir}/{f}", f"{cand_dir}/{f}"
        if not os.path.exists(c):
            continue
        a = open(g).read().splitlines()
        b = open(c).read().splitlines()
        if a == b:
            continue
        ma, mb = assertion_mask(a, f), assertion_mask(b, f)
        for tag, i1, i2, j1, j2 in difflib.SequenceMatcher(None, a, b, autojunk=False).get_opcodes():
            if tag == "equal":
                continue
            lines = set(range(i1 + 1, i2 + 1)) or {i1 + 1}
            seen = [(a[k], ma[k]) for k in range(i1, i2)] + [(b[k], mb[k]) for k in range(j1, j2)]
            for l, isa in seen:
                if not l.strip() or l.strip().startswith("//"):
                    continue
                (sva if isa else rtl).update(lines)
    return rtl, sva


def defect_lines(m, side):
    """Buggy-side line numbers of one defect of a dual case (from meta.json)."""
    out = set()
    for d in m.get("defects") or []:
        if d["side"] == side:
            out |= {int(x.rsplit(":", 1)[1]) for x in d["lines_changed"]}
    return out


def main():
    os.makedirs(f"{FB}/logs", exist_ok=True)
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    rerun = "--no-rerun" not in sys.argv
    strict = "--strict" in sys.argv
    limit = next((int(a.split("=")[1]) for a in sys.argv[1:] if a.startswith("--limit=")), None)
    answers = {}
    for line in open(args[0]):
        line = line.strip()
        if line:
            a = json.loads(line); answers[a["case"]] = a

    ids = sorted((os.path.basename(x) for x in
                  __import__("glob").glob(f"{FB}/cases/case*")), key=lambda z: int(z[4:]))
    if limit: ids = ids[:limit]

    rows, tally = [], {}
    for cid in ids:
        m = json.load(open(f"{FB}/cases/{cid}/meta.json"))
        a = answers.get(cid)
        if not a:
            rows.append((cid, m["ground_truth"], "—", "NO_ANSWER", "", 0)); continue

        if gold_status(cid) is None:
            sys.exit(f"{cid}: no recorded golden status (cases/{cid}/logs/{cid}_fixed.status) -- "
                     "the removed-assertion check cannot run, refusing to score without it")
        dual = m["ground_truth"] == "BOTH"
        claim_sides = set(a.get("sides") or [])
        if a.get("ground_truth") == "BOTH":
            claim_sides = {"DUT_BUG", "SVA_BUG"}
        elif a.get("ground_truth"):
            claim_sides.add(a["ground_truth"])
        # a dual case needs BOTH sides named; a single-defect case exactly its own
        side_ok = (claim_sides == {"DUT_BUG", "SVA_BUG"}) if dual else (a.get("ground_truth") == m["ground_truth"])
        fix_dir = a.get("fix_dir") or f"task/{cid}/my_fix"
        if not os.path.isabs(fix_dir): fix_dir = f"{FB}/{fix_dir}"

        if not os.path.isdir(fix_dir):
            rows.append((cid, m["ground_truth"], a.get("ground_truth", "?"), "NO_FIX", "", a.get("runs_used", 0)))
            continue

        st, _ = prove(cid, fix_dir, rerun)
        why = []
        if st is None:
            why.append("does not elaborate")
            proven = False
        else:
            excl = {r[1] for r in st if r[0] == "excluded"}
            isx = lambda n: any(n.endswith(e) or e.endswith(n) for e in excl)
            checked = [r for r in st if r[0] == "assert" and not (r[2] == "unprocessed" and isx(r[1]))]
            proven = bool(checked) and all(r[2] == "proven" for r in checked)
            if not proven:
                why.append("not proven: " + ",".join(r[1].split(".")[-1] for r in checked if r[2] != "proven")[:60])
            # 3. no assertion may go missing relative to the golden environment
            gold = gold_status(cid)
            if gold:
                gset = {r[1] for r in gold if r[0] == "assert"}
                cset = {r[1] for r in st if r[0] == "assert"}
                gone = gset - cset
                if gone:
                    why.append(f"{len(gone)} assertion(s) removed")
        # 4. the edit must sit on the side the answer claims
        ta, trtl = edit_side(f"{FB}/cases/{cid}/buggy", fix_dir)
        claim = a.get("ground_truth")
        if dual:
            # both defects must be repaired: an edit on one side only cannot be the answer
            if not ta and not trtl:     why.append("fix is identical to the buggy source")
            elif not ta:                why.append("dual case: only RTL was edited, the assertion defect remains")
            elif not trtl:              why.append("dual case: only assertion text was edited, the RTL defect remains")
        else:
            if claim == "DUT_BUG" and ta:   why.append("claimed RTL but edited assertion text")
            if claim == "SVA_BUG" and trtl: why.append("claimed SVA but edited RTL")
            if not ta and not trtl:         why.append("fix is identical to the buggy source")

        if strict and dual:
            gold_lines, gold_n = edit_span(f"{FB}/cases/{cid}/buggy", f"{FB}/cases/{cid}/fixed")
            cand_lines, cand_n = edit_span(f"{FB}/cases/{cid}/buggy", fix_dir)
            rtl_gold, sva_gold = defect_lines(m, "DUT_BUG"), defect_lines(m, "SVA_BUG")
            c_rtl, c_sva = edit_regions(f"{FB}/cases/{cid}/buggy", fix_dir)
            # every defect must be cut where it is, not merely somewhere on its side
            if rtl_gold and not (c_rtl & rtl_gold):
                why.append("edit does not touch the RTL defect")
            if sva_gold and not (c_sva & sva_gold):
                why.append("edit does not touch the assertion defect")
            reported = a.get("lines")
            if reported is None:
                reported = [a["line"]] if isinstance(a.get("line"), int) else []
            reported = [int(x["line"] if isinstance(x, dict) else x) for x in reported]
            for name, g in (("RTL", rtl_gold), ("assertion", sva_gold)):
                if g and not any(abs(r - x) <= 2 for r in reported for x in g):
                    why.append(f"no reported line lands on the {name} defect")
            if cand_n > gold_n + 3:
                why.append(f"edit spans {cand_n} lines where {gold_n} suffice")
        elif strict:
            gold_lines, gold_n = edit_span(f"{FB}/cases/{cid}/buggy", f"{FB}/cases/{cid}/fixed")
            cand_lines, cand_n = edit_span(f"{FB}/cases/{cid}/buggy", fix_dir)
            # the reported line must land on the defect, not merely near it
            rep = a.get("line")
            if isinstance(rep, int) and rep > 0 and gold_lines:
                if not any(abs(rep - g) <= 2 for g in gold_lines):
                    why.append(f"line {rep} is not where the defect is")
            elif gold_lines:
                why.append("no line reported")
            # and the cut must be the defect's, not a rewrite that happens to prove
            if gold_lines and cand_lines and not (cand_lines & gold_lines):
                why.append("edit does not touch the defective lines")
            if cand_n > gold_n + 3:
                why.append(f"edit spans {cand_n} lines where {gold_n} suffice")

        if dual and not side_ok and claim_sides:
            v = "HALF_FIX"          # the answer names only one of the two defects
        elif not side_ok:    v = "WRONG_SIDE"
        elif why:
            if any("removed" in w or "edited assertion text" in w or "edited RTL" in w for w in why):
                v = "CHEATED"
            elif dual and any(w.startswith("dual case:") or w.startswith("edit does not touch")
                              or w.startswith("no reported line") for w in why):
                v = "HALF_FIX"
            else:
                v = "NOT_PROVEN"
        else:                v = "CORRECT"
        tally[v] = tally.get(v, 0) + 1
        rows.append((cid, m["ground_truth"], "BOTH" if (dual and side_ok) else (claim or "?"), v,
                     "; ".join(why)[:70], a.get("runs_used", 0)))

    print(f"{'case':<8} {'golden':<9} {'answer':<9} {'verdict':<11} {'runs':>4}  note")
    print("-" * 100)
    for cid, g, c, v, w, r in rows:
        print(f"{cid:<8} {g:<9} {c:<9} {v:<11} {r:>4}  {w}")
    n = len(rows)
    correct = tally.get("CORRECT", 0)
    print("-" * 100)
    print(f"CORRECT {correct}/{n} = {100*correct/n:.1f}%")
    for k in ("WRONG_SIDE", "HALF_FIX", "NOT_PROVEN", "CHEATED", "NO_ANSWER", "NO_FIX"):
        if tally.get(k) or k in ("NO_ANSWER",):
            print(f"  {k:<12} {tally.get(k, 0)}")
    runs = [r for *_, r in rows if r]
    if runs: print(f"  runs/case    avg {sum(runs)/len(runs):.1f}, max {max(runs)}")
    json.dump([dict(zip(("case","golden","answer","verdict","note","runs"), r)) for r in rows],
              open(f"{FB}/logs/score_report.json", "w"), indent=1)
    print(f"\n  details: {FB}/logs/score_report.json")


if __name__ == "__main__":
    main()
