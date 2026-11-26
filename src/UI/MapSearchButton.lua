local _, ns = ...

---A small floating search button (anvil with a magnifier) on the world map. Click opens the
---spotlight search; drag moves it. The spot is saved as an offset from the nearest corner of the
---map canvas, so it stays put when the map is resized. Never touches the map's own frames beyond
---parenting to it.
---@class WSMapSearchButton
local MapSearchButton = {}
ns.UI.MapSearchButton = MapSearchButton

MapSearchButton.SIZE = 30
MapSearchButton.INSET = 12
MapSearchButton.CORNERS = { "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT" }
MapSearchButton.ANVIL = "Interface\\Icons\\Trade_BlackSmithing"
MapSearchButton.MAGNIFIER = "Interface\\Common\\UI-Searchbox-Icon"

---@type table?
MapSearchButton.button = nil
---@type table?
MapSearchButton.anchor = nil

---@return { enabled: boolean, corner: string, x: number?, y: number? }
function MapSearchButton.settings()
  return ns.db.profile.mapSearch
end

---@param corner string
---@return boolean
function MapSearchButton.isCorner(corner)
  for _, known in ipairs(MapSearchButton.CORNERS) do
    if known == corner then return true end
  end
  return false
end

function MapSearchButton.place()
  local button, anchor = MapSearchButton.button, MapSearchButton.anchor
  if not button or not anchor then return end
  local settings = MapSearchButton.settings()
  local corner = MapSearchButton.isCorner(settings.corner) and settings.corner or "BOTTOMRIGHT"
  local inset = MapSearchButton.INSET
  local x = settings.x or (corner:find("LEFT") and inset or -inset)
  local y = settings.y or (corner:find("TOP") and -inset or inset)
  button:ClearAllPoints()
  button:SetPoint(corner, anchor, corner, x, y)
  button:SetShown(settings.enabled)
  if not settings.enabled then ns.UI.MapSearchOverlay.hide() end
end

---Saves the dragged spot as an offset from whichever canvas corner is closest to the button.
---@param button table
function MapSearchButton.saveDrag(button)
  local anchor = MapSearchButton.anchor
  if not anchor then return end
  local left, right, top, bottom = button:GetLeft(), button:GetRight(), button:GetTop(), button:GetBottom()
  local aLeft, aRight, aTop, aBottom = anchor:GetLeft(), anchor:GetRight(), anchor:GetTop(), anchor:GetBottom()
  if not (left and right and top and bottom and aLeft and aRight and aTop and aBottom) then return end
  local useLeft = (left + right) / 2 - aLeft < aRight - (left + right) / 2
  local useTop = aTop - (top + bottom) / 2 < (top + bottom) / 2 - aBottom
  local settings = MapSearchButton.settings()
  settings.corner = (useTop and "TOP" or "BOTTOM") .. (useLeft and "LEFT" or "RIGHT")
  settings.x = useLeft and left - aLeft or right - aRight
  settings.y = useTop and top - aTop or bottom - aBottom
  MapSearchButton.place()
end

---@param host table
---@return table
local function create(host)
  local size = MapSearchButton.SIZE
  local button = CreateFrame("Button", nil, host)
  button:SetSize(size, size)
  button:SetFrameStrata("FULLSCREEN_DIALOG")
  local ring = button:CreateTexture(nil, "BACKGROUND")
  ring:SetPoint("TOPLEFT", button, "TOPLEFT", -2, 2)
  ring:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 2, -2)
  ring:SetColorTexture(0.55, 0.45, 0.2, 0.9)
  local anvil = button:CreateTexture(nil, "ARTWORK")
  anvil:SetAllPoints(button)
  anvil:SetTexture(MapSearchButton.ANVIL)
  local magnifier = button:CreateTexture(nil, "OVERLAY")
  magnifier:SetSize(size * 0.55, size * 0.55)
  magnifier:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 3, -3)
  magnifier:SetTexture(MapSearchButton.MAGNIFIER)
  local highlight = button:CreateTexture(nil, "HIGHLIGHT")
  highlight:SetAllPoints(button)
  highlight:SetColorTexture(1, 1, 1, 0.2)
  button:SetMovable(true)
  button:SetClampedToScreen(true)
  button:RegisterForDrag("LeftButton")
  button:SetScript("OnDragStart", function(self) self:StartMoving() end)
  button:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    MapSearchButton.saveDrag(self)
  end)
  button:SetScript("OnClick", function() ns.UI.MapSearchOverlay.toggle() end)
  button:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine(ns.L.MAP_SEARCH_TIP)
    GameTooltip:AddLine(ns.L.MAP_SEARCH_DRAG, 0.5, 0.8, 1)
    GameTooltip:Show()
  end)
  button:SetScript("OnLeave", function() GameTooltip:Hide() end)
  return button
end

---Creates the button on the world map if the map is loaded; safe to call repeatedly.
function MapSearchButton.attach()
  if MapSearchButton.button or not ns.db then return end
  local host = WorldMapFrame
  if not host then return end
  local anchor = host.ScrollContainer or host
  MapSearchButton.anchor = anchor
  MapSearchButton.button = create(host)
  ns.UI.MapSearchOverlay.attach(host, anchor)
  MapSearchButton.place()
end

---@param enabled boolean
function MapSearchButton.setEnabled(enabled)
  MapSearchButton.settings().enabled = enabled
  MapSearchButton.place()
end

---Snaps the button back into a corner, dropping any dragged offset.
---@param corner string one of MapSearchButton.CORNERS
function MapSearchButton.setCorner(corner)
  if not MapSearchButton.isCorner(corner) then return end
  local settings = MapSearchButton.settings()
  settings.corner, settings.x, settings.y = corner, nil, nil
  MapSearchButton.place()
end

ns.events.on("WS_LOGIN", MapSearchButton, MapSearchButton.attach)
ns.events.register("ADDON_LOADED", function(name)
  if name == "Blizzard_WorldMap" then MapSearchButton.attach() end
end)
