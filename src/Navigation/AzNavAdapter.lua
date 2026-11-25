local _, ns = ...

---AzNav (All Rights Reserved) documents only slash commands, so routing calls the handler registered for
---"/an" (or "/aznav") with "to <destination>". AzNav was not installed when ENVIRONMENT.md was written,
---so the handler is found at runtime from the SLASH_<KEY><n> globals instead of a hard-coded key.
---@class WSAzNavAdapter
local AzNavAdapter = {}
ns.AzNavAdapter = AzNavAdapter

AzNavAdapter.ADDON = "AzNav"
AzNavAdapter.COMMANDS = { ["/an"] = true, ["/aznav"] = true }

---@return fun(input: string)?
function AzNavAdapter.handler()
  local slashCommands = rawget(_G, "SlashCmdList")
  if type(slashCommands) ~= "table" then return nil end
  for key, fn in pairs(slashCommands) do
    for index = 1, 9 do
      local command = rawget(_G, "SLASH_" .. key .. index)
      if type(command) ~= "string" then break end
      if AzNavAdapter.COMMANDS[command:lower()] and type(fn) == "function" then return fn end
    end
  end
  return nil
end

---@return boolean
function AzNavAdapter.isAvailable()
  return ns.Compat.Api.isAddOnLoaded(AzNavAdapter.ADDON) and AzNavAdapter.handler() ~= nil
end

---@param destination string
---@return boolean routed
function AzNavAdapter.routeTo(destination)
  local handler = AzNavAdapter.isAvailable() and AzNavAdapter.handler()
  if not handler then return false end
  local ok, err = pcall(handler, "to " .. destination)
  if not ok then ns.log("AzNav route failed: %s", err) end
  return ok
end
