local _, ns = ...

---TomTom's public API as observed in v4.4.1 (ENVIRONMENT.md › TomTom API): AddWaypoint(m, x, y, opts)
---returns a uid table; RemoveWaypoint(uid). TomTom is All Rights Reserved: only its public surface is called.
---@class WSTomTomAdapter: WSWaypointAdapter
local TomTomAdapter = { id = "tomtom", label = "TomTom" }
ns.TomTomAdapter = TomTomAdapter

---@type table?
local lastUid

---@return table?
local function tomtom()
  local addon = rawget(_G, "TomTom")
  if type(addon) == "table" and type(addon.AddWaypoint) == "function" then return addon end
  return nil
end

function TomTomAdapter.isAvailable(target)
  return target.uiMapID ~= nil and ns.Compat.Api.isAddOnLoaded("TomTom") and tomtom() ~= nil
end

function TomTomAdapter.setWaypoint(target)
  local addon = tomtom()
  if not addon then return false end
  TomTomAdapter.clear()
  lastUid = addon:AddWaypoint(target.uiMapID, target.x, target.y, {
    title = target.title, from = "Waystation", persistent = false, minimap = true, world = true,
    crazy = true, silent = true,
  })
  return lastUid ~= nil
end

function TomTomAdapter.clear()
  local addon = tomtom()
  if addon and lastUid then addon:RemoveWaypoint(lastUid) end
  lastUid = nil
end

ns.WaypointService.register(TomTomAdapter)
