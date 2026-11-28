local _, ns = ...

---One row of the parts list on the "Search results" page: show/hide, style, colour, and move up or
---down. Style and colour buttons step forward on left-click and back on right-click.
---@class WSResultsPartRow
local ResultsPartRow = {}
ns.UI.ResultsPartRow = ResultsPartRow

ResultsPartRow.STYLE_OFFSET = 150
ResultsPartRow.STYLE_WIDTH = 104
ResultsPartRow.COLOR_WIDTH = 74

---@param parent table
---@param label string
---@param width number
---@param onClick fun(self: table, mouseButton: string?)
---@return table
function ResultsPartRow.button(parent, label, width, onClick)
  local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
  b:SetSize(width, 20)
  b:SetText(label)
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  b:SetScript("OnClick", onClick)
  return b
end

---@param mouseButton string?
---@return integer
local function direction(mouseButton)
  return mouseButton == "RightButton" and -1 or 1
end

---@param frame table the page
---@param part WSResultPart
---@return table row { check, label, style, color, up, down, widgets, refresh }
function ResultsPartRow.create(frame, part)
  local P, L, Options = ResultsPartRow, ns.L, ns.UI.ResultOptions
  local check = CreateFrame("CheckButton", nil, frame, "UICheckButtonTemplate")
  check:SetSize(24, 24)
  check:SetScript("OnClick", function(self) Options.setShown(part, self:GetChecked() and true or false) end)
  local label = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  label:SetPoint("LEFT", check, "RIGHT", 4, 0)
  label:SetText(L["PART_" .. part:upper()])
  local style = P.button(frame, "", P.STYLE_WIDTH, function(_, mouse) Options.stepStyle(part, direction(mouse)) end)
  style:SetPoint("LEFT", check, "LEFT", P.STYLE_OFFSET, 0)
  local color = P.button(frame, "", P.COLOR_WIDTH, function(_, mouse) Options.stepColor(part, direction(mouse)) end)
  color:SetPoint("LEFT", style, "RIGHT", 4, 0)
  local up = P.button(frame, L.RESULTS_UP, 44, function() Options.move(part, -1) end)
  up:SetPoint("LEFT", color, "RIGHT", 4, 0)
  local down = P.button(frame, L.RESULTS_DOWN, 52, function() Options.move(part, 1) end)
  down:SetPoint("LEFT", up, "RIGHT", 4, 0)
  local row = { check = check, label = label, style = style, color = color, up = up, down = down }
  row.widgets = { check, label, style, color, up, down }
  return row
end

---Shows the row's current style and colour, each colour drawn in itself.
---@param row table
---@param part WSResultPart
---@param settings WSResultSettings
function ResultsPartRow.refresh(row, part, settings)
  local F, L = ns.ResultFormat, ns.L
  local styles = F.STYLES[part]
  if styles then
    local key = settings.styles[part] or styles[1]
    row.style:SetText(L[("STYLE_%s_%s"):format(part:upper(), key:upper())])
  end
  row.style:SetShown(styles ~= nil and row.check:IsShown())
  local key = settings.colors[part] or "default"
  row.color:SetText(F.paint(L["COLOR_" .. key:upper()], F.hex(key)))
end
