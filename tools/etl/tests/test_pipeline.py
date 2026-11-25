import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import build_sites  # noqa: E402
from check_positions import check  # noqa: E402
from faction import faction_of_template  # noqa: E402
from generate_lua import sites_lua, stations_lua, used_kinds  # noqa: E402
from normalize import dedupe  # noqa: E402

KINDS = [
    {"id": "anvil", "spellFocusObjectIds": [1], "label": "Anvil", "icon": "i", "aliases": ["anvil"], "routed": True},
    {"id": "loom", "spellFocusObjectIds": [2], "label": "Loom", "icon": "i", "aliases": ["loom"], "routed": True},
    {"id": "cookingFire", "spellFocusObjectIds": [4], "label": "Cooking Fire", "icon": "i", "aliases": [], "routed": False},
]


def station(sid: str, x: float, y: float, kind: str = "anvil", access: str = "world", instance: int = 0) -> dict:
    return {"id": sid, "focusId": kind, "instanceId": instance, "wx": x, "wy": y, "access": access,
            "confidence": "verified-focus", "singleSource": False, "sources": ["cmangos-classic-db"]}


class DedupeTest(unittest.TestCase):
    def test_merges_same_kind_within_one_yard_and_is_idempotent(self):
        records = [station("a", 0, 0), station("b", 0.5, 0.5), station("c", 0.5, 0.5, "loom"), station("d", 5, 0)]
        once = dedupe([dict(r) for r in records])
        self.assertEqual([r["id"] for r in once], ["a", "c", "d"])
        self.assertEqual([r["id"] for r in dedupe([dict(r) for r in once])], ["a", "c", "d"])


class PositionCheckTest(unittest.TestCase):
    def test_flags_a_fifty_yard_mismatch(self):
        cmangos = {"stations": [{"guid": 1, "entry": 7, "name": "Anvil", "focusObjectId": 1, "map": 0, "x": 100.0, "y": 0.0},
                                {"guid": 2, "entry": 8, "name": "Anvil", "focusObjectId": 1, "map": 0, "x": 0.0, "y": 0.0}]}
        pfquest = {"spawns": [{"entry": 7, "instanceId": 0, "x": 150.0, "y": 0.0},
                              {"entry": 8, "instanceId": 0, "x": 0.5, "y": 0.0}]}
        report = check(cmangos, pfquest)
        self.assertEqual(report["outliersOver10yd"], 1)
        self.assertEqual(report["outliers"][0]["yards"], 50.0)
        self.assertFalse(report["pass"])


class SitesTest(unittest.TestCase):
    def test_cluster_links_points_within_fifteen_yards_only(self):
        points = [station("a", 0, 0), station("b", 14, 0), station("c", 28, 0), station("d", 60, 0)]
        groups = build_sites.cluster(points)
        self.assertEqual([[p["id"] for p in g] for g in groups], [["a", "b", "c"], ["d"]])

    def test_faction_majority(self):
        grid = build_sites.Grid(60.0)
        for i, faction in enumerate(["H"] * 6 + ["A"] * 2):
            grid.add(0, i, 0, faction)
        self.assertEqual(build_sites.site_faction((0, 0, 0), grid, False), "H")
        grid.add(0, 1, 1, "A")
        self.assertEqual(build_sites.site_faction((0, 0, 0), grid, False), "C")
        self.assertIsNone(build_sites.site_faction((0, 0, 0), grid, True))

    def test_faction_template_classification(self):
        self.assertEqual(faction_of_template([2, 2, 4]), "A")
        self.assertEqual(faction_of_template([4, 4, 2]), "H")
        self.assertEqual(faction_of_template([0, 0, 0]), "N")
        self.assertEqual(faction_of_template([8, 0, 1]), "X")

    def test_instance_station_moves_to_its_entrance(self):
        entrances = {230: (0, -7179.0, -921.0)}
        placed = build_sites.place([station("brd", 1, 2, access="instance", instance=230), station("x", 0, 0, access="instance", instance=999)], entrances)
        self.assertEqual(len(placed), 1)
        self.assertEqual((placed[0]["instanceId"], placed[0]["wx"], placed[0]["dungeonMapId"], placed[0]["access"]), (0, -7179.0, 230, "instance"))


class GenerateTest(unittest.TestCase):
    def test_kinds_only_include_recipe_used_routed_focus(self):
        wago = {"requirements": {"164": {"1": 10}, "185": {"4": 3}}}
        self.assertEqual([k["id"] for k in used_kinds(KINDS, wago)], ["anvil"])

    def test_output_is_byte_stable(self):
        sites = [{"name": 'Stormwind "City"', "faction": "A", "access": "friendly-town", "areaId": 1519,
                  "instanceId": 0, "wx": -8423.0, "wy": 620.25}]
        stations = [dict(station("b", 0, 0), siteId=1, singleSource=True), dict(station("a", 0, 0), siteId=1)]
        first = sites_lua(sites, "") + stations_lua(stations, {"anvil": 1})
        second = sites_lua(list(sites), "") + stations_lua(list(reversed(stations)), {"anvil": 1})
        self.assertEqual(first, second)
        self.assertIn('"Stormwind \\"City\\"","A","friendly-town",1519,0,-8423,620.2,', first)
        self.assertIn("1,1,0,\n1,1,1,", first)


if __name__ == "__main__":
    unittest.main()
