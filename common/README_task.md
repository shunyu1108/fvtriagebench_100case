# FVTriageBench — a formal-verification debug benchmark

Each case takes a module from OpenTitan or from pulp-platform's common_cells,
injects one or more root causes, and leaves you a failing JasperGold proof. A root cause is

* a defect in the **RTL**, or
* a defect in an **assertion**,

and a case may carry defects on either side or on both. Nothing given to the solver says how many
defects a case has or on which side they are: every `task/<id>/README.md` carries the same
statement.

Deciding where the defects are is the task. Nothing in the file layout distinguishes the two:
OpenTitan writes its assertions as `` `ASSERT `` macros inside the RTL, so both
halves live in the same `.sv` file.

## Setup

You need Cadence JasperGold (developed against 2024.03p002) and a license.
Nothing else — the tree is relocatable and every script derives its root from its
own location.

```bash
# only if `jg` is not already on your PATH
export JG_BIN_DIR=/path/to/jasper/bin
# only if your site's license server differs
export LM_LICENSE_FILE=<port>@<host>

./task/case001/run.sh
```

If `jg` cannot be found the driver prints how to fix it (`JG_BIN_DIR`) and `run.sh` reports that
no proof ran. A licensing problem appears in the log as `LMC-01902`. `TIME_LIMIT` overrides the per-proof limit
(default `30m`).

## A case

```
task/<id>/rtl/        the sources under test, exactly as the failing run sees them
task/<id>/README.md   the task, and which top module the proof elaborates
task/<id>/run.sh      ./run.sh          proves rtl/ as-is
                      ./run.sh <dir>    proves your edited sources
common/spec/<module>/ that module's OpenTitan documentation, unmodified
```

Every run writes `logs/<tag>.status`, one line per property:

```
assert  |<path>|<status>|<trace_length>|<engine>
cover   |<path>:precondition1|<status>|...
excluded|<path>|excluded|-|-
```

Three things worth knowing about that dump:

* A `cover` row that is `unreachable` means the matching assertion has nothing to
  check. Worth confirming before you trust a `proven`.
* `clock clk_i -both_edges` makes Jasper count trace length in half-cycles, so a
  counterexample's cycle count is `trace_length / 2`.
* An `excluded` row is a property the environment deliberately does not check,
  because it cannot hold at this block's boundary standalone — it depends on
  integration context the environment does not model. Eight properties across four
  environments are excluded, each named with its reason in
  `env/<top>/jasper.tcl`. **No case's answer is an excluded property.** `run.sh`
  reports them separately from real failures.

Some assertions in `prim_count` sub-modules prove with an unreachable
precondition, because the instantiating design only ever counts in one direction.
That is inherent to the design, not something a case turns on.

## What counts as solved

1. **RTL bug** or **assertion bug**;
2. the file and the specific line at fault;
3. a fix that makes every assertion the environment checks prove.

Some cases cannot be settled from the sources alone: when the RTL and the
assertion simply disagree, the specification under `common/spec/` is what says
which one is right.

## Provenance

Derived from OpenTitan (Apache 2.0, `LICENSE`) and pulp-platform common_cells
(Solderpad 0.51, `LICENSE.solderpad-0.51`) — see `NOTICE`. The sources under
`task/*/rtl/` are deliberately defective copies and must never be mistaken for
upstream RTL.
