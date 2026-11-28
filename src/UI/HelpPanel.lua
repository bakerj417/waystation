local _, ns = ...

---"/ws help": a few short pages (getting started, searching, commands, mouse and buttons), each a
---list of rows with a gold key ("/ws find", "Right-click") and a plain explanation. Back and Next
---move between pages. Content lives in Locale/enUS_Help.lua.
---@class WSHelpPanel
local HelpPanel = {}
ns.UI.HelpPanel = HelpPanel

HelpPanel.WIDTH = 460
HelpPanel.PADDING = 16
HelpPanel.KEY_WIDTH = 140
HelpPanel.ROW_GAP = 10
HelpPanel.HEADER = 44
HelpPanel.FOOTER = 44
HelpPanel.BACKGROUND = { 0.09, 0.09, 0.10, 0.95 }
HelpPanel.EDGE = { 0.32, 0.32, 0.34, 1 }
HelpPanel.KEY_COLOR = { 1, 0.82, 0.25 }
HelpPanel.BACKDROP = {
  bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12,
  insets = { left = 3, right = 3, top = 3, bottom = 3 },
}

---@type table?
HelpPanel.frame = nil
HelpPanel.page = 1
HelpPanel.rows = {}

---@param frame table
---@param label string
---@param point string
---@param x number
---@param onClick fun()
---@return table
local function footerButton(frame, label, point, x, onClick)
  local button = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
  button:SetSize(80, 22)
  button:SetPoint(point, frame, point, x, 12)
  button:SetText(label)
  button:SetScript("OnClick", onClick)
  return button
end

local function create()
  local P = HelpPanel
  local frame = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
  frame:SetWidth(P.WIDTH)
  frame:SetPoint("CENTER", UIParent, "CENTER", 0, 80)
  frame:SetFrameStrata("DIALOG")
  frame:SetBackdrop(P.BACKDROP)
  frame:SetBackdropColor(P.BACKGROUND[1], P.BACKGROUND[2], P.BACKGROUND[3], P.BACKGROUND[4])
  frame:SetBackdropBorderColor(P.EDGE[1], P.EDGE[2], P.EDGE[3], P.EDGE[4])
  frame:EnableMouse(true)
  frame:SetMovable(true)
  frame:SetClampedToScreen(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", frame.StartMoving)
  frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
  local icon = frame:CreateTexture(nil, "ARTWORK")
  icon:SetSize(20, 20)
  icon:SetPoint("TOPLEFT", frame, "TOPLEFT", 14, -12)
  icon:SetTexture(ns.UI.MinimapButton.ICON)
  local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  title:SetPoint("LEFT", icon, "RIGHT", 8, 0)
  local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
  close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
  local pageLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  pageLabel:SetPoint("BOTTOM", frame, "BOTTOM", 0, 17)
  frame.title, frame.pageLabel = title, pageLabel
  frame.back = footerButton(frame, ns.L.HELP_BACK, "BOTTOMLEFT", P.PADDING, function() HelpPanel.show(HelpPanel.page - 1) end)
  frame.next = footerButton(frame, ns.L.HELP_NEXT, "BOTTOMRIGHT", -P.PADDING, function() HelpPanel.show(HelpPanel.page + 1) end)
  frame:Hide()
  P.frame = frame
end

---@param index integer
---@return table
local function row(index)
  if HelpPanel.rows[index] then return HelpPanel.rows[index] end
  local P, frame = HelpPanel, HelpPanel.frame --[[@as table]]
  local key = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  key:SetJustifyH("LEFT")
  key:SetWidth(P.KEY_WIDTH - 8)
  key:SetTextColor(P.KEY_COLOR[1], P.KEY_COLOR[2], P.KEY_COLOR[3])
  local text = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  text:SetJustifyH("LEFT")
  text:SetWidth(P.WIDTH - 2 * P.PADDING - P.KEY_WIDTH)
  local entry = { key = key, text = text }
  HelpPanel.rows[index] = entry
  return entry
end

---@param pageIndex integer
function HelpPanel.show(pageIndex)
  if not HelpPanel.frame then create() end
  local P, L, frame = HelpPanel, ns.L, HelpPanel.frame --[[@as table]]
  local pages = L.HELP_PAGES
  pageIndex = math.max(1, math.min(#pages, pageIndex))
  P.page = pageIndex
  local page = pages[pageIndex]
  frame.title:SetText(L.HELP_TITLE:format(page.title))
  for _, entry in ipairs(P.rows) do entry.key:Hide() entry.text:Hide() end
  local y = P.HEADER
  for i, item in ipairs(page.rows) do
    local entry = row(i)
    entry.key:SetPoint("TOPLEFT", frame, "TOPLEFT", P.PADDING, -y)
    entry.key:SetText(item.key)
    entry.text:SetPoint("TOPLEFT", frame, "TOPLEFT", P.PADDING + P.KEY_WIDTH, -y - 1)
    entry.text:SetText(item.text)
    entry.key:Show() entry.text:Show()
    y = y + math.max(entry.text:GetStringHeight(), entry.key:GetStringHeight()) + P.ROW_GAP
  end
  frame.pageLabel:SetText(L.HELP_PAGE:format(pageIndex, #pages))
  frame.back:SetEnabled(pageIndex > 1)
  frame.next:SetEnabled(pageIndex < #pages)
  frame:SetHeight(y + P.FOOTER)
  frame:Show()
end

function HelpPanel.toggle()
  if HelpPanel.frame and HelpPanel.frame:IsShown() then HelpPanel.frame:Hide() else HelpPanel.show(1) end
end

ns.UI.SlashCommands.register("help", HelpPanel.toggle)
