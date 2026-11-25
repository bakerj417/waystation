local FakeWow = require("helpers.fake_wow")

local function printed(state, pattern)
  for _, line in ipairs(state.printed) do
    if line:find(pattern) then return line end
  end
  return nil
end

---@param withAzNav boolean
local function boot(withAzNav)
  local routes = {}
  local state = FakeWow.install({ loaded = { AzNav = withAzNav } })
  FakeWow.loadAddon()
  if withAzNav then
    _G.SLASH_AZNAV1 = "/an"
    _G.SlashCmdList.AZNAV = function(input) routes[#routes + 1] = input end
  end
  FakeWow.fire(state, "ADDON_LOADED", "Waystation")
  FakeWow.fire(state, "PLAYER_LOGIN")
  return state, routes
end

describe("cross-continent handoff", function()
  after_each(function()
    _G.SLASH_AZNAV1 = nil
  end)

  it("routes through AzNav and sets the forge waypoint on arrival", function()
    local state, routes = boot(true)
    state.position[3] = 1
    _G.SlashCmdList.WAYSTATION("debug crossinstance forge")
    assert.are.same({ "to Stormwind" }, routes)
    assert.is_nil(state.waypoint)
    assert.is_truthy(printed(state, "Routing via AzNav to Stormwind"))

    FakeWow.fire(state, "ZONE_CHANGED_NEW_AREA")
    assert.is_nil(state.waypoint)
    state.position[1], state.position[2], state.position[3] = -8420, 620, 0
    FakeWow.fire(state, "ZONE_CHANGED_NEW_AREA")
    assert.is_truthy(state.waypoint)
    assert.is_truthy(printed(state, "^.*Forge — Stormwind City"))
  end)

  it("sets the waypoint at once and prints the /an hint without AzNav", function()
    local state, routes = boot(false)
    _G.SlashCmdList.WAYSTATION("debug crossinstance forge")
    assert.are.same({}, routes)
    assert.is_truthy(state.waypoint)
    assert.is_truthy(printed(state, "travel to Stormwind"))
    assert.is_truthy(printed(state, "/an to Stormwind"))
  end)

  it("respects the aznavHandoff setting", function()
    local state, routes = boot(true)
    _G.WaystationDB.profile.aznavHandoff = false
    _G.SlashCmdList.WAYSTATION("debug crossinstance anvil")
    assert.are.same({}, routes)
    assert.is_truthy(state.waypoint)
  end)

  it("hands a shift-clicked pin to AzNav", function()
    local state, routes = boot(true)
    local pin = state.pins[1].icon
    _G.IsShiftKeyDown = function() return true end
    pin.scripts.OnClick(pin)
    _G.IsShiftKeyDown = function() return false end
    assert.are.equal(1, #routes)
    assert.is_truthy(routes[1]:find("^to "))
  end)
end)
