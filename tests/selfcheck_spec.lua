local FakeNs = require("helpers.fake_ns")

describe("SelfCheck", function()
  local SelfCheck

  before_each(function()
    SelfCheck = FakeNs.load("src/Compat/SelfCheck.lua", FakeNs.new()).Compat.SelfCheck
  end)

  it("finds nested symbols", function()
    local root = { C_Map = { GetMapInfo = function() end } }
    assert.is_true(SelfCheck.symbolExists(root, "C_Map.GetMapInfo"))
    assert.is_false(SelfCheck.symbolExists(root, "C_Map.Missing"))
    assert.is_false(SelfCheck.symbolExists(root, "C_SuperTrack.SetSuperTrackedUserWaypoint"))
  end)

  it("does not index into non-table values", function()
    assert.is_false(SelfCheck.symbolExists({ GetBuildInfo = function() end }, "GetBuildInfo.x"))
  end)

  it("lists every missing symbol in order", function()
    local root = { UnitPosition = function() end }
    local missing = SelfCheck.missing(root, { "UnitPosition", "C_Map.GetMapInfo", "GetProfessions" })
    assert.are.same({ "C_Map.GetMapInfo", "GetProfessions" }, missing)
  end)
end)
