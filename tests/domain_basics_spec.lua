local Domain = require("helpers.domain")

describe("Coords", function()
  local ns = Domain.load()

  it("swaps axes for HereBeDragons and back", function()
    local x, y = ns.Coords.toHbd(-8423.5, 620.25)
    assert.are.same({ 620.25, -8423.5 }, { x, y })
    assert.are.same({ -8423.5, 620.25 }, { ns.Coords.fromHbd(x, y) })
  end)

  it("measures a 3-4-5 triangle as 5", function()
    assert.are.equal(5, ns.Coords.distance(0, 0, 3, 4))
  end)
end)

describe("Kinds", function()
  local ns = Domain.load()

  it("rejects an alias equal to a reserved subcommand word", function()
    assert.are.same({ "anvil", "smith" }, ns.Kinds.get("anvil").aliases)
    assert.is_nil(ns.Kinds.matchAlias("check"))
  end)

  it("returns nil for an unknown focus id", function()
    assert.is_nil(ns.Kinds.get("teleporter"))
    assert.is_nil(ns.Kinds.get("trainer:999"))
  end)

  it("matches aliases and labels case-insensitively", function()
    assert.are.equal("anvil", ns.Kinds.matchAlias(" Smith "))
    assert.are.equal("forge", ns.Kinds.matchAlias("FORGE"))
  end)

  it("builds service needs from skill line names", function()
    local trainer = ns.Kinds.get("trainer:165")
    assert.are.equal("Leatherworking Trainer", trainer.label)
    assert.are.equal(136247, trainer.icon)
    assert.are.equal("vendor", ns.Kinds.get("vendor:164").serviceType)
    assert.are.equal("Blacksmithing Supplies", ns.Kinds.get("vendor:164").label)
    assert.are.equal("vendor:165", ns.Kinds.matchAlias("leatherworking supplies"))
    assert.are.equal("trainer:186", ns.Kinds.matchAlias("mining trainer"))
    assert.are.equal(2, #ns.Kinds.all())
  end)
end)

describe("Sites.cluster", function()
  local ns = Domain.load()

  it("links points within 15 yd and orders deterministically", function()
    local points = {
      { kind = "forge", instanceId = 0, wx = 28, wy = 0 },
      { kind = "anvil", instanceId = 0, wx = 0, wy = 0 },
      { kind = "anvil", instanceId = 0, wx = 14, wy = 0 },
      { kind = "anvil", instanceId = 1, wx = 0, wy = 0 },
      { kind = "anvil", instanceId = 0, wx = 100, wy = 0 },
    }
    local clusters = ns.Sites.cluster(points)
    assert.are.equal(3, #clusters)
    assert.are.equal(3, #clusters[1].points)
    assert.are.same({ anvil = true, forge = true }, clusters[1].kinds)
    assert.are.equal(14, clusters[1].wx)
    assert.are.equal(1, clusters[3].instanceId)
    assert.are.same(clusters, ns.Sites.cluster(points))
  end)
end)

describe("StationIndex", function()
  it("indexes stations and services by need and instance", function()
    local ns = Domain.load()
    assert.are.equal(9, #ns.StationIndex.allSites())
    assert.are.equal(1, #ns.StationIndex.byKind("forge", 0))
    assert.are.equal("Therum Deepforge", ns.StationIndex.site("g1").npcNames["trainer:164"])
    assert.are.equal("name-only", ns.StationIndex.site("g9").confidence)
    assert.is_nil(ns.StationIndex.site("g6").faction)
    assert.are.same({}, ns.StationIndex.byKind("loom", 0))
    assert.is_false(ns.StationIndex.hasAny("vendor:129"))
  end)

  it("merges learned points into nearby sites and clusters the rest", function()
    local ns = Domain.load(nil, {
      ["forge:0:-9461:41"] = { kind = "forge", instanceId = 0, wx = -9461, wy = 41 },
      ["loom:1:100:100"] = { kind = "loom", instanceId = 1, wx = 100, wy = 100 },
    })
    assert.is_true(ns.StationIndex.site("g2").kinds.forge)
    local learned = ns.StationIndex.site("l1")
    assert.are.equal("learned", learned.confidence)
    assert.is_true(learned.kinds.loom)
    assert.are.equal(1, #ns.StationIndex.byKind("loom", 1))
  end)
end)
