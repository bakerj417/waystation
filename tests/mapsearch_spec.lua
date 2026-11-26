local FakeWow = require("helpers.fake_wow")

---@param overrides table?
local function boot(overrides)
  local state = FakeWow.install(overrides)
  local ns = FakeWow.loadAddon()
  FakeWow.fire(state, "ADDON_LOADED", "Waystation")
  FakeWow.fire(state, "PLAYER_LOGIN")
  return state, ns
end

---@param state table
---@param variable string
local function control(state, variable)
  for _, c in ipairs(state.settings.controls) do
    if c.setting.variable == variable then return c end
  end
  return nil
end

describe("the world-map search button", function()
  it("sits in the configured corner of the map canvas and moves or hides from settings", function()
    local _, ns = boot()
    local Button = ns.UI.MapSearchButton
    local canvas = _G.WorldMapFrame.ScrollContainer
    assert.are.same({ "BOTTOMRIGHT", canvas, "BOTTOMRIGHT", -12, 12 }, Button.button.point)
    Button.setCorner("TOPLEFT")
    assert.are.same({ "TOPLEFT", canvas, "TOPLEFT", 12, -12 }, Button.button.point)
    assert.are.equal("TOPLEFT", _G.WaystationDB.profile.mapSearch.corner)
    Button.setCorner("MIDDLE")
    assert.are.equal("TOPLEFT", _G.WaystationDB.profile.mapSearch.corner)
    Button.button.scripts.OnClick(Button.button)
    assert.is_true(ns.UI.MapSearchOverlay.isShown())
    Button.setEnabled(false)
    assert.is_false(Button.button:IsShown())
    assert.is_false(ns.UI.MapSearchOverlay.isShown())
  end)

  it("waits for the world map when it is not loaded yet", function()
    local state, ns = boot({ noWorldMap = true })
    assert.is_nil(ns.UI.MapSearchButton.button)
    _G.WorldMapFrame = _G.UIParent
    FakeWow.fire(state, "ADDON_LOADED", "Blizzard_WorldMap")
    assert.is_truthy(ns.UI.MapSearchButton.button)
  end)

  it("opens a focused spotlight search that lists the closest matches and goes to the first on Enter", function()
    local state, ns = boot()
    local Overlay = ns.UI.MapSearchOverlay
    Overlay.open()
    assert.is_true(Overlay.box:HasFocus())
    assert.are.equal(0, Overlay.rows.used)
    Overlay.box:SetText("anvil")
    assert.is_true(Overlay.rows.used > 0 and Overlay.rows.used <= Overlay.RESULTS)
    assert.is_truthy(Overlay.rows.rows[1].label.text:find("^Anvil"))
    Overlay.box.scripts.OnEnterPressed(Overlay.box)
    assert.is_truthy(state.waypoint)
    assert.is_false(Overlay.isShown())
    Overlay.open()
    assert.are.equal("", Overlay.box:GetText())
    Overlay.box:SetText("zzzz")
    assert.are.equal("No matches", Overlay.rows.rows[1].label.text)
    Overlay.box.scripts.OnEscapePressed(Overlay.box)
    assert.is_false(Overlay.isShown())
  end)
end)

describe("pin quick buttons and options", function()
  it("turns all pins off and on and switches between my professions and all from the panel", function()
    local state, ns = boot()
    ns.UI.Panel.toggle()
    local toggles = ns.UI.Panel.pinToggles
    assert.are.equal("Pins: on", toggles.power.text)
    assert.are.equal("Mine", toggles.scope.text)
    local mine = #state.pins
    toggles.scope.scripts.OnClick(toggles.scope)
    assert.are.equal("All", toggles.scope.text)
    assert.is_true(#state.pins > mine)
    toggles.power.scripts.OnClick(toggles.power)
    assert.are.equal(0, #state.pins)
    assert.are.equal("Pins: off", ns.UI.MapSearchOverlay.pinToggles.power.text)
    assert.is_false(toggles.scope.enabled)
    toggles.power.scripts.OnClick(toggles.power)
    assert.is_true(#state.pins > mine)
  end)

  it("registers a settings page whose sliders size and fade the pins", function()
    local state = boot()
    assert.are.equal("Waystation", state.settings.categories[1].name)
    assert.are.equal(6, #state.settings.controls)
    local size = control(state, "Waystation_PinSize")
    assert.are.equal("slider", size.kind)
    assert.are.equal("20 px", size.options.format(20))
    size.setting.set(20)
    assert.are.equal(20, state.pins[1].icon.width)
    size.setting.set(99)
    assert.are.equal(32, size.setting.get())
    local alpha = control(state, "Waystation_PinAlpha")
    alpha.setting.set(50)
    assert.are.equal(0.5, state.pins[1].icon.alpha)
    alpha.setting.set(0)
    assert.are.equal(20, alpha.setting.get())
    local corner = control(state, "Waystation_MapSearchCorner")
    assert.are.equal(4, #corner.options())
    corner.setting.set("TOPRIGHT")
    assert.are.equal("TOPRIGHT", _G.WaystationDB.profile.mapSearch.corner)
  end)

  it("opens the settings page from /ws options and the quick menu", function()
    local state = boot()
    _G.SlashCmdList.WAYSTATION("options")
    assert.are.equal(77, state.settings.opened)
    state.settings.opened = nil
    _G.SlashCmdList.WAYSTATION("")
    FakeWow.findMenuItem(state.menus[#state.menus], "^Options…$").callback()
    assert.are.equal(77, state.settings.opened)
  end)
end)
