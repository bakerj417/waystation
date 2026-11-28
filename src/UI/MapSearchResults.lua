local _, ns = ...

---Result rows of the world-map search: icon, name with the place in grey, distance on the right,
---and one highlighted row that the arrow keys move and Enter opens.
---@class WSMapSearchResults
local MapSearchResults = {}
ns.UI.MapSearchResults = MapSearchResults

MapSearchResults.ROW_HEIGHT = 30
MapSearchResults.ICON_SIZE = 20
MapSearchResults.MAX = 8
MapSearchResults.SELECTED = { 0.05, 0.42, 0.86, 0.9 }
MapSearchResults.HOVER = { 1, 1, 1, 0.06 }
MapSearchResults.PLACE_COLOR = "ff9a9a9a"

---@class WSMapSearchRow
---@field button table
---@field selection table
---@field icon table
---@field title table
---@field detail table

---@type WSMapSearchRow[]
MapSearchResults.rows = {}
MapSearchResults.used = 0
MapSearchResults.selected = 0
---@type WSSearchHit[]
MapSearchResults.hits = {}
---@type fun(hit: WSSearchHit)?
MapSearchResults.onChoose = nil

---@alias WSMapSearchLayout { parent: table, inset: number, width: number }

---@type WSMapSearchLayout?
local layout = nil

---@param parent table
---@param inset number
---@param width number
---@param onChoose fun(hit: WSSearchHit)
function MapSearchResults.attach(parent, inset, width, onChoose)
  layout = { parent = parent, inset = inset, width = width }
  MapSearchResults.onChoose = onChoose
end

local function paintSelection()
  for i = 1, MapSearchResults.used do
    MapSearchResults.rows[i].selection:SetShown(i == MapSearchResults.selected)
  end
end

---@param where WSMapSearchLayout
---@param index integer
local function create(where, index)
  local R = MapSearchResults
  local button = CreateFrame("Button", nil, where.parent)
  button:SetSize(where.width, R.ROW_HEIGHT)
  local selection = button:CreateTexture(nil, "BACKGROUND")
  selection:SetAllPoints(button)
  selection:SetColorTexture(R.SELECTED[1], R.SELECTED[2], R.SELECTED[3], R.SELECTED[4])
  local hover = button:CreateTexture(nil, "HIGHLIGHT")
  hover:SetAllPoints(button)
  hover:SetColorTexture(R.HOVER[1], R.HOVER[2], R.HOVER[3], R.HOVER[4])
  local icon = button:CreateTexture(nil, "ARTWORK")
  icon:SetSize(R.ICON_SIZE, R.ICON_SIZE)
  icon:SetPoint("LEFT", button, "LEFT", 8, 0)
  local detail = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  detail:SetPoint("RIGHT", button, "RIGHT", -10, 0)
  detail:SetJustifyH("RIGHT")
  local title = button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  title:SetPoint("LEFT", icon, "RIGHT", 10, 0)
  title:SetPoint("RIGHT", detail, "LEFT", -12, 0)
  title:SetJustifyH("LEFT")
  title:SetWordWrap(false)
  button:SetScript("OnClick", function() MapSearchResults.choose(index) end)
  button:SetScript("OnEnter", function()
    if index <= #MapSearchResults.hits then
      MapSearchResults.selected = index
      paintSelection()
    end
  end)
  R.rows[index] = { button = button, selection = selection, icon = icon, title = title, detail = detail }
end

---@param where WSMapSearchLayout
---@param index integer
---@param y number
---@param title string
---@param detail string
---@param iconTexture (string|integer)?
local function show(where, index, y, title, detail, iconTexture)
  if not MapSearchResults.rows[index] then create(where, index) end
  local row = MapSearchResults.rows[index]
  row.icon:SetTexture(iconTexture)
  row.icon:SetShown(iconTexture ~= nil)
  ns.UI.ResultText.style(row.title)
  ns.UI.ResultText.style(row.detail)
  row.title:SetText(title)
  row.detail:SetText(detail)
  row.button:ClearAllPoints()
  row.button:SetPoint("TOPLEFT", where.parent, "TOPLEFT", where.inset, -y)
  row.button:Show()
end

---Title and right-hand text of a row: when the distance is the last part shown it sits on the
---right, otherwise the whole line is the title.
---@param hit WSSearchHit
---@return string title
---@return string detail
function MapSearchResults.textFor(hit)
  local ResultText = ns.UI.ResultText
  if not ResultText.distanceLast() then return ResultText.line(hit.need, hit.site, hit.distance), "" end
  return ResultText.describe(hit.need, hit.site), ResultText.distance(hit.distance)
end

---Shows `hits` (or a "No matches" line when `query` has text) from `y` down.
---@param hits WSSearchHit[]
---@param query string
---@param y number
---@return number nextY
function MapSearchResults.render(hits, query, y)
  local where = layout
  if not where then return y end
  local R, L = MapSearchResults, ns.L
  for i = 1, R.used do R.rows[i].button:Hide() end
  R.hits, R.used = hits, 0
  for i, hit in ipairs(hits) do
    local title, detail = R.textFor(hit)
    show(where, i, y, title, detail, ns.UI.Navigate.hitIcon(hit))
    R.used, y = i, y + R.ROW_HEIGHT
  end
  if #hits == 0 and query:find("%S") then
    show(where, 1, y, ("|c%s%s|r"):format(R.PLACE_COLOR, L.MENU_NO_RESULTS), "", nil)
    R.used, y = 1, y + R.ROW_HEIGHT
  end
  R.selected = #hits > 0 and 1 or 0
  paintSelection()
  return y
end

---@param delta integer +1 down, -1 up; wraps around
function MapSearchResults.move(delta)
  local count = #MapSearchResults.hits
  if count == 0 then return end
  MapSearchResults.selected = (MapSearchResults.selected - 1 + delta) % count + 1
  paintSelection()
end

---@param index integer? defaults to the highlighted row
function MapSearchResults.choose(index)
  local hit = MapSearchResults.hits[index or MapSearchResults.selected]
  if hit and MapSearchResults.onChoose then MapSearchResults.onChoose(hit) end
end
