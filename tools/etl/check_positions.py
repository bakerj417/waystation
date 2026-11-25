"""Cross-checks CMaNGOS spawn positions against pfQuest's (inverse-transformed) positions.

Usage: python3 -I tools/etl/check_positions.py      (reads data/raw/cmangos.json, data/raw/pfquest.json)
For every CMaNGOS station spawn on a world instance whose entry pfQuest also has, the nearest pfQuest
spawn of the same entry is paired. Reports the distance distribution and every pair over 10 yd.
Exit code 1 when the median gap exceeds 5 yd or more than 10 % of pairs exceed 10 yd.
Output: data/validation/position_check.json
"""
import statistics
import sys
from collections import defaultdict
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from common import RAW, VALIDATION, WORLD_INSTANCES, distance, read_json, write_json  # noqa: E402

OUTLIER_YARDS = 10.0
MAX_MEDIAN_YARDS = 5.0
MAX_OUTLIER_SHARE = 0.10


def pair_spawns(cmangos_stations: list[dict], pfquest_spawns: list[dict]) -> list[dict]:
    by_entry: dict[tuple[int, int], list[dict]] = defaultdict(list)
    for spawn in pfquest_spawns:
        by_entry[(spawn["entry"], spawn["instanceId"])].append(spawn)
    pairs = []
    for station in cmangos_stations:
        if station["map"] not in WORLD_INSTANCES:
            continue
        candidates = by_entry.get((station["entry"], station["map"]))
        if not candidates:
            continue
        best = min(candidates, key=lambda c: distance(station["x"], station["y"], c["x"], c["y"]))
        pairs.append({
            "guid": station["guid"], "entry": station["entry"], "name": station["name"], "map": station["map"],
            "cmangos": [station["x"], station["y"]], "pfquest": [best["x"], best["y"]],
            "yards": round(distance(station["x"], station["y"], best["x"], best["y"]), 2),
        })
    return pairs


def summarize(pairs: list[dict]) -> dict:
    gaps = sorted(pair["yards"] for pair in pairs)
    outliers = [pair for pair in pairs if pair["yards"] > OUTLIER_YARDS]
    median = statistics.median(gaps) if gaps else 0.0
    share = len(outliers) / len(pairs) if pairs else 0.0
    return {
        "pairs": len(pairs),
        "medianYards": round(median, 2),
        "p90Yards": round(gaps[int(len(gaps) * 0.9)] if gaps else 0.0, 2),
        "maxYards": round(gaps[-1] if gaps else 0.0, 2),
        "outliersOver10yd": len(outliers),
        "outlierShare": round(share, 4),
        "pass": median <= MAX_MEDIAN_YARDS and share <= MAX_OUTLIER_SHARE,
        "outliers": sorted(outliers, key=lambda p: -p["yards"]),
    }


def check(cmangos: dict, pfquest: dict, focus_object_ids: set[int] | None = None) -> dict:
    stations = [s for s in cmangos["stations"] if focus_object_ids is None or s["focusObjectId"] in focus_object_ids]
    return summarize(pair_spawns(stations, pfquest["spawns"]))


def main(argv: list[str]) -> int:
    report = check(read_json(RAW / "cmangos.json"), read_json(RAW / "pfquest.json"))
    write_json(VALIDATION / "position_check.json", report)
    print(f"  {report['pairs']} pairs, median {report['medianYards']} yd, p90 {report['p90Yards']} yd, "
          f"{report['outliersOver10yd']} over 10 yd -> {'PASS' if report['pass'] else 'FAIL'}")
    return 0 if report["pass"] else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
