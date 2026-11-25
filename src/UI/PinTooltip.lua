local _, ns = ...

---@class WSTooltipLine
---@field text string
---@field r number
---@field g number
---@field b number

---Faction, access warning, confidence and source lines for a pin tooltip.
---@class WSPinTooltip
local PinTooltip = {}
ns.UI.PinTooltip = PinTooltip

local FACTION_COLORS = { A = { 0.3, 0.55, 1 }, H = { 1, 0.3, 0.3 }, N = { 1, 0.85, 0.2 } }

---@param site WSSite
---@return WSTooltipLine[]
function PinTooltip.details(site)
  local L = ns.L
  local lines = {}
  local function add(text, color)
    lines[#lines + 1] = { text = text, r = color[1], g = color[2], b = color[3] }
  end
  if site.faction then add(L["PIN_FACTION_" .. site.faction], FACTION_COLORS[site.faction]) end
  local ctx = ns.Finder.context()
  local warning = ctx and ns.FactionPolicy.warning(site, ctx.faction)
  if warning then add(L["PIN_WARNING_" .. warning:upper()], { 1, 0.5, 0.1 }) end
  add(L["PIN_CONFIDENCE_" .. site.confidence:upper():gsub("-", "_")] or site.confidence, { 0.7, 0.7, 0.7 })
  add(site.confidence == "learned" and L.PIN_SOURCE_LEARNED or L.PIN_SOURCE_DATA, { 0.5, 0.5, 0.5 })
  add(L.PIN_CLICK_HINT, { 0.5, 0.8, 1 })
  return lines
end
