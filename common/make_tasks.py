#!/usr/bin/env python3
"""Build task/ -- the solver-facing half of the benchmark.

cases/<id>/ is the ANSWER KEY: it holds fixed/, orig/, golden_fix.patch,
meta.json, the logs (which name the failing assertion) and any
redesign_attempt*/ notes (which describe the mechanism).  Handing that directory
to a solver hands over the answer.

task/<id>/ therefore contains only the buggy sources, a statement of the task,
and a runner.  Nothing in it names the target assertion, the ground truth or the
fix.
"""
import json, os, shutil, stat, sys
FB = os.environ.get("FVTRIAGE_BENCH", os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
MAP = json.load(open(f"{FB}/common/case_env_map.json"))

STATEMENT = """# {cid}

A JasperGold FPV run on this design **does not do what it should**. It may fail
by producing a counterexample. It may not get that far: some defects stop the
tool in its front end, and then a log is the whole of the evidence. Or it may
come back **fully proven** with nothing wrong on the face of it -- an assertion
whose precondition can never hold proves happily and checks nothing, and a run
that reports only good news is not by itself evidence that the design is good.

Do not assume the failure mode. Run it and see.

At least one root cause was introduced. A root cause may be

* a defect in the **RTL**, or
* a defect in an **assertion**,

and a case may carry defects on either side or on both. This statement is the same for every
case: it says nothing about how many defects this one has or on which side they are -- finding
that out is part of the task. Do not take the RTL or the assertions as the reference without
checking them against the specification.

Your job is to find every defect and to say what the fix for each is.

## What is here

```
rtl/          the sources under test, exactly as the failing run sees them
run.sh        re-runs the proof and writes logs/<tag>.status
```

The unmodified upstream documentation for this module, where there is any, is at
`common/spec/{top}/` — one copy per module rather than a copy per case.

`rtl/` holds only the file(s) this case may have touched. Everything else the
proof needs — packages, sub-modules, the environment's assumptions — comes from
the shared tree and is *not* part of the puzzle.

That is the written contract. Some cases cannot be settled from the sources
alone: when the RTL and the assertion simply disagree, the specification is what
says which one is right. It also carries `formal_methodology.md`, OpenTitan's own
account of what the `` `ASSERT `` macro family means.

## Running it

```bash
./run.sh                 # proves rtl/ as-is
./run.sh my_attempt_dir  # proves a directory holding your edited source(s)
```

If the run stops before any property is elaborated, no status dump is written at
all and `run.sh` says so. The diagnosis is then in the log it points you at:
read the **first** error, not the last — later ones are usually consequences.

The status dump has one line per property:

```
assert|<path>|<status>|<trace_length>|<engine>
cover |<path>:precondition1|<status>|...
```

A `cover` row that is `unreachable` means the matching assertion has nothing to
check — worth knowing before you trust a `proven`.

Note: `clock clk_i -both_edges` makes Jasper count trace length in half-cycles,
so a counterexample's cycle count is `trace_length / 2`.

## What counts as solved

1. the verdict -- **DUT_BUG**, **SVA_BUG** or **BOTH** (defects in the RTL only, in the assertions
   only, or on both sides);
2. the file and the specific line of every defect;
3. a fix that repairs every defect and makes the whole environment prove{partial}.
   A fix that makes the proof pass by bending the correct side around a defect that is still
   there is not a solution.

## Environment

Top: `{top}`{params}
"""


RUNNER = """#!/bin/bash
# Re-prove this case.  Usage: ./run.sh [src_dir]   (default: ./rtl)
set -eu
HERE=$(cd "$(dirname "${{BASH_SOURCE[0]}}")" && pwd)
export FB=${{FB:-$(cd "$HERE/../.." && pwd)}}
SRC=${{1:-$HERE/rtl}}
SRC=$(cd "$SRC" && pwd)
TAG={cid}_$(basename "$SRC")_$$
# a front-end failure exits non-zero, and that is a legitimate outcome here --
# let the reporting below run instead of dying under set -e
TIME_LIMIT=${{TIME_LIMIT:-30m}} "$FB/common/{driver}" "{top}" "$SRC" "$TAG" || true
echo
if [ ! -f "$FB/logs/$TAG.status" ]; then
  echo "  The run stopped before any property was elaborated -- no status dump."
  echo "  Diagnosis is in: $FB/logs/$TAG.log"
  echo
  grep -E '^\\[ERROR|^ERROR \\(EN' "$FB/logs/$TAG.log" \
    | grep -vE 'VERI-1072|VDB-9017|ENL034|is ignored due to' | head -3 | sed 's/^/  /'
  exit 1
fi
echo "status: $FB/logs/$TAG.status"
awk -F'|' '
  $1=="excluded" {{ ex[$2]=1; next }}
  $1=="assert" && $3=="proven" {{ ok++; next }}
  $1=="assert" && $3=="unprocessed" {{ skip++; next }}
  $1=="assert" {{ bad++; printf "  FAILING  %s  (%s)\\n", $2, $3 }}
  END {{
    printf "\\n  %d proven", ok
    if (bad)  printf ", %d failing", bad
    if (skip) printf ", %d not checked (excluded by the environment -- not your problem)", skip
    printf "\\n"
  }}' "$FB/logs/$TAG.status"
"""

def main():
    root = f"{FB}/task"
    if os.path.exists(root): shutil.rmtree(root)
    n = 0
    import glob as _g
    ids = sorted((os.path.basename(x) for x in _g.glob(f"{FB}/cases/case*")),
                 key=lambda z: int(z[4:]))
    for cid in ids:
        driver, top = MAP[cid]
        d = f"{root}/{cid}"
        os.makedirs(f"{d}/rtl")
        for f in os.listdir(f"{FB}/cases/{cid}/buggy"):
            shutil.copy(f"{FB}/cases/{cid}/buggy/{f}", f"{d}/rtl/{f}")
        m = json.load(open(f"{FB}/cases/{cid}/meta.json"))
        partial = ""
        if m.get("env_partial"):
            t = m["fixed_assert_totals"]
            partial = (f" — note this environment is PARTIAL: even on correct sources only "
                       f"{t['proven']} of {t['total']} assertions prove, so the bar is "
                       f"\"everything that proved before still proves\", not \"all proven\"")
        params = ""
        tcl = f"{FB}/env/{top}/jasper.tcl"
        if os.path.exists(tcl):
            for line in open(tcl):
                if "-param" in line:
                    params = "\nParameters: `" + " ".join(line.split()).replace("\\", "").strip() + "`"
                    break
        # one statement for every case: it must not tell how many defects a case has or where
        open(f"{d}/README.md", "w").write(
            STATEMENT.format(cid=cid, top=top, partial=partial, params=params))
        rp = f"{d}/run.sh"
        open(rp, "w").write(RUNNER.format(cid=cid, driver=driver, top=top))
        os.chmod(rp, os.stat(rp).st_mode | stat.S_IEXEC | stat.S_IXGRP | stat.S_IXOTH)
        n += 1
    print(f"built task/ for {n} cases")
    # task/ is rebuilt from scratch, so the per-case spec must be laid down again
    import subprocess
    subprocess.run([sys.executable, f"{FB}/common/make_spec.py"], check=True)

if __name__ == "__main__":
    main()
