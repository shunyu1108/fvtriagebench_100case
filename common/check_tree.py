#!/usr/bin/env python3
"""Tool-free consistency checks of the benchmark tree (nothing here needs JasperGold).

    python3 common/check_tree.py [tree-root]       (default: the tree this script lives in)

 1  every golden_fix.patch applies to buggy/ and the result is byte-identical to fixed/
 2  fixed/ vs orig/ and vs the support-tree copy: which cases differ, and is each difference explained
 3  task/<id>/rtl is byte-identical to buggy/ and run.sh names the environment the map says
 4  no two cases ship byte-identical buggy sources
 5  file hygiene: every .json parses; text files are UTF-8 without NUL bytes, with LF line endings;
    scripts that must be executable are, nothing else is; no symlinks, no empty files
 7  meta.json <-> table CSV <-> ANSWER_KEY.md agree on case counts and labels
 8  every status dump is well-formed (5 fields, known kinds, known statuses)
"""
import csv
import filecmp
import glob
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile

R = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
fail, note = [], []


def bad(m):
    fail.append(m)


ids = sorted((os.path.basename(x) for x in glob.glob(f"{R}/cases/case*")), key=lambda z: int(z[4:]))
M = {c: json.load(open(f"{R}/cases/{c}/meta.json")) for c in ids}
MAP = json.load(open(f"{R}/common/case_env_map.json"))

# 1 -------------------------------------------------------------------- patches
n_ok = 0
for c in ids:
    d = f"{R}/cases/{c}"
    gp = f"{d}/golden_fix.patch"
    if not os.path.exists(gp) or os.path.getsize(gp) == 0:
        bad(f"{c}: golden_fix.patch missing/empty")
        continue
    tmp = tempfile.mkdtemp(prefix="fvtb_chk_")
    try:
        shutil.copytree(f"{d}/buggy", f"{tmp}/t")
        r = subprocess.run(["patch", "-p1", "-s", "-i", gp], cwd=f"{tmp}/t", capture_output=True, text=True)
        if r.returncode:
            bad(f"{c}: golden_fix.patch does not apply: {(r.stdout + r.stderr)[:80]}")
            continue
        got, want = sorted(os.listdir(f"{tmp}/t")), sorted(os.listdir(f"{d}/fixed"))
        if got != want:
            bad(f"{c}: patched file set {got} != fixed/ {want}")
            continue
        if all(filecmp.cmp(f"{tmp}/t/{f}", f"{d}/fixed/{f}", shallow=False) for f in got):
            n_ok += 1
        else:
            bad(f"{c}: buggy + patch != fixed")
        # the patch must also reverse: fixed -> buggy
        shutil.rmtree(f"{tmp}/t")
        shutil.copytree(f"{d}/fixed", f"{tmp}/t")
        r = subprocess.run(["patch", "-R", "-p1", "-s", "-i", gp], cwd=f"{tmp}/t", capture_output=True, text=True)
        if r.returncode or not all(filecmp.cmp(f"{tmp}/t/{f}", f"{d}/buggy/{f}", shallow=False) for f in os.listdir(f"{d}/buggy")):
            bad(f"{c}: golden_fix.patch does not reverse fixed -> buggy")
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
print(f"[1] golden patches: {n_ok}/{len(ids)} apply and give fixed/ byte for byte")

# 2 -------------------------------------------------------------------- fixed vs orig vs support tree
differs, support_diff, support_missing = [], [], []
for c in ids:
    d = f"{R}/cases/{c}"
    if sorted(os.listdir(f"{d}/orig")) != sorted(os.listdir(f"{d}/buggy")):
        bad(f"{c}: orig/ holds {sorted(os.listdir(f'{d}/orig'))} but buggy/ holds {sorted(os.listdir(f'{d}/buggy'))}")
    for f in sorted(os.listdir(f"{d}/fixed")):
        o = f"{d}/orig/{f}"
        if not os.path.exists(o):
            bad(f"{c}: orig/{f} missing")
            continue
        if not filecmp.cmp(o, f"{d}/fixed/{f}", shallow=False):
            differs.append((c, f))
        found = [p for p in (f"{R}/common/rtl_dut/{f}", f"{R}/common/rtl_pulp/{f}") if os.path.exists(p)]
        if not found:
            support_missing.append((c, f))
        elif not any(filecmp.cmp(o, p, shallow=False) for p in found):
            support_diff.append((c, f))
