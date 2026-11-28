local _, ns = ...

---The "Search results" page under Waystation in Settings → AddOns: two live previews, the parts
---of a result line (show/hide, move up/down), and place-name, font and size steppers.
---@class WSResultsPage
local ResultsPage = {}
ns.UI.ResultsPage = ResultsPage

ResultsPage.PART_ROW = 26
ResultsPage.STEPPER_COLUMN = 180
ResultsPage.STEPPER_HEIGHT = 50
ResultsPage.VALUE_WIDTH = 116

---@type table? the canvas frame
ResultsPage.frame = nil
---@type table<WSResultPart, table>
ResultsPage.partRows = {}
---@type { value: table, refresh: fun() }[]
ResultsPage.steppers = {}
ResultsPage.partsTop = 0
---@type table? the parts heading
ResultsPage.heading = nil
---@type table? the Reset order button
ResultsPage.reset = nil

---@param parent table
---@param label string
---@param width number
---@param onClick fun()
---@return table
local function button(parent, label, width, onClick)
  local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
  b:SetSize(width, 20)
  b:SetText(label)
  b:SetScript("OnClick", onClick)
  return b
end

---@param part WSResultPart
---@return table row
local function partRow(part)
  local frame, ResultText = ResultsPage.frame --[[@as table]], ns.UI.ResultText
  local check = CreateFrame("CheckButton", nil, frame, "UICheckButtonTemplate")
  check:SetSize(24, 24)
  check:SetScript("OnClick", function(self) ResultText.setShown(part, self:GetChecked() and true or false) end)
  local label = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  label:SetPoint("LEFT", check, "RIGHT", 4, 0)
  label:SetText(ns.L["PART_" .. part:upper()])
  local up = button(frame, ns.L.RESULTS_UP, 44, function() ResultText.move(part, -1) end)
  up:SetPoint("LEFT", check, "LEFT", 230, 0)
  local down = button(frame, ns.L.RESULTS_DOWN, 52, function() ResultText.move(part, 1) end)
  down:SetPoint("LEFT", up, "RIGHT", 4, 0)
  return { check = check, label = label, up = up, down = down }
end

---A "label" over "< value >" control that steps through `keys`, with its top left at `x`, `y`.
---@param x number
---@param y number
---@param label string
---@param keys string[]
---@param prefix string locale prefix for each key's label
---@param settingKey "place"|"font"|"size"
local function stepper(x, y, label, keys, prefix, settingKey)
  local P, frame, ResultText = ResultsPage, ResultsPage.frame --[[@as table]], ns.UI.ResultText
  local caption = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  caption:SetPoint("TOPLEFT", frame, "TOPLEFT", x, -y)
  caption:SetText(label)
  local function step(delta)
    local current = 1
    for i, key in ipairs(keys) do if key == ResultText.settings()[settingKey] then current = i end end
    ResultText.set(settingKey, keys[(current - 1 + delta) % #keys + 1])
  end
  local back = button(frame, "<", 24, function() step(-1) end)
  back:SetPoint("TOPLEFT", caption, "BOTTOMLEFT", 0, -4)
  local value = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  value:SetWidth(P.VALUE_WIDTH)
  value:SetPoint("LEFT", back, "RIGHT", 4, 0)
  local forward = button(frame, ">", 24, function() step(1) end)
  forward:SetPoint("LEFT", value, "RIGHT", 4, 0)
  P.steppers[#P.steppers + 1] = { value = value, refresh = function()
    value:SetText(ns.L[prefix .. tostring(ResultText.settings()[settingKey]):upper()])
  end }
end

---Puts the part rows in the saved order and syncs checkboxes, buttons and steppers.
function ResultsPage.refresh()
  local P, frame = ResultsPage, ResultsPage.frame
  if not frame then return end
  local settings = ns.UI.ResultText.settings()
  local advanced = ns.UI.ResultsTemplateEditor.refresh()
  P.heading:SetText(advanced and ns.L.RESULTS_TEMPLATE or ns.L.RESULTS_PARTS)
  P.reset:SetShown(not advanced)
  local order = ns.ResultLayout.normalize(settings.order)
  for index, part in ipairs(order) do
    local row = P.partRows[part]
    for _, widget in ipairs({ row.check, row.label, row.up, row.down }) do widget:SetShown(not advanced) end
    row.check:ClearAllPoints()
    row.check:SetPoint("TOPLEFT", frame, "TOPLEFT", 16, -(P.partsTop + (index - 1) * P.PART_ROW))
    row.check:SetChecked(not settings.hidden[part])
    row.up:SetEnabled(index > 1)
    row.down:SetEnabled(index < #order)
  end
  for _, s in ipairs(P.steppers) do s.refresh() end
end

local function create()
  local P, L, ResultText = ResultsPage, ns.L, ns.UI.ResultText
  local frame = CreateFrame("Frame", nil, UIParent)
  frame:Hide()
  P.frame = frame
  local title = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightHuge")
  title:SetPoint("TOPLEFT", frame, "TOPLEFT", 16, -16)
  title:SetText(L.RESULTS_PAGE)
  local intro = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  intro:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
  intro:SetText(L.RESULTS_INTRO)
  local panel, map = ns.UI.Panel, ns.UI.MapSearchOverlay
  local y = ns.UI.ResultsPreview.add(frame, L.RESULTS_PREVIEW_MAP, map.WIDTH - 2 * map.PADDING, true, 64)
  y = ns.UI.ResultsPreview.add(frame, L.RESULTS_PREVIEW_PANEL, panel.WIDTH - 2 * panel.PADDING, false, y)
  local steps = { { L.OPT_PLACE, ResultText.PLACES, "PLACE_", "place" },
    { L.OPT_FONT, ResultText.FONT_KEYS, "FONT_", "font" }, { L.OPT_TEXT_SIZE, ResultText.SIZE_KEYS, "SIZE_", "size" } }
  for index, step in ipairs(steps) do
    stepper(16 + (index - 1) * P.STEPPER_COLUMN, y, step[1], step[2], step[3], step[4])
  end
  y = y + P.STEPPER_HEIGHT
  P.heading = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  P.heading:SetPoint("TOPLEFT", frame, "TOPLEFT", 16, -(y + 30))
  P.partsTop = y + 52
  ns.UI.ResultsTemplateEditor.create(frame, y, P.partsTop)
  for _, part in ipairs(ns.ResultLayout.PARTS) do P.partRows[part] = partRow(part) end
  P.reset = button(frame, L.RESULTS_RESET, 110, ResultText.resetOrder)
  P.reset:SetPoint("TOPLEFT", frame, "TOPLEFT", 20, -(P.partsTop + #ns.ResultLayout.PARTS * P.PART_ROW + 6))
  ResultsPage.refresh()
end

---Adds the page under `parent` (the Waystation category).
---@param parent table
function ResultsPage.register(parent)
  if not Settings.RegisterCanvasLayoutSubcategory then return end
  create()
  Settings.RegisterCanvasLayoutSubcategory(parent, ResultsPage.frame, ns.L.RESULTS_PAGE)
end

ns.events.on("WS_RESULTS_CHANGED", ResultsPage, ResultsPage.refresh)
