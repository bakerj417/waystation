local _, ns = ...

---Sets the waypoint for a chosen row and prints one confirmation line.
---@class WSNavigate
local Navigate = {}
ns.UI.Navigate = Navigate

---@param need WSNeed?
---@param site WSSite
---@return string
function Navigate.label(need, site)
  local kind = need and ns.Kinds.get(need)
  if not kind then return site.name end
  local npc = site.npcNames[need]
  return npc and ("%s (%s)"):format(kind.label, npc) or kind.label
end

---One line for a search hit: "<need> — <site>, <distance>" or "<site>, <distance>".
---@param hit WSSearchHit
---@return string
function Navigate.hitText(hit)
  local where = hit.distance and ns.L.DISTANCE:format(hit.distance) or ns.L.OTHER_CONTINENT
  if not hit.need then return ns.L.PANEL_RESULT_SITE:format(hit.site.name, where) end
  return ns.L.MENU_NEAREST:format(Navigate.label(hit.need, hit.site), hit.site.name, where)
end

---@param hit WSSearchHit
---@return (string|integer)?
function Navigate.hitIcon(hit)
  local kind = hit.need and ns.Kinds.get(hit.need)
  return kind and kind.icon ~= 0 and kind.icon or nil
end

---@param site WSSite
---@param need WSNeed?
---@param distance number?
---@param hubName string?
function Navigate.go(site, need, distance, hubName)
  local L = ns.L
  if hubName and ns.Handoff.start(site, need, hubName, function() if need then Navigate.nearest(need) end end) then
    return
  end
  local label = Navigate.label(need, site)
  local result = ns.WaypointService.goTo(site, label .. " — " .. site.name)
  if not result.ok then
    ns.print(L.WAYPOINT_FAILED, label, site.name)
    return
  end
  if result.strategy == "chat" then return end
  local where = distance and L.DISTANCE:format(distance) or L.OTHER_CONTINENT
  ns.print(L.WAYPOINT_SET, label, site.name, where, result.message)
  local ctx = ns.Finder.context()
  local warning = ctx and ns.FactionPolicy.warning(site, ctx.faction)
  if warning then ns.print(L["WARNING_" .. warning:upper()]) end
end

---@param need WSNeed
function Navigate.nearest(need)
  local ctx = ns.Finder.context()
  if not ctx then
    ns.print(ns.L.NO_POSITION)
    return
  end
  local result = ns.Finder.nearest(need, ctx)
  if not result.site then
    local kind = ns.Kinds.get(need)
    ns.print(ns.L["REASON_" .. (result.reason or "none-known"):upper():gsub("-", "_")], kind and kind.label or need)
    return
  end
  Navigate.go(result.site, need, result.distance, result.hubName)
end
