local _, ns = ...

---Wires the Domain to the player and the saved settings: loads the index once, then answers
---"what do I need" and "where is the nearest" for the UI.
---@class WSFinder
local Finder = {}
ns.Finder = Finder

Finder.LIST_LIMIT = 10

---Builds the index from the generated data, then releases the flat arrays it was built from.
function Finder.init()
  local generated = ns.Generated or {}
  ns.Kinds.load(generated)
  ns.StationIndex.load(generated, ns.db and ns.db.learned or {})
  generated.sites, generated.stations, generated.services = nil, nil, nil
end

---@return WSPrefs
function Finder.prefs()
  local faction = ns.db.profile.faction
  return {
    includeNeutral = faction.includeNeutral, includeContested = faction.includeContested,
    includeHostile = faction.includeHostile, includeNameOnly = false,
  }
end

---@return WSProfession[]
function Finder.professions()
  return ns.Compat.Professions.list()
end

---@return WSPlayerFaction?
function Finder.faction()
  return ns.Compat.Api.playerFaction()
end

---@return integer[]
function Finder.skillLines()
  return ns.Compat.Professions.skillLines()
end

---Every profession skill line the data knows, in ascending order.
---@return integer[]
function Finder.knownSkillLines()
  local lines = {}
  for skillLine in pairs(ns.Generated.skillLineNames or {}) do lines[#lines + 1] = skillLine end
  table.sort(lines)
  return lines
end

---@return WSContext?
function Finder.context()
  return ns.PlayerContext.snapshot()
end

---@param skillLines integer[]
---@return WSNeedGroup[]
function Finder.groups(skillLines)
  return ns.ProfessionRules.groupsFor(skillLines, ns.Generated.requirements or {}, ns.db.learnedRequirements, nil,
    ns.StationIndex.hasAny)
end

---@param skillLines integer[]
---@return table<WSNeed, boolean>
function Finder.relevant(skillLines)
  return ns.ProfessionRules.relevantSet(skillLines, ns.Generated.requirements or {}, ns.db.learnedRequirements,
    ns.StationIndex.hasAny)
end

---@param need WSNeed
---@param ctx WSContext
---@return WSNearestResult
function Finder.nearest(need, ctx)
  return ns.Nearest.find(ctx, need, ns.StationIndex, Finder.prefs())
end

---Allowed sites for a need on the player's instance, nearest first.
---@param need WSNeed
---@param ctx WSContext
---@param limit integer?
---@return { site: WSSite, distance: number }[]
function Finder.list(need, ctx, limit)
  local rows, prefs = {}, Finder.prefs()
  for _, site in ipairs(ns.StationIndex.byKind(need, ctx.instanceId)) do
    if ns.FactionPolicy.allows(site, ctx.faction, prefs) then
      rows[#rows + 1] = { site = site, distance = ns.Coords.distance(site.wx, site.wy, ctx.wx, ctx.wy) }
    end
  end
  table.sort(rows, function(a, b) return a.distance < b.distance end)
  local limited = {}
  for i = 1, math.min(limit or Finder.LIST_LIMIT, #rows) do limited[i] = rows[i] end
  return limited
end

---@param text string
---@param ctx WSContext?
---@param limit integer?
---@return WSSearchHit[]
function Finder.search(text, ctx, limit)
  return ns.Search.query(text, ns.StationIndex, ctx, limit)
end
