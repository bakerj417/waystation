local _, ns = ...

---@class WSWaypointTarget
---@field uiMapID integer?
---@field x number?
---@field y number?
---@field title string
---@field instanceId integer
---@field wx number
---@field wy number

---@class WSWaypointAdapter
---@field id "tomtom"|"native"|"chat"
---@field label string
---@field isAvailable fun(target: WSWaypointTarget): boolean
---@field setWaypoint fun(target: WSWaypointTarget): boolean
---@field clear fun()

---@class WSWaypointResult
---@field strategy "tomtom"|"native"|"chat"|nil
---@field ok boolean
---@field message string

---Strategy chain: TomTom, then the native user waypoint with super-tracking, then a chat line.
---A forced strategy starts the chain at that adapter and still falls back down it.
---@class WSWaypointService
local WaypointService = {}
ns.WaypointService = WaypointService

WaypointService.ORDER = { "tomtom", "native", "chat" }
---@type table<string, WSWaypointAdapter>
WaypointService.adapters = {}

---@param adapter WSWaypointAdapter
function WaypointService.register(adapter)
  WaypointService.adapters[adapter.id] = adapter
end

---@param strategy string
---@return integer
local function firstIndex(strategy)
  for i, id in ipairs(WaypointService.ORDER) do
    if id == strategy then return i end
  end
  return 1
end

---@param site WSSite
---@param title string
---@return WSWaypointTarget
function WaypointService.targetFor(site, title)
  local map = ns.Compat.Api.worldToMap(site.instanceId, site.wx, site.wy)
  return {
    uiMapID = map and map.uiMapID, x = map and map.x, y = map and map.y, title = title,
    instanceId = site.instanceId, wx = site.wx, wy = site.wy,
  }
end

---@param target WSWaypointTarget
---@param strategy string "auto" or an adapter id
---@return WSWaypointResult
function WaypointService.setTarget(target, strategy)
  for i = firstIndex(strategy), #WaypointService.ORDER do
    local adapter = WaypointService.adapters[WaypointService.ORDER[i]]
    if adapter then
      local available, isAvailable = pcall(adapter.isAvailable, target)
      if available and isAvailable then
        local called, ok = pcall(adapter.setWaypoint, target)
        if called and ok then
          return { strategy = adapter.id, ok = true, message = adapter.label }
        end
        ns.log("waypoint adapter %s failed: %s", adapter.id, called and "returned false" or ok)
      end
    end
  end
  return { strategy = nil, ok = false, message = "no waypoint method worked" }
end

---@param site WSSite
---@param title string
---@return WSWaypointResult
function WaypointService.goTo(site, title)
  local strategy = ns.db and ns.db.profile.waypoint.strategy or "auto"
  WaypointService.clear()
  return WaypointService.setTarget(WaypointService.targetFor(site, title), strategy)
end

function WaypointService.clear()
  for _, adapter in pairs(WaypointService.adapters) do
    local ok, err = pcall(adapter.clear)
    if not ok then ns.log("clearing %s failed: %s", adapter.id, err) end
  end
end
