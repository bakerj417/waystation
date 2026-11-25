local _, ns = ...

---@class WSStatusLine
local StatusLine = {}
ns.UI.StatusLine = StatusLine

---@param health WSHealth?
---@return string
function StatusLine.healthText(health)
  local L = ns.L
  if not health or health.ok then return L.HEALTH_OK end
  return L.HEALTH_FAILED:format(#health.failures, table.concat(health.failures, ", "))
end

---@param health WSHealth?
---@return string
function StatusLine.text(health)
  local info = ns.Compat.Api.getBuildInfo()
  local build = info.version .. "." .. info.build
  return ns.L.STATUS:format(ns.L.ADDON, ns.version, build, StatusLine.healthText(health))
end

function StatusLine.show()
  print(StatusLine.text(ns.db and ns.db.health))
end
