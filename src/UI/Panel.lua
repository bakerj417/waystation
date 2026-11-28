local _, ns = ...

---The small movable panel opened by right-clicking the icon or `/ws panel`: a search box, quick
---buttons for the character's needs and a Clear button.
---@class WSPanel
local Panel = {}
ns.UI.Panel = Panel

Panel.WIDTH = 260
Panel.PADDING = 10
Panel.HEADER_HEIGHT = 30
Panel.FOOTER_HEIGHT = 34
Panel.CLEAR_WIDTH, Panel.CLEAR_HEIGHT = 60, 20
Panel.REFRESH_EVENTS = { "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA", "SKILL_LINES_CHANGED" }

---@type table?
Panel.frame = nil
---@type table?
Panel.clearButton = nil
---@type WSPinToggleButtons?
Panel.pinToggles = nil

---@param frame table
local function place(frame)
  local saved = ns.db.profile.panel
  frame:ClearAllPoints()
  frame:SetPoint("TOPLEFT", UIParent, saved.relativePoint, saved.x, saved.y)
end

---Stores the top-left corner so the panel keeps its place and grows downward.
---@param frame table
local function savePosition(frame)
  local left, top = frame:GetLeft(), frame:GetTop()
  if not left or not top then return end
  local saved = ns.db.profile.panel
  saved.relativePoint, saved.x, saved.y = "BOTTOMLEFT", left, top
  place(frame)
end

---@param frame table
local function addChrome(frame)
  local border = frame:CreateTexture(nil, "BACKGROUND", nil, -1)
  border:SetPoint("TOPLEFT", frame, "TOPLEFT", -1, 1)
  border:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 1, -1)
  border:SetColorTexture(0.45, 0.45, 0.45, 1)
  local background = frame:CreateTexture(nil, "BACKGROUND")
  background:SetAllPoints(frame)
  background:SetColorTexture(0.05, 0.05, 0.05, 0.95)
  local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  title:SetPoint("TOPLEFT", frame, "TOPLEFT", Panel.PADDING, -9)
  title:SetText(ns.L.ADDON)
  local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
  close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
  close:SetScript("OnClick", function() frame:Hide() end)
  local clear = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
  clear:SetSize(Panel.CLEAR_WIDTH, Panel.CLEAR_HEIGHT)
  clear:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -Panel.PADDING, 8)
  clear:SetText(ns.L.PANEL_CLEAR)
  clear:SetScript("OnClick", function()
    ns.WaypointService.clear()
    ns.print(ns.L.WAYPOINT_CLEARED)
  end)
  Panel.clearButton = clear
  Panel.pinToggles = ns.UI.PinToggles.attach(frame, "BOTTOMLEFT", frame, Panel.PADDING, 8)
end

---@return table
local function create()
  local frame = CreateFrame("Frame", nil, UIParent)
  local rowWidth = Panel.WIDTH - 2 * Panel.PADDING
  frame:SetSize(Panel.WIDTH, Panel.HEADER_HEIGHT + Panel.FOOTER_HEIGHT)
  frame:SetFrameStrata("MEDIUM")
  frame:SetClampedToScreen(true)
  frame:SetMovable(true)
  frame:EnableMouse(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", function(self) self:StartMoving() end)
  frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    savePosition(self)
  end)
  addChrome(frame)
  ns.UI.PanelSearch.attach(frame, Panel.HEADER_HEIGHT, Panel.PADDING, rowWidth)
  ns.UI.PanelQuickButtons.attach(frame, Panel.PADDING, rowWidth)
  place(frame)
  frame:Hide()
  frame:SetScript("OnShow", Panel.refresh)
  for _, event in ipairs(Panel.REFRESH_EVENTS) do
    ns.events.register(event, function()
      if frame:IsShown() then Panel.refresh() end
    end)
  end
  return frame
end

---Rebuilds the result rows and quick buttons and fits the height to them.
function Panel.refresh()
  local frame = Panel.frame
  if not frame then return end
  local ctx = ns.Finder.context()
  local y = ns.UI.PanelSearch.render(Panel.HEADER_HEIGHT, ctx)
  y = ns.UI.PanelQuickButtons.render(y, ctx)
  frame:SetHeight(y + Panel.FOOTER_HEIGHT)
end

---@param site WSSite
---@param need WSNeed?
---@param distance number?
---@param hubName string?
function Panel.navigate(site, need, distance, hubName)
  ns.UI.Navigate.go(site, need, distance, hubName)
  Panel.refresh()
end

---@return boolean
function Panel.isShown()
  return Panel.frame ~= nil and Panel.frame:IsShown()
end

function Panel.toggle()
  if not Panel.frame then Panel.frame = create() end
  Panel.frame:SetShown(not Panel.frame:IsShown())
end

---Shows the panel (creating it if needed) with the cursor in the search box.
function Panel.openSearch()
  if not Panel.frame then Panel.frame = create() end
  Panel.frame:Show()
  ns.UI.PanelSearch.focus()
end

ns.events.on("WS_RESULTS_CHANGED", Panel, function()
  if Panel.isShown() then Panel.refresh() end
end)
