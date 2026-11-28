-- Tiny hand-made dataset in the generated format (see tools/etl/generate_lua.py).
-- Player test position in Stormwind: (-8430, 620) on instance 0.
return {
  kinds = {
    { "anvil", "Anvil", "Interface\\Icons\\Trade_BlackSmithing", { "anvil", "smith", "check" }, { 164 } },
    { "forge", "Forge", "Interface\\Icons\\Trade_Mining", { "forge", "smelt" }, { 164, 186 } },
  },
  requirements = { [164] = { "anvil", "forge" }, [186] = { "forge" }, [165] = {}, [129] = {} },
  skillLineNames = { [164] = "Blacksmithing", [165] = "Leatherworking", [186] = "Mining", [129] = "First Aid", [197] = "Tailoring" },
  skillLineIcons = { [164] = 136241, [165] = 136247 },
  tools = { [5956] = { "Blacksmith Hammer", 133057, { 164, 202 }, { "blacksmith hammer" } } },
  reagents = {
    [4536] = { "Shiny Red Apple", 133975, { 185 } },
    [159] = { "Refreshing Spring Water", 132794, { 185 } },
  },
  sites = {
    "Stormwind City - Dwarven District", "A", "friendly-town", 1519, 0, -8423, 620,
    "Elwynn Forest - Goldshire", "A", "friendly-town", 12, 0, -9460, 40,
    "Stranglethorn Vale - Booty Bay", "N", "neutral-town", 33, 0, -14455, 480,
    "Orgrimmar - Valley of Honor", "H", "friendly-town", 1637, 1, 1900, -4800,
    "Orgrimmar - The Drag", "H", "friendly-town", 1637, 1, 1700, -4400,
    "Alterac Valley", false, "instance", 2597, 0, -8431, 621,
    "Stormwind - Ogre camp", false, "hostile-camp", 1519, 0, -8429, 619,
    "Stormwind - Contested shack", false, "contested-outpost", 1519, 0, -8433, 620,
    "Stormwind - Name-only anvil", "A", "friendly-town", 1519, 0, -8430, 621,
  },
  stations = {
    1, 1, 0,  2, 1, 0,  1, 2, 0,  1, 3, 0,  1, 4, 0,  2, 5, 0,  1, 6, 0,  1, 7, 0,  1, 8, 0,  1, 9, 3,
  },
  services = {
    "trainer", 164, 1, "Therum Deepforge",
    "vendor", 164, 1, "Brianna",
    "trainer", 186, 1, "Gelman Stonehand",
    "vendor", 186, 1, "Furen Longbeard",
    "trainer", 165, 2, "Tanner Two",
    "vendor", 165, 2, "Leather Vendor",
    "trainer", 129, 2, "Medic",
    "trainer", 197, 2, "Tailor",
    "tool", 5956, 2, "Goldshire Smith",
    "tool", 5956, 3, "Booty Trader",
    "reagent", 159, 1, "Innkeeper Allison",
    "reagent", 159, 2, "Innkeeper Farley",
    "reagent", 4536, 2, "Innkeeper Farley",
  },
}
