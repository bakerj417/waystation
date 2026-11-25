local _, ns = ...

---Last resort: print where to go, as map coordinates when the map is known.
---@class WSChatAdapter: WSWaypointAdapter
local ChatAdapter = { id = "chat", label = "chat" }
ns.ChatAdapter = ChatAdapter

---@param target WSWaypointTarget
---@return string
function ChatAdapter.describe(target)
  local mapName = target.uiMapID and ns.Compat.Api.mapName(target.uiMapID)
  if mapName and target.x and target.y then
    return ("%s — %s %.1f, %.1f"):format(target.title, mapName, target.x * 100, target.y * 100)
  end
  return ("%s — world position %.0f, %.0f"):format(target.title, target.wx, target.wy)
end

function ChatAdapter.isAvailable()
  return true
end

function ChatAdapter.setWaypoint(target)
  ns.print("%s", ChatAdapter.describe(target))
  return true
end

function ChatAdapter.clear() end

ns.WaypointService.register(ChatAdapter)
