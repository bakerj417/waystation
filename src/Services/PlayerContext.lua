local _, ns = ...

---Snapshot of where the player is and what they need, cached for 2 s so a menu and its tooltip share one read.
---@class WSPlayerContext
local PlayerContext = {}
ns.PlayerContext = PlayerContext

PlayerContext.CACHE_SECONDS = 2
PlayerContext.INVALIDATING_EVENTS = {
  "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA", "SKILL_LINES_CHANGED", "PLAYER_ENTERING_WORLD",
}

---@type WSContext?
local cached
---@type number
local cachedAt = 0

function PlayerContext.invalidate()
  cached = nil
end

---@return WSContext? nil when the client does not expose a position (instances, restricted areas)
function PlayerContext.snapshot()
  local Api = ns.Compat.Api
  local now = Api.clock()
  if cached and now - cachedAt < PlayerContext.CACHE_SECONDS then return cached end
  local wx, wy, instanceId = Api.playerWorldPosition()
  local faction = Api.playerFaction()
  if not wx or not wy or not instanceId or not faction then
    cached = nil
    return nil
  end
  cached = {
    instanceId = instanceId, wx = wx, wy = wy, uiMapID = Api.currentMapId(), faction = faction,
    skillLines = ns.Compat.Professions.skillLines(),
  }
  cachedAt = now
  return cached
end

---@param events WSEvents
function PlayerContext.listen(events)
  for _, event in ipairs(PlayerContext.INVALIDATING_EVENTS) do
    events.register(event, PlayerContext.invalidate)
  end
end
