local _, ns = ...

---In-memory index of sites built from the generated flat arrays plus learned observations.
---@class WSStationIndex
local StationIndex = {}
ns.StationIndex = StationIndex

local SITE_STRIDE, STATION_STRIDE, SERVICE_STRIDE = 7, 3, 4
local FLAG_NAME_ONLY = 2

---@class WSLearnedPoint
---@field kind WSNeed
---@field instanceId integer
---@field wx number
---@field wy number

---@type WSSite[]
local sites = {}
---@type table<string, WSSite>
local byId = {}
---@type table<WSNeed, table<integer, WSSite[]>>
local byNeed = {}

---@param site WSSite
---@param need WSNeed
local function addNeed(site, need)
  if site.kinds[need] then return end
  site.kinds[need] = true
  byNeed[need] = byNeed[need] or {}
  local list = byNeed[need][site.instanceId] or {}
  byNeed[need][site.instanceId] = list
  list[#list + 1] = site
end

---@param site WSSite
local function addSite(site)
  sites[#sites + 1] = site
  byId[site.id] = site
end

---@param generated table
local function loadGenerated(generated)
  local raw, kinds = generated.sites or {}, generated.kinds or {}
  for row = 0, #raw / SITE_STRIDE - 1 do
    local o = row * SITE_STRIDE
    addSite({
      id = "g" .. (row + 1), name = raw[o + 1], faction = raw[o + 2] or nil, access = raw[o + 3], areaId = raw[o + 4],
      instanceId = raw[o + 5], wx = raw[o + 6], wy = raw[o + 7], kinds = {}, npcNames = {}, confidence = "verified-focus",
    })
  end
  local stations = generated.stations or {}
  for o = 1, #stations, STATION_STRIDE do
    local site, kind = byId["g" .. stations[o + 1]], kinds[stations[o]]
    if site and kind then
      addNeed(site, kind[1])
      if stations[o + 2] % 4 >= FLAG_NAME_ONLY then site.confidence = "name-only" end
    end
  end
  local services = generated.services or {}
  for o = 1, #services, SERVICE_STRIDE do
    local site = byId["g" .. services[o + 2]]
    if site then
      local need = ns.Kinds.serviceNeed(services[o], services[o + 1])
      addNeed(site, need)
      site.npcNames[need] = site.npcNames[need] or services[o + 3]
    end
  end
end

---@param point WSLearnedPoint
---@return WSSite?
local function siteWithin(point)
  local best, bestDistance
  for _, site in ipairs(sites) do
    if site.instanceId == point.instanceId then
      local d = ns.Coords.distance(site.wx, site.wy, point.wx, point.wy)
      if d <= ns.Sites.RADIUS and (not bestDistance or d < bestDistance) then best, bestDistance = site, d end
    end
  end
  return best
end

---@param learned table<string, WSLearnedPoint>
local function loadLearned(learned)
  local keys = {}
  for key in pairs(learned) do keys[#keys + 1] = key end
  table.sort(keys)
  local leftovers = {}
  for _, key in ipairs(keys) do
    local point = learned[key]
    local site = siteWithin(point)
    if site then addNeed(site, point.kind) else leftovers[#leftovers + 1] = point end
  end
  for i, cluster in ipairs(ns.Sites.cluster(leftovers)) do
    ---@type WSSite
    local site = { id = "l" .. i, name = "Learned", instanceId = cluster.instanceId, wx = cluster.wx, wy = cluster.wy,
      kinds = {}, npcNames = {}, faction = nil, access = "unknown", confidence = "learned", areaId = 0 }
    addSite(site)
    for need in pairs(cluster.kinds) do addNeed(site, need) end
  end
end

---@param generated table ns.Generated
---@param learned table<string, WSLearnedPoint>?
function StationIndex.load(generated, learned)
  sites, byId, byNeed = {}, {}, {}
  loadGenerated(generated)
  loadLearned(learned or {})
end

---@param need WSNeed
---@param instanceId integer
---@return WSSite[]
function StationIndex.byKind(need, instanceId)
  local perInstance = byNeed[need]
  return perInstance and perInstance[instanceId] or {}
end

---@param need WSNeed
---@return boolean
function StationIndex.hasAny(need)
  return byNeed[need] ~= nil
end

---@param id string
---@return WSSite?
function StationIndex.site(id)
  return byId[id]
end

---@return WSSite[]
function StationIndex.allSites()
  return sites
end
