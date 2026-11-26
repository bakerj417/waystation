local _, ns = ...

---Two small buttons that flip the map pins: all on/off, and "my professions" vs "everything".
---Used in the panel footer and the world-map search; labels follow WS_PINS_CHANGED.
---@class WSPinToggles
local PinToggles = {}
ns.UI.PinToggles = PinToggles

PinToggles.WIDTH, PinToggles.HEIGHT, PinToggles.GAP = 74, 20, 4

---@class WSPinToggleButtons
---@field power table
---@field scope table

---@type WSPinToggleButtons[]
local sets = {}

---@param set WSPinToggleButtons
local function relabel(set)
  local L, MapPins = ns.L, ns.UI.MapPins
  set.power:SetText(MapPins.isEnabled() and L.PINS_BUTTON_ON or L.PINS_BUTTON_OFF)
  set.scope:SetText(MapPins.settings().onlyRelevant and L.PINS_BUTTON_MINE or L.PINS_BUTTON_ALL)
  set.scope:SetEnabled(MapPins.isEnabled())
end

---@param parent table
---@param text string tooltip line
---@param onClick fun()
---@return table
local function button(parent, text, onClick)
  local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
  b:SetSize(PinToggles.WIDTH, PinToggles.HEIGHT)
  b:SetScript("OnClick", onClick)
  b:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine(text)
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  return b
end

---Creates the pair left to right from `point` of `relativeTo`.
---@param parent table
---@param point string
---@param relativeTo table
---@param x number
---@param y number
---@return WSPinToggleButtons
function PinToggles.attach(parent, point, relativeTo, x, y)
  local MapPins = ns.UI.MapPins
  local power = button(parent, ns.L.PINS_TIP_POWER, function() MapPins.setEnabled(not MapPins.isEnabled()) end)
  power:SetPoint(point, relativeTo, point, x, y)
  local scope = button(parent, ns.L.PINS_TIP_SCOPE, function()
    MapPins.setOnlyRelevant(not MapPins.settings().onlyRelevant)
  end)
  scope:SetPoint("LEFT", power, "RIGHT", PinToggles.GAP, 0)
  ---@type WSPinToggleButtons
  local set = { power = power, scope = scope }
  sets[#sets + 1] = set
  relabel(set)
  return set
end

ns.events.on("WS_PINS_CHANGED", PinToggles, function()
  for _, set in ipairs(sets) do relabel(set) end
end)
