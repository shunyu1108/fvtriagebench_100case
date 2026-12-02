# case081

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
`common/spec/cc_rr_arb_tree/` — one copy per module rather than a copy per case.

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
3. a fix that repairs every defect and makes the whole environment prove.
   A fix that makes the proof pass by bending the correct side around a defect that is still
   there is not a solution.

## Environment

Top: `cc_rr_arb_tree`
Parameters: `-param NumIn 4 -param DataWidth 8 -param LockIn 1`
