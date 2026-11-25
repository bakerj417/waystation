local _, ns = ...

---World-map pin buttons (14 px, the need's game icon, a count badge when a site shows several needs).
---Buttons are reused across refreshes; HereBeDragons-Pins parents and positions them on the map canvas.
---@class WSPinFrame
local PinFrame = {}
ns.UI.PinFrame = PinFrame

PinFrame.SIZE = 14
---Set by the AzNav handoff (M4); shift-click does nothing until then.
---@type fun(site: WSSite, need: WSNeed)?
PinFrame.onShiftClick = nil

---@type table[]
local pool = {}
local used = 0

---@param button table
local function showTooltip(button)
  local site, needs = button.site, button.needs
  GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
  GameTooltip:AddLine(site.name)
  for _, need in ipairs(needs) do
    GameTooltip:AddLine(ns.UI.Navigate.label(need, site), 1, 1, 1)
  end
  for _, line in ipairs(ns.UI.PinTooltip.details(site)) do
    GameTooltip:AddLine(line.text, line.r, line.g, line.b)
  end
  GameTooltip:Show()
end

---@return table
local function create()
  local button = CreateFrame("Button", nil, UIParent)
  button:SetSize(PinFrame.SIZE, PinFrame.SIZE)
  button.icon = button:CreateTexture(nil, "ARTWORK")
  button.icon:SetAllPoints()
  button.badge = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  button.badge:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 4, -2)
  button:RegisterForClicks("LeftButtonUp")
  button:SetScript("OnEnter", showTooltip)
  button:SetScript("OnLeave", function() GameTooltip:Hide() end)
  button:SetScript("OnClick", function(self)
    if IsShiftKeyDown() and PinFrame.onShiftClick then
      PinFrame.onShiftClick(self.site, self.needs[1])
    else
      ns.UI.Navigate.go(self.site, self.needs[1], nil, nil)
    end
  end)
  return button
end

function PinFrame.releaseAll()
  for i = 1, used do pool[i]:Hide() end
  used = 0
end

---@param site WSSite
---@param needs WSNeed[] at least one
---@return table button
function PinFrame.acquire(site, needs)
  used = used + 1
  local button = pool[used] or create()
  pool[used] = button
  button.site, button.needs = site, needs
  local kind = ns.Kinds.get(needs[1])
  button.icon:SetTexture(kind and kind.icon or 134400)
  button.badge:SetText(#needs > 1 and tostring(#needs) or "")
  button:Show()
  return button
end

---@return integer
function PinFrame.count()
  return used
end
