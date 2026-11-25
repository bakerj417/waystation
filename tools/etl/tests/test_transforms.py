import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from extract_pfquest import parse_object_coords, world_to_zone_percent, zone_percent_to_world  # noqa: E402
from sqldump import parse_values  # noqa: E402

ELWYNN = {"xMin": -10237.5, "xMax": -8164.58, "yMin": -1514.58, "yMax": 1535.42, "instanceId": 0}


class InverseTransformTest(unittest.TestCase):
    def test_round_trip_within_point_zero_five_percent(self):
        for wx, wy in [(-9459.2, 42.1), (-8800.0, -1200.0), (-10100.3, 1400.9)]:
            px, py = world_to_zone_percent(wx, wy, ELWYNN)
            back_x, back_y = zone_percent_to_world(px, py, ELWYNN)
            span_x = ELWYNN["xMax"] - ELWYNN["xMin"]
            span_y = ELWYNN["yMax"] - ELWYNN["yMin"]
            self.assertLess(abs(back_x - wx) / span_x, 0.0005)
            self.assertLess(abs(back_y - wy) / span_y, 0.0005)

    def test_corners_map_to_zone_bounds(self):
        self.assertEqual(zone_percent_to_world(100.0, 100.0, ELWYNN), (ELWYNN["xMin"], round(ELWYNN["yMin"], 1)))
        self.assertEqual(zone_percent_to_world(0.0, 0.0, ELWYNN), (round(ELWYNN["xMax"], 1), round(ELWYNN["yMax"], 1)))


class ParsingNeverExecutesTest(unittest.TestCase):
    def test_lua_with_os_execute_text_is_parsed_as_data(self):
        text = ('pfDB["objects"]["data"] = {\n  [1] = {\n    ["coords"] = {\n'
                '      [1] = { 42.5, 61.0, 12, 300 },\n    },\n    ["note"] = os.execute("rm -rf /"),\n  },\n')
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "objects.lua"
            path.write_text(text)
            self.assertEqual(parse_object_coords(path, {1}), {1: [(42.5, 61.0, 12)]})

    def test_sql_strings_with_quotes_and_semicolons_stay_values(self):
        line = "INSERT INTO `t` VALUES (1,'it\\'s; DROP TABLE x;',NULL,-2.5),(2,'',3,4);"
        rows = list(parse_values(line, line.index(" VALUES ") + 8))
        self.assertEqual(rows, [(1, "it's; DROP TABLE x;", None, -2.5), (2, "", 3, 4)])


if __name__ == "__main__":
    unittest.main()
