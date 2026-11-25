local _, ns = ...

---@class WSBuildInfo
---@field version string
---@field build string
---@field date string
---@field interface number

---@class WSMapTarget
---@field uiMapID integer
---@field x number 0..1
---@field y number 0..1

---Thin wrappers over game-state APIs. The only place (with Professions.lua) that calls them.
---@class WSCompatApi
local Api = {}
ns.Compat.Api = Api

local UNSUBSTITUTED_VERSION = "@project" .. "-version@"
---@type table<string, WSPlayerFaction>
local FACTIONS = { Alliance = "Alliance", Horde = "Horde" }

---@return WSBuildInfo
function Api.getBuildInfo()
  local version, build, date, interface = GetBuildInfo()
  return { version = version, build = build, date = date, interface = interface }
end

---@param name string
---@return boolean
function Api.isAddOnLoaded(name)
  return C_AddOns.IsAddOnLoaded(name) and true or false
end

---@param seconds number
---@param fn fun()
function Api.after(seconds, fn)
  C_Timer.After(seconds, fn)
end

---@param name string
---@return string
function Api.addOnVersion(name)
  local version = C_AddOns.GetAddOnMetadata(name, "Version")
  if not version or version == "" or version == UNSUBSTITUTED_VERSION then return "dev" end
  return version
end

---@return number epoch seconds
function Api.now()
  return time()
end

---@return number seconds since client start, sub-second precision
function Api.clock()
  return GetTime()
end

---@return number? wx
---@return number? wy
---@return integer? instanceId
function Api.playerWorldPosition()
  local hbd = LibStub("HereBeDragons-2.0", true)
  if hbd then
    local hx, hy, instanceId = hbd:GetPlayerWorldPosition()
    if hx and hy and instanceId then
      local wx, wy = ns.Coords.fromHbd(hx, hy)
      return wx, wy, instanceId
    end
  end
  local wx, wy, _, instanceId = UnitPosition("player")
  if wx and wy and instanceId then return wx, wy, instanceId end
  return nil, nil, nil
end

---@return integer?
function Api.currentMapId()
  return C_Map.GetBestMapForUnit("player")
end

---@param instanceId integer
---@param wx number
---@param wy number
---@return WSMapTarget?
function Api.worldToMap(instanceId, wx, wy)
  local uiMapID, position = C_Map.GetMapPosFromWorldPos(instanceId, CreateVector2D(wx, wy))
  if not uiMapID or not position then return nil end
  local x, y = position:GetXY()
  return { uiMapID = uiMapID, x = x, y = y }
end

---@param uiMapID integer
---@return string?
function Api.mapName(uiMapID)
  local info = C_Map.GetMapInfo(uiMapID)
  return info and info.name
end

---@param uiMapID integer
---@return boolean
function Api.canSetUserWaypoint(uiMapID)
  return C_Map.CanSetUserWaypointOnMap(uiMapID) and true or false
end

---@param target WSMapTarget
---@return boolean
function Api.setUserWaypoint(target)
  local point = UiMapPoint.CreateFromCoordinates(target.uiMapID, target.x, target.y)
  C_Map.SetUserWaypoint(point)
  return C_Map.HasUserWaypoint() and true or false
end

function Api.clearUserWaypoint()
  C_Map.ClearUserWaypoint()
end

function Api.superTrackUserWaypoint()
  C_SuperTrack.SetSuperTrackedUserWaypoint(true)
end

---@return WSPlayerFaction?
function Api.playerFaction()
  return FACTIONS[UnitFactionGroup("player") or ""]
end

---@return boolean
function Api.inCombat()
  return InCombatLockdown() and true or false
end

ns.version = Api.addOnVersion(ns.name)
