local Domain = require("helpers.domain")
local FakeWow = require("helpers.fake_wow")

describe("PinRules", function()
  local ns = Domain.load()
  local order = { anvil = 1, forge = 2 }
  local site = { kinds = { forge = true, anvil = true, ["trainer:164"] = true, ["vendor:164"] = true } }

  it("orders stations before services and respects switched-off needs", function()
    local settings = { byKind = { ["vendor:164"] = false }, onlyRelevant = false }
    assert.are.same({ "anvil", "forge", "trainer:164" }, ns.PinRules.visibleNeeds(site, settings, {}, order))
  end)

  it("hides irrelevant needs when only relevant is on, and everything when disabled", function()
    local settings = { byKind = {}, onlyRelevant = true }
    assert.are.same({ "forge" }, ns.PinRules.visibleNeeds(site, settings, { forge = true }, order))
    settings.enabled = false
    assert.are.same({}, ns.PinRules.visibleNeeds(site, settings, { forge = true }, order))
  end)

  it("shows stations from the continent map and services only near their zone", function()
    assert.are.equal("continent", ns.PinRules.zoomLevel({ "trainer:164", "anvil" }))
    assert.are.equal("parent", ns.PinRules.zoomLevel({ "trainer:164" }))
    assert.is_true(ns.PinRules.isService("vendor:165"))
    assert.is_false(ns.PinRules.isService("anvil"))
  end)
end)

describe("map pins in the fake client", function()
  local function boot()
    local state = FakeWow.install()
    FakeWow.loadAddon()
    FakeWow.fire(state, "ADDON_LOADED", "Waystation")
    FakeWow.fire(state, "PLAYER_LOGIN")
    return state
  end

  it("pins only relevant, allowed sites at login with HBD-swapped coordinates", function()
    local state = boot()
    assert.is_true(#state.pins > 20)
    local hostileCampPins = 0
    for _, pin in ipairs(state.pins) do
      assert.is_true(pin.icon.site.access ~= "instance")
      if pin.icon.site.access == "hostile-camp" then hostileCampPins = hostileCampPins + 1 end
      assert.are.equal(pin.icon.site.wy, pin.x)
      assert.are.equal(pin.icon.site.wx, pin.y)
      for _, need in ipairs(pin.icon.needs) do
        assert.is_truthy(need == "forge" or need == "anvil" or need:find(":186$") or need:find(":202$")
          or need == "anarchistsWorkbench" or need == "blackAnvil" or need == "blackForge" or need == "moltenFoundry")
      end
    end
    assert.is_true(hostileCampPins > 0)
  end)

  it("hides a kind with /ws pins forge off, survives in settings, and turns all pins off and on", function()
    local state = boot()
    local before = #state.pins
    _G.SlashCmdList.WAYSTATION("pins forge off")
    assert.is_false(_G.WaystationDB.profile.pins.byKind.forge)
    for _, pin in ipairs(state.pins) do
      for _, need in ipairs(pin.icon.needs) do assert.are_not.equal("forge", need) end
    end
    _G.SlashCmdList.WAYSTATION("pins off")
    assert.are.equal(0, #state.pins)
    _G.SlashCmdList.WAYSTATION("pins on")
    _G.SlashCmdList.WAYSTATION("pins forge on")
    assert.are.equal(before, #state.pins)
    _G.SlashCmdList.WAYSTATION("pins relevant off")
    assert.is_true(#state.pins > before)
  end)

  it("offers pin checkboxes in the quick menu and a click on a pin sets a waypoint", function()
    local state = boot()
    _G.SlashCmdList.WAYSTATION("")
    local menu = state.menus[#state.menus]
    assert.is_truthy(FakeWow.findMenuItem(menu, "^Show map pins$"))
    local forge = FakeWow.findMenuItem(FakeWow.findMenuItem(menu, "^Stations$"), "^Forge$")
    assert.are.equal("checkbox", forge.kind)
    forge.callback()
    assert.is_false(_G.WaystationDB.profile.pins.byKind.forge)
    local pin = state.pins[1].icon
    pin.scripts.OnClick(pin)
    assert.is_truthy(state.waypoint)
  end)
end)
