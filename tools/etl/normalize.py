"""Joins raw sources into data/normalized/stations.json and services.json.

Usage: python3 -I tools/etl/normalize.py
Stations start from CMaNGOS spawns. confidence: verified-focus (type 8 + recipe focus); singleSource when
pfQuest has no spawn of the same kind within 10 yd. pfQuest spawns of an entry CMaNGOS does not know at all
become name-only. Battlegrounds and unknown maps are dropped; dungeon/raid stations are kept with
access "instance". Same-kind points within 1 yd are merged.
"""
import sys
from collections import Counter
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from common import (BATTLEGROUND_MAPS, CURATED, NORMALIZED, RAW, WORLD_INSTANCES, Grid,  # noqa: E402
                    read_json, write_json)

CROSS_CHECK_YARDS = 10.0
DEDUPE_YARDS = 1.0


def kind_by_focus(kinds: list[dict]) -> dict[int, str]:
    return {focus: k["id"] for k in kinds if k["routed"] for focus in k["spellFocusObjectIds"]}


def kind_by_label(kinds: list[dict]) -> dict[str, str]:
    return {k["label"]: k["id"] for k in kinds if k["routed"]}


def access_for_map(map_id: int, maps: dict) -> str | None:
    if map_id in WORLD_INSTANCES:
        return "world"
    if map_id in BATTLEGROUND_MAPS:
        return None
    info = maps.get(str(map_id))
    return "instance" if info and info["instanceType"] in (1, 2) else None


def dedupe(records: list[dict]) -> list[dict]:
    grid = Grid(10.0)
    kept = []
    for record in records:
        twins = [r for _, r in grid.near(record["instanceId"], record["wx"], record["wy"], DEDUPE_YARDS)
                 if r["focusId"] == record["focusId"]]
        if twins:
            twins[0]["sources"] = sorted(set(twins[0]["sources"]) | set(record["sources"]))
            continue
        grid.add(record["instanceId"], record["wx"], record["wy"], record)
        kept.append(record)
    return kept


def stations(cmangos: dict, pfquest: dict, wago: dict, kinds: list[dict], dropped: Counter) -> list[dict]:
    by_focus = kind_by_focus(kinds)
    pf_grid = Grid(20.0)
    for spawn in pfquest["spawns"]:
        pf_grid.add(spawn["instanceId"], spawn["x"], spawn["y"], spawn["entry"])
    focus_of_entry = {s["entry"]: s["focusObjectId"] for s in cmangos["stations"]}
    records = []
    for s in sorted(cmangos["stations"], key=lambda s: s["guid"]):
        kind = by_focus.get(s["focusObjectId"])
        access = access_for_map(s["map"], wago["maps"])
        if kind is None or access is None:
            if kind is not None:
                dropped[wago["maps"].get(str(s["map"]), {}).get("name", str(s["map"]))] += 1
            continue
        near = [e for _, e in pf_grid.near(s["map"], s["x"], s["y"], CROSS_CHECK_YARDS)
                if by_focus.get(focus_of_entry.get(e, -1)) == kind]
        records.append({
            "id": f"cm:go{s['entry']}:{s['guid']}", "focusId": kind, "instanceId": s["map"],
            "wx": s["x"], "wy": s["y"], "access": access, "confidence": "verified-focus",
            "singleSource": not near, "sources": ["cmangos-classic-db"] + (["pfQuest"] if near else []),
        })
    known = set(cmangos["nonStationEntries"]) | set(focus_of_entry)
    by_label = kind_by_label(kinds)
    for i, spawn in enumerate(pfquest["spawns"]):
        kind = by_label.get(spawn["name"])
        if kind and spawn["entry"] not in known and spawn["instanceId"] in WORLD_INSTANCES:
            records.append({
                "id": f"pfq:go{spawn['entry']}:{i}", "focusId": kind, "instanceId": spawn["instanceId"],
                "wx": spawn["x"], "wy": spawn["y"], "access": "world", "confidence": "name-only",
                "singleSource": True, "sources": ["pfQuest"],
            })
    return dedupe(records)


def services(raw_services: list[dict]) -> list[dict]:
    seen = set()
    result = []
    for s in raw_services:
        if s["instanceId"] not in WORLD_INSTANCES or s["faction"] == "X":
            continue
        key = (s["serviceType"], s["subtype"], s["npcEntry"], round(s["x"]), round(s["y"]))
        if key in seen:
            continue
        seen.add(key)
        result.append({
            "id": f"cm:npc{s['npcEntry']}:{s['serviceType']}{s['subtype']}:{round(s['x'])}:{round(s['y'])}",
            "serviceType": s["serviceType"], "subtype": s["subtype"], "npcEntry": s["npcEntry"],
            "name": s["name"], "subName": s["subName"], "instanceId": s["instanceId"],
            "wx": s["x"], "wy": s["y"], "faction": s["faction"],
        })
    return sorted(result, key=lambda r: r["id"])


def main(argv: list[str]) -> int:
    kinds = read_json(CURATED / "kinds.json")["kinds"]
    dropped: Counter = Counter()
    station_list = stations(read_json(RAW / "cmangos.json"), read_json(RAW / "pfquest.json"),
                            read_json(RAW / "wago.json"), kinds, dropped)
    service_list = services(read_json(RAW / "services.json"))
    write_json(NORMALIZED / "stations.json", station_list)
    write_json(NORMALIZED / "services.json", service_list)
    print(f"  {len(station_list)} stations {dict(Counter(s['focusId'] for s in station_list))}")
    print(f"  confidence {dict(Counter(s['confidence'] for s in station_list))}, "
          f"single-source {sum(s['singleSource'] for s in station_list)}, "
          f"instance {sum(s['access'] == 'instance' for s in station_list)}")
    print(f"  dropped (battleground/unknown map): {dict(dropped)}")
    print(f"  {len(service_list)} services")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
