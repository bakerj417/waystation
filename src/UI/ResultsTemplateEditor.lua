local _, ns = ...

---The advanced part of the "Search results" page: a checkbox that swaps the ordered parts for a
---typed template, the template box, and a guide to the words it understands.
---@class WSResultsTemplateEditor
local ResultsTemplateEditor = {}
ns.UI.ResultsTemplateEditor = ResultsTemplateEditor

ResultsTemplateEditor.WIDTH = 300

---@type table? the "Advanced" checkbox
ResultsTemplateEditor.toggle = nil
---@type table? the template edit box
ResultsTemplateEditor.box = nil
---@type table? box, guide and button, shown only in advanced mode
ResultsTemplateEditor.group = nil

---Adds the Advanced checkbox at `y` and the editor at `editorTop` on `frame`.
---@param frame table
---@param y number
---@param editorTop number
function ResultsTemplateEditor.create(frame, y, editorTop)
  local E, L, ResultText = ResultsTemplateEditor, ns.L, ns.UI.ResultText
  local toggle = CreateFrame("CheckButton", nil, frame, "UICheckButtonTemplate")
  toggle:SetSize(24, 24)
  toggle:SetPoint("TOPLEFT", frame, "TOPLEFT", 16, -y)
  toggle:SetScript("OnClick", function(self) ResultText.setAdvanced(self:GetChecked() and true or false) end)
  local label = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  label:SetPoint("LEFT", toggle, "RIGHT", 4, 0)
  label:SetText(L.RESULTS_ADVANCED)
  E.toggle = toggle

  local group = CreateFrame("Frame", nil, frame)
  group:SetPoint("TOPLEFT", frame, "TOPLEFT", 22, -editorTop)
  group:SetSize(E.WIDTH, 220)
  local box = CreateFrame("EditBox", nil, group, "InputBoxTemplate")
  box:SetAutoFocus(false)
  box:SetMaxLetters(255)
  box:SetSize(E.WIDTH, 20)
  box:SetPoint("TOPLEFT", group, "TOPLEFT", 4, 0)
  box:SetScript("OnTextChanged", function(self, userInput)
    if userInput then ResultText.setTemplate(self:GetText()) end
  end)
  box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  local guide = group:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  guide:SetPoint("TOPLEFT", box, "BOTTOMLEFT", -4, -8)
  guide:SetWidth(E.WIDTH)
  guide:SetJustifyH("LEFT")
  guide:SetText(L.RESULTS_TEMPLATE_GUIDE)
  local restart = CreateFrame("Button", nil, group, "UIPanelButtonTemplate")
  restart:SetSize(150, 20)
  restart:SetText(L.RESULTS_TEMPLATE_RESET)
  restart:SetPoint("TOPLEFT", guide, "BOTTOMLEFT", 0, -8)
  restart:SetScript("OnClick", function()
    box:ClearFocus()
    ResultText.setTemplate(nil)
  end)
  E.box, E.group = box, group
end

---Syncs the checkbox, shows the editor in advanced mode and puts the saved template in the box
---(left alone while it already matches what the player typed).
---@return boolean advanced
function ResultsTemplateEditor.refresh()
  local E, settings = ResultsTemplateEditor, ns.UI.ResultText.settings()
  local advanced = settings.advanced and true or false
  if not E.toggle then return advanced end
  E.toggle:SetChecked(advanced)
  E.group:SetShown(advanced)
  local wanted = settings.template or ns.UI.ResultText.template()
  if advanced and E.box:GetText() ~= wanted then E.box:SetText(wanted) end
  return advanced
end
