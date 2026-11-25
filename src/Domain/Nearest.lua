local _, ns = ...

---Nearest allowed site for a need (PLAN §7.1, §7.2).
---@class WSNearest
local Nearest = {}
ns.Nearest = Nearest

Nearest.TIE_YARDS = 10

---Capitals in hub order per faction, identified by AreaTable ID; their position comes from the site data.
---@type table<WSPlayerFaction, { areaId: integer, name: string }[]>
Nearest.HUBS = {
  Alliance = { { areaId = 1519, name = "Stormwind" }, { areaId = 1537, name = "Ironforge" }, { areaId = 1657, name = "Darnassus" } },
  Horde = { { areaId = 1637, name = "Orgrimmar" }, { areaId = 1497, name = "Undercity" }, { areaId = 1638, name = "Thunder Bluff" } },
}

---Within TIE_YARDS of each other a friendly-town site wins; otherwise the closer one does.
---@param site WSSite
---@param d number
---@param best WSSite?
---@param bestDistance number?
---@return boolean
local function beats(site, d, best, bestDistance)
  if not best or not bestDistance then return true end
  if math.abs(d - bestDistance) <= Nearest.TIE_YARDS then
    local siteFriendly, bestFriendly = site.access == "friendly-town", best.access == "friendly-town"
    if siteFriendly ~= bestFriendly then return siteFriendly end
  end
  return d < bestDistance
end

---@param candidates WSSite[]
---@param x number
---@param y number
---@return WSSite? best
---@return number? distance
function Nearest.closest(candidates, x, y)
  local best, bestDistance
  for _, site in ipairs(candidates) do
    local d = ns.Coords.distance(site.wx, site.wy, x, y)
    if beats(site, d, best, bestDistance) then best, bestDistance = site, d end
  end
  return best, bestDistance
end

---@param sites WSSite[]
---@param ctx WSContext
---@param prefs WSPrefs
---@return WSSite[]
local function allowed(sites, ctx, prefs)
  local result = {}
  for _, site in ipairs(sites) do
    if ns.FactionPolicy.allows(site, ctx.faction, prefs) then result[#result + 1] = site end
  end
  return result
end

---@param index WSStationIndex
---@param areaId integer
---@return WSSite?
local function capitalSite(index, areaId)
  for _, site in ipairs(index.allSites()) do
    if site.areaId == areaId then return site end
  end
  return nil
end

---@param ctx WSContext
---@param need WSNeed
---@param index WSStationIndex
---@param prefs WSPrefs
---@return WSNearestResult
local function viaHub(ctx, need, index, prefs)
  for _, hub in ipairs(Nearest.HUBS[ctx.faction] or {}) do
    local capital = capitalSite(index, hub.areaId)
    if capital and capital.instanceId ~= ctx.instanceId then
      local site = Nearest.closest(allowed(index.byKind(need, capital.instanceId), ctx, prefs), capital.wx, capital.wy)
      if site then return { site = site, sameInstance = false, hubName = hub.name } end
    end
  end
  return { sameInstance = false, reason = index.hasAny(need) and "none-allowed" or "none-known" }
end

---@param ctx WSContext
---@param need WSNeed
---@param index WSStationIndex
---@param prefs WSPrefs
---@return WSNearestResult
function Nearest.find(ctx, need, index, prefs)
  local site, distance = Nearest.closest(allowed(index.byKind(need, ctx.instanceId), ctx, prefs), ctx.wx, ctx.wy)
  if site then return { site = site, distance = distance, sameInstance = true } end
  return viaHub(ctx, need, index, prefs)
end
