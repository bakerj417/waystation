"""Reads wago.tools DB2 CSV exports for the Forever build.

Output (data/raw/wago.json):
  focusNames            {focusObjectId: name}
  requirements          {skillLine: {focusObjectId: recipeCount}}   recipes needing each spell focus
  reagents              {skillLine: [itemId, ...]}                  items used by that skill line's recipes
  skillLineNames        {skillLine: name}
  skillLineIcons        {skillLine: icon file ID}
  factionTemplates      {templateId: [factionGroup, friendGroup, enemyGroup]}
  maps                  {mapId: {name, instanceType}}
  areaTriggers          {triggerId: [continentId, x, y]}      dungeon entrances join areatrigger_teleport
  taxiNodes             [[continentId, x, y, town]]           flight points, used to name towns
"""
import csv
import sys
from collections import defaultdict
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from common import PROFESSION_SKILL_LINES, RAW, write_json  # noqa: E402


def rows(folder: Path, table: str) -> list[dict[str, str]]:
    with (folder / f"{table}.csv").open(encoding="utf-8", newline="") as handle:
        return list(csv.DictReader(handle))


def spells_by_skill_line(folder: Path) -> dict[int, set[int]]:
    result: dict[int, set[int]] = defaultdict(set)
    for row in rows(folder, "SkillLineAbility"):
        result[int(row["SkillLine"])].add(int(row["Spell"]))
    return result


def focus_by_spell(folder: Path) -> dict[int, int]:
    return {
        int(row["SpellID"]): int(row["RequiresSpellFocus"])
        for row in rows(folder, "SpellCastingRequirements")
        if row["RequiresSpellFocus"] != "0"
    }


def reagents_by_spell(folder: Path) -> dict[int, set[int]]:
    result: dict[int, set[int]] = defaultdict(set)
    for row in rows(folder, "SpellReagents"):
        for slot in range(8):
            item = int(row[f"Reagent_{slot}"])
            if item > 0:
                result[int(row["SpellID"])].add(item)
    return result


def extract(folder: Path) -> dict:
    spells = spells_by_skill_line(folder)
    focus = focus_by_spell(folder)
    reagents = reagents_by_spell(folder)
    requirements: dict[str, dict[str, int]] = {}
    reagent_lists: dict[str, list[int]] = {}
    for skill_line in PROFESSION_SKILL_LINES:
        counts: dict[str, int] = defaultdict(int)
        items: set[int] = set()
        for spell in spells.get(skill_line, set()):
            if spell in focus:
                counts[str(focus[spell])] += 1
            items |= reagents.get(spell, set())
        requirements[str(skill_line)] = dict(sorted(counts.items(), key=lambda kv: int(kv[0])))
        reagent_lists[str(skill_line)] = sorted(items)
    return {
        "focusNames": {row["ID"]: row["Name_lang"] for row in rows(folder, "SpellFocusObject")},
        "requirements": requirements,
        "reagents": reagent_lists,
        "skillLineNames": {
            row["ID"]: row["DisplayName_lang"]
            for row in rows(folder, "SkillLine")
            if int(row["ID"]) in PROFESSION_SKILL_LINES
        },
        "skillLineIcons": {
            row["ID"]: int(row["SpellIconFileID"])
            for row in rows(folder, "SkillLine")
            if int(row["ID"]) in PROFESSION_SKILL_LINES
        },
        "maps": {
            row["ID"]: {"name": row["MapName_lang"], "instanceType": int(row["InstanceType"])}
            for row in rows(folder, "Map")
        },
        "areaTriggers": {
            row["ID"]: [int(row["ContinentID"]), round(float(row["Pos_0"]), 1), round(float(row["Pos_1"]), 1)]
            for row in rows(folder, "AreaTrigger")
        },
        "taxiNodes": [
            [int(row["ContinentID"]), round(float(row["Pos_0"]), 1), round(float(row["Pos_1"]), 1),
             row["Name_lang"].split(",")[0].strip()]
            for row in rows(folder, "TaxiNodes")
            if row["Name_lang"] and not row["Name_lang"].startswith(("Transport", "Quest"))
        ],
        "factionTemplates": {
            row["ID"]: [int(row["FactionGroup"]), int(row["FriendGroup"]), int(row["EnemyGroup"])]
            for row in rows(folder, "FactionTemplate")
        },
    }


def main(argv: list[str]) -> int:
    if not argv:
        print("usage: python3 -I tools/etl/extract_wago.py <wago-csv-folder>")
        return 2
    result = extract(Path(argv[0]))
    write_json(RAW / "wago.json", result)
    for skill_line, counts in result["requirements"].items():
        named = {result["focusNames"].get(k, k): v for k, v in counts.items()}
        print(f"  {skill_line} {result['skillLineNames'].get(skill_line, '?')}: {named or 'no station'}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
