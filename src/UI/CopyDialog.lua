local _, ns = ...

---A small read-only box that shows one line of text (a link) selected, ready for Ctrl+C.
---The game cannot open a browser or write the clipboard itself.
---@class WSCopyDialog
local CopyDialog = {}
ns.UI.CopyDialog = CopyDialog

CopyDialog.WIDTH, CopyDialog.HEIGHT = 460, 110
CopyDialog.BACKDROP = {
  bgFile = "Interface\\Buttons\\WHITE8X8",
  edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
  edgeSize = 12,
  insets = { left = 3, right = 3, top = 3, bottom = 3 },
}

---@type table?
CopyDialog.frame = nil
---@type table?
CopyDialog.box = nil
---@type table?
CopyDialog.title = nil
---@type table?
CopyDialog.hint = nil
CopyDialog.text = ""

local function selectAll()
  if CopyDialog.box then CopyDialog.box:HighlightText() end
end

local function create()
  local frame = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
  frame:SetSize(CopyDialog.WIDTH, CopyDialog.HEIGHT)
  frame:SetPoint("CENTER", UIParent, "CENTER", 0, 120)
  frame:SetFrameStrata("DIALOG")
  frame:EnableMouse(true)
  frame:SetBackdrop(CopyDialog.BACKDROP)
  frame:SetBackdropColor(0.09, 0.09, 0.10, 0.95)
  frame:SetBackdropBorderColor(0.32, 0.32, 0.34, 1)
  local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  title:SetPoint("TOPLEFT", frame, "TOPLEFT", 14, -12)
  local hint = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  hint:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
  local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
  close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
  local box = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
  box:SetSize(CopyDialog.WIDTH - 36, 24)
  box:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 20, 18)
  box:SetAutoFocus(false)
  box:SetScript("OnTextChanged", function(self, userInput)
    if userInput then self:SetText(CopyDialog.text) selectAll() end
  end)
  box:SetScript("OnEditFocusGained", selectAll)
  box:SetScript("OnMouseUp", selectAll)
  box:SetScript("OnEscapePressed", function() frame:Hide() end)
  box:SetScript("OnEnterPressed", function() frame:Hide() end)
  CopyDialog.frame, CopyDialog.box, CopyDialog.title, CopyDialog.hint = frame, box, title, hint
end

---@param title string
---@param hint string
---@param text string
function CopyDialog.show(title, hint, text)
  if not CopyDialog.frame then create() end
  local frame, box = CopyDialog.frame, CopyDialog.box
  if not frame or not box then return end
  CopyDialog.text = text
  CopyDialog.title:SetText(title)
  CopyDialog.hint:SetText(hint)
  box:SetText(text)
  box:SetCursorPosition(0)
  frame:Show()
  box:SetFocus()
  selectAll()
end
