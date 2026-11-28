local FakeNs = require("helpers.fake_ns")

local Domain = {}

Domain.FILES = {
  "src/Domain/Coords.lua", "src/Domain/Kinds.lua", "src/Domain/Sites.lua", "src/Domain/StationIndex.lua",
  "src/Domain/ProfessionRules.lua", "src/Domain/FactionPolicy.lua", "src/Domain/Nearest.lua", "src/Domain/Search.lua",
  "src/Domain/PinRules.lua", "src/Domain/ReportLink.lua",
}

Domain.PREFS = { includeNeutral = true, includeContested = true, includeHostile = false, includeNameOnly = false }

---Loads every Domain module into a fresh namespace and indexes the fixture (or the given dataset).
---@param generated table?
---@param learned table?
---@return table ns
function Domain.load(generated, learned)
  local ns = FakeNs.new()
  for _, path in ipairs(Domain.FILES) do FakeNs.load(path, ns) end
  generated = generated or dofile("tests/fixtures/stations.lua")
  ns.Generated = generated
  ns.Kinds.load(generated)
  ns.StationIndex.load(generated, learned)
  return ns
end

---@param overrides table?
---@return table ctx
function Domain.ctx(overrides)
  local ctx = { instanceId = 0, wx = -8430, wy = 620, faction = "Alliance", skillLines = { 164 } }
  for k, v in pairs(overrides or {}) do ctx[k] = v end
  return ctx
end

return Domain
