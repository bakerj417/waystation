local FakeWow = require("helpers.fake_wow")

local function boot()
  local state = FakeWow.install()
  local ns = FakeWow.loadAddon()
  FakeWow.fire(state, "ADDON_LOADED", "Waystation")
  FakeWow.fire(state, "PLAYER_LOGIN")
  return state, ns
end

---Clicks a page button, or sets a checkbox and clicks it.
---@param widget table
---@param checked boolean?
local function click(widget, checked)
  if checked ~= nil then widget:SetChecked(checked) end
  widget.scripts.OnClick(widget)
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

  it("follow the shown parts and their order from the Search results page, refreshing open searches", function()
    local state, ns = boot()
    local ResultText, rows = ns.UI.ResultText, ns.UI.ResultsPage.partRows
    assert.are.equal("Search results", state.settings.subcategories[1].name)
    local site = { name = "Darkshire - Barkeep Hann", npcNames = {} }
    ns.UI.Panel.toggle()
    ns.UI.PanelSearch.box:SetText("anvil stormwind")
    ns.UI.MapSearchOverlay.open()
    ns.UI.MapSearchOverlay.box:SetText("anvil")
    ResultText.set("place", "full")
    assert.are.equal("7 yd  ·  Anvil — Darkshire - Barkeep Hann", FakeWow.plain(ResultText.line("anvil", site, 7)))
    click(rows.place.check, false)
    assert.are.equal("7 yd  ·  Anvil", FakeWow.plain(ResultText.line("anvil", site, 7)))
    assert.are.equal("Anvil", FakeWow.plain(ns.UI.PanelSearch.rows.rows[1].label.text):match("Anvil$"))
    for _ = 1, 4 do click(rows.distance.down) end
    assert.are.equal("Anvil  ·  7 yd", FakeWow.plain(ResultText.line("anvil", site, 7)))
    assert.is_false(rows.distance.down.enabled)
    assert.is_false(rows.price.up.enabled)
    local row = ns.UI.MapSearchResults.rows[1]
    assert.are.equal("Anvil", FakeWow.plain(row.title.text))
    assert.is_truthy(FakeWow.plain(row.detail.text):find("^%d+ yd$"))
    click(rows.name.down)
    assert.are.equal("Anvil  ·  7 yd", FakeWow.plain(ResultText.line("anvil", site, 7)))
    ResultText.resetOrder()
    assert.is_true(rows.place.check.checked)
    assert.are.equal("7 yd  ·  Anvil — Darkshire - Barkeep Hann", FakeWow.plain(ResultText.line("anvil", site, 7)))
  end)

  it("show a live preview that changes with the settings", function()
    local _, ns = boot()
    local Preview, ResultText = ns.UI.ResultsPreview, ns.UI.ResultText
    local map, panel = Preview.boxes[#Preview.boxes - 1], Preview.boxes[#Preview.boxes]
    assert.are.equal("397 yd  ·  18c  ·  Blacksmith Hammer (Neal Allen) — Menethil Harbor", FakeWow.plain(panel.rows[2].title.text))
    assert.are.equal("869 yd  ·  25c for 5  ·  Shiny Red Apple (Barkeep Kelly) — Southshore", FakeWow.plain(map.rows[3].title.text))
    ResultText.move("distance", 9)
    ResultText.setShown("price", false)
    assert.are.equal("Blacksmith Hammer (Neal Allen) — Menethil Harbor  ·  397 yd", FakeWow.plain(panel.rows[2].title.text))
    assert.are.equal("Blacksmith Hammer (Neal Allen) — Menethil Harbor", FakeWow.plain(map.rows[2].title.text))
    assert.are.equal("397 yd", FakeWow.plain(map.rows[2].detail.text))
    ResultText.move("vendor", -2)
    assert.are.equal("Neal Allen  ·  Blacksmith Hammer — Menethil Harbor  ·  397 yd", FakeWow.plain(panel.rows[2].title.text))
  end)

  it("restyle result rows and the preview with the chosen font and size, and back", function()
    local _, ns = boot()
    local ResultText = ns.UI.ResultText
    ns.UI.Panel.toggle()
    ns.UI.PanelSearch.box:SetText("anvil")
    ResultText.set("font", "arial")
    ResultText.set("size", "large")
    local label = ns.UI.PanelSearch.rows.rows[1].label
    assert.are.same({ "Fonts\\ARIALN.TTF", 14, "" }, label.font)
    assert.are.equal("Fonts\\ARIALN.TTF", ns.UI.ResultsPreview.boxes[1].rows[1].title.font[1])
    assert.are.equal("Arial Narrow", ns.UI.ResultsPage.steppers[2].value.text)
    ResultText.set("font", "default")
    ResultText.set("size", "small")
    assert.are.same({ "Fonts\\FRIZQT__.TTF", 10, "" }, label.font)
  end)

  it("render a typed template, dropping bracketed text whose part is empty", function()
    local _, ns = boot()
    local T = ns.ResultTemplate
    local values = { distance = "45 yd", name = "Anvil", place = "Ironforge" }
    assert.are.equal("45 yd || Anvil @ Ironforge", T.render("{distance} | {name}[ ({vendor})] @ {place}", values))
    assert.are.equal("Anvil {nmae}", T.render("{name} {nmae}", values))
    assert.are.equal("{distance}[  ·  {price}]  ·  {name}[ ({vendor})][ — {place}]", T.fromLayout(nil, nil))
    assert.are.equal("[{price}  ·  ]{name}  ·  {distance}", T.fromLayout({ "price", "name", "distance" }, { vendor = true, place = true }))
    assert.is_true(T.distanceLast("{name} - {distance}"))
    assert.is_false(T.distanceLast("{distance} {name}"))
    assert.are.equal("{name}", T.withoutTrailingDistance("{name} - {distance}"))
    assert.are.equal("{name}", T.withoutTrailingDistance("{name}[ ~{distance}]"))
  end)

  it("switch to advanced mode, start from the current parts and preview what is typed", function()
    local _, ns = boot()
    local Editor, ResultText, Page = ns.UI.ResultsTemplateEditor, ns.UI.ResultText, ns.UI.ResultsPage
    local panel = ns.UI.ResultsPreview.boxes[#ns.UI.ResultsPreview.boxes]
    local map = ns.UI.ResultsPreview.boxes[#ns.UI.ResultsPreview.boxes - 1]
    ResultText.setShown("price", false)
    assert.is_false(Editor.group.shown)
    click(Editor.toggle, true)
    assert.is_true(Editor.group.shown)
    assert.is_false(Page.partRows.name.label.shown)
    assert.are.equal("{distance}  ·  {name}[ ({vendor})][ — {place}]", Editor.box:GetText())
    Editor.box.text = "{name} by {vendor} in {place}, {price}: {distance}"
    Editor.box.scripts.OnTextChanged(Editor.box, true)
    assert.are.equal("Blacksmith Hammer by Neal Allen in Menethil Harbor, 18c: 397 yd", FakeWow.plain(panel.rows[2].title.text))
    assert.are.equal("Blacksmith Hammer by Neal Allen in Menethil Harbor, 18c", FakeWow.plain(map.rows[2].title.text))
    assert.are.equal("397 yd", FakeWow.plain(map.rows[2].detail.text))
    assert.are.equal("{name} by {vendor} in {place}, {price}: {distance}", ns.db.profile.results.template)
    click(Editor.toggle, false)
    assert.are.equal("397 yd  ·  Blacksmith Hammer (Neal Allen) — Menethil Harbor", FakeWow.plain(panel.rows[2].title.text))
    click(Editor.toggle, true)
    assert.are.equal("{name} by {vendor} in {place}, {price}: {distance}", Editor.box:GetText())
    ResultText.setTemplate(nil)
    assert.are.equal("{distance}  ·  {name}[ ({vendor})][ — {place}]", Editor.box:GetText())
  end)

  it("carry the old distance-first and detail settings over", function()
    local _, ns = boot()
    local db = ns.SavedVariables.prepare({ schema = 1, profile = { results = {
      distanceFirst = false, detail = "name", font = "arial", size = "large" } } })
    local results = db.profile.results
    assert.are.same({ "price", "name", "vendor", "place", "distance" }, results.order)
    assert.are.same({ vendor = true, place = true }, results.hidden)
    assert.are.equal("zone", results.place)
    assert.are.equal("arial", results.font)
    assert.is_nil(results.detail)
    local full = ns.SavedVariables.prepare({ schema = 1, profile = { results = { distanceFirst = true, detail = "full" } } })
    assert.are.equal("full", full.profile.results.place)
    assert.are.equal("distance", full.profile.results.order[1])
  end)
end)
