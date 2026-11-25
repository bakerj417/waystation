"""Regenerates all station data from the inputs pinned in data/sources.lock.json.

Usage: python3 -I tools/etl/run.py <sources-root>      e.g. ~/ws-sources
Steps run in order and stop at the first failure (check_positions is a gate: CMaNGOS must agree with pfQuest).
"""
import json
import subprocess
import sys
from pathlib import Path

ETL = Path(__file__).resolve().parent
LOCK = ETL.parents[1] / "data" / "sources.lock.json"


def steps(root: Path) -> list[list[str]]:
    lock = json.loads(LOCK.read_text(encoding="utf-8"))
    wago = root / "wago" / lock["wago"]["build"]
    dump = root / "classic-db" / Path(lock["classicDb"]["file"]).name
    return [
        ["fetch_sources.py", str(root)],
        ["extract_wago.py", str(wago)],
        ["extract_cmangos.py", str(dump)],
        ["extract_pfquest.py", str(root / "pfquest")],
        ["check_positions.py"],
        ["extract_npc_services.py"],
        ["normalize.py"],
        ["build_sites.py"],
        ["generate_lua.py"],
    ]


def main(argv: list[str]) -> int:
    if not argv:
        print(__doc__)
        return 2
    for script, *args in steps(Path(argv[0]).expanduser().resolve()):
        print(f"== {script}")
        result = subprocess.run([sys.executable, "-I", str(ETL / script), *args])
        if result.returncode != 0:
            print(f"{script} failed with exit code {result.returncode}")
            return result.returncode
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
