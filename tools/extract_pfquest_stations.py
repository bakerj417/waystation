"""Extract anvil/forge spawn points from a pfQuest checkout into normalized JSON.

Usage:
  python3 -I extract_pfquest_stations.py <pfquest_db_dir> <client_data_sql> <out_json> [areaId ...]

pfquest_db_dir   path to pfQuest/db (contains objects.lua, enUS/objects.lua, enUS/zones.lua)
client_data_sql  path to pfQuest/toolbox/client-data.sql (WorldMapArea_vanilla bounds)
areaId ...       optional AreaTable ids to include in the sample (default: the six capitals)

Inputs are treated as untrusted text: nothing is executed, only regex-parsed.
"""

import json
import math
import re
import sys
from collections import Counter, defaultdict

DEFAULT_SAMPLE_AREAS = [1519, 1537, 1657, 1637, 1638, 1497]
EXACT_KINDS = {"Anvil": "anvil", "Forge": "forge"}
VARIANT_KINDS = {
    "Stone Anvil": "anvil",
    "Foundry Anvil": "anvil",
    "Grimand's Anvil": "anvil",
    "Heated Forge": "forge",
    "Thunder Bluff Forge": "forge",
}
DUPLICATE_RADIUS_YARDS = 3.0

NAME_LINE = re.compile(r'^\s*\[(\d+)\]\s*=\s*"((?:[^"\\]|\\.)*)",?\s*$')
OBJECT_BLOCK = re.compile(r'\n  \[(\d+)\] = \{\n(.*?)\n  \},', re.S)
COORD_ROW = re.compile(r'\{\s*([-\d.]+),\s*([-\d.]+),\s*(\d+),\s*(\d+)\s*\}')
FACTION_FIELD = re.compile(r'\["fac"\]\s*=\s*"([AH]+)"')
WMA_ROW = re.compile(
    r'INSERT INTO `WorldMapArea_vanilla` VALUES \((\d+), (\d+), (\d+), "([^"]*)", '
    r'([-\d.]+), ([-\d.]+), ([-\d.]+), ([-\d.]+)\);'
)


def read_text(path):
    with open(path, encoding="utf-8", errors="replace") as handle:
        return handle.read()


def parse_names(path):
    names = {}
    for line in read_text(path).splitlines():
        match = NAME_LINE.match(line)
        if match:
            names[int(match.group(1))] = match.group(2).replace("\\'", "'")
    return names


def parse_objects(path, wanted_ids):
    objects = {}
    for match in OBJECT_BLOCK.finditer(read_text(path)):
        object_id = int(match.group(1))
        if object_id not in wanted_ids:
            continue
        body = match.group(2)
        faction = FACTION_FIELD.search(body)
        objects[object_id] = {
            "coords": [tuple(row) for row in COORD_ROW.findall(body)],
            "faction": faction.group(1) if faction else None,
        }
    return objects


def parse_world_map_areas(path):
    areas = {}
    for row in WMA_ROW.findall(read_text(path)):
        area_id = int(row[2])
        if area_id == 0:
            continue
        areas[area_id] = {
            "instanceId": int(row[1]),
            "xMin": float(row[4]), "yMin": float(row[5]),
            "xMax": float(row[6]), "yMax": float(row[7]),
        }
    return areas


def zone_percent_to_world(px, py, bounds):
    """Inverse of pfQuest extractor: px=100-(y-yMin)/((yMax-yMin)/100), py=100-(x-xMin)/((xMax-xMin)/100)."""
    world_y = bounds["yMin"] + (100.0 - px) * (bounds["yMax"] - bounds["yMin"]) / 100.0
    world_x = bounds["xMin"] + (100.0 - py) * (bounds["xMax"] - bounds["xMin"]) / 100.0
    return round(world_x, 1), round(world_y, 1)


def classify(name):
    if name in EXACT_KINDS:
        return EXACT_KINDS[name], "exact-name"
    if name in VARIANT_KINDS:
        return VARIANT_KINDS[name], "variant-name-needs-verification"
    return None, None


