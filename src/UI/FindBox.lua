local _, ns = ...

---A 160 px search box at the cursor. Enter shows the top 5 matches as a menu.
---@class WSFindBox
local FindBox = {}
ns.UI.FindBox = FindBox

FindBox.WIDTH = 160
FindBox.RESULTS = 5

---@type table?
local box

---@return table
local function create()
  local frame = CreateFrame("EditBox", nil, UIParent, "InputBoxTemplate")
  frame:SetSize(FindBox.WIDTH, 20)
  frame:SetFrameStrata("DIALOG")
  frame:SetAutoFocus(true)
  frame:SetScript("OnEnterPressed", function(self)
    local text = self:GetText()
    self:Hide()
    FindBox.run(text)
  end)
  frame:SetScript("OnEscapePressed", function(self) self:Hide() end)
  frame:SetScript("OnEditFocusLost", function(self) self:Hide() end)
  local hint = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  hint:SetPoint("BOTTOMLEFT", frame, "TOPLEFT", 0, 2)
  hint:SetText(ns.L.FIND_PROMPT)
  return frame
end

function FindBox.show()
  box = box or create()
  local scale = UIParent:GetEffectiveScale()
  local x, y = GetCursorPosition()
  box:ClearAllPoints()
  box:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / scale, y / scale)
  box:SetText("")
  box:Show()
  box:SetFocus()
end

---@param text string
---@return WSSearchHit[]
function FindBox.run(text)
  local hits = ns.Finder.search(text, ns.Finder.context(), FindBox.RESULTS)
  ns.UI.QuickMenu.openResults(hits)
  return hits
end
