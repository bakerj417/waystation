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

  it("remembers a dragged spot as an offset from the nearest canvas corner", function()
    local _, ns = boot()
    local Button = ns.UI.MapSearchButton
    local canvas, button = _G.WorldMapFrame.ScrollContainer, Button.button
    canvas.left, canvas.right, canvas.top, canvas.bottom = 100, 1100, 800, 100
    button.left, button.right, button.top, button.bottom = 140, 170, 760, 730
    button.scripts.OnDragStop(button)
    local saved = _G.WaystationDB.profile.mapSearch
    assert.are.same({ "TOPLEFT", 40, -40 }, { saved.corner, saved.x, saved.y })
    assert.are.same({ "TOPLEFT", canvas, "TOPLEFT", 40, -40 }, button.point)
    button.left, button.right, button.top, button.bottom = 1000, 1030, 200, 170
    button.scripts.OnDragStop(button)
    assert.are.same({ "BOTTOMRIGHT", canvas, "BOTTOMRIGHT", -70, 70 }, button.point)
    Button.setCorner("TOPRIGHT")
    assert.are.same({ "TOPRIGHT", canvas, "TOPRIGHT", -12, -12 }, button.point)
    assert.is_nil(saved.x)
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
    local Results = ns.UI.MapSearchResults
    assert.are.equal(0, Results.used)
    assert.is_false(Overlay.divider:IsShown())
    Overlay.box:SetText("anvil")
    assert.is_true(Results.used > 1 and Results.used <= Results.MAX)
    assert.is_true(Overlay.divider:IsShown())
    assert.is_truthy(FakeWow.plain(Results.rows[1].title.text):find("^%d+ yd  ·  Anvil"))
    assert.are.equal("", Results.rows[1].detail.text)
    assert.are.equal(1, Results.selected)
    assert.is_true(Results.rows[1].selection:IsShown())
    Overlay.box.scripts.OnArrowPressed(Overlay.box, "DOWN")
    assert.are.equal(2, Results.selected)
    assert.is_false(Results.rows[1].selection:IsShown())
    Overlay.box.scripts.OnArrowPressed(Overlay.box, "UP")
    Overlay.box.scripts.OnArrowPressed(Overlay.box, "UP")
    assert.are.equal(Results.used, Results.selected)
    local chosen = Results.hits[Results.selected]
    Overlay.box.scripts.OnEnterPressed(Overlay.box)
    for i, h in ipairs(Results.hits) do print('DBG', i, h.site.name, h.site.access, h.distance) end
    print('DBG chosen', chosen.site.name, 'printed', table.concat(state.printed, ' | '))
    assert.is_truthy(state.waypoint)
    assert.is_truthy(state.printed[#state.printed]:find(chosen.site.name, 1, true))
    assert.is_false(Overlay.isShown())
    Overlay.open()
    assert.are.equal("", Overlay.box:GetText())
    Overlay.box:SetText("zzzz")
    assert.is_truthy(Results.rows[1].title.text:find("No matches", 1, true))
    assert.are.equal(0, Results.selected)
    Overlay.box.scripts.OnEscapePressed(Overlay.box)
    assert.is_false(Overlay.isShown())
  end)

  it("names the keys only while typing and closes with the map", function()
    local _, ns = boot()
    local Overlay = ns.UI.MapSearchOverlay
    Overlay.open()
    assert.are.equal(ns.L.MAP_SEARCH_KEYS, Overlay.keys.text)
    Overlay.box:ClearFocus()
    assert.are.equal(ns.L.MAP_SEARCH_UNFOCUSED, Overlay.keys.text)
    Overlay.frame.scripts.OnMouseDown(Overlay.frame)
    assert.is_true(Overlay.box:HasFocus())
    assert.are.equal(ns.L.MAP_SEARCH_KEYS, Overlay.keys.text)
    Overlay.frame.scripts.OnHide(Overlay.frame)
    assert.is_false(Overlay.isShown())
    assert.is_false(Overlay.box:HasFocus())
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
    assert.are.equal(8, #state.settings.controls)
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

  it("chooses between the TomTom arrow and the built-in map pin", function()
    local state = boot()
    local waypoint = control(state, "Waystation_Waypoint")
    assert.are.equal("auto", waypoint.setting.get())
    assert.are.equal(2, #waypoint.options())
    waypoint.setting.set("native")
    assert.are.equal("native", _G.WaystationDB.profile.waypoint.strategy)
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
