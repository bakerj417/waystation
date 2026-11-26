local _, ns = ...

---Spotlight-style search over the world map: one wide search box, the closest matches live as you
---type, Enter goes to the first, Escape closes. Pin toggles sit underneath.
---@class WSMapSearchOverlay
local MapSearchOverlay = {}
ns.UI.MapSearchOverlay = MapSearchOverlay

MapSearchOverlay.WIDTH = 360
MapSearchOverlay.PADDING = 10
MapSearchOverlay.BOX_HEIGHT = 24
MapSearchOverlay.GAP = 6
MapSearchOverlay.TOP_OFFSET = 60
MapSearchOverlay.RESULTS = 8

---@type table?
MapSearchOverlay.frame = nil
---@type table?
MapSearchOverlay.box = nil
---@type WSPanelRowList?
MapSearchOverlay.rows = nil
---@type WSSearchHit[]
MapSearchOverlay.hits = {}
---@type WSPinToggleButtons?
MapSearchOverlay.pinToggles = nil

---@param hit WSSearchHit
local function navigate(hit)
  MapSearchOverlay.hide()
  ns.UI.Navigate.go(hit.site, hit.need, hit.distance, nil)
end

function MapSearchOverlay.render()
  local frame, box, rows = MapSearchOverlay.frame, MapSearchOverlay.box, MapSearchOverlay.rows
  if not frame or not box or not rows then return end
  local PanelRow, Navigate, P = ns.UI.PanelRow, ns.UI.Navigate, MapSearchOverlay
  local text = box:GetText()
  P.hits = text:find("%S") and ns.Finder.search(text, ns.Finder.context(), P.RESULTS) or {}
  PanelRow.reset(rows)
  local y = P.PADDING + P.BOX_HEIGHT + P.GAP
  for _, hit in ipairs(P.hits) do
    y = PanelRow.add(rows, y, { text = Navigate.hitText(hit), icon = Navigate.hitIcon(hit), onClick = function() navigate(hit) end })
  end
  if #P.hits == 0 and text:find("%S") then y = PanelRow.add(rows, y, { text = ns.L.MENU_NO_RESULTS }) end
  if rows.used > 0 then y = y + P.GAP end
  frame:SetHeight(y + ns.UI.PinToggles.HEIGHT + P.PADDING)
end

---@param frame table
local function addBackground(frame)
  local border = frame:CreateTexture(nil, "BACKGROUND", nil, -1)
  border:SetPoint("TOPLEFT", frame, "TOPLEFT", -1, 1)
  border:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 1, -1)
  border:SetColorTexture(0.55, 0.45, 0.2, 1)
  local background = frame:CreateTexture(nil, "BACKGROUND")
  background:SetAllPoints(frame)
  background:SetColorTexture(0.04, 0.04, 0.04, 0.94)
end

---@param frame table
---@param width number
---@return table box
local function addBox(frame, width)
  local P = MapSearchOverlay
  local box = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
  box:SetSize(width - P.GAP, P.BOX_HEIGHT)
  box:SetPoint("TOPLEFT", frame, "TOPLEFT", P.PADDING + P.GAP, -P.PADDING)
  box:SetAutoFocus(false)
  local hint = box:CreateFontString(nil, "OVERLAY", "GameFontDisable")
  hint:SetPoint("LEFT", box, "LEFT", 2, 0)
  hint:SetText(ns.L.FIND_PROMPT)
  box:SetScript("OnTextChanged", function(self)
    hint:SetShown(self:GetText() == "")
    MapSearchOverlay.render()
  end)
  box:SetScript("OnEnterPressed", function()
    local first = MapSearchOverlay.hits[1]
    if first then navigate(first) else MapSearchOverlay.hide() end
  end)
  box:SetScript("OnEscapePressed", MapSearchOverlay.hide)
  return box
end

---@param host table the world map frame the overlay floats over
---@param anchor table region to centre on (the map canvas when there is one)
local function create(host, anchor)
  local P = MapSearchOverlay
  local width = P.WIDTH - 2 * P.PADDING
  local frame = CreateFrame("Frame", nil, host)
  frame:SetFrameStrata("FULLSCREEN_DIALOG")
  frame:SetWidth(P.WIDTH)
  frame:SetPoint("TOP", anchor, "TOP", 0, -P.TOP_OFFSET)
  frame:EnableMouse(true)
  addBackground(frame)
  P.box = addBox(frame, width)
  P.rows = ns.UI.PanelRow.newList(frame, P.PADDING, width)
  P.pinToggles = ns.UI.PinToggles.attach(frame, "BOTTOMLEFT", frame, P.PADDING, P.PADDING)
  frame:Hide()
  P.frame = frame
end

---@param host table
---@param anchor table
function MapSearchOverlay.attach(host, anchor)
  if not MapSearchOverlay.frame then create(host, anchor) end
end

---Shows the overlay with an empty, focused search box.
function MapSearchOverlay.open()
  local frame, box = MapSearchOverlay.frame, MapSearchOverlay.box
  if not frame or not box then return end
  frame:Show()
  box:SetText("")
  box:SetFocus()
  MapSearchOverlay.render()
end

function MapSearchOverlay.hide()
  if MapSearchOverlay.box then MapSearchOverlay.box:ClearFocus() end
  if MapSearchOverlay.frame then MapSearchOverlay.frame:Hide() end
end

---@return boolean
function MapSearchOverlay.isShown()
  return MapSearchOverlay.frame ~= nil and MapSearchOverlay.frame:IsShown()
end

function MapSearchOverlay.toggle()
  if MapSearchOverlay.isShown() then MapSearchOverlay.hide() else MapSearchOverlay.open() end
end
