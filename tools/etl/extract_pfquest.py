"""Extracts station-like object spawns and zone bounds from a pfQuest checkout (cross-check only).

Usage: python3 -I tools/etl/extract_pfquest.py <pfquest-checkout>   (needs data/raw/cmangos.json)
pfQuest stores zone percentages; the inverse of its extractor gives instance world yards:
  wy = yMin + (100 - px)(yMax - yMin)/100,  wx = xMin + (100 - py)(xMax - xMin)/100
with bounds from WorldMapArea_vanilla in toolbox/client-data.sql. Files are regex-parsed, never run.
Output: data/raw/pfquest.json {spawns: [...], zones: [...]}
"""
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from common import CURATED, RAW, read_json, write_json  # noqa: E402

NAME_LINE = re.compile(r'^\s*\[(\d+)\]\s*=\s*"((?:[^"\\]|\\.)*)",?\s*$')
OBJECT_BLOCK = re.compile(r"\n  \[(\d+)\] = \{\n(.*?)\n  \},", re.S)
TRIGGER_BLOCK = re.compile(r'\n  \[(\d+)\] = \{\n    \["coords"\] = \{\n      \[1\] = \{ ([-\d.]+), ([-\d.]+), (\d+) \},')
COORD_ROW = re.compile(r"\{\s*([-\d.]+),\s*([-\d.]+),\s*(\d+),\s*(\d+)\s*\}")
WMA_ROW = re.compile(
    r"INSERT INTO `WorldMapArea_vanilla` VALUES \((\d+), (\d+), (\d+), \"([^\"]*)\", "
    r"([-\d.]+), ([-\d.]+), ([-\d.]+), ([-\d.]+)\);"
)


def parse_names(path: Path) -> dict[int, str]:
    names = {}
    for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
        match = NAME_LINE.match(line)
        if match:
            names[int(match.group(1))] = match.group(2).replace("\\'", "'")
    return names


def parse_object_coords(path: Path, wanted: set[int]) -> dict[int, list[tuple[float, float, int]]]:
    coords: dict[int, list[tuple[float, float, int]]] = {}
    for match in OBJECT_BLOCK.finditer(path.read_text(encoding="utf-8", errors="replace")):
        object_id = int(match.group(1))
        if object_id in wanted:
            coords[object_id] = [(float(px), float(py), int(area)) for px, py, area, _ in COORD_ROW.findall(match.group(2))]
    return coords


def parse_zones(sql: Path, zone_names: dict[int, str]) -> list[dict]:
    zones = []
    for row in WMA_ROW.findall(sql.read_text(encoding="utf-8", errors="replace")):
        area_id = int(row[2])
        if area_id == 0:
            continue
        zones.append({
            "areaId": area_id, "instanceId": int(row[1]), "name": zone_names.get(area_id, row[3]),
            "xMin": float(row[4]), "yMin": float(row[5]), "xMax": float(row[6]), "yMax": float(row[7]),
        })
    return zones


def parse_area_triggers(path: Path, zone_by_area: dict[int, dict]) -> dict[str, list[float]]:
    triggers: dict[str, list[float]] = {}
    for trigger_id, px, py, area_id in TRIGGER_BLOCK.findall(path.read_text(encoding="utf-8", errors="replace")):
        zone = zone_by_area.get(int(area_id))
        if zone is not None:
            wx, wy = zone_percent_to_world(float(px), float(py), zone)
            triggers[trigger_id] = [zone["instanceId"], wx, wy]
    return triggers


def zone_percent_to_world(px: float, py: float, zone: dict) -> tuple[float, float]:
    wy = zone["yMin"] + (100.0 - px) * (zone["yMax"] - zone["yMin"]) / 100.0
    wx = zone["xMin"] + (100.0 - py) * (zone["xMax"] - zone["xMin"]) / 100.0
    return round(wx, 1), round(wy, 1)


def world_to_zone_percent(wx: float, wy: float, zone: dict) -> tuple[float, float]:
    """pfQuest extractor's forward formula, used by the round-trip test."""
    px = 100.0 - (wy - zone["yMin"]) / ((zone["yMax"] - zone["yMin"]) / 100.0)
    py = 100.0 - (wx - zone["xMin"]) / ((zone["xMax"] - zone["xMin"]) / 100.0)
    return px, py


def wanted_objects(names: dict[int, str], cmangos: dict, kinds: list[dict]) -> set[int]:
    labels = {kind["label"] for kind in kinds if kind["routed"]}
    entries = {station["entry"] for station in cmangos["stations"]}
    return entries | {oid for oid, name in names.items() if name in labels}


def extract(checkout: Path, cmangos: dict, kinds: list[dict]) -> dict:
    db = checkout / "db"
    names = parse_names(db / "enUS" / "objects.lua")
    zones = parse_zones(checkout / "toolbox" / "client-data.sql", parse_names(db / "enUS" / "zones.lua"))
    zone_by_area = {zone["areaId"]: zone for zone in zones}
    spawns = []
    for object_id, rows in sorted(parse_object_coords(db / "objects.lua", wanted_objects(names, cmangos, kinds)).items()):
        for px, py, area_id in rows:
            zone = zone_by_area.get(area_id)
            if zone is None:
                continue
            wx, wy = zone_percent_to_world(px, py, zone)
            spawns.append({"entry": object_id, "name": names.get(object_id, ""), "areaId": area_id,
                           "instanceId": zone["instanceId"], "x": wx, "y": wy})
    return {"spawns": spawns, "zones": zones, "areaTriggers": parse_area_triggers(db / "areatrigger.lua", zone_by_area)}


def main(argv: list[str]) -> int:
    if not argv:
        print(__doc__)
        return 2
    kinds = read_json(CURATED / "kinds.json")["kinds"]
    result = extract(Path(argv[0]), read_json(RAW / "cmangos.json"), kinds)
    write_json(RAW / "pfquest.json", result)
    print(f"  {len(result['spawns'])} pfQuest spawns, {len(result['zones'])} zones")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
