local _, ns = ...

---The panel's search box and its live result rows.
---@class WSPanelSearch
local PanelSearch = {}
ns.UI.PanelSearch = PanelSearch

PanelSearch.RESULTS = 6
PanelSearch.BOX_HEIGHT = 20
PanelSearch.BOX_INSET = 6
PanelSearch.GAP = 6

---@type table?
PanelSearch.box = nil
---@type WSPanelRowList?
PanelSearch.rows = nil
---@type WSSearchHit[]
PanelSearch.hits = {}

---@param hit WSSearchHit
---@return string
local function hitText(hit)
  local where = hit.distance and ns.L.DISTANCE:format(hit.distance) or ns.L.OTHER_CONTINENT
  if not hit.need then return ns.L.PANEL_RESULT_SITE:format(hit.site.name, where) end
  return ns.L.MENU_NEAREST:format(ns.UI.Navigate.label(hit.need, hit.site), hit.site.name, where)
end

---@param hit WSSearchHit
local function navigate(hit)
  ns.UI.Panel.navigate(hit.site, hit.need, hit.distance, nil)
end

---Enter in the search box: go to the first result.
function PanelSearch.submit()
  local first = PanelSearch.hits[1]
  if PanelSearch.box then PanelSearch.box:ClearFocus() end
  if first then navigate(first) end
end

function PanelSearch.focus()
  if PanelSearch.box then PanelSearch.box:SetFocus() end
end

---@param parent table the panel frame
---@param y number distance of the box below the panel's top edge
---@param inset number
---@param width number
function PanelSearch.attach(parent, y, inset, width)
  local box = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
  box:SetSize(width - PanelSearch.BOX_INSET, PanelSearch.BOX_HEIGHT)
  box:SetPoint("TOPLEFT", parent, "TOPLEFT", inset + PanelSearch.BOX_INSET, -y)
  box:SetAutoFocus(false)
  local hint = box:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  hint:SetPoint("LEFT", box, "LEFT", 2, 0)
  hint:SetText(ns.L.FIND_PROMPT)
  box:SetScript("OnTextChanged", function(self)
    hint:SetShown(self:GetText() == "")
    ns.UI.Panel.refresh()
  end)
  box:SetScript("OnEnterPressed", PanelSearch.submit)
  box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  PanelSearch.box = box
  PanelSearch.rows = ns.UI.PanelRow.newList(parent, inset, width)
end

---@param y number distance of the search box below the panel's top edge
---@param ctx WSContext?
---@return number nextY
function PanelSearch.render(y, ctx)
  local box, rows = PanelSearch.box, PanelSearch.rows
  if not box or not rows then return y end
  local PanelRow = ns.UI.PanelRow
  local text = box:GetText()
  PanelSearch.hits = ns.Finder.search(text, ctx, PanelSearch.RESULTS)
  PanelRow.reset(rows)
  y = y + PanelSearch.BOX_HEIGHT + PanelSearch.GAP
  for _, hit in ipairs(PanelSearch.hits) do
    local kind = hit.need and ns.Kinds.get(hit.need)
    local icon = kind and kind.icon ~= 0 and kind.icon or nil
    y = PanelRow.add(rows, y, { text = hitText(hit), icon = icon, onClick = function() navigate(hit) end })
  end
  if #PanelSearch.hits == 0 and text:find("%S") then
    y = PanelRow.add(rows, y, { text = ns.L.MENU_NO_RESULTS })
  end
  return rows.used > 0 and y + PanelSearch.GAP or y
end
