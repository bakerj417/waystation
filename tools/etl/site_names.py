"""Gives every site a zone and a readable name.

Zone: the smallest pfQuest WorldMapArea rectangle containing the centre (cities beat their surrounding
zone). Dungeon-entrance sites are named after the dungeon. When a zone has several sites, the name gets
a hint: the site's trainer or vendor ("Therum Deepforge"), else the nearest one within 60 yd
("near Innkeeper Grosk"), else the zone map coordinates ("42, 65").
"""
import sys
from collections import Counter
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from common import Grid  # noqa: E402

HINT_RADIUS = 60.0


def zone_of(instance: int, wx: float, wy: float, zones: list[dict]) -> dict | None:
    containing = [
        z for z in zones
        if z["instanceId"] == instance
        and min(z["xMin"], z["xMax"]) <= wx <= max(z["xMin"], z["xMax"])
        and min(z["yMin"], z["yMax"]) <= wy <= max(z["yMin"], z["yMax"])
    ]
    return min(containing, key=lambda z: abs((z["xMax"] - z["xMin"]) * (z["yMax"] - z["yMin"])), default=None)


def map_coordinates(wx: float, wy: float, zone: dict) -> tuple[int, int]:
    px = 100.0 - (wy - zone["yMin"]) / ((zone["yMax"] - zone["yMin"]) / 100.0)
    py = 100.0 - (wx - zone["xMin"]) / ((zone["xMax"] - zone["xMin"]) / 100.0)
    return round(px), round(py)


def npc_hint(site: dict, members: list[dict], services: Grid) -> str | None:
    trainers = sorted(p["name"] for p in members if p.get("serviceType") == "trainer")
    vendors = sorted(p["name"] for p in members if p.get("serviceType") == "vendor")
    names = trainers or vendors
    if names:
        return names[0]
    nearby = services.near(site["instanceId"], site["wx"], site["wy"], HINT_RADIUS)
    return f"near {nearby[0][1]}" if nearby else None


def name_sites(sites: list[dict], points: list[dict], zones: list[dict], wago: dict) -> None:
    by_id = {p["id"]: p for p in points}
    services = Grid(HINT_RADIUS)
    for p in points:
        if "serviceType" in p:
            services.add(p["instanceId"], p["wx"], p["wy"], p["name"])
    for site in sites:
        zone = zone_of(site["instanceId"], site["wx"], site["wy"], zones)
        site["zone"] = zone["name"] if zone else wago["maps"][str(site["instanceId"])]["name"]
        site["areaId"] = zone["areaId"] if zone else 0
        site["_zoneRect"] = zone
    per_zone = Counter(s["zone"] for s in sites if s["dungeonMapId"] is None)
    for site in sites:
        zone = site.pop("_zoneRect")
        if site["dungeonMapId"] is not None:
            site["name"] = f"{wago['maps'][str(site['dungeonMapId'])]['name']} (dungeon entrance)"
            continue
        if per_zone[site["zone"]] == 1:
            site["name"] = site["zone"]
            continue
        hint = npc_hint(site, [by_id[m] for m in site["members"]], services)
        if hint is None and zone is not None:
            x, y = map_coordinates(site["wx"], site["wy"], zone)
            hint = f"{x}, {y}"
        site["name"] = f"{site['zone']} - {hint}" if hint else site["zone"]
