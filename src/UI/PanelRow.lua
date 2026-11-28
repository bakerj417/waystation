local _, ns = ...

---Reusable rows for the panel: an optional icon, one line of text and an optional click action.
---@class WSPanelRow
local PanelRow = {}
ns.UI.PanelRow = PanelRow

PanelRow.HEIGHT = 20
PanelRow.ICON_SIZE = 16
PanelRow.TEXT_INSET = 20
PanelRow.COLOR_ACTIVE = { 1, 1, 1 }
PanelRow.COLOR_HEADER = { 1, 0.82, 0 }
PanelRow.COLOR_DISABLED = { 0.5, 0.5, 0.5 }

---@class WSPanelRowSpec
---@field text string
---@field icon (string|integer)? texture path or file ID
---@field onClick fun()? rows without an action are shown dimmed and do not react
---@field header boolean? a profession title: gold text, no action

---@class WSPanelRowWidget
---@field button table
---@field icon table
---@field label table
---@field onClick fun()?
---@field enabled boolean
---@field shown boolean

---@class WSPanelRowList
---@field parent table
---@field inset number
---@field width number
---@field rows WSPanelRowWidget[]
---@field used integer

---@param parent table frame the rows are anchored to
---@param inset number left offset inside the parent
---@param width number
---@return WSPanelRowList
function PanelRow.newList(parent, inset, width)
  return { parent = parent, inset = inset, width = width, rows = {}, used = 0 }
end

---@param list WSPanelRowList
---@return WSPanelRowWidget
local function create(list)
  local button = CreateFrame("Button", nil, list.parent)
  button:SetSize(list.width, PanelRow.HEIGHT)
  local icon = button:CreateTexture(nil, "ARTWORK")
  icon:SetSize(PanelRow.ICON_SIZE, PanelRow.ICON_SIZE)
  icon:SetPoint("LEFT", button, "LEFT", 0, 0)
  local label = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  label:SetPoint("RIGHT", button, "RIGHT", 0, 0)
  label:SetJustifyH("LEFT")
  label:SetWordWrap(false)
  local highlight = button:CreateTexture(nil, "HIGHLIGHT")
  highlight:SetAllPoints(button)
  highlight:SetColorTexture(1, 1, 1, 0.12)
  ---@type WSPanelRowWidget
  local row = { button = button, icon = icon, label = label, enabled = false, shown = false }
  button:SetScript("OnClick", function()
    if row.enabled and row.onClick then row.onClick() end
  end)
  return row
end

---@param spec WSPanelRowSpec
---@return number[]
local function colorFor(spec)
  if spec.header then return PanelRow.COLOR_HEADER end
  return spec.onClick and PanelRow.COLOR_ACTIVE or PanelRow.COLOR_DISABLED
end

---Hides every row so the next `add` calls start from the first pooled row.
---@param list WSPanelRowList
function PanelRow.reset(list)
  for i = 1, list.used do
    local row = list.rows[i]
    row.shown = false
    row.button:Hide()
  end
  list.used = 0
end

---@param list WSPanelRowList
---@param y number distance of the row's top edge below the parent's top edge
---@param spec WSPanelRowSpec
---@return number nextY
function PanelRow.add(list, y, spec)
  list.used = list.used + 1
  local row = list.rows[list.used]
  if not row then
    row = create(list)
    list.rows[list.used] = row
  end
  local color = colorFor(spec)
  row.onClick, row.enabled, row.shown = spec.onClick, spec.onClick ~= nil, true
  if spec.icon then row.icon:SetTexture(spec.icon) end
  row.icon:SetShown(spec.icon ~= nil)
  row.icon:SetDesaturated(not row.enabled)
  row.label:SetPoint("LEFT", row.button, "LEFT", spec.icon and PanelRow.TEXT_INSET or 0, 0)
  ns.UI.ResultText.style(row.label)
  row.label:SetText(spec.text)
  row.label:SetTextColor(color[1], color[2], color[3])
  row.button:SetEnabled(row.enabled)
  row.button:ClearAllPoints()
  row.button:SetPoint("TOPLEFT", list.parent, "TOPLEFT", list.inset, -y)
  row.button:Show()
  return y + PanelRow.HEIGHT
end
