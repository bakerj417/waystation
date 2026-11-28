local FakeWow = require("helpers.fake_wow")

local function boot()
  local state = FakeWow.install()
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

describe("result lines", function()
  it("lead with the distance and say name, vendor and zone by default", function()
    local _, ns = boot()
    local ResultText = ns.UI.ResultText
    local site = { name = "Darkshire - Barkeep Hann", npcNames = { anvil = "Smith" } }
    assert.are.equal("41 yd  ·  Anvil (Smith) — Darkshire", FakeWow.plain(ResultText.line("anvil", site, 41)))
    assert.are.equal("other continent  ·  Anvil (Smith) — Darkshire", FakeWow.plain(ResultText.line("anvil", site, nil)))
    assert.are.equal("Darkshire - Barkeep Hann", ResultText.describe(nil, site))
  end)

  it("put the vendor price after the distance for items, with the bundle size when sold in bundles", function()
    local _, ns = boot()
    local ResultText = ns.UI.ResultText
    local site = { name = "Darkshire - Barkeep Hann", npcNames = { ["reagent:4536"] = "Barkeep Hann", ["tool:5956"] = "Smith" } }
    assert.are.equal("41 yd  ·  25c for 5  ·  Shiny Red Apple (Barkeep Hann) — Darkshire",
      FakeWow.plain(ResultText.line("reagent:4536", site, 41)))
    assert.are.equal("9 yd  ·  18c  ·  Blacksmith Hammer (Smith) — Darkshire", FakeWow.plain(ResultText.line("tool:5956", site, 9)))
  end)

  it("write money as gold, silver and copper", function()
    local _, ns = boot()
    local plain = function(copper) return FakeWow.plain(ns.Money.text(copper)) end
    assert.are.equal("0c", plain(0))
    assert.are.equal("50s", plain(5000))
    assert.are.equal("1g 2s 3c", plain(10203))
    assert.are.equal("1g 5c", plain(10005))
  end)

  it("follow the order and detail settings and refresh the open panel and map search", function()
    local state, ns = boot()
    local ResultText = ns.UI.ResultText
    local site = { name = "Darkshire - Barkeep Hann", npcNames = {} }
    ns.UI.Panel.toggle()
    ns.UI.PanelSearch.box:SetText("anvil stormwind")
    ns.UI.MapSearchOverlay.open()
    ns.UI.MapSearchOverlay.box:SetText("anvil")
    control(state, "Waystation_Detail").setting.set("full")
    assert.are.equal("7 yd  ·  Anvil — Darkshire - Barkeep Hann", FakeWow.plain(ResultText.line("anvil", site, 7)))
    control(state, "Waystation_Detail").setting.set("name")
    assert.are.equal("7 yd  ·  Anvil", FakeWow.plain(ResultText.line("anvil", site, 7)))
    assert.are.equal("Anvil", FakeWow.plain(ns.UI.PanelSearch.rows.rows[1].label.text):match("Anvil$"))
    control(state, "Waystation_DistanceFirst").setting.set(false)
    assert.are.equal("Anvil  ·  7 yd", FakeWow.plain(ResultText.line("anvil", site, 7)))
    local row = ns.UI.MapSearchResults.rows[1]
    assert.are.equal("Anvil", FakeWow.plain(row.title.text))
    assert.is_truthy(FakeWow.plain(row.detail.text):find("^%d+ yd$"))
  end)

  it("restyle result rows with the chosen font and size, and back", function()
    local state, ns = boot()
    ns.UI.Panel.toggle()
    ns.UI.PanelSearch.box:SetText("anvil")
    control(state, "Waystation_Font").setting.set("arial")
    control(state, "Waystation_TextSize").setting.set("large")
    local label = ns.UI.PanelSearch.rows.rows[1].label
    assert.are.same({ "Fonts\\ARIALN.TTF", 14, "" }, label.font)
    assert.are.equal(5, #control(state, "Waystation_Font").options())
    control(state, "Waystation_Font").setting.set("default")
    control(state, "Waystation_TextSize").setting.set("small")
    assert.are.same({ "Fonts\\FRIZQT__.TTF", 10, "" }, label.font)
  end)
end)