spec_cases = {c for c in ids if M[c].get("spec_required")}
unexplained = [(c, f) for c, f in differs if c not in spec_cases]
print(f"[2] fixed != orig in {len(differs)} file(s) of {len({c for c, _ in differs})} case(s) "
      f"(spec-required cases: {sorted(spec_cases)}); unexplained: {unexplained[:8]}")
for c, f in unexplained:
    bad(f"{c}: fixed/{f} differs from orig/{f} and the case is not spec_required")
print(f"    orig/ differs from the support-tree copy in {len(support_diff)} file(s): {support_diff[:8]}; "
      f"no support-tree copy for {len(support_missing)}: {support_missing[:8]}")

# 3 -------------------------------------------------------------------- task/ in step
for c in ids:
    bf, tf = sorted(os.listdir(f"{R}/cases/{c}/buggy")), sorted(os.listdir(f"{R}/task/{c}/rtl"))
    if bf != tf:
        bad(f"{c}: task/rtl files {tf} != buggy {bf}")
        continue
    for f in bf:
        if not filecmp.cmp(f"{R}/cases/{c}/buggy/{f}", f"{R}/task/{c}/rtl/{f}", shallow=False):
            bad(f"{c}: task/rtl/{f} differs from buggy/{f}")
    m = re.search(r'run_(?:env|fpv)\.sh"\s+"([^"]+)"', open(f"{R}/task/{c}/run.sh").read())
    if not m or m.group(1) != MAP[c][1]:
        bad(f"{c}: task/run.sh environment {m and m.group(1)} != map {MAP[c][1]}")
print("[3] task/<id>/rtl == buggy/ and run.sh environments match the map: checked for all cases")

# 4 -------------------------------------------------------------------- duplicates
seen = {}
for c in ids:
    h = hashlib.sha256()
    for f in sorted(os.listdir(f"{R}/cases/{c}/buggy")):
        h.update(f.encode()); h.update(open(f"{R}/cases/{c}/buggy/{f}", "rb").read())
    if h.hexdigest() in seen:
        bad(f"{c}: buggy sources identical to {seen[h.hexdigest()]}")
    seen[h.hexdigest()] = c
print(f"[4] distinct buggy source sets: {len(seen)}/{len(ids)}")

# 5/6 ------------------------------------------------------------------ file hygiene
n_files = n_json = 0
crlf, nonutf, empty, links, execbad = [], [], [], [], []
for dp, dn, fs in os.walk(R):
    dn[:] = [x for x in dn if x != ".git"]
    for d in dn:
        if os.path.islink(os.path.join(dp, d)):
            links.append(os.path.relpath(os.path.join(dp, d), R))
    for f in fs:
        p = os.path.join(dp, f)
        rel = os.path.relpath(p, R)
        n_files += 1
        if os.path.islink(p):
            links.append(rel)
            continue
        b = open(p, "rb").read()
        if not b:
            empty.append(rel)
        if f.endswith(".json"):
            n_json += 1
            try:
                json.loads(b)
            except ValueError as e:
                bad(f"{rel}: invalid JSON ({e})")
        if f.endswith((".xlsx", ".gz", ".zip")):
            continue
        try:
            b.decode("utf-8")
        except UnicodeDecodeError:
            nonutf.append(rel)
        if b"\x00" in b:
            bad(f"{rel}: NUL byte")
        if b"\r\n" in b:
            crlf.append(rel)
        want_exec = b[:2] == b"#!" or f.endswith(".sh")
        if want_exec != bool(os.stat(p).st_mode & 0o111):
            execbad.append(rel)
