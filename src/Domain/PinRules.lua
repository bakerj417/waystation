local _, ns = ...

---Which needs of a site get a world-map pin (PLAN §8.2): a need is hidden when the user switched it off,
---or when "only relevant" is on and the character's professions do not need it. Tool vendors are
---search-only and never pinned.
---@class WSPinRules
local PinRules = {}
ns.PinRules = PinRules

---@class WSPinSettings
---@field enabled boolean?
---@field byKind table<WSNeed, boolean>
---@field onlyRelevant boolean
---@field size number?
---@field alpha number?

---@param need WSNeed
---@return boolean
function PinRules.isService(need)
  return need:find(":", 1, true) ~= nil
end

---@param need WSNeed
---@param settings WSPinSettings
---@param relevant table<WSNeed, boolean>
---@return boolean
function PinRules.shows(need, settings, relevant)
  if need:find("^tool:") or need:find("^reagent:") then return false end
  if settings.byKind[need] == false then return false end
  return not settings.onlyRelevant or relevant[need] == true
end

---Visible needs of a site, stations first (registry order), then services (by id).
---@param site WSSite
---@param settings WSPinSettings
---@param relevant table<WSNeed, boolean>
---@param stationOrder table<WSNeed, integer>
---@return WSNeed[]
function PinRules.visibleNeeds(site, settings, relevant, stationOrder)
  if settings.enabled == false then return {} end
  local needs = {}
  for need in pairs(site.kinds) do
    if PinRules.shows(need, settings, relevant) then needs[#needs + 1] = need end
  end
  table.sort(needs, function(a, b)
    local sa, sb = PinRules.isService(a), PinRules.isService(b)
    if sa ~= sb then return not sa end
    local oa, ob = stationOrder[a] or math.huge, stationOrder[b] or math.huge
    if oa ~= ob then return oa < ob end
    return a < b
  end)
  return needs
end

---Stations show from the continent map down; services only on their zone and its parent.
---@param needs WSNeed[]
---@return "continent"|"parent"
function PinRules.zoomLevel(needs)
  for _, need in ipairs(needs) do
    if not PinRules.isService(need) then return "continent" end
  end
  return "parent"
end
