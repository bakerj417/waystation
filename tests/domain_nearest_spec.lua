local Domain = require("helpers.domain")

describe("Nearest", function()
  local ns = Domain.load()
  local prefs = Domain.PREFS

  it("picks the Dwarven District anvil over Elwynn for a Stormwind player", function()
    local result = ns.Nearest.find(Domain.ctx(), "anvil", ns.StationIndex, prefs)
    assert.is_true(result.sameInstance)
    assert.are.equal("Stormwind City - Dwarven District", result.site.name)
    assert.are.equal(7, result.distance)
  end)

  it("prefers a friendly town within the 10 yd tie window", function()
    local contested = ns.StationIndex.site("g8")
    local result = ns.Nearest.find(Domain.ctx(), "anvil", ns.StationIndex, prefs)
    assert.is_true(ns.Coords.distance(contested.wx, contested.wy, -8430, 620) < result.distance)
    assert.are.equal("g1", result.site.id)
  end)

  it("takes the contested site when no friendly one is within the tie window", function()
    local result = ns.Nearest.find(Domain.ctx({ wx = -8433, wy = 620 }), "anvil", ns.StationIndex,
      { includeNeutral = true, includeContested = true })
    assert.are.equal("g1", result.site.id)
    local far = ns.Nearest.find(Domain.ctx({ wx = -8460, wy = 620 }), "forge", ns.StationIndex, prefs)
    assert.are.equal("g1", far.site.id)
  end)

  it("never returns battleground, instance or hostile-camp stations", function()
    for _ = 1, 3 do
      local result = ns.Nearest.find(Domain.ctx({ wx = -8431, wy = 621 }), "anvil", ns.StationIndex,
        { includeNeutral = true, includeContested = true, includeHostile = true, includeNameOnly = false })
      assert.are_not.equal("g6", result.site.id)
      assert.are_not.equal("g7", result.site.id)
    end
  end)

  it("allows Booty Bay for both factions", function()
    local here = { wx = -14450, wy = 470 }
    assert.are.equal("g3", ns.Nearest.find(Domain.ctx(here), "anvil", ns.StationIndex, prefs).site.id)
    local horde = Domain.ctx({ wx = -14450, wy = 470, faction = "Horde" })
    assert.are.equal("g3", ns.Nearest.find(horde, "anvil", ns.StationIndex, prefs).site.id)
  end)

  it("sends a Horde player in Stormwind to the Orgrimmar hub when nothing nearby is allowed", function()
    local horde = Domain.ctx({ faction = "Horde" })
    local result = ns.Nearest.find(horde, "forge", ns.StationIndex, prefs)
    assert.is_false(result.sameInstance)
    assert.are.equal("Orgrimmar", result.hubName)
    assert.are.equal("Orgrimmar - The Drag", result.site.name)
  end)

  it("explains why nothing was found", function()
    assert.are.equal("none-known", ns.Nearest.find(Domain.ctx(), "loom", ns.StationIndex, prefs).reason)
    local strict = { includeNeutral = false, includeContested = false, includeHostile = false }
    local result = ns.Nearest.find(Domain.ctx({ faction = "Horde" }), "trainer:164", ns.StationIndex, strict)
    assert.are.equal("none-allowed", result.reason)
  end)
end)

describe("Search", function()
  local ns = Domain.load()

  it("ranks anvils first for a prefix", function()
    local hits = ns.Search.query("anv", ns.StationIndex, Domain.ctx())
    assert.is_true(#hits > 0)
    for _, hit in ipairs(hits) do assert.is_true(hit.site.kinds.anvil) end
    assert.are.equal("anvil", hits[1].need)
    assert.is_true(hits[1].distance <= hits[2].distance)
  end)

  it("combines a place and a kind", function()
    local hits = ns.Search.query("org forge", ns.StationIndex)
    assert.are.equal(1, #hits)
    assert.are.equal("Orgrimmar - The Drag", hits[1].site.name)
    assert.are.equal(5, hits[1].score)
  end)

  it("finds services by profession and role", function()
    local hits = ns.Search.query("leatherworking trainer", ns.StationIndex)
    assert.are.equal("trainer:165", hits[1].need)
  end)

  it("finds the closest vendor selling a profession tool, by item or tool-category name", function()
    local hits = ns.Search.query("blacksmith hammer", ns.StationIndex, Domain.ctx())
    assert.are.equal(2, #hits)
    assert.are.equal("tool:5956", hits[1].need)
    assert.are.equal("Elwynn Forest - Goldshire", hits[1].site.name)
    assert.are.equal("Goldshire Smith", hits[1].site.npcNames["tool:5956"])
    local kind = ns.Kinds.get("tool:5956")
    assert.are.same({ "Blacksmith Hammer", 133057, "tool" }, { kind.label, kind.icon, kind.serviceType })
    assert.are.equal("tool:5956", ns.Search.query("hammer", ns.StationIndex, Domain.ctx())[1].need)
    assert.is_nil(ns.Kinds.get("tool:1"))
  end)

  it("finds the closest vendor selling a recipe reagent by any word of its name", function()
    local apple = ns.Search.query("apple", ns.StationIndex, Domain.ctx())
    assert.are.equal("reagent:4536", apple[1].need)
    assert.are.equal("Elwynn Forest - Goldshire", apple[1].site.name)
    local water = ns.Search.query("spring water", ns.StationIndex, Domain.ctx())
    assert.are.equal(2, #water)
    assert.are.equal("Innkeeper Allison", water[1].site.npcNames["reagent:159"])
    local kind = ns.Kinds.get("reagent:4536")
    assert.are.same({ "Shiny Red Apple", "reagent", { 185 } }, { kind.label, kind.serviceType, kind.skillLines })
    assert.is_nil(ns.Kinds.get("reagent:1"))
  end)

  it("never pins tool or reagent vendors, even with every pin type on", function()
    local site = { kinds = { ["tool:5956"] = true, ["reagent:159"] = true, anvil = true } }
    local settings = { byKind = {}, onlyRelevant = false }
    local relevant = { ["tool:5956"] = true, ["reagent:159"] = true }
    assert.are.same({ "anvil" }, ns.PinRules.visibleNeeds(site, settings, relevant, { anvil = 1 }))
  end)

  it("matches substrings and honours the limit", function()
    assert.are.equal(1, #ns.Search.query("warv", ns.StationIndex))
    assert.are.equal(2, #ns.Search.query("stormwind", ns.StationIndex, nil, 2))
  end)

  it("returns nothing for empty input", function()
    assert.are.same({}, ns.Search.query("", ns.StationIndex))
    assert.are.same({}, ns.Search.query("   ", ns.StationIndex))
  end)
end)

describe("generated data smoke test", function()
  it("loads the real generated files with at least 200 stations", function()
    local FakeNs = require("helpers.fake_ns")
    local ns = FakeNs.new()
    for _, file in ipairs({ "Kinds", "Requirements", "Sites", "Stations", "Services", "Tools", "Reagents" }) do
      FakeNs.load("src/Data/" .. file .. ".generated.lua", ns)
    end
    assert.is_true(#ns.Generated.stations / 3 >= 200)
    local loaded = Domain.load(ns.Generated)
    local result = loaded.Nearest.find(Domain.ctx({ wx = -8420, wy = 620 }), "anvil", loaded.StationIndex, Domain.PREFS)
    assert.is_true(result.sameInstance)
    assert.is_truthy(result.site.name:find("Stormwind", 1, true))
  end)
end)
