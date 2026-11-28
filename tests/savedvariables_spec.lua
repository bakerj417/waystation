local FakeNs = require("helpers.fake_ns")

describe("SavedVariables", function()
  local SV

  before_each(function()
    SV = FakeNs.load("src/Core/SavedVariables.lua", FakeNs.new()).SavedVariables
  end)

  it("creates a schema-2 database with every default from nothing", function()
    local db = SV.prepare(nil)
    assert.are.equal(2, db.schema)
    assert.is_true(db.profile.pins.onlyRelevant)
    assert.are.equal("auto", db.profile.waypoint.strategy)
    assert.is_false(db.profile.faction.includeHostile)
    assert.are.same({}, db.learned)
  end)

  it("keeps stored values and fills only missing keys", function()
    local db = SV.prepare({ schema = 1, profile = { waypoint = { strategy = "native" }, learning = false } })
    assert.are.equal("native", db.profile.waypoint.strategy)
    assert.is_false(db.profile.learning)
    assert.are.equal(220, db.profile.minimap.minimapPos)
  end)

  it("migrates a schema-0 table to the current schema", function()
    local db = SV.prepare({ settings = { aznavHandoff = false }, learned = { ["anvil:0:1:2"] = { seen = 2 } } })
    assert.are.equal(2, db.schema)
    assert.is_nil(db.settings)
    assert.is_false(db.profile.aznavHandoff)
    assert.are.equal(2, db.learned["anvil:0:1:2"].seen)
  end)

  it("replaces a non-table value where a table is expected", function()
    local db = SV.prepare({ schema = 1, profile = { pins = "broken" } })
    assert.are.same({}, db.profile.pins.byKind)
  end)

  it("returns fresh defaults on every call", function()
    local a, b = SV.defaults(), SV.defaults()
    a.profile.pins.byKind.anvil = false
    assert.is_nil(b.profile.pins.byKind.anvil)
  end)
end)
