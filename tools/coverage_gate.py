"""Fails when luacov's line coverage for the included files is below the threshold.

Usage: python3 -I tools/coverage_gate.py luacov.report.out [--min 90]
Reads the "Summary" table at the end of the luacov report.
"""
import re
import sys
from pathlib import Path

ROW = re.compile(r"^(\S+\.lua)\s+(\d+)\s+(\d+)\s+([\d.]+)%$")
TOTAL = re.compile(r"^Total\s+(\d+)\s+(\d+)\s+([\d.]+)%$")


def parse(report: str) -> tuple[list[tuple[str, float]], float | None]:
    summary = report.split("Summary", 1)[-1]
    rows, total = [], None
    for line in summary.splitlines():
        line = line.strip()
        if match := ROW.match(line):
            rows.append((match.group(1), float(match.group(4))))
        elif match := TOTAL.match(line):
            total = float(match.group(3))
    return rows, total


def main(argv: list[str]) -> int:
    if not argv:
        print(__doc__)
        return 2
    minimum = float(argv[argv.index("--min") + 1]) if "--min" in argv else 90.0
    rows, total = parse(Path(argv[0]).read_text(encoding="utf-8"))
    for name, percent in rows:
        print(f"  {percent:6.2f}%  {name}")
    if total is None:
        print("coverage_gate: no Total line in the report")
        return 1
    print(f"coverage_gate: total {total:.2f}% (minimum {minimum:.0f}%)")
    return 0 if total >= minimum else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
