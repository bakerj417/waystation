local addonName, ns = ...

---@class WSCompat
---@field Api WSCompatApi
---@field SelfCheck WSSelfCheck
---@field requiredApi string[]

---@class WSUI
---@field StatusLine WSStatusLine

---@class WSNamespace
---@field name string
---@field version string
---@field debugEnabled boolean
---@field log fun(fmt: string, ...: any)
---@field print fun(fmt: string, ...: string|number)
---@field events WSEvents
---@field db WSDatabase
---@field SavedVariables WSSavedVariables
---@field Compat WSCompat
---@field UI WSUI
---@field L WSLocale

ns.name = addonName
ns.version = "dev"
ns.debugEnabled = false
ns.Compat = ns.Compat or {}
ns.UI = ns.UI or {}

local PREFIX = "|cff7fbfffWaystation|r "

---@param fmt string
---@param ... string|number
function ns.print(fmt, ...)
  print(PREFIX .. fmt:format(...))
end

---@param fmt string
---@param ... any
function ns.log(fmt, ...)
  if not ns.debugEnabled then return end
  local parts = {}
  for i = 1, select("#", ...) do
    parts[i] = tostring((select(i, ...)))
  end
  print(PREFIX .. "|cff999999" .. fmt:format(unpack(parts)) .. "|r")
end
