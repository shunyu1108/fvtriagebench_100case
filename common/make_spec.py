#!/usr/bin/env python3
"""Lay out the specification ONE COPY PER DUT, under common/spec/<dut>/.

Thirty modules, thirty directories.  Copying the docs into all 100 task/<id>/
directories meant 298 files where 29 distinct ones would do -- six cases on the
same module each carrying their own copy of the same two markdown files.

A case reaches its spec through its module name, which its README already states.
package_percase.sh copies the one directory a case needs into task/<id>/spec/,
so a recipient handed a single case still finds the spec beside it.

Each directory holds the documents that actually describe that module:

  * its parent IP's behavioural docs -- README.md and doc/theory_of_operation.md,
    plus any doc whose filename or body names the module itself;
  * for the alert / escalation primitives, the alert_handler protocol spec,
    which is where their signalling contract is written;
  * OpenTitan's own FPV conventions, which say what the `ASSERT macro family
    means -- relevant to every case, since half of them are assertion bugs.

Deliberately dropped: checklist.md, registers.md, programmers_guide.md, the
pre_dv / pre_sca / model trees, and every table that merely shares the IP's name
prefix.  None of them states the behaviour a case turns on, and shipping them
buried the sentences that do.  A file is kept only if it is the IP's README or
theory_of_operation, or if it names the module itself -- which is why
rom_ctrl/doc/interfaces.md is in and lc_ctrl's nine tables are out.
"""
import json
import glob, os, re, shutil, sys

FB = os.environ.get("FVTRIAGE_BENCH", os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = f"{FB}/common/doc"

IPS = ["lc_ctrl", "sysrst_ctrl", "rom_ctrl", "csrng", "keymgr", "usbdev",
       "hmac", "aes", "edn", "tlul", "prim"]
# modules whose contract is the alert/escalation protocol
ALERT = ("prim_alert_sender", "prim_esc_sender", "prim_esc_receiver", "prim_diff_decode")
BEHAVIOURAL = ("README.md", "theory_of_operation.md")
DROP_DIRS = ("pre_dv", "pre_sca", "pre_syn", "model", "dv")


def ip_of(dut):
    for ip in sorted(IPS, key=len, reverse=True):
        if dut.startswith(ip):
            return ip
    return None


def picks(dut):
    """Return [(src_path, dest_rel)] for one module."""
    out, ip = [], ip_of(dut)
    if ip:
        for root, dirs, files in os.walk(f"{SRC}/{ip}"):
            dirs[:] = [d for d in dirs if d not in DROP_DIRS]
            for f in files:
                if not f.endswith(".md"):
                    continue
                p = os.path.join(root, f)
                rel = os.path.relpath(p, f"{SRC}/{ip}")
                keep = f in BEHAVIOURAL
                if not keep and f == dut + ".md":               # prim_lfsr.md
                    keep = True
                # Nothing is included just for sharing the IP's name prefix.
                # lc_ctrl ships nine lc_ctrl_*.md tables covering flash and OTP
                # accessibility, counter and state encodings; none of them speaks
                # to the signal-decode logic a case actually targets, and pulling
                # them all in buried the two documents that do.
                if not keep:
                    try:
                        keep = dut in open(p, errors="replace").read()
                    except OSError:
                        keep = False
                if keep:
                    out.append((p, f"{ip}/{rel}"))
    if dut in ALERT:
        for f in ("README.md", "doc/theory_of_operation.md"):
            p = f"{SRC}/alert_handler/{f}"
            if os.path.exists(p):
                out.append((p, f"alert_handler/{f}"))
    p = f"{SRC}/_formal/formal_methodology.md"
    if os.path.exists(p):
        out.append((p, "formal_methodology.md"))
    return out


def main():
    # every case that exists, not a hardcoded 100 -- see leakcheck.py for the
    # same bug and what it cost
    ids = sorted((os.path.basename(x) for x in glob.glob(f"{FB}/cases/case*")),
                 key=lambda z: int(z[4:]))
    duts = sorted({json.load(open(f"{FB}/cases/{c}/meta.json"))["dut"] for c in ids})
    root = f"{FB}/common/spec"
    shutil.rmtree(root, ignore_errors=True)
    # a stale per-case copy would shadow the shared tree; clear it out
    for c in ids:
        shutil.rmtree(f"{FB}/task/{c}/spec", ignore_errors=True)
    tot = 0
    for dut in duts:
        got = picks(dut)
        for src, rel in got:
            dst = f"{root}/{dut}/{rel}"
            os.makedirs(os.path.dirname(dst), exist_ok=True)
            shutil.copy(src, dst)
        tot += len(got)
        if not got:
            print(f"  {dut}: NO SPEC", file=sys.stderr)
    print(f"common/spec/ written for {len(duts)} modules, {tot} files "
          f"({tot/len(duts):.1f} per module)")


if __name__ == "__main__":
    main()
