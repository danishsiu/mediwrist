"""Turns the JUnit reports in reports/ into the results table for the FYP
report (Table 4.10's Actual Result and Status columns), as a CSV you can
paste into Word or Excel.

    python results_table.py
"""
import csv
import xml.etree.ElementTree as ET
from pathlib import Path

HERE = Path(__file__).parent
REPORTS = HERE / "reports"


def main():
    # A results-<device>-rerun.xml replaces that device's earlier result for
    # the same test, and the table says it was a re-run.
    results = {}
    for xml in sorted(REPORTS.glob("results*.xml"), key=lambda p: (p.stem.endswith("-rerun"), p.name)):
        stem = xml.stem.replace("results-", "")
        rerun = stem.endswith("-rerun")
        device = stem.removesuffix("-rerun").replace("-", " ").title()
        for case in ET.parse(xml).getroot().iter("testcase"):
            name = case.get("name", "")
            tc = name.split("_")[1].upper() if name.startswith("test_tc") else name
            if case.find("skipped") is not None:
                status, detail = "Not run", case.find("skipped").get("message", "")
            elif case.find("failure") is not None or case.find("error") is not None:
                node = case.find("failure") if case.find("failure") is not None else case.find("error")
                status, detail = "Fail", (node.get("message") or "").splitlines()[0][:150]
            else:
                status, detail = "Pass", "As expected"
            if rerun:
                first = results.get((tc, device))
                if first and first[2] != "Pass":
                    detail += f" (re-run; first run: {first[2].lower()}, {first[3][:80]})"
            elif (tc, device) in results:
                continue
            results[(tc, device)] = [tc, device, status, detail, f"{float(case.get('time', 0)):.1f}s"]
    rows = sorted(results.values(), key=lambda r: (r[1], r[0]))
    out = REPORTS / "results_table.csv"
    with out.open("w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["Test case", "Device", "Status", "Actual result", "Duration"])
        w.writerows(rows)
    passed = sum(r[2] == "Pass" for r in rows)
    print(f"{passed}/{len(rows)} passed. Table written to {out}")
    for device in sorted({r[1] for r in rows}):
        mine = [r for r in rows if r[1] == device]
        print(f"  {device}: {sum(r[2] == 'Pass' for r in mine)}/{len(mine)}")


if __name__ == "__main__":
    main()
