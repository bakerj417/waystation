local _, ns = ...

---Cross-continent trips (PLAN §7.2): hand the journey to AzNav when it is there and allowed, then set the
---station waypoint automatically once the player arrives on the target continent. Without AzNav the
---waypoint is set right away and the player is told which hub to travel to.
---@class WSHandoff
local Handoff = {}
ns.Handoff = Handoff

---@class WSPendingTrip
---@field instanceId integer
---@field onArrive fun()

---@type WSPendingTrip?
local pending

---@return boolean
function Handoff.isPending()
  return pending ~= nil
end

function Handoff.cancel()
  pending = nil
end

---Called on ZONE_CHANGED_NEW_AREA: finishes the trip once the player stands on the target continent.
---@param ctx WSContext?
---@return boolean finished
function Handoff.onArrival(ctx)
  if not pending or not ctx or ctx.instanceId ~= pending.instanceId then return false end
  local onArrive = pending.onArrive
  pending = nil
  onArrive()
  return true
end

---@param site WSSite
---@param need WSNeed?
---@param hubName string
---@param onArrive fun() sets the station waypoint once the player is on the site's continent
---@return boolean routedByAzNav
function Handoff.start(site, need, hubName, onArrive)
  local useAzNav = ns.db.profile.aznavHandoff and ns.AzNavAdapter.isAvailable()
  if useAzNav and need and ns.AzNavAdapter.routeTo(hubName) then
    pending = { instanceId = site.instanceId, onArrive = onArrive }
    ns.print(ns.L.ROUTING_VIA_AZNAV, hubName, ns.Kinds.get(need).label)
    return true
  end
  ns.print(ns.L.TRAVEL_TO_HUB, hubName)
  ns.print(ns.L.AZNAV_HINT, hubName)
  return false
end

ns.events.register("ZONE_CHANGED_NEW_AREA", function()
  if not pending then return end
  ns.PlayerContext.invalidate()
  Handoff.onArrival(ns.Finder.context())
end)
