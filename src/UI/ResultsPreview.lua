local _, ns = ...

---The live preview on the "Search results" settings page: three sample results drawn the way the
---search panel and the world-map search draw them (same widths, fonts and text code), redrawn
---whenever a results setting changes.
---@class WSResultsPreview
local ResultsPreview = {}
ns.UI.ResultsPreview = ResultsPreview

ResultsPreview.ROW_HEIGHT = 20
ResultsPreview.PADDING = 8
ResultsPreview.LABEL_HEIGHT = 18
ResultsPreview.BACKGROUND = { 0.06, 0.06, 0.07, 0.92 }
ResultsPreview.BACKDROP = {
  bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12,
  insets = { left = 3, right = 3, top = 3, bottom = 3 },
}

---A made-up result for the preview; only the name, NPC and distance are ever shown.
---@param need WSNeed
---@param name string
---@param npc string?
---@param distance number
---@return WSSearchHit
local function sample(need, name, npc, distance)
  ---@type WSSite
  local site = {
    id = "preview:" .. need, name = name, instanceId = 0, wx = 0, wy = 0, areaId = 0, kinds = { [need] = true },
    npcNames = npc and { [need] = npc } or {}, access = "friendly-town", confidence = "manual",
  }
  return { need = need, site = site, distance = distance, score = 0 }
end

ResultsPreview.SAMPLES = {
  sample("anvil", "Ironforge - The Great Forge", nil, 45),
  sample("tool:5956", "Menethil Harbor - Smithy", "Neal Allen", 397),
  sample("reagent:4536", "Southshore - Inn", "Barkeep Kelly", 869),
}

---@type { rows: table[], map: boolean }[]
ResultsPreview.boxes = {}

---@param box table
---@param map boolean
---@param width number
---@return table row { icon, title, detail }
local function addRow(box, map, width)
  local P = ResultsPreview
  local index = #box.rows + 1
  local y = -(P.PADDING + (index - 1) * P.ROW_HEIGHT)
  local icon = box.frame:CreateTexture(nil, "ARTWORK")
  icon:SetSize(16, 16)
  icon:SetPoint("TOPLEFT", box.frame, "TOPLEFT", P.PADDING, y - 2)
  local title = box.frame:CreateFontString(nil, "OVERLAY", map and "GameFontHighlight" or "GameFontHighlightSmall")
  title:SetJustifyH("LEFT")
  title:SetWordWrap(false)
  title:SetPoint("TOPLEFT", icon, "TOPRIGHT", 6, -2)
  title:SetWidth(width - 2 * P.PADDING - 22 - (map and 60 or 0))
  local detail = box.frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  detail:SetJustifyH("RIGHT")
  detail:SetPoint("TOPRIGHT", box.frame, "TOPRIGHT", -P.PADDING, y - 4)
  local row = { icon = icon, title = title, detail = detail }
  box.rows[index] = row
  return row
end

---Adds a labelled preview box at `y` below the top of `parent`.
---@param parent table
---@param label string
---@param width number the real row width it imitates
---@param map boolean world-map style (distance on the right when it is the last part)
---@param y number
---@return number nextY
function ResultsPreview.add(parent, label, width, map, y)
  local P = ResultsPreview
  local caption = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  caption:SetPoint("TOPLEFT", parent, "TOPLEFT", 16, -y)
  caption:SetText(label)
  local frame = CreateFrame("Frame", nil, parent, "BackdropTemplate")
  frame:SetBackdrop(P.BACKDROP)
  frame:SetBackdropColor(P.BACKGROUND[1], P.BACKGROUND[2], P.BACKGROUND[3], P.BACKGROUND[4])
  frame:SetBackdropBorderColor(0.3, 0.3, 0.32, 1)
  frame:SetPoint("TOPLEFT", parent, "TOPLEFT", 16, -(y + P.LABEL_HEIGHT))
  frame:SetSize(width, 2 * P.PADDING + #P.SAMPLES * P.ROW_HEIGHT)
  local box = { frame = frame, rows = {}, map = map }
  for _ = 1, #P.SAMPLES do addRow(box, map, width) end
  P.boxes[#P.boxes + 1] = box
  ResultsPreview.render()
  return y + P.LABEL_HEIGHT + frame:GetHeight() + 12
end

---Redraws every preview box from the current settings.
function ResultsPreview.render()
  local ResultText = ns.UI.ResultText
  for _, box in ipairs(ResultsPreview.boxes) do
    for i, hit in ipairs(ResultsPreview.SAMPLES) do
      local row, kind = box.rows[i], ns.Kinds.get(hit.need)
      row.icon:SetTexture(kind and kind.icon ~= 0 and kind.icon or nil)
      local title, detail = ResultText.line(hit.need, hit.site, hit.distance), ""
      if box.map then title, detail = ns.UI.MapSearchResults.textFor(hit) end
      ResultText.style(row.title)
      row.title:SetText(title)
      row.detail:SetText(detail)
    end
  end
end

ns.events.on("WS_RESULTS_CHANGED", ResultsPreview, ResultsPreview.render)
