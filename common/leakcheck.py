#!/usr/bin/env python3
"""Refuse to ship a solver-facing tree that contains any answer.

Run against a STAGED package directory.  This exists because the project
README -- which tabulates ground truth, target assertion and bug category for
all 100 cases -- was for a while copied into the task and per-case archives,
handing over every answer alongside the puzzle.  A grep is cheap; discovering it
downstream is not.
"""
import json
import glob, os, re, sys

FB = os.environ.get("FVTRIAGE_BENCH", os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ANSWER_DIRS = ("cases",)
ANSWER_FILES = ("meta.json", "meta3.json", "meta4.json", "meta_elab.json", "edits4.json",
                "golden_fix.patch", "case_env_map.json", "pristine_required.json",
                "verify_all.tsv")
# the verdicts every task README offers as the QUESTION, word for word the same in every case
VERDICTS = "**DUT_BUG**, **SVA_BUG** or **BOTH**"
MARKERS = (r"\bDUT_BUG\b", r"\bSVA_BUG\b", r"\bBOTH\b", r"ground_truth", r"golden_fix",
           r"Master table", r"target_assertion")


def pristine_copy_leak(root):
    """A per-case archive must not also carry the ORIGINAL of the file it broke.

    Nothing else in this scanner catches it: a pristine copy is not an answer
    file and contains no answer keywords, it is just the correct source sitting
    in a support directory.  One `diff` against it hands over the fix.  This is
    exactly what happened to the pulp-sourced cases, whose originals live in
    common/rtl_pulp/ while the packager only cleaned common/rtl_dut/ and
    common/rtl/.
    """
    out = []
    roots = glob.glob(os.path.join(root, "task", "case*"))
    if len(roots) != 1:
        # A tree holding MORE THAN ONE case cannot satisfy this and is not meant
        # to: case A's support tree legitimately holds the pristine source that
        # case B breaks, and each case's own rtl/ holds a different version of
        # the same file.  That is why per-case archives and blind/ exist.  Not a
        # pass -- the check simply does not apply here.
        return out
    for rtl in glob.glob(os.path.join(root, "task", "case*", "rtl")):
        cid = os.path.basename(os.path.dirname(rtl))
        for f in glob.glob(os.path.join(rtl, "*.sv")):
            base = os.path.basename(f)
            mine = open(f, "rb").read()
            for dirpath, dirnames, files in os.walk(root):
                dirnames[:] = [x for x in dirnames if x != ".git"]
                if os.path.abspath(dirpath) == os.path.abspath(rtl):
                    continue
                if base in files:
                    other = os.path.join(dirpath, base)
                    try:
                        if open(other, "rb").read() != mine:
                            out.append(f"{cid}: pristine copy of its own source shipped: "
                                       f"{os.path.relpath(other, root)}")
                    except OSError:
                        pass
    return out


def statements_differ(root, ids):
    """Every task README must be the same text but for its own facts (case id, top, parameters, the
    partial-environment note): a statement worded differently for some cases tells which kind they
    are."""
    norm = {}
    for cid in ids:
        p = f"{root}/task/{cid}/README.md"
        if not os.path.exists(p):
            continue
        t = open(p, errors="replace").read()
        t = re.sub(r"^# case\d+\s*$", "# <case>", t, count=1, flags=re.M)
        t = re.sub(r"common/spec/[^/`\s]+/", "common/spec/<top>/", t)
        t = re.sub(r"^Top: `[^`]*`", "Top: <top>", t, flags=re.M)
        t = re.sub(r"\nParameters: `[^`]*`", "", t)
        t = re.sub(r" \u2014 note this environment is PARTIAL: .*?not \"all proven\"", "", t, flags=re.S)
        norm.setdefault(t, []).append(cid)
    if len(norm) <= 1:
        return []
    groups = sorted(norm.values(), key=len)
    return [f"task READMEs are not one statement: {len(norm)} variants, e.g. {', '.join(g[:4])}"
            + (" ..." if len(g) > 4 else "") for g in groups[:-1]]


def main(root):
    bad = []
    bad += pristine_copy_leak(root)
    # Enumerate the cases that EXIST, never a hardcoded range.
    ids = sorted((os.path.basename(x) for x in glob.glob(f"{FB}/cases/case*")),
                 key=lambda z: int(z[4:]))
    meta = {c: json.load(open(f"{FB}/cases/{c}/meta.json")) for c in ids}

    for d in ANSWER_DIRS:
        if os.path.isdir(os.path.join(root, d)):
            bad.append(f"answer directory shipped: {d}/")

    for dirpath, dirnames, files in os.walk(root):
        dirnames[:] = [x for x in dirnames if x != ".git"]
        for f in files:
            p = os.path.join(dirpath, f)
            rel = os.path.relpath(p, root)
            if "/my_fix/" in p.replace(os.sep, "/"):
                bad.append(f"solver attempt shipped: {rel}"); continue
            if f in ANSWER_FILES:
                bad.append(f"answer file shipped: {rel}")
                continue
            if not f.endswith((".md", ".txt", ".json", ".sh", ".py", ".tcl")):
                continue
            try:
                txt = open(p, errors="replace").read()
            except OSError:
                continue
            # Every task README offers the same verdicts as the QUESTION (VERDICTS),
            # so that phrase carries no information about any particular case.
            # Strip that exact wording, then the markers below are genuine leaks.
            probe = txt.replace(VERDICTS, "")
            for m in MARKERS:
                if re.search(m, probe):
                    bad.append(f"{rel}: contains {m!r}")
                    break

    # a case's own target assertion must not be named anywhere outside its sources
    for cid, m in meta.items():
        tg = m["target_assertion"]
        tg = tg if isinstance(tg, list) else [tg]
        # elaboration-error cases have no target assertion -- the proof never
        # starts, so there is nothing to name and nothing to leak
        tg = [t for t in tg if t]
        for base in (f"{root}/task/{cid}/README.md", f"{root}/task/{cid}/run.sh"):
            if not os.path.exists(base):
                continue
            txt = open(base, errors="replace").read()
            for t in tg:
                if t in txt:
                    bad.append(f"task/{cid}: names its target assertion {t}")
            if m.get("category") and m["category"] in txt:
                bad.append(f"task/{cid}: names its bug category")

    bad += statements_differ(root, ids)

    if bad:
        print(f"LEAKCHECK FAILED ({len(bad)}):", file=sys.stderr)
        for b in bad[:20]:
            print("  " + b, file=sys.stderr)
        return 1
    print(f"leakcheck clean: {root}")
    return 0


def blind(root):
    """Verify a blind tree gives nothing away.

    Checks each case directory for the artefacts that answer it: the metadata,
    the golden patch, the redesign notes, the recorded logs, the answer key --
    and, the one that is easy to forget, a pristine copy of the very file that
    case broke.  A tree can be free of every document and still hand over the
    answer to a single `diff`.
    """
    import glob
    bad, n = [], 0
    for d in sorted(glob.glob(f"{root}/case*")):
        cid = os.path.basename(d); n += 1
        tree = f"{d}/fvtriage_bench"
        if not os.path.isdir(tree):
            bad.append(f"{cid}: no fvtriage_bench/ inside"); continue
        for junk in ("cases", "ANSWER_KEY.md", "common/meta4.json",
                     "common/meta_elab.json", "common/edits4.json", "common/score.py"):
            if os.path.exists(f"{tree}/{junk}"):
                bad.append(f"{cid}: ships {junk}")
        # ANY logs/ or work/ content is a leak in a tree that has not shipped
        # yet.  A status dump names the assertion that failed -- which is the
        # answer -- and at build time the only runs that could have produced one
        # are the builder's own.  This check fired on exactly that and was
        # loosened instead of the leak being removed; do not loosen it again.
        for f in glob.glob(f"{tree}/task/*/my_fix/*"):
            bad.append(f"{cid}: ships a my_fix answer ({os.path.basename(f)})")
        for sub in ("logs", "work"):
            for f in glob.glob(f"{tree}/{sub}/*"):
                bad.append(f"{cid}: ships {sub}/{os.path.basename(f)} from a pre-ship run")
        rtl = f"{tree}/task/{cid}/rtl"
        if not os.path.isdir(rtl):
            bad.append(f"{cid}: no rtl/"); continue
        for f in os.listdir(rtl):
            for cand in (f"{tree}/common/rtl_dut/{f}", f"{tree}/common/rtl/{f}"):
                if os.path.exists(cand):
                    bad.append(f"{cid}: pristine {f} still present -- one diff gives the fix")
        for r, _, fs in os.walk(tree):
            for f in fs:
                if f.endswith((".md", ".json")) and re.search(r"golden_fix|redesign_attempt", f):
                    bad.append(f"{cid}: {os.path.relpath(os.path.join(r,f), tree)}")
    if bad:
        print(f"BLIND CHECK FAILED ({len(bad)}):", file=sys.stderr)
        for b in bad[:20]: print("  " + b, file=sys.stderr)
        return 1
    print(f"blind check clean: {n} case trees, none contains its own answer")
    return 0


def worktree():
    """Check the MASTER TREE's solver-visible surface.

    The packaging check below only ever ran against a staged archive, so the
    project README kept its answer tables and anyone exploring the working tree
    read them on the first `cat README.md`.  That happened.  The working tree is
    an environment agents operate in, not just a place archives are built from,
    so it needs its own check.

    Everything a reader reaches without deliberately opening the answer key must
    be clean: the root README, the task tree, and the shipped tooling.
    """
    bad = []
    surface = [f"{FB}/README.md", f"{FB}/NOTICE", f"{FB}/common/README_task.md"]
    for dirpath, dirnames, files in os.walk(f"{FB}/task"):
        surface += [os.path.join(dirpath, f) for f in files if f.endswith((".md", ".sh"))]
    for p in surface:
        if not os.path.exists(p):
            continue
        txt = open(p, errors="replace").read()
        probe = txt.replace(VERDICTS, "")
        for m in (r"\| case\d+ ", r"case\d+ / case\d+", r"Master table",
                  r"\*\*DUT\*\*", r"\*\*SVA\*\*"):
            if re.search(m, probe):
                bad.append(f"{os.path.relpath(p, FB)}: contains {m!r}")
                break
    if not os.path.exists(f"{FB}/ANSWER_KEY.md"):
        bad.append("ANSWER_KEY.md missing -- the answers have to live somewhere marked")
    elif "SPOILER" not in open(f"{FB}/ANSWER_KEY.md", errors="replace").read()[:600]:
        bad.append("ANSWER_KEY.md has no spoiler warning at the top")
    ids = sorted((os.path.basename(x) for x in glob.glob(f"{FB}/task/case*")), key=lambda z: int(z[4:]))
    bad += statements_differ(FB, ids)
    if bad:
        print(f"WORKTREE LEAKCHECK FAILED ({len(bad)}):", file=sys.stderr)
        for b in bad: print("  " + b, file=sys.stderr)
        return 1
    print("worktree leakcheck clean: nothing a casual reader opens gives an answer away")
    # ...but clean is not the same as blind, and the difference has already
    # caught one session out.
    print("NOTE: the master tree is NOT blind-safe and cannot be made so.")
    print("      logs/*_buggy.status names the assertion each case breaks;")
    print("      cases/ is the answer key; common/rtl_dut/ holds a pristine copy")
    print("      of every file under test, so one diff gives any fix away.")
    print("      Blind-test from blind/<case>/ instead (common/make_blind.sh).")
    return 0


if __name__ == "__main__":
    if "--worktree" in sys.argv:
        sys.exit(worktree())
    if "--blind" in sys.argv:
        sys.exit(blind(sys.argv[sys.argv.index("--blind") + 1]))
    sys.exit(main(sys.argv[1] if len(sys.argv) > 1 else "."))
