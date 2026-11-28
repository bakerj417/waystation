"""Derives profession trainers and supplies vendors from CMaNGOS creatures and wago reagents.

Usage: python3 -I tools/etl/extract_npc_services.py   (reads data/raw/cmangos.json, data/raw/wago.json)
- Trainer: NpcFlags has UNIT_NPC_FLAG_TRAINER, TrainerType 2 (tradeskills); subtype = the profession skill
  line most of its taught spells require (npc_trainer.reqskill).
- Supplies vendor: NpcFlags has UNIT_NPC_FLAG_VENDOR and it sells >= 3 distinct reagents used by a skill
  line's recipes; one record per qualifying skill line.
- Tool vendor: a vendor selling a profession tool from wago "tools"; serviceType "tool", subtype = item ID.
- Reagent vendor: a vendor selling an item some recipe consumes; serviceType "reagent", subtype = item ID.
Fails (exit 1) when a required profession ends up with no trainer at all.
Output: data/raw/services.json
"""
import sys
from collections import Counter, defaultdict
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from common import PROFESSION_SKILL_LINES, RAW, TRAINER_REQUIRED_SKILL_LINES, read_json, write_json  # noqa: E402
from faction import faction_of_template  # noqa: E402

NPC_FLAG_VENDOR = 0x4
NPC_FLAG_TRAINER = 0x10
TRAINER_TYPE_TRADESKILLS = 2
MIN_REAGENTS = 3


def trainer_skill_line(creature: dict) -> int | None:
    if not creature["npcFlags"] & NPC_FLAG_TRAINER or creature["trainerType"] != TRAINER_TYPE_TRADESKILLS:
        return None
    skills = Counter({int(k): v for k, v in creature["trainerSkills"].items() if int(k) in PROFESSION_SKILL_LINES})
    return skills.most_common(1)[0][0] if skills else None


def vendor_skill_lines(creature: dict, reagents: dict[int, set[int]]) -> list[int]:
    if not creature["npcFlags"] & NPC_FLAG_VENDOR:
        return []
    sold = set(creature["vendorItems"])
    return [sl for sl in PROFESSION_SKILL_LINES if len(sold & reagents.get(sl, set())) >= MIN_REAGENTS]


def tool_items(creature: dict, tools: set[int]) -> list[int]:
    if not creature["npcFlags"] & NPC_FLAG_VENDOR:
        return []
    return sorted(set(creature["vendorItems"]) & tools)


def derive(cmangos: dict, wago: dict) -> list[dict]:
    reagents = {int(k): set(v) for k, v in wago["reagents"].items()}
    tools = {int(k) for k in wago.get("tools", {})}
    reagent_ids = {int(k) for k in wago.get("reagentItems", {})}
    roles: dict[str, list[tuple[str, int]]] = {}
    for entry, creature in cmangos["creatures"].items():
        found = [("vendor", sl) for sl in vendor_skill_lines(creature, reagents)]
        found += [("tool", item) for item in tool_items(creature, tools)]
        found += [("reagent", item) for item in tool_items(creature, reagent_ids)]
        trainer = trainer_skill_line(creature)
        if trainer is not None:
            found.append(("trainer", trainer))
        if found:
            roles[entry] = found
    services = []
    for spawn in cmangos["creatureSpawns"]:
        entry = str(spawn["entry"])
        creature = cmangos["creatures"][entry]
        for service_type, skill_line in roles.get(entry, []):
            services.append({
                "serviceType": service_type, "subtype": skill_line, "npcEntry": int(entry),
                "name": creature["name"], "subName": creature["subName"], "instanceId": spawn["map"],
                "x": spawn["x"], "y": spawn["y"],
                "faction": faction_of_template(wago["factionTemplates"].get(str(creature["faction"]))),
            })
    return services


def report(services: list[dict]) -> dict[str, dict[str, Counter]]:
    table: dict[str, dict[str, Counter]] = defaultdict(lambda: defaultdict(Counter))
    for s in services:
        table[str(s["subtype"])][s["serviceType"]][s["faction"]] += 1
    return table


def main(argv: list[str]) -> int:
    services = derive(read_json(RAW / "cmangos.json"), read_json(RAW / "wago.json"))
    write_json(RAW / "services.json", services)
    table = report(services)
    missing = [sl for sl in TRAINER_REQUIRED_SKILL_LINES if not table[str(sl)]["trainer"]]
    for sl in PROFESSION_SKILL_LINES:
        row = table[str(sl)]
        print(f"  {sl}: trainers {dict(row['trainer'])}, vendors {dict(row['vendor'])}")
    tool_spawns = Counter(s["subtype"] for s in services if s["serviceType"] == "tool")
    print(f"  tools sold: {len(tool_spawns)} items, {sum(tool_spawns.values())} vendor spawns")
    reagent_spawns = Counter(s["subtype"] for s in services if s["serviceType"] == "reagent")
    print(f"  reagents sold: {len(reagent_spawns)} items, {sum(reagent_spawns.values())} vendor spawns")
    if missing:
        print(f"  FAIL: no trainer found for skill lines {missing}")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
