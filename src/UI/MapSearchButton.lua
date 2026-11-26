local _, ns = ...

---A small floating search button (anvil with a magnifier) in a chosen corner of the world map.
---Clicking it opens the spotlight search. Attaches once the world map exists; never touches the
---map's own frames beyond parenting to it.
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

---@return { enabled: boolean, corner: string }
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
  local x = corner:find("LEFT") and inset or -inset
  local y = corner:find("TOP") and -inset or inset
  button:ClearAllPoints()
  button:SetPoint(corner, anchor, corner, x, y)
  button:SetShown(settings.enabled)
  if not settings.enabled then ns.UI.MapSearchOverlay.hide() end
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
  button:SetScript("OnClick", function() ns.UI.MapSearchOverlay.toggle() end)
  button:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine(ns.L.MAP_SEARCH_TIP)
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

---@param corner string one of MapSearchButton.CORNERS
function MapSearchButton.setCorner(corner)
  if not MapSearchButton.isCorner(corner) then return end
  MapSearchButton.settings().corner = corner
  MapSearchButton.place()
end

ns.events.on("WS_LOGIN", MapSearchButton, MapSearchButton.attach)
ns.events.register("ADDON_LOADED", function(name)
  if name == "Blizzard_WorldMap" then MapSearchButton.attach() end
end)
