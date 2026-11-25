local _, ns = ...

---@class WSHealth
---@field ok boolean
---@field failures string[]
---@field build string
---@field interface number
---@field at number

---@class WSSelfCheck
local SelfCheck = {}
ns.Compat.SelfCheck = SelfCheck

---@param root table
---@param dotted string
---@return boolean
function SelfCheck.symbolExists(root, dotted)
  local node = root
  for part in dotted:gmatch("[^%.]+") do
    if type(node) ~= "table" then return false end
    node = node[part]
    if node == nil then return false end
  end
  return true
end

---@param root table
---@param symbols string[]
---@return string[]
function SelfCheck.missing(root, symbols)
  local failures = {}
  for _, symbol in ipairs(symbols) do
    if not SelfCheck.symbolExists(root, symbol) then
      failures[#failures + 1] = symbol
    end
  end
  return failures
end

---@return WSHealth
function SelfCheck.run()
  local failures = SelfCheck.missing(_G, ns.Compat.requiredApi)
  local info = ns.Compat.Api.getBuildInfo()
  ---@type WSHealth
  local health = {
    ok = #failures == 0,
    failures = failures,
    build = info.version .. "." .. info.build,
    interface = info.interface,
    at = ns.Compat.Api.now(),
  }
  if ns.db then ns.db.health = health end
  return health
end
