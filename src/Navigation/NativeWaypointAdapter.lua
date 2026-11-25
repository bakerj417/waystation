local _, ns = ...

---Blizzard's own map pin plus the super-track arrow.
---@class WSNativeWaypointAdapter: WSWaypointAdapter
local NativeWaypointAdapter = { id = "native", label = "map pin" }
ns.NativeWaypointAdapter = NativeWaypointAdapter

local placed = false

function NativeWaypointAdapter.isAvailable(target)
  return target.uiMapID ~= nil and ns.Compat.Api.canSetUserWaypoint(target.uiMapID)
end

function NativeWaypointAdapter.setWaypoint(target)
  local Api = ns.Compat.Api
  if not Api.setUserWaypoint({ uiMapID = target.uiMapID, x = target.x, y = target.y }) then return false end
  Api.superTrackUserWaypoint()
  placed = true
  return true
end

function NativeWaypointAdapter.clear()
  if placed then ns.Compat.Api.clearUserWaypoint() end
  placed = false
end

ns.WaypointService.register(NativeWaypointAdapter)
