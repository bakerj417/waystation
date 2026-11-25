"""Extracts spell-focus stations, NPC services and dungeon entrances from CMaNGOS classic-db (PRIMARY).

Usage: python3 -I tools/etl/extract_cmangos.py <ClassicDB.sql.gz>   (needs data/raw/wago.json)
Constants verified in cmangos/mangos-classic (see tools/etl/README.md):
  gameobject_template.type 8 = GAMEOBJECT_TYPE_SPELL_FOCUS, data0 = spellFocus.focusId
  creature_template.NpcFlags 0x4 = UNIT_NPC_FLAG_VENDOR, 0x10 = UNIT_NPC_FLAG_TRAINER
Output: data/raw/cmangos.json
"""
import sys
from collections import Counter, defaultdict
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from common import RAW, Grid, read_json, write_json  # noqa: E402
from sqldump import iter_rows  # noqa: E402

SPELL_FOCUS_TYPE = 8
NPC_FLAG_VENDOR = 0x4
NPC_FLAG_TRAINER = 0x10
NEIGHBOUR_RADIUS = 60.0
TABLES = {
    "gameobject_template", "gameobject", "creature_template", "creature",
    "npc_trainer", "npc_trainer_template", "npc_vendor", "npc_vendor_template", "areatrigger_teleport",
}


def used_focus_ids(wago: dict) -> set[int]:
    return {int(focus) for counts in wago["requirements"].values() for focus in counts}


def load(dump: Path) -> dict[str, list[tuple]]:
    tables: dict[str, list[tuple]] = defaultdict(list)
    for table, row in iter_rows(dump, TABLES):
        tables[table].append(row)
    return tables


def stations(tables: dict[str, list[tuple]], focus_ids: set[int]) -> list[dict]:
    templates = {
        row[0]: (row[3], row[8])
        for row in tables["gameobject_template"]
        if row[1] == SPELL_FOCUS_TYPE and row[8] in focus_ids
    }
    return [
        {"guid": row[0], "entry": row[1], "name": templates[row[1]][0], "focusObjectId": templates[row[1]][1],
         "map": row[2], "x": round(row[4], 1), "y": round(row[5], 1)}
        for row in tables["gameobject"]
        if row[1] in templates
    ]


def non_station_entries(tables: dict[str, list[tuple]], focus_ids: set[int]) -> list[int]:
    """Game objects that are not usable stations (decorative, or a focus no recipe needs)."""
    return sorted(
        row[0] for row in tables["gameobject_template"]
        if not (row[1] == SPELL_FOCUS_TYPE and row[8] in focus_ids)
    )


def skills_taught(tables: dict[str, list[tuple]]) -> tuple[dict[int, Counter], dict[int, Counter]]:
    by_template: dict[int, Counter] = defaultdict(Counter)
    for row in tables["npc_trainer_template"]:
        if row[3]:
            by_template[row[0]][row[3]] += 1
    direct: dict[int, Counter] = defaultdict(Counter)
    for row in tables["npc_trainer"]:
        if row[3]:
            direct[row[0]][row[3]] += 1
    return by_template, direct


def items_sold(tables: dict[str, list[tuple]]) -> tuple[dict[int, set], dict[int, set]]:
    by_template: dict[int, set] = defaultdict(set)
    for row in tables["npc_vendor_template"]:
        by_template[row[0]].add(row[1])
    direct: dict[int, set] = defaultdict(set)
    for row in tables["npc_vendor"]:
        direct[row[0]].add(row[1])
    return by_template, direct


def creature_records(tables: dict[str, list[tuple]], station_list: list[dict]) -> tuple[dict, list[dict]]:
    templates = {row[0]: row for row in tables["creature_template"]}
    near_station = Grid(NEIGHBOUR_RADIUS)
    for s in station_list:
        near_station.add(s["map"], s["x"], s["y"], True)
    taught_template, taught_direct = skills_taught(tables)
    sold_template, sold_direct = items_sold(tables)

    kept: dict[str, dict] = {}
    spawns: list[dict] = []
    for row in tables["creature"]:
        template = templates.get(row[1])
        if template is None:
            continue
        flags = template[16] or 0
        is_service = bool(flags & (NPC_FLAG_VENDOR | NPC_FLAG_TRAINER))
        if not is_service and not near_station.near(row[2], row[4], row[5], NEIGHBOUR_RADIUS):
            continue
        entry = row[1]
        if str(entry) not in kept:
            skills = taught_direct.get(entry, Counter()) + taught_template.get(template[75] or 0, Counter())
            items = sold_direct.get(entry, set()) | sold_template.get(template[76] or 0, set())
            kept[str(entry)] = {
                "name": template[1], "subName": template[2] or "", "faction": template[9],
                "npcFlags": flags, "trainerType": template[71], "civilian": template[84],
                "trainerSkills": dict(skills), "vendorItems": sorted(items),
            }
        spawns.append({"entry": entry, "map": row[2], "x": round(row[4], 1), "y": round(row[5], 1)})
    return kept, spawns


def dungeon_triggers(tables: dict[str, list[tuple]]) -> list[dict]:
    return [{"id": row[0], "name": row[1], "targetMap": row[6]} for row in tables["areatrigger_teleport"]]


def main(argv: list[str]) -> int:
    if not argv:
        print(__doc__)
        return 2
    tables = load(Path(argv[0]))
    focus_ids = used_focus_ids(read_json(RAW / "wago.json"))
    station_list = stations(tables, focus_ids)
    creatures, spawns = creature_records(tables, station_list)
    write_json(RAW / "cmangos.json", {
        "stations": station_list, "creatures": creatures, "creatureSpawns": spawns,
        "dungeonTriggers": dungeon_triggers(tables), "nonStationEntries": non_station_entries(tables, focus_ids),
    })
    print(f"  {len(station_list)} station spawns, {len(creatures)} creature templates, {len(spawns)} creature spawns")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
