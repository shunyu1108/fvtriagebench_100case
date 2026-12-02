#!/usr/bin/env python3
"""Regenerate the per-case summary table (CSV + XLSX) from cases/*/meta.json.

Written as a script rather than produced ad hoc, because the first version of
this table WAS ad hoc: it went stale at 130 cases and nobody could tell, the
same way task/ did.  Run it after any change to cases/.
"""
import csv, glob, json, os, sys

FB = os.environ.get("FB") or os.environ.get("FVTRIAGE_BENCH") or os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

COLS = ["case", "dut_module", "source_repo", "source_files", "rtl_lines",
        "assertions_in_env", "failure_mode",
        "bug_category", "root_cause", "cex_cycles", "shallow", "multipoint",
        "spec_required", "target_assertions"]

ROOT = {"DUT_BUG": "RTL bug", "SVA_BUG": "SVA bug", "BOTH": "RTL+SVA bug"}


def targets(m):
    """Every assertion the case is about: the ones that fail, plus -- for a vacuity case -- the ones
    whose precondition cover goes unreachable (nothing fails there)."""
    tg = m.get("target_assertion") or []
    tg = list(tg if isinstance(tg, list) else [tg])
    if m.get("failure_mode") == "vacuous_proof" or m["ground_truth"] == "BOTH":
        tg += [x.split("::")[-1].rsplit(".", 1)[-1].split(":")[0]
               for x in m.get("newly_unreachable_covers_in_buggy") or []]
    seen, out = set(), []
    for t in tg:
        t = t.split(".")[-1]
        if t and t not in seen:
            seen.add(t)
            out.append(t)
    return out


def rtl_lines(cid):
    n = 0
    for f in glob.glob(f"{FB}/cases/{cid}/buggy/*.sv"):
        n += sum(1 for _ in open(f, errors="replace"))
    return n


def rows():
    ids = sorted((os.path.basename(x) for x in glob.glob(f"{FB}/cases/case*")),
                 key=lambda z: int(z[4:]))
    for cid in ids:
        m = json.load(open(f"{FB}/cases/{cid}/meta.json"))
        tg = targets(m)
        dual = m["ground_truth"] == "BOTH"
        tot = m.get("buggy_assert_totals") or {}
        yield {
            "case": cid,
            "dut_module": m["dut"],
            "source_repo": m.get("source_repo", ""),
            "source_files": ";".join(sorted(os.path.basename(f) for f in
                                            glob.glob(f"{FB}/cases/{cid}/buggy/*.sv"))),
            "rtl_lines": rtl_lines(cid),
            "assertions_in_env": tot.get("total", ""),
            "failure_mode": m.get("failure_mode", "counterexample"),
            "bug_category": m.get("category", ""),
            "root_cause": ROOT[m["ground_truth"]],
            "cex_cycles": "" if m.get("cex_cycle") is None else m["cex_cycle"],
            "shallow": "yes" if m.get("shallow") else "",
            "multipoint": "dual" if dual else (m.get("multipoint_kind") or ""),
            "spec_required": "yes" if m.get("spec_required") else "",
            "target_assertions": ";".join(tg),
        }


def _deterministic(path):
    """Rewrite the XLSX container with fixed member times, so that the same table is the same bytes on any
    machine and the file carries no build time."""
    import zipfile
    with zipfile.ZipFile(path) as z:
        items = [(i.filename, z.read(i.filename)) for i in z.infolist()]
    with zipfile.ZipFile(path, "w", zipfile.ZIP_DEFLATED) as z:
        for name, data in items:
            if name == "docProps/core.xml":             # openpyxl stamps the save time on every save
                import re
                data = re.sub(rb"(<dcterms:modified[^>]*>)[^<]*(</dcterms:modified>)", rb"\g<1>2026-01-01T00:00:00Z\g<2>", data)
            zi = zipfile.ZipInfo(name, date_time=(2026, 1, 1, 0, 0, 0))
            zi.compress_type = zipfile.ZIP_DEFLATED
            zi.external_attr = 0o644 << 16
            z.writestr(zi, data)


def main(outdir):
    os.makedirs(outdir, exist_ok=True)
    r = list(rows())
    csv_p = os.path.join(outdir, "fvtriage_bench_cases.csv")
    with open(csv_p, "w", newline="", encoding="utf-8-sig") as fh:
        w = csv.DictWriter(fh, fieldnames=COLS, lineterminator="\n")
        w.writeheader()
        w.writerows(r)
    print(f"{csv_p}: {len(r)} cases")
    try:
        import openpyxl
    except ImportError:
        print("openpyxl not installed -- CSV only, no XLSX"); return
    wb = openpyxl.Workbook(); ws = wb.active; ws.title = "cases"
    ws.append(COLS)
    for x in r:
        ws.append([x[c] for c in COLS])
    ws.freeze_panes = "A2"
    for i, c in enumerate(COLS, 1):
        width = max(len(c), *(len(str(x[c])) for x in r)) + 2
        ws.column_dimensions[openpyxl.utils.get_column_letter(i)].width = min(width, 60)
    p = os.path.join(outdir, "fvtriage_bench_cases.xlsx")
    import datetime
    wb.properties.created = wb.properties.modified = datetime.datetime(2026, 1, 1)
    wb.save(p)
    _deterministic(p)
    print(f"{p}: {len(r)} cases")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else os.path.join(FB, "table"))