def build_records(names, objects, zone_names, areas, issues):
    records = []
    for object_id, obj in sorted(objects.items()):
        kind, confidence = classify(names[object_id])
        if not obj["coords"]:
            issues["objectsWithoutCoords"].append(object_id)
        for px, py, area_id, respawn in obj["coords"]:
            area_id = int(area_id)
            bounds = areas.get(area_id)
            world = zone_percent_to_world(float(px), float(py), bounds) if bounds else (None, None)
            if not bounds:
                issues["areasWithoutWorldBounds"].add(area_id)
            records.append({
                "id": f"pfq-go{object_id}-a{area_id}-{px}-{py}",
                "kind": kind,
                "name": names[object_id],
                "classification": confidence,
                "source": {"dataset": "pfQuest", "objectId": object_id, "license": "MIT"},
                "areaId": area_id,
                "zoneName": zone_names.get(area_id),
                "zoneX": float(px), "zoneY": float(py),
                "instanceId": bounds["instanceId"] if bounds else None,
                "worldX": world[0], "worldY": world[1],
                "faction": obj["faction"],
                "respawnSeconds": int(respawn),
            })
    return records


def find_duplicates(records):
    clusters = []
    by_kind_instance = defaultdict(list)
    for record in records:
        if record["worldX"] is not None:
            by_kind_instance[(record["kind"], record["instanceId"])].append(record)
    for group in by_kind_instance.values():
        for i, left in enumerate(group):
            for right in group[i + 1:]:
                gap = math.hypot(left["worldX"] - right["worldX"], left["worldY"] - right["worldY"])
                if gap <= DUPLICATE_RADIUS_YARDS:
                    same_object = left["source"]["objectId"] == right["source"]["objectId"]
                    reason = "same-spawn-in-overlapping-maps" if same_object else "distinct-objects-co-located"
                    clusters.append({"a": left["id"], "b": right["id"], "yards": round(gap, 2), "reason": reason})
    return clusters


def count_unique_points(records):
    seen = {(r["kind"], r["instanceId"], round(r["worldX"]), round(r["worldY"])) for r in records if r["worldX"] is not None}
    return len(seen)


def summarize(records, issues, sample_areas):
    sample = [r for r in records if r["areaId"] in sample_areas]
    return {
        "generatedFrom": "shagu/pfQuest db/objects.lua + toolbox/client-data.sql (WorldMapArea_vanilla)",
        "attribution": "Spawn data from pfQuest by Shagu (MIT); pfQuest vanilla data is built from VMaNGOS (GPL-2.0) and client DBC data.",
        "coordinateNotes": "zoneX/zoneY are percent of the Classic WorldMapArea; worldX/worldY are instance world yards. Forever uiMapIDs are NOT assumed; resolve at runtime via C_Map.GetMapPosFromWorldPos.",
        "counts": {
            "spawnsByKind": dict(Counter(r["kind"] for r in records)),
            "spawnsByClassification": dict(Counter(r["classification"] for r in records)),
            "spawnsByFaction": dict(Counter(r["faction"] or "none" for r in records)),
            "distinctAreas": len({r["areaId"] for r in records}),
            "sampleSpawnsByZone": dict(Counter(r["zoneName"] for r in sample)),
        },
        "uniqueWorldPoints": count_unique_points(records),
        "qualityIssues": {
            "objectsWithoutCoords": sorted(issues["objectsWithoutCoords"]),
            "areasWithoutWorldBounds": sorted(issues["areasWithoutWorldBounds"]),
            "nearDuplicatePairsWithin3yd": find_duplicates(records),
        },
        "stations": sample,
    }


def main(argv):
    if len(argv) < 4:
        print(__doc__)
        return 2
    db_dir, sql_path, out_path = argv[1], argv[2], argv[3]
    sample_areas = [int(a) for a in argv[4:]] or DEFAULT_SAMPLE_AREAS
    all_names = parse_names(f"{db_dir}/enUS/objects.lua")
    station_names = {oid: n for oid, n in all_names.items() if classify(n)[0]}
    objects = parse_objects(f"{db_dir}/objects.lua", set(station_names))
    zone_names = parse_names(f"{db_dir}/enUS/zones.lua")
    areas = parse_world_map_areas(sql_path)
    issues = {"objectsWithoutCoords": [], "areasWithoutWorldBounds": set()}
    records = build_records(station_names, objects, zone_names, areas, issues)
    result = summarize(records, issues, set(sample_areas))
    with open(out_path, "w", encoding="utf-8") as handle:
        json.dump(result, handle, indent=2, ensure_ascii=False)
    print(json.dumps(result["counts"], indent=2))
    print(f"issues: {len(result['qualityIssues']['objectsWithoutCoords'])} without coords, "
          f"{len(result['qualityIssues']['areasWithoutWorldBounds'])} areas without bounds, "
          f"{len(result['qualityIssues']['nearDuplicatePairsWithin3yd'])} near-duplicate pairs, "
          f"{result['uniqueWorldPoints']} unique world points")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
