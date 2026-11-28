local FakeWow = require("helpers.fake_wow")

---@param overrides table?
local function boot(overrides)
  local state = FakeWow.install(overrides)
  local ns = FakeWow.loadAddon()
  FakeWow.fire(state, "ADDON_LOADED", "Waystation")
  FakeWow.fire(state, "PLAYER_LOGIN")
  return state, ns
end

local function printedMatching(state, pattern)
  for _, line in ipairs(state.printed) do
    if line:find(pattern) then return line end
  end
  return nil
end

describe("the whole addon in a fake client", function()
  it("loads every TOC file and prints a healthy status line at login", function()
    local state = boot()
    assert.is_truthy(printedMatching(state, "Waystation dev — build 1%.60%.1%.71139 — health OK"))
    assert.are.equal(1, _G.WaystationDB.schema)
    assert.are.equal("ok", _G.WaystationDB.health.ok and "ok" or "failed")
  end)

  it("opens the quick menu from /ws with groups for each profession, leaving out needs with nowhere to go", function()
    local state = boot()
    _G.SlashCmdList.WAYSTATION("")
    local menu = state.menus[#state.menus]
    assert.is_truthy(FakeWow.findMenuItem(menu, "^Mining$"))
    assert.is_truthy(FakeWow.findMenuItem(menu, "^Engineering$"))
    assert.is_truthy(FakeWow.findMenuItem(menu, "^%d+ yd  ·  Forge — Stormwind City"))
    assert.is_truthy(FakeWow.findMenuItem(menu, "  ·  Mining Trainer"))
    assert.is_nil(FakeWow.topMenuItem(menu, "Anarchist's Workbench"))
    assert.is_nil(FakeWow.topMenuItem(menu, "Black Forge"))
    assert.is_truthy(FakeWow.findMenuItem(menu, "^All stations$"))
  end)

  it("sets a native waypoint from a menu row when TomTom is absent", function()
    local state = boot()
    _G.SlashCmdList.WAYSTATION("")
    local row = FakeWow.findMenuItem(state.menus[#state.menus], "  ·  Anvil — Stormwind City")
    row.callback()
    assert.are.equal(1453, state.waypoint.uiMapID)
    assert.is_true(state.superTracked)
    assert.is_truthy(printedMatching(state, "Anvil — Stormwind City.*yd %(map pin%)"))
  end)

  it("uses TomTom when it is loaded", function()
    local added = {}
    _G.TomTom = {
      AddWaypoint = function(_, m, x, y, opts) added[#added + 1] = { m, x, y, opts } return { m, x, y } end,
      RemoveWaypoint = function() end,
    }
    local state = boot({ loaded = { TomTom = true } })
    _G.SlashCmdList.WAYSTATION("forge")
    _G.TomTom = nil
    assert.are.equal(1, #added)
    assert.are.equal("Waystation", added[1][4].from)
    assert.is_false(added[1][4].persistent)
    assert.is_nil(state.waypoint)
    assert.is_truthy(printedMatching(state, "%(TomTom%)"))
  end)

  it("answers /ws find, /ws debug nearest, /ws status and unknown words", function()
    local state = boot()
    _G.SlashCmdList.WAYSTATION("find booty")
    assert.is_truthy(printedMatching(state, "Results for 'booty'"))
    assert.is_truthy(printedMatching(state, "Booty Bay"))
    _G.SlashCmdList.WAYSTATION("debug nearest anvil")
    assert.is_truthy(printedMatching(state, "nearest anvil: Stormwind City"))
    _G.SlashCmdList.WAYSTATION("check")
    _G.SlashCmdList.WAYSTATION("status")
    _G.SlashCmdList.WAYSTATION("teleporter")
    assert.is_truthy(printedMatching(state, "unknown command or station 'teleporter'"))
  end)

  it("never offers an Alliance site to a Horde player in Orgrimmar", function()
    local state = boot({ faction = "Horde", position = { 1916, -4830, 1 },
      professions = { { index = 1, name = "Blacksmithing", skillLine = 164 } } })
    _G.SlashCmdList.WAYSTATION("anvil")
    local line = printedMatching(state, "^.*Anvil")
    assert.is_truthy(line and line:find("Orgrimmar"))
  end)

  it("opens the menu from the addon compartment and shows only general rows without professions", function()
    local state = boot({ professions = {} })
    _G.Waystation_OnCompartmentClick("Waystation", "LeftButton")
    local menu = state.menus[#state.menus]
    assert.is_nil(FakeWow.findMenuItem(menu, "Trainer — "))
    assert.is_truthy(FakeWow.findMenuItem(menu, "^Find…$"))
    assert.is_truthy(FakeWow.findMenuItem(menu, "^Clear waypoint$"))
  end)
end)
