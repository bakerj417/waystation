local FakeWow = require("helpers.fake_wow")

---@param overrides table?
local function boot(overrides)
  local state = FakeWow.install(overrides)
  local ns = FakeWow.loadAddon()
  FakeWow.fire(state, "ADDON_LOADED", "Waystation")
  FakeWow.fire(state, "PLAYER_LOGIN")
  return state, ns
end

---@param list table WSPanelRowList
---@param pattern string
---@return table? row
local function findRow(list, pattern)
  for i = 1, list.used do
    local row = list.rows[i]
    if FakeWow.plain(row.label.text):find(pattern) then return row end
  end
  return nil
end

local function printedMatching(state, pattern)
  for _, line in ipairs(state.printed) do
    if line:find(pattern) then return line end
  end
  return nil
end

describe("the panel", function()
  it("opens on right-click and toggles with /ws panel", function()
    local _, ns = boot()
    assert.is_false(ns.UI.Panel.isShown())
    ns.UI.MinimapButton.click(nil, "RightButton")
    assert.is_true(ns.UI.Panel.isShown())
    _G.SlashCmdList.WAYSTATION("panel")
    assert.is_false(ns.UI.Panel.isShown())
    _G.Waystation_OnCompartmentClick("Waystation", "RightButton")
    assert.is_true(ns.UI.Panel.isShown())
  end)

  it("opens from the quick menu's Find… with the search box focused", function()
    local state, ns = boot()
    _G.SlashCmdList.WAYSTATION("")
    local find
    for _, child in ipairs(state.menus[#state.menus].children) do
      if child.text == "Find…" then find = child end
    end
    find.callback()
    assert.is_true(ns.UI.Panel.isShown())
    assert.is_true(ns.UI.PanelSearch.box:HasFocus())
    find.callback()
    assert.is_true(ns.UI.Panel.isShown())
  end)

  it("keeps left-click on the quick menu and never treats 'panel' as a station alias", function()
    local state, ns = boot()
    ns.UI.MinimapButton.click(nil, "LeftButton")
    assert.are.equal(1, #state.menus)
    assert.is_nil(ns.UI.Panel.frame)
    assert.are.same({}, ns.Kinds.acceptedAliases({ "Panel" }))
  end)

  it("shows quick buttons under a header per profession and navigates on click", function()
    local state, ns = boot()
    ns.UI.Panel.toggle()
    local rows = ns.UI.PanelQuickButtons.rows
    local mining, engineering = findRow(rows, "^Mining$"), findRow(rows, "^Engineering$")
    assert.is_false(mining.enabled)
    assert.is_truthy(engineering)
    assert.is_truthy(findRow(rows, "^%d+ yd  ·  Mining Trainer"))
    local forge = findRow(rows, "^%d+ yd  ·  Forge — ")
    assert.is_true(forge.enabled)
    assert.is_truthy(forge.icon.texture)
    forge.button.scripts.OnClick(forge.button)
    assert.are.equal(1453, state.waypoint.uiMapID)
    assert.is_truthy(printedMatching(state, "Forge — Stormwind City"))
    assert.is_true(ns.UI.Panel.frame.height > ns.UI.Panel.HEADER_HEIGHT + ns.UI.Panel.FOOTER_HEIGHT)
  end)

  it("leaves out needs with no known or allowed place", function()
    local _, ns = boot()
    ns.UI.Panel.toggle()
    local rows = ns.UI.PanelQuickButtons.rows
    assert.is_nil(findRow(rows, "^Anarchist's Workbench"))
    assert.is_nil(findRow(rows, "^Black Forge"))
    for i = 1, rows.used do
      local row = rows.rows[i]
      assert.is_true(row.enabled or row.label.text == "Mining" or row.label.text == "Engineering")
    end
  end)

  it("shows one line when the faction settings exclude every site", function()
    local state, ns = boot()
    local nearest = ns.Finder.nearest
    ns.Finder.nearest = function() return { sameInstance = false, reason = "none-allowed" } end
    ns.UI.Panel.toggle()
    _G.SlashCmdList.WAYSTATION("")
    ns.Finder.nearest = nearest
    local rows = ns.UI.PanelQuickButtons.rows
    assert.are.equal(1, rows.used)
    assert.are.equal("Nothing known for your professions yet", rows.rows[1].label.text)
    assert.is_nil(FakeWow.topMenuItem(state.menus[#state.menus], "^Mining$"))
    assert.is_truthy(FakeWow.topMenuItem(state.menus[#state.menus], "^Nothing known for your professions yet$"))
  end)

  it("caps the quick buttons", function()
    local _, ns = boot()
    ns.UI.PanelQuickButtons.MAX_BUTTONS = 2
    ns.UI.Panel.toggle()
    local buttons = 0
    local rows = ns.UI.PanelQuickButtons.rows
    for i = 1, rows.used do
      if rows.rows[i].icon.shown then buttons = buttons + 1 end
    end
    assert.are.equal(2, buttons)
    assert.is_nil(findRow(rows, "^Engineering$"))
  end)

  it("lists live search results and navigates to the first on Enter", function()
    local state, ns = boot()
    ns.UI.Panel.toggle()
    local box, rows = ns.UI.PanelSearch.box, ns.UI.PanelSearch.rows
    assert.are.equal(0, rows.used)
    box:SetText("booty")
    assert.is_true(rows.used > 0 and rows.used <= ns.UI.PanelSearch.RESULTS)
    assert.is_truthy(findRow(rows, "^%d+ yd  ·  .*Booty Bay"))
    assert.is_truthy(findRow(ns.UI.PanelQuickButtons.rows, "  ·  Forge — "))
    box.scripts.OnEnterPressed(box)
    assert.is_truthy(state.waypoint)
    assert.is_truthy(printedMatching(state, "Booty Bay"))
    box:SetText("zzzz")
    assert.is_truthy(findRow(rows, "^No matches$"))
    box:SetText("")
    assert.are.equal(0, rows.used)
  end)

  it("navigates from a clicked search result", function()
    local state, ns = boot()
    ns.UI.Panel.toggle()
    ns.UI.PanelSearch.box:SetText("anvil stormwind")
    local row = findRow(ns.UI.PanelSearch.rows, "^%d+ yd  ·  Anvil — Stormwind City")
    row.button.scripts.OnClick(row.button)
    assert.are.equal(1453, state.waypoint.uiMapID)
  end)

  it("shows one line when the position is unavailable", function()
    local _, ns = boot()
    ns.PlayerContext.snapshot = function() return nil end
    ns.UI.Panel.toggle()
    local rows = ns.UI.PanelQuickButtons.rows
    assert.are.equal(1, rows.used)
    assert.are.equal("Position unavailable here", rows.rows[1].label.text)
  end)

  it("refreshes on zone changes only while shown", function()
    local state, ns = boot()
    ns.UI.Panel.toggle()
    local refreshes = 0
    local render = ns.UI.PanelQuickButtons.render
    ns.UI.PanelQuickButtons.render = function(...)
      refreshes = refreshes + 1
      return render(...)
    end
    FakeWow.fire(state, "ZONE_CHANGED_NEW_AREA")
    FakeWow.fire(state, "SKILL_LINES_CHANGED")
    assert.are.equal(2, refreshes)
    ns.UI.Panel.toggle()
    FakeWow.fire(state, "ZONE_CHANGED")
    assert.are.equal(2, refreshes)
  end)

  it("saves the dragged position and restores it, and Clear removes the waypoint", function()
    local state, ns = boot()
    ns.UI.Panel.toggle()
    local frame = ns.UI.Panel.frame
    assert.are.same({ "TOPLEFT", _G.UIParent, "CENTER", -130, 150 }, frame.point)
    frame.left, frame.top = 40, 700
    frame.scripts.OnDragStop(frame)
    assert.are.same({ relativePoint = "BOTTOMLEFT", x = 40, y = 700 }, _G.WaystationDB.profile.panel)
    assert.are.same({ "TOPLEFT", _G.UIParent, "BOTTOMLEFT", 40, 700 }, frame.point)
    _G.SlashCmdList.WAYSTATION("forge")
    assert.is_truthy(state.waypoint)
    local clear = ns.UI.Panel.clearButton
    clear.scripts.OnClick(clear)
    assert.is_nil(state.waypoint)
  end)
end)
