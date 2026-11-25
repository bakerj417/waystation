"""Clusters stations and services into sites and assigns faction, access and a readable name.

Usage: python3 -I tools/etl/build_sites.py
- Dungeon stations are moved to their entrance (areatrigger_teleport target map -> AreaTrigger position).
- Points within 15 yd (single linkage, same instance) form one site.
- Faction from NPCs within 60 yd (FactionTemplate). A side wins when it outnumbers the other 3:1 (captured
  prisoners and visiting flight masters do not flip a town); neutral wins when neutral NPCs outnumber both
  sides 3:1 (Booty Bay); otherwise contested. Only hostile-to-all NPCs -> hostile camp; none -> unknown.
- data/curated/sites.json circles override name/faction/access for sites whose centre lies inside.
Outputs: data/normalized/sites.json (+ siteId on stations/services), data/validation/unassigned_sites.json
"""
import sys
from collections import Counter, defaultdict
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from common import CURATED, NORMALIZED, RAW, VALIDATION, Grid, distance, read_json, write_json  # noqa: E402
from faction import faction_of_template  # noqa: E402
from site_names import name_sites  # noqa: E402

SITE_RADIUS = 15.0
NEIGHBOUR_RADIUS = 60.0
DOMINANCE = 3
ACCESS_BY_FACTION = {"A": "friendly-town", "H": "friendly-town", "N": "neutral-town",
                     "C": "contested-outpost", "X": "hostile-camp", None: "unknown"}


def entrance_by_map(cmangos: dict, wago: dict, pf_triggers: dict) -> dict[int, tuple[int, float, float]]:
    """Forever's AreaTrigger position first, pfQuest's second; nested dungeons follow the outer entrance."""
    positions: dict[int, list] = {}
    for trigger in sorted(cmangos["dungeonTriggers"], key=lambda t: t["id"]):
        position = wago["areaTriggers"].get(str(trigger["id"])) or pf_triggers.get(str(trigger["id"]))
        if position and trigger["targetMap"] not in positions:
            positions[trigger["targetMap"]] = position
    entrances: dict[int, tuple[int, float, float]] = {}
    for dungeon, position in positions.items():
        hops = 0
        while position[0] not in (0, 1) and position[0] in positions and hops < 3:
            position, hops = positions[position[0]], hops + 1
        if position[0] in (0, 1):
            entrances[dungeon] = (position[0], position[1], position[2])
    return entrances


def place(points: list[dict], entrances: dict[int, tuple[int, float, float]]) -> list[dict]:
    placed = []
    for point in points:
        if point.get("access") == "instance":
            entrance = entrances.get(point["instanceId"])
            if entrance is None:
                continue
            point = {**point, "dungeonMapId": point["instanceId"], "instanceId": entrance[0],
                     "wx": entrance[1], "wy": entrance[2]}
        placed.append(point)
    return placed


def cluster(points: list[dict]) -> list[list[dict]]:
    grid = Grid(SITE_RADIUS)
    for index, point in enumerate(points):
        grid.add(point["instanceId"], point["wx"], point["wy"], index)
    parent = list(range(len(points)))

    def root(i: int) -> int:
        while parent[i] != i:
            parent[i] = parent[parent[i]]
            i = parent[i]
        return i

    for index, point in enumerate(points):
        for _, other in grid.near(point["instanceId"], point["wx"], point["wy"], SITE_RADIUS):
            parent[root(other)] = root(index)
    groups: dict[int, list[dict]] = defaultdict(list)
    for index, point in enumerate(points):
        groups[root(index)].append(point)
    return sorted(groups.values(), key=lambda g: min(p["id"] for p in g))


def site_faction(centre: tuple[int, float, float], npc_grid: Grid, dungeon: bool) -> str | None:
    if dungeon:
        return None
    seen = Counter(f for _, f in npc_grid.near(centre[0], centre[1], centre[2], NEIGHBOUR_RADIUS))
    a, h, n = seen["A"], seen["H"], seen["N"]
    if a or h:
        if n >= DOMINANCE * (a + h):
            return "N"
        if a >= DOMINANCE * h:
            return "A"
        if h >= DOMINANCE * a:
            return "H"
        return "C"
    if n:
        return "N"
    return "X" if seen["X"] else None


def npc_faction_grid(cmangos: dict, wago: dict) -> Grid:
    grid = Grid(NEIGHBOUR_RADIUS)
    for spawn in cmangos["creatureSpawns"]:
        creature = cmangos["creatures"][str(spawn["entry"])]
        grid.add(spawn["map"], spawn["x"], spawn["y"],
                 faction_of_template(wago["factionTemplates"].get(str(creature["faction"]))))
    return grid


def apply_overrides(site: dict, overrides: list[dict]) -> None:
    for o in overrides:
        if o["instanceId"] == site["instanceId"] and distance(o["wx"], o["wy"], site["wx"], site["wy"]) <= o["radius"]:
            site.update({k: o[k] for k in ("name", "faction", "access") if k in o})
            site["curated"] = o["id"]
            return


def build(stations: list[dict], services: list[dict], cmangos: dict, wago: dict, pfquest: dict,
          overrides: list[dict]) -> list[dict]:
    zones, pf_triggers = pfquest["zones"], pfquest["areaTriggers"]
    npc_grid = npc_faction_grid(cmangos, wago)
    points = place(stations, entrance_by_map(cmangos, wago, pf_triggers)) + services
    sites = []
    for index, members in enumerate(cluster(points), start=1):
        instance = members[0]["instanceId"]
        wx = round(sum(p["wx"] for p in members) / len(members), 1)
        wy = round(sum(p["wy"] for p in members) / len(members), 1)
        dungeon = next((p["dungeonMapId"] for p in members if "dungeonMapId" in p), None)
        faction = site_faction((instance, wx, wy), npc_grid, dungeon is not None)
        site = {"index": index, "instanceId": instance, "wx": wx, "wy": wy,
                "faction": faction if faction in ("A", "H", "N") else None,
                "access": "instance" if dungeon is not None else ACCESS_BY_FACTION[faction],
                "dungeonMapId": dungeon, "members": sorted(p["id"] for p in members)}
        sites.append(site)
    name_sites(sites, points, zones, wago)
    for site in sites:
        apply_overrides(site, overrides)
    return sites


def main(argv: list[str]) -> int:
    stations = read_json(NORMALIZED / "stations.json")
    services = read_json(NORMALIZED / "services.json")
    overrides = read_json(CURATED / "sites.json")["sites"]
    sites = build(stations, services, read_json(RAW / "cmangos.json"), read_json(RAW / "wago.json"),
                  read_json(RAW / "pfquest.json"), overrides)
    site_of = {member: site["index"] for site in sites for member in site["members"]}
    for record in stations + services:
        record["siteId"] = site_of.get(record["id"])
    write_json(NORMALIZED / "stations.json", stations)
    write_json(NORMALIZED / "services.json", services)
    write_json(NORMALIZED / "sites.json", sites)
    unassigned: dict[str, list[str]] = defaultdict(list)
    for site in sites:
        if site["access"] in ("unknown", "contested-outpost", "hostile-camp"):
            unassigned[site["zone"]].append(f"{site['access']}: {site['name']}")
    write_json(VALIDATION / "unassigned_sites.json", dict(sorted(unassigned.items())))
    print(f"  {len(sites)} sites, access {dict(Counter(s['access'] for s in sites))}")
    print(f"  curation backlog: {sum(len(v) for v in unassigned.values())} sites in {len(unassigned)} zones")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
