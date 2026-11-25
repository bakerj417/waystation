local _, ns = ...

---@class WSBuildInfo
---@field version string
---@field build string
---@field date string
---@field interface number

---@class WSCompatApi
local Api = {}
ns.Compat.Api = Api

local UNSUBSTITUTED_VERSION = "@project" .. "-version@"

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
  if not version or version == "" or version == UNSUBSTITUTED_VERSION then
    return "dev"
  end
  return version
end

---@return number
function Api.now()
  return time()
end

ns.version = Api.addOnVersion(ns.name)
