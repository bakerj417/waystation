local _, ns = ...

---Which sites a character may be sent to (PLAN §7.4).
---@class WSFactionPolicy
local FactionPolicy = {}
ns.FactionPolicy = FactionPolicy

---@type table<WSPlayerFaction, WSFaction>
local SHORT = { Alliance = "A", Horde = "H" }

---@param site WSSite
---@param playerFaction WSPlayerFaction
---@param prefs WSPrefs
---@return boolean
function FactionPolicy.allows(site, playerFaction, prefs)
  if site.confidence == "name-only" and not prefs.includeNameOnly then return false end
  local access = site.access
  if access == "instance" or access == "hostile-camp" then return false end
  if access == "friendly-town" then
    return site.faction == SHORT[playerFaction] or prefs.includeHostile
  end
  if access == "hostile-city" then return prefs.includeHostile end
  if access == "neutral-town" then return prefs.includeNeutral end
  return prefs.includeContested
end

---@param site WSSite
---@param playerFaction WSPlayerFaction
---@return "contested"|"hostile"|nil
function FactionPolicy.warning(site, playerFaction)
  local access = site.access
  if access == "contested-outpost" or access == "unknown" then return "contested" end
  if access == "hostile-city" then return "hostile" end
  if access == "friendly-town" and site.faction ~= SHORT[playerFaction] then return "hostile" end
  return nil
end
