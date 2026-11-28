local _, ns = ...

---Spotlight-style search over the world map: a wide, borderless search field with a magnifier,
---live results under a hairline, and a quiet footer with the pin toggles and key hints.
---Up/Down or Tab move the highlight, Enter goes there, Escape closes. Closing the map closes it too,
---so it never comes back open by itself.
---@class WSMapSearchOverlay
local MapSearchOverlay = {}
ns.UI.MapSearchOverlay = MapSearchOverlay

MapSearchOverlay.WIDTH = 520
MapSearchOverlay.PADDING = 8
MapSearchOverlay.BOX_HEIGHT = 40
MapSearchOverlay.FONT, MapSearchOverlay.FONT_SIZE = "Fonts\\FRIZQT__.TTF", 18
MapSearchOverlay.FOOTER_HEIGHT = 24
MapSearchOverlay.TOP_OFFSET = 70
MapSearchOverlay.BACKGROUND = { 0.09, 0.09, 0.10, 0.95 }
MapSearchOverlay.EDGE = { 0.32, 0.32, 0.34, 1 }
MapSearchOverlay.BACKDROP = {
  bgFile = "Interface\\Buttons\\WHITE8X8",
  edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
  edgeSize = 12,
  insets = { left = 3, right = 3, top = 3, bottom = 3 },
}

---@type table?
MapSearchOverlay.frame = nil
---@type table?
MapSearchOverlay.box = nil
---@type table?
MapSearchOverlay.divider = nil
---@type table?
MapSearchOverlay.keys = nil
---@type WSPinToggleButtons?
MapSearchOverlay.pinToggles = nil

---@param hit WSSearchHit
local function navigate(hit)
  MapSearchOverlay.hide()
  ns.UI.Navigate.go(hit.site, hit.need, hit.distance, nil)
end

function MapSearchOverlay.render()
  local frame, box = MapSearchOverlay.frame, MapSearchOverlay.box
  if not frame or not box then return end
  local P, Results = MapSearchOverlay, ns.UI.MapSearchResults
  local text = box:GetText()
  local hits = text:find("%S") and ns.Finder.search(text, ns.Finder.context(), Results.MAX) or {}
  local top = P.PADDING + P.BOX_HEIGHT
  local y = Results.render(hits, text, top + P.PADDING / 2)
  local hasRows = Results.used > 0
  P.divider:SetShown(hasRows)
  frame:SetHeight((hasRows and y + P.PADDING / 2 or top) + P.FOOTER_HEIGHT + P.PADDING / 2)
end

---@param frame table
---@param width number
---@return table box
local function addSearchField(frame, width)
  local P = MapSearchOverlay
  local magnifier = frame:CreateTexture(nil, "ARTWORK")
  magnifier:SetSize(20, 20)
  magnifier:SetPoint("TOPLEFT", frame, "TOPLEFT", P.PADDING + 10, -(P.PADDING + (P.BOX_HEIGHT - 20) / 2))
  magnifier:SetTexture(ns.UI.MapSearchButton.MAGNIFIER)
  magnifier:SetVertexColor(0.75, 0.75, 0.75)
  local box = CreateFrame("EditBox", nil, frame)
  box:SetSize(width - 44, P.BOX_HEIGHT)
  box:SetPoint("TOPLEFT", frame, "TOPLEFT", P.PADDING + 40, -P.PADDING)
  box:SetFont(P.FONT, P.FONT_SIZE, "")
  box:SetTextColor(1, 1, 1)
  box:SetAutoFocus(false)
  local hint = box:CreateFontString(nil, "OVERLAY")
  hint:SetFont(P.FONT, P.FONT_SIZE, "")
  hint:SetTextColor(0.45, 0.45, 0.47)
  hint:SetPoint("LEFT", box, "LEFT", 0, 0)
  hint:SetText(ns.L.MAP_SEARCH_PROMPT)
  local Results = ns.UI.MapSearchResults
  box:SetScript("OnTextChanged", function(self)
    hint:SetShown(self:GetText() == "")
    MapSearchOverlay.render()
  end)
  box:SetScript("OnArrowPressed", function(_, key)
    if key == "DOWN" then Results.move(1) elseif key == "UP" then Results.move(-1) end
  end)
  box:SetScript("OnTabPressed", function() Results.move(IsShiftKeyDown() and -1 or 1) end)
  box:SetScript("OnEnterPressed", function()
    if #Results.hits > 0 then Results.choose() else MapSearchOverlay.hide() end
  end)
  box:SetScript("OnEscapePressed", MapSearchOverlay.hide)
  box:SetScript("OnEditFocusGained", function() MapSearchOverlay.showKeyHint(true) end)
  box:SetScript("OnEditFocusLost", function() MapSearchOverlay.showKeyHint(false) end)
  return box
end

---The keys only work while typing, so the footer names them then, and otherwise says how to
---get back in or close.
---@param typing boolean
function MapSearchOverlay.showKeyHint(typing)
  local keys = MapSearchOverlay.keys
  if keys then keys:SetText(typing and ns.L.MAP_SEARCH_KEYS or ns.L.MAP_SEARCH_UNFOCUSED) end
end

---@param frame table
local function addFooter(frame)
  local P = MapSearchOverlay
  P.pinToggles = ns.UI.PinToggles.attach(frame, "BOTTOMLEFT", frame, P.PADDING + 6, P.PADDING / 2 + 2, true)
  local keys = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  keys:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -(P.PADDING + 8), P.PADDING / 2 + 7)
  P.keys = keys
  P.showKeyHint(false)
end

---@param host table the world map frame the overlay floats over
---@param anchor table region to centre on (the map canvas when there is one)
local function create(host, anchor)
  local P = MapSearchOverlay
  local width = P.WIDTH - 2 * P.PADDING
  local frame = CreateFrame("Frame", nil, host, "BackdropTemplate")
  frame:SetFrameStrata("FULLSCREEN_DIALOG")
  frame:SetWidth(P.WIDTH)
  frame:SetPoint("TOP", anchor, "TOP", 0, -P.TOP_OFFSET)
  frame:EnableMouse(true)
  frame:SetBackdrop(P.BACKDROP)
  frame:SetBackdropColor(P.BACKGROUND[1], P.BACKGROUND[2], P.BACKGROUND[3], P.BACKGROUND[4])
  frame:SetBackdropBorderColor(P.EDGE[1], P.EDGE[2], P.EDGE[3], P.EDGE[4])
  P.box = addSearchField(frame, width)
  local divider = frame:CreateTexture(nil, "ARTWORK")
  divider:SetHeight(1)
  divider:SetPoint("TOPLEFT", frame, "TOPLEFT", P.PADDING, -(P.PADDING + P.BOX_HEIGHT))
  divider:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -P.PADDING, -(P.PADDING + P.BOX_HEIGHT))
  divider:SetColorTexture(1, 1, 1, 0.08)
  P.divider = divider
  ns.UI.MapSearchResults.attach(frame, P.PADDING, width, navigate)
  addFooter(frame)
  frame:SetScript("OnMouseDown", function() P.box:SetFocus() end)
  frame:SetScript("OnHide", MapSearchOverlay.hide)
  frame:Hide()
  P.frame = frame
end

---@param host table
---@param anchor table
function MapSearchOverlay.attach(host, anchor)
  if not MapSearchOverlay.frame then create(host, anchor) end
end

---Shows the overlay with an empty, focused search field.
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

ns.events.on("WS_RESULTS_CHANGED", MapSearchOverlay, function()
  if MapSearchOverlay.isShown() then MapSearchOverlay.render() end
end)