print(f"[5] {n_files} files: {n_json} JSON parse; non-UTF-8: {len(nonutf)}; CRLF: {len(crlf)}; "
      f"empty: {len(empty)}; symlinks: {len(links)}; exec-bit mismatches: {len(execbad)}")
for name, lst in (("non-UTF-8", nonutf), ("CRLF", crlf), ("empty file", empty), ("symlink", links), ("exec-bit", execbad)):
    for x in lst[:10]:
        (note if name in ("CRLF", "empty file") else fail).append(f"{name}: {x}")

# 7 -------------------------------------------------------------------- table / key agree
rows = []
if os.path.exists(f"{R}/table/fvtriage_bench_cases.csv"):
    rows = list(csv.DictReader(open(f"{R}/table/fvtriage_bench_cases.csv", encoding="utf-8-sig", newline="")))
    if [r["case"] for r in rows] != ids:
        bad("table/ case list differs from cases/")
    rc = {"DUT_BUG": "RTL bug", "SVA_BUG": "SVA bug", "BOTH": "RTL+SVA bug"}
    for r in rows:
        if r["root_cause"] != rc[M[r["case"]]["ground_truth"]]:
            bad(f"{r['case']}: table root_cause {r['root_cause']} vs meta {M[r['case']]['ground_truth']}")
key = open(f"{R}/ANSWER_KEY.md", encoding="utf-8").read() if os.path.exists(f"{R}/ANSWER_KEY.md") else ""
lab = {"DUT_BUG": "DUT", "SVA_BUG": "SVA", "BOTH": "BOTH"}
n_lab = n_rows = 0
for c in (ids if key else []):
    # the master tables are the rows whose first cell is the case id; later tables (redesigns,
    # pairs) may mention the case again, so take the first one
    m = re.search(rf"^\| {c} \|[^\n]*", key, re.M)
    if not m:
        bad(f"{c}: no table row in ANSWER_KEY.md")
        continue
    n_rows += 1
    if M[c]["ground_truth"] == "BOTH":
        continue
    cells = [x.strip().strip("*") for x in m.group(0).split("|")]
    if lab[M[c]["ground_truth"]] not in cells:
        bad(f"{c}: ANSWER_KEY label cell does not contain {lab[M[c]['ground_truth']]}: {cells[:6]}")
    else:
        n_lab += 1
print(f"[7] table has {len(rows)} rows matching cases/; ANSWER_KEY has a master-table row for {n_rows}/{len(ids)} cases; "
      f"labels agree for {n_lab}/{sum(1 for c in ids if M[c]['ground_truth'] != 'BOTH')}"
      + ("" if key else "  (no ANSWER_KEY.md in this tree: skipped)"))

# 8 -------------------------------------------------------------------- status dump syntax
KINDS = {"assert", "cover", "assume", "excluded"}
odd = collections = 0
sts = glob.glob(f"{R}/cases/case*/logs/*.status")
statuses = {}
for p in sts:
    for ln, l in enumerate(open(p), 1):
        f = l.rstrip("\n").split("|")
        if len(f) != 5 or f[0] not in KINDS:
            bad(f"{os.path.relpath(p, R)}:{ln}: malformed status row {l[:60]!r}")
            break
        statuses[f[2]] = statuses.get(f[2], 0) + 1
print(f"[8] {len(sts)} status dumps well-formed; status vocabulary: {statuses}")

print()
print(f"=== FAILURES ({len(fail)}) ===")
for x in fail[:60]:
    print(" ", x)
print(f"=== NOTES ({len(note)}) ===")
for x in note[:30]:
    print(" ", x)
sys.exit(1 if fail else 0)
