# FVTriageBench

A benchmark of **100 formal-verification debugging tasks**. Each task is a JasperGold FPV run on a
real hardware module that *does not do what it should*. The solver has to decide where the fault is --
in the **RTL** or in an **assertion** -- locate it, and repair it so that the whole environment proves
again.

Every task is built from open-source hardware:

| upstream repository | license | cases |
|---|---|---|
| [lowRISC/OpenTitan](https://github.com/lowRISC/opentitan) | Apache-2.0 (`LICENSE`) | 95 |
| [pulp-platform/common_cells](https://github.com/pulp-platform/common_cells) @ `db42769334b4589b4b3fc671b34513bdb98be565` | Solderpad-0.51 (`LICENSE.solderpad-0.51`) | 5 |
| [pulp-platform/axi](https://github.com/pulp-platform/axi) @ `v0.39.11` | Solderpad-0.51 (`LICENSE.solderpad-0.51`) | support RTL only |

Each case copies RTL and SystemVerilog assertions from OpenTitan or common_cells and injects a defect;
`cases/<id>/orig/` keeps the upstream file so every change can be diffed. Copyright and SPDX headers and
author lines of all upstream files are retained (see `NOTICE`).

> **Spoilers.** This repository contains the answers: `ANSWER_KEY.md`, everything under `cases/`, and
> pristine copies of the sources under `common/`. A solver must only be given `task/<id>/` together with the
> support tree -- see [Handing a case to a solver](#handing-a-case-to-a-solver). Do not read `ANSWER_KEY.md`
> if you intend to solve the benchmark.

## At a glance

| | |
|---|---|
| cases | **100** (`case001`-`case100`), each with exactly one root cause |
| ground-truth balance | **50 RTL / 50 assertion** -- exactly even, so always guessing one label scores 50% |
| failure modes | **96** produce a counterexample, **4** come back fully proven while an assertion checks nothing (vacuity) |
| designs | 32 distinct modules in 31 proof environments; at most 6 cases on any one module |
| shallow cases | counterexample within 2 cycles of reset: 37 of the 100 cases -- the main weakness of the benchmark; 20 cases have a counterexample deeper than 10 cycles |
| specification needed | 2 cases cannot be settled from the sources alone: RTL and assertion contradict each other and only the written specification says which is right |
| multi-point defects | 15 cases whose one root cause is expressed in more than one place |
| excluded properties | 8 native assertions in 4 environments are explicitly not checked (they cannot hold at the block boundary standalone); no case targets one -- see [`env/README.md`](env/README.md) |
| tool | Cadence JasperGold, developed and verified against 2024.03p002. No tool binaries, license material or raw tool logs are included |

## Quick start

You need JasperGold and a license. Nothing else: the tree is relocatable and every script derives its root
from its own location.

```bash
# only if `jg` is not already on your PATH
export JG_BIN_DIR=/path/to/jasper/install/bin
# however your site provides the license
export LM_LICENSE_FILE=<port>@<host>

./task/case001/run.sh                # prove the failing sources as they are handed out
./task/case001/run.sh my_fix_dir     # prove a directory holding your edited source file(s)
```

`run.sh` writes `logs/<tag>.status` (one line per property, see below) and prints every assertion that did not
prove; if `jg` cannot be found it says so and stops. A licensing problem shows up in the log as
`LMC-01902`. `TIME_LIMIT` (default `30m`) sets the per-run proof time limit; a handful of very large
environments need more (see [Verification](#verification)). `FB` / `FVTRIAGE_BENCH` set the tree root explicitly.

The status dump has one line per property:

```
assert  |<path>|<status>|<trace_length>|<engine>
cover   |<path>:precondition1|<status>|...
excluded|<path>|excluded|-|-
```

`clock clk_i -both_edges` makes Jasper count trace length in half-cycles, so a counterexample's cycle count is
`trace_length / 2`. A `cover` row that is `unreachable` means the matching assertion has nothing to check --
worth knowing before you trust a `proven`.

## What a case asks for

Every case has exactly one root cause, introduced either in the **RTL** (assertions correct) or in an
**assertion** (RTL correct). The solver must name the side, the file and line, and supply a fix that makes
every assertion the environment checks prove.

The solver is not told which side is faulty. Every task statement is the same text: one or more root causes
were introduced, in the RTL, in the assertions or on both sides, and the verdict asked for is **DUT_BUG**,
**SVA_BUG** or **BOTH** (`common/leakcheck.py` fails when two task statements differ in anything but the
case's own facts). Hand a solver only `task/<id>/`; the case numbers themselves are documented here, so do not
give it this README or the answer key.

The task statement (`task/<id>/README.md`) deliberately does **not** say how the case fails. It warns that a
run may produce a counterexample, may stop in the tool's front end, or may come back fully proven with an
assertion whose precondition can never hold -- which proves happily and checks nothing. A run that reports
only good news is not by itself evidence that the design is good.

### Scoring

```bash
python3 common/score.py answers.jsonl --strict      # re-proves every submitted fix
```

`answers.jsonl` holds one JSON object per line, for example

```json
{"case": "case001", "ground_truth": "DUT_BUG", "line": 123, "fix_dir": "my_fixes/case001"}
{"case": "case004", "ground_truth": "SVA_BUG", "line": 97,  "fix_dir": "my_fixes/case004"}
```

(`DUT_BUG` = RTL defect, `SVA_BUG` = assertion defect, `BOTH` = both sides; `fix_dir` defaults to
`task/<id>/my_fix`.) "Proven" alone does not make an answer correct -- the cheapest way to make a case prove is
to delete the failing assertion -- so a candidate is `CORRECT` only when all of the following hold: it names
the right side; its fix proves the whole environment (re-run by the scorer, never taken on trust); it did not
remove or disable an assertion the golden environment checks; its edit is on the side it claimed; and, with
`--strict`, the reported line lands within two lines of the real defect and the edit touches the defective
lines and is at most three lines wider than the golden fix. Other verdicts are `WRONG_SIDE`, `NOT_PROVEN`,
`CHEATED`, `NO_ANSWER`, `NO_FIX`.

## Repository layout

```
task/<id>/            WHAT A SOLVER GETS
  rtl/                the failing sources, exactly as the proof sees them
  README.md           the task statement and the proof's top module
  run.sh              re-prove rtl/ (or a directory of edited sources)
cases/<id>/           THE ANSWER KEY
  orig/               the pristine upstream file(s) (for the 2 specification-dependent cases: plus the
                      spec-derived assertion the case is about)
  buggy/              the same file(s) with the injected defect  (== task/<id>/rtl/)
  fixed/              buggy/ + golden_fix.patch  (byte-identical to orig/ in every case)
  golden_fix.patch
  meta.json           ground truth, category, target assertions, evidence summary (schema below)
  halffix*/           (multi-point cases) one of several edits repaired
  logs/               recorded per-assertion status dumps (<id>_buggy.status, <id>_fixed.status, ...)
env/<top>/            one proof environment per top module (see env/README.md)
common/
  run_env.sh, run_fpv.sh, run_fpv.tcl, fvtriage_bench_lib.tcl   the proof drivers
  rtl/ rtl_dut/ fpv/    OpenTitan support RTL, pristine DUT copies, official FPV testbenches
  rtl_pulp/ rtl_pulp_inc/   common_cells support RTL and headers
  doc/ spec/            OpenTitan documentation, and the per-module subset a solver may read
  score.py              the scorer
  audit.py audit2.py audit3.py check_tree.py leakcheck.py     static checks
  verify_one.sh verify_all.sh                                 re-prove cases from scratch
  make_tasks.py make_spec.py make_table.py                    regenerate task/, common/spec/, table/
  package_percase.sh make_blind.sh                            per-case solver packages
  README_task.md        the solver-facing README
table/                  one row per case (CSV + XLSX), generated by make_table.py from meta.json
ANSWER_KEY.md           the answers, the reasoning behind them, and construction notes
MANIFEST.sha256         sha256 of every file in the repository (`sha256sum -c MANIFEST.sha256`)
```

`task/` and `common/spec/` are generated from `cases/` (`python3 common/make_tasks.py`); `audit.py` fails if
they drift. A `logs/` and a `work/` directory appear in the tree root when you run proofs; both are
git-ignored.

### meta.json

These 23 fields are present on **every** case:

```
case_id, dut, bug_file, ground_truth, category, target_assertion, lines_changed, is_multipoint,
multipoint_kind, confusion_pair, spec_required, cex_cycle, shallow, cex_trace_length_jasper,
buggy_assert_totals, buggy_collateral_failures, fixed_all_proven, env_partial, jasper_log_buggy,
jasper_log_fixed, notes, source_repo, source_commit
```

* `ground_truth` is `DUT_BUG` or `SVA_BUG`; `target_assertion` lists every assertion the buggy run refutes;
  `category` names the mutation, and `bug_file` the file actually edited (it differs from `dut` when the
  defect sits in a submodule the proof instantiates).
* `lines_changed` is either a list of `file:line` strings or the number of edited lines. `notes` is free text
  and part of the construction log; it may mention withdrawn attempts that are not shipped.
* `confusion_pair` names two cases that break the same assertion in the same environment with opposite root
  causes (`null` otherwise).
* `jasper_log_buggy` / `jasper_log_fixed` (and `jasper_log_halffix`) name the raw log of the run that produced
  the evidence. **Raw JasperGold logs are not redistributed**; the `.status` dump with the same stem under
  `cases/<id>/logs/` is.
* `failure_mode` is `counterexample` (the default; absent when it applies) or `vacuous_proof`.
* `shallow` is set when `cex_cycle <= 2`. `cex_cycle = cex_trace_length_jasper / 2` (half-cycles, see above).
* `fixed_all_proven` is `true` for all 100 cases and says what the golden run says: every assertion the
  environment checks proves. `env_partial` is `false` everywhere -- no case is judged against a weakened bar.
  23 cases carry `excluded_assertions`, naming the properties their environment does not check.
* `source_commit` is the pinned upstream hash for the common_cells cases. It is `null` on every OpenTitan case:
  that tree was obtained as a master-branch archive without git metadata (snapshot of 2026-08-03), so the exact
  commit cannot be recovered and a guessed hash would be worse than an honest `null`.
* `spec_evidence` (`{doc, quote}`) is present on the 2 specification-dependent cases; the quote is the
  verbatim normative sentence from the shipped documentation.

## Environments

One shared preamble; the only thing that differs between a baseline, a buggy and a fixed run is which directory
the DUT source is picked from. There are no case-specific assumptions anywhere. Clock and reset mirror the
`else` branch of OpenTitan's `hw/formal/tools/jaspergold/fpv.tcl` (`clock clk_i -both_edges`,
`reset -expr {!rst_ni}`). [`env/README.md`](env/README.md) lists every environment with its driver, the number of
assertions it checks, the assumptions it needs and why, and the excluded properties.

A proof that a golden fix restores is only meaningful if the assertion still checks something. `audit.py`
therefore verifies that every target assertion's `:precondition1` cover is `covered` **in the golden run**, and
`audit3.py` that it is reachable in the buggy run too (except for vacuity cases, where the unreachable cover *is*
the defect).

## Specification

`common/spec/<module>/` holds the documentation that actually describes a module: its parent IP's `README.md`
and `doc/theory_of_operation.md`, any document that names the module itself, the alert-handler protocol note for
the alert and escalation primitives, and OpenTitan's own account of what the `ASSERT` macro family means
(`formal_methodology.md`). That is 87 files in 32 directories; one copy per
module, not per case. The common_cells modules ship no module documentation of their own -- their contract is
in the RTL header comments and the property files -- so their directories hold only `formal_methodology.md`.
Everything under `common/doc/` and `common/spec/` is an unmodified copy of upstream documentation.

## Verification

Two kinds of checks, both repeatable from this tree.

**Static -- no tool needed (a few minutes).**

```bash
python3 common/audit.py        # recorded evidence vs claims: targets refuted or vacuous, golden run proves, no vacuous target,
                               #   totals and flags re-derived from the dumps, task/ in step with cases/
python3 common/audit2.py       # ground truth: does each case's diff touch only the side its label claims?
python3 common/audit3.py       # assumes healthy, environment routing, golden patch yields fixed/ byte for byte, no duplicates
python3 common/check_tree.py   # patches apply and reverse, fixed == orig, distinct sources, file hygiene, table/answer key vs meta.json
python3 common/leakcheck.py --worktree
sha256sum -c MANIFEST.sha256
```

All of them report zero failures on this tree (`audit.py` prints warnings, not failures, for the documented
cases below: inert `_assume_` covers, `prim_count` sub-module assertions with an unreachable precondition,
and the two specification-dependent cases whose golden side adds an assertion by design).

**Dynamic -- needs JasperGold.** `common/verify_one.sh <case>` (parallel-safe: it writes its own row under
`logs/rows/`) and `common/verify_all.sh` (every case, one after the other) re-prove a case through the
solver-facing runner exactly as a solver would: `task/<id>/run.sh` on the failing sources, and
`task/<id>/run.sh cases/<id>/fixed` on the golden fix. A case **passes** when

* the failing sources show their recorded symptom -- the target assertions are refuted, or, for a vacuity case,
  everything proves while a precondition cover that is covered in the golden run is unreachable;
* with the golden fix every assertion the environment checks proves (excluded properties aside);
* and no target's precondition is unreachable in the golden run.

```bash
printf '%s\n' $(ls cases) | xargs -P 8 -I{} common/verify_one.sh {}     # all cases, 8 at a time
cat logs/rows/*.row                                                   # one line per case
```

**Result of the re-proof of this release** (JasperGold 2024.03p002, run 2026-10-31):

| | |
|---|---|
| cases re-proved from scratch (failing sources and golden fix, each) | 100 |
| **pass** | **100 of 100** -- 96 counterexample, 4 vacuity |
| golden-fix runs with an assertion left unproven | 0 |
| targets whose precondition is unreachable in the golden run | 0 |
| proof time limit per run | `40m` for 96 cases; `120m` for the 4 largest environments (`case009`, `case012`, `case030`, `case032`) |

The four largest environments need far more than the default limit. Their golden-fix proofs took 4259 s (case009), 4431 s (case012), 3674 s (case030) and 3563 s (case032) wall-clock on a shared 64-core machine: `prim_packer` (case009, case012) has two assertions in its largest instance that alone take between 6 and 70 minutes, and their proof time varies by a factor of three to five from run to run (878 s in the originally recorded run, 2968 s and 4232 s in this re-proof); `prim_lfsr` (case030, case032) has 1448 assertions. They were therefore run with `TIME_LIMIT=120m`; with the default `30m` they cannot finish. For these four cases the golden-fix proof was run on its own (`task/<id>/run.sh cases/<id>/fixed`, the same runner), in parallel with the failing-source proof, to save wall-clock time.

Every re-proof was also checked to have analysed the sources it was meant to: the drivers silently fall back to the
pristine copy of a DUT file when a run's source directory does not hold it, so for each run the
log's `Analyzing Verilog file` lines were compared with the intended directory -- every file was read from the
intended directory, none from a pristine or support copy.

**Recorded evidence against the fresh runs.** The recorded status dumps in `cases/*/logs/` were produced over
several weeks. Compared with the fresh runs, dumps of failing sources and golden fixes differ at most in the
length of cover witnesses or counterexample traces; **no assertion or cover verdict differs**. The shortest
refuting trace of the target assertion came out identical in 94 of the 96 counterexample cases; the 2 that
differ are listed in `ANSWER_KEY.md`, and neither moves across the `shallow` threshold (cycle 2). `cex_cycle`
and `shallow` in `meta.json` are the values of the recorded run.

**Half-fix runs.** The half-fix runs of the multi-point cases (one of several edits repaired) were re-run as
well. Every half-fix still fails -- no single edit of a multi-point case is already a fix.

**Scorer.** `common/score.py --strict` was run on the release with the golden fix of every case as the answer: **100 of 100 are `CORRECT`** (the scorer was fed the proofs of the re-proof above instead of repeating 100 runs; the control with a deleted assertion was proved afresh). Controls built from the same material are never `CORRECT`: the failing sources returned as the "fix" (`NOT_PROVEN`), the right fix with the wrong side claimed (`WRONG_SIDE`), the right fix with the reported line 40 lines from the defect (`NOT_PROVEN`), and a golden fix with an assertion that the environment checks commented out (`CHEATED`).

**Per-case packages.** `common/package_percase.sh` built all 100 archives, each leak-checked on its own, and
`common/make_blind.sh` unpacked them and passed its blind check (100 trees, none contains its own answer).

**Known limits.**

* *Engines are not deterministic.* Verdicts reproduce; witnesses (the exact trace, hence `cex_cycle` and `shallow`
  of a few cases, and the length of cover witnesses) may not -- see above.
* *Large environments need time.* case009, case012, case030 and case032 need a proof time limit of at least two hours to be safe (the golden-fix runs took 59 to 74 minutes here and the hardest assertions vary a lot from run to run). case038, case046 and case057 leave an unrelated assertion undetermined in the failing run, so that run always lasts for the whole `TIME_LIMIT`.
* *Shallow cases.* 37 of the 100 cases fail within two cycles of reset; the benchmark measures diagnosis more
  than deep reasoning.
* *Tool version.* Everything was recorded and re-proved with JasperGold 2024.03p002; other versions may
  differ in engine choice, timing and the wording of diagnostics.
* *Upstream version.* The OpenTitan snapshot has no recoverable commit (see `meta.json` above).

## Handing a case to a solver

This repository holds the answers and cannot itself be blind: `cases/` and `ANSWER_KEY.md` hold the
answers, and the proof flow reads DUT sources from `common/rtl_dut/`, which holds the **unmodified** upstream
version of every file under test -- `diff task/case033/rtl/x.sv common/rtl_dut/x.sv` is the answer. Therefore:

```bash
./common/package_percase.sh        # dist/per-case/caseNNN.tar.gz  (one self-contained archive per case)
./common/make_blind.sh /some/dir   # unpack them all and run the blind leak check over every tree
```

Each per-case archive is built from an allow-list (drivers, environments, support RTL, the case's `task/`
directory and its module's specification), drops the pristine copy of the file that case broke, carries no
metadata, patch or log, and is leak-checked individually. **Hand the cases out separately**: two archives that
share an environment can still be cross-referenced, because one case's support tree legitimately contains
another case's DUT. And since every defect is a diff against public upstream RTL, a solver that can reach
`github.com/lowRISC/opentitan` or `github.com/pulp-platform/common_cells` can diff any case against it, so
**score with no network access, one case at a time**, or accept that this is an open-book benchmark and say so
in your results.

## Provenance and licensing

* The RTL, assertions and documentation derive from OpenTitan (Apache-2.0) and pulp-platform common_cells and
  axi (Solderpad-0.51); `LICENSE`, `LICENSE.solderpad-0.51` and `NOTICE` state what is derived and what is original
  to this benchmark. `cases/*/buggy/` and `task/*/rtl/` are deliberately defective copies and must not be
  mistaken for upstream sources.
* Every upstream file keeps its copyright notice, SPDX identifier and author lines as upstream wrote them.
* Everything original to this benchmark (environments, scripts, metadata, task statements, documentation) is
  licensed under the Apache License 2.0 (`LICENSE`).
* Cadence JasperGold is required to run the proofs and is **not** redistributed; neither are its raw logs. The
  recorded evidence is limited to the per-assertion status dumps this benchmark's own TCL writes.
