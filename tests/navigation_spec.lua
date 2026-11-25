local FakeNs = require("helpers.fake_ns")

---@param behaviour table<string, "ok"|"unavailable"|"error"|"false">
local function setup(behaviour)
  local ns = FakeNs.new()
  ns.log = function() end
  ns.Compat.Api = { worldToMap = function() return { uiMapID = 1453, x = 0.5, y = 0.25 } end }
  FakeNs.load("src/Navigation/WaypointService.lua", ns)
  local calls = {}
  for _, id in ipairs({ "tomtom", "native", "chat" }) do
    local mode = behaviour[id] or "ok"
    ns.WaypointService.register({
      id = id, label = id,
      isAvailable = function() return mode ~= "unavailable" end,
      setWaypoint = function(target)
        calls[#calls + 1] = id .. ":" .. target.title
        if mode == "error" then error("boom") end
        return mode ~= "false"
      end,
      clear = function() calls[#calls + 1] = "clear:" .. id end,
    })
  end
  return ns, calls
end

local site = { instanceId = 0, wx = -8423, wy = 620, name = "Dwarven District" }

describe("WaypointService", function()
  it("prefers TomTom in auto mode", function()
    local ns, calls = setup({})
    local result = ns.WaypointService.setTarget(ns.WaypointService.targetFor(site, "Anvil"), "auto")
    assert.are.same({ strategy = "tomtom", ok = true, message = "tomtom" }, result)
    assert.are.same({ "tomtom:Anvil" }, calls)
  end)

  it("falls back down the chain when an adapter is unavailable or throws", function()
    local ns, calls = setup({ tomtom = "unavailable", native = "error" })
    local result = ns.WaypointService.setTarget(ns.WaypointService.targetFor(site, "Anvil"), "auto")
    assert.are.equal("chat", result.strategy)
    assert.are.same({ "native:Anvil", "chat:Anvil" }, calls)
  end)

  it("treats a false return as failure", function()
    local ns = setup({ tomtom = "false" })
    assert.are.equal("native", ns.WaypointService.setTarget(ns.WaypointService.targetFor(site, "x"), "auto").strategy)
  end)

  it("starts a forced strategy at that adapter and still falls back", function()
    local ns, calls = setup({ native = "error" })
    local result = ns.WaypointService.setTarget(ns.WaypointService.targetFor(site, "Forge"), "native")
    assert.are.equal("chat", result.strategy)
    assert.are.same({ "native:Forge", "chat:Forge" }, calls)
  end)

  it("reports failure when nothing works", function()
    local ns = setup({ tomtom = "error", native = "error", chat = "error" })
    local result = ns.WaypointService.setTarget(ns.WaypointService.targetFor(site, "x"), "auto")
    assert.is_false(result.ok)
    assert.is_nil(result.strategy)
  end)

  it("clears every adapter before going somewhere new", function()
    local ns, calls = setup({})
    ns.db = { profile = { waypoint = { strategy = "auto" } } }
    ns.WaypointService.goTo(site, "Anvil")
    assert.are.equal("tomtom:Anvil", calls[#calls])
    local cleared = 0
    for _, call in ipairs(calls) do if call:find("^clear:") then cleared = cleared + 1 end end
    assert.are.equal(3, cleared)
  end)

  it("builds a target from the site's world position", function()
    local ns = setup({})
    local target = ns.WaypointService.targetFor(site, "Anvil — Dwarven District")
    assert.are.same({ uiMapID = 1453, x = 0.5, y = 0.25, title = "Anvil — Dwarven District",
      instanceId = 0, wx = -8423, wy = 620 }, target)
  end)
end)

describe("PlayerContext", function()
  local function load(api)
    local ns = FakeNs.new()
    ns.Compat.Api = api
    ns.Compat.Professions = { skillLines = function() return { 186, 202 } end }
    FakeNs.load("src/Services/PlayerContext.lua", ns)
    return ns
  end

  it("caches for two seconds and re-reads after invalidation", function()
    local clock, reads = 100, 0
    local ns = load({
      clock = function() return clock end,
      playerWorldPosition = function() reads = reads + 1 return -8430, 620 + reads, 0 end,
      playerFaction = function() return "Alliance" end,
      currentMapId = function() return 1453 end,
    })
    local first = ns.PlayerContext.snapshot()
    assert.are.same({ instanceId = 0, wx = -8430, wy = 621, uiMapID = 1453, faction = "Alliance", skillLines = { 186, 202 } }, first)
    clock = 101.5
    assert.are.equal(first, ns.PlayerContext.snapshot())
    clock = 102.5
    assert.are.equal(622, ns.PlayerContext.snapshot().wy)
    ns.PlayerContext.invalidate()
    assert.are.equal(623, ns.PlayerContext.snapshot().wy)
  end)

  it("returns nil without a position and registers its invalidating events", function()
    local ns = load({
      clock = function() return 0 end,
      playerWorldPosition = function() return nil, nil, nil end,
      playerFaction = function() return "Horde" end,
      currentMapId = function() return nil end,
    })
    assert.is_nil(ns.PlayerContext.snapshot())
    local registered = {}
    ns.PlayerContext.listen({ register = function(event) registered[#registered + 1] = event end })
    assert.are.same(ns.PlayerContext.INVALIDATING_EVENTS, registered)
  end)
end)
