local _, ns = ...

---Minimap button through LibDataBroker + LibDBIcon when another addon has loaded them (ADR-19), plus the
---addon compartment entry named in the TOC, which needs no library.
---@class WSMinimapButton
local MinimapButton = {}
ns.UI.MinimapButton = MinimapButton

MinimapButton.ICON = "Interface\\AddOns\\Waystation\\Media\\Icon"

---@param owner table? the minimap button; nil from the addon compartment
---@param button string?
function MinimapButton.click(owner, button)
  if button == "MiddleButton" then
    if owner then
      MinimapButton.setShown(false)
      ns.print(ns.L.MINIMAP_HIDDEN)
    end
  elseif IsShiftKeyDown() then
    ns.Compat.SelfCheck.run()
    ns.UI.StatusLine.show()
  elseif button == "RightButton" then
    ns.UI.Panel.toggle()
  else
    ns.UI.QuickMenu.open(owner)
  end
end

---@param tooltip table GameTooltip-like
function MinimapButton.tooltip(tooltip)
  local L = ns.L
  tooltip:AddLine(L.ADDON)
  local names = {}
  for _, profession in ipairs(ns.Finder.professions()) do names[#names + 1] = profession.name end
  tooltip:AddLine(#names > 0 and L.TOOLTIP_PROFESSIONS:format(table.concat(names, ", ")) or L.TOOLTIP_NO_PROFESSIONS, 1, 1, 1)
  tooltip:AddLine(ns.UI.StatusLine.text(ns.db and ns.db.health), 0.7, 0.7, 0.7)
  tooltip:AddLine(L.TOOLTIP_HINT_LEFT, 0.5, 0.8, 1)
  tooltip:AddLine(L.TOOLTIP_HINT_RIGHT, 0.5, 0.8, 1)
  tooltip:AddLine(L.TOOLTIP_HINT_SHIFT, 0.5, 0.8, 1)
  tooltip:AddLine(L.TOOLTIP_HINT_MIDDLE, 0.5, 0.8, 1)
  tooltip:AddLine(L.TOOLTIP_HINT_HELP, 0.5, 0.8, 1)
end

---@param shown boolean
function MinimapButton.setShown(shown)
  ns.db.profile.minimap.hide = not shown
  local icon = LibStub("LibDBIcon-1.0", true)
  if not icon or not icon:IsRegistered(ns.name) then return end
  if shown then icon:Show(ns.name) else icon:Hide(ns.name) end
end

---@return boolean
function MinimapButton.isShown()
  return not ns.db.profile.minimap.hide
end

function MinimapButton.register()
  local ldb = LibStub("LibDataBroker-1.1", true)
  local icon = LibStub("LibDBIcon-1.0", true)
  if not ldb or not icon or icon:IsRegistered(ns.name) then return end
  local launcher = ldb:NewDataObject(ns.name, {
    type = "launcher",
    icon = MinimapButton.ICON,
    OnClick = function(frame, button) MinimapButton.click(frame, button) end,
    OnTooltipShow = MinimapButton.tooltip,
  })
  icon:Register(ns.name, launcher, ns.db.profile.minimap)
end
