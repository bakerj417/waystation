local _, ns = ...

---The cheat sheet under the advanced template box: two columns of titled sections, each row a gold
---"what to type" beside a plain "what it does".
---@class WSResultsTemplateGuide
local ResultsTemplateGuide = {}
ns.UI.ResultsTemplateGuide = ResultsTemplateGuide

ResultsTemplateGuide.COLUMN_WIDTH = 300
ResultsTemplateGuide.TOKEN_WIDTH = 112
ResultsTemplateGuide.ROW_HEIGHT = 15
ResultsTemplateGuide.SECTION_GAP = 8

---@param parent table
---@param template string
---@param x number
---@param y number
---@param width number
---@return table
local function text(parent, template, x, y, width)
  local fontString = parent:CreateFontString(nil, "OVERLAY", template)
  fontString:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
  fontString:SetWidth(width)
  fontString:SetJustifyH("LEFT")
  fontString:SetWordWrap(false)
  return fontString
end

---Draws one column of sections starting at `x`.
---@param parent table
---@param sections table[] { title, rows = { { token, meaning } } }
---@param x number
---@return number height
local function column(parent, sections, x)
  local G, y = ResultsTemplateGuide, 0
  for _, section in ipairs(sections) do
    text(parent, "GameFontNormal", x, y, G.COLUMN_WIDTH):SetText(section.title)
    y = y + G.ROW_HEIGHT + 3
    for _, row in ipairs(section.rows) do
      local token, meaning = row[1], row[2]
      local indent = token ~= "" and G.TOKEN_WIDTH or 0
      if token ~= "" then text(parent, "GameFontNormalSmall", x + 8, y, G.TOKEN_WIDTH - 8):SetText(token) end
      text(parent, "GameFontHighlightSmall", x + 8 + indent, y, G.COLUMN_WIDTH - 16 - indent):SetText(meaning)
      y = y + G.ROW_HEIGHT
    end
    y = y + G.SECTION_GAP
  end
  return y
end

---Fills `parent` with the guide and returns its height.
---@param parent table
---@return number
function ResultsTemplateGuide.create(parent)
  local height = 0
  for index, sections in ipairs(ns.L.RESULTS_GUIDE) do
    height = math.max(height, column(parent, sections, (index - 1) * ResultsTemplateGuide.COLUMN_WIDTH))
  end
  return height
end
