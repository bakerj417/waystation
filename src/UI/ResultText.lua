local _, ns = ...

---One place that turns a result (need, site, distance) into a line of text, and styles the font of
---result rows, following the "Search results" settings: which parts show and in what order, how
---long place names are, font face and size. Used by the quick menu, the panel, the world-map search,
---/ws find and the live preview on the settings page.
---@class WSResultText
local ResultText = {}
ns.UI.ResultText = ResultText

ResultText.PLACES = { "zone", "full" }
ResultText.FONT_KEYS = { "default", "friz", "arial", "morpheus", "skurri" }
ResultText.FONTS = {
  friz = "Fonts\\FRIZQT__.TTF", arial = "Fonts\\ARIALN.TTF", morpheus = "Fonts\\MORPHEUS.TTF", skurri = "Fonts\\SKURRI.TTF",
}
ResultText.SIZE_KEYS = { "small", "normal", "large" }
ResultText.SIZE_STEPS = { small = -2, normal = 0, large = 2 }
ResultText.DISTANCE_COLOR = "ffffd100"

---@class WSResultSettings
---@field order WSResultPart[]
---@field hidden table<string, boolean>
---@field place "zone"|"full"
---@field font string a key of ResultText.FONTS, or "default"
---@field size "small"|"normal"|"large"
---@field advanced boolean the line is written as a template instead of ordered parts
---@field template string? the advanced template (see ResultTemplate)

---@return WSResultSettings
function ResultText.settings()
  return ns.db.profile.results
end

---"Duskwood - Corporal Bluth" -> "Duskwood"; names without a dash stay whole.
---@param placeName string
---@return string
function ResultText.zone(placeName)
  return placeName:match("^(.-) %- ") or placeName
end

---@param distance number? nil when the place is on another continent
---@return string
function ResultText.distance(distance)
  local text = distance and ns.L.DISTANCE:format(distance) or ns.L.OTHER_CONTINENT
  return ("|c%s%s|r"):format(ResultText.DISTANCE_COLOR, text)
end

---What a vendor charges for an item: "25c", or "25c for 5" when it comes in a bundle.
---@param kind WSKind
---@return string?
function ResultText.price(kind)
  if not kind.price or kind.price <= 0 then return nil end
  local text = ns.Money.text(kind.price)
  if (kind.bundle or 1) > 1 then return ns.L.PRICE_BUNDLE:format(text, kind.bundle) end
  return text
end

---The text of every part of a result line; parts that don't apply are nil.
---@param need WSNeed?
---@param site WSSite
---@param distance number?
---@return table<WSResultPart, string?>
function ResultText.values(need, site, distance)
  local kind = need and ns.Kinds.get(need)
  if not kind then return { distance = ResultText.distance(distance), name = site.name } end
  return {
    distance = ResultText.distance(distance),
    price = ResultText.price(kind),
    name = kind.label,
    vendor = site.npcNames[need],
    place = ResultText.settings().place == "full" and site.name or ResultText.zone(site.name),
  }
end

---@param values table<WSResultPart, string?>
---@param withoutDistance boolean? drop a trailing distance from an advanced template
---@return string
local function compose(values, withoutDistance)
  local settings = ResultText.settings()
  if settings.advanced then
    local template = ResultText.template()
    if withoutDistance then template = ns.ResultTemplate.withoutTrailingDistance(template) end
    return ns.ResultTemplate.render(template, values)
  end
  return ns.ResultLayout.compose(values, settings.order, settings.hidden)
end

---The advanced template, or the one matching the simple settings when none is saved yet.
---@return string
function ResultText.template()
  local settings = ResultText.settings()
  if settings.template and settings.template ~= "" then return settings.template end
  return ns.ResultTemplate.fromLayout(settings.order, settings.hidden)
end

---The whole line, in the chosen order.
---@param need WSNeed?
---@param site WSSite
---@param distance number?
---@return string
function ResultText.line(need, site, distance)
  return compose(ResultText.values(need, site, distance))
end

---The line without the distance.
---@param need WSNeed?
---@param site WSSite
---@return string
function ResultText.describe(need, site)
  local values = ResultText.values(need, site, nil)
  values.distance = nil
  return compose(values, true)
end

---`text` with the distance where the chosen order puts it.
---@param text string
---@param distance number?
---@return string
function ResultText.withDistance(text, distance)
  return compose({ distance = ResultText.distance(distance), name = text })
end

---@return boolean whether the distance is the last part shown
function ResultText.distanceLast()
  local settings = ResultText.settings()
  if settings.advanced then return ns.ResultTemplate.distanceLast(ResultText.template()) end
  return ns.ResultLayout.distanceLast(settings.order, settings.hidden)
end

---Applies the chosen face and size to a result font string, relative to its template's font.
---@param fontString table
function ResultText.style(fontString)
  local base = fontString.wsBaseFont
  if not base then
    local face, size, flags = fontString:GetFont()
    base = { face = face, size = size or 12, flags = flags or "" }
    fontString.wsBaseFont = base
  end
  local settings = ResultText.settings()
  local face = ResultText.FONTS[settings.font] or base.face
  fontString:SetFont(face, base.size + (ResultText.SIZE_STEPS[settings.size] or 0), base.flags)
end

---@param key "place"|"font"|"size"
---@param value string
function ResultText.set(key, value)
  ResultText.settings()[key] = value
  ns.events.fire("WS_RESULTS_CHANGED")
end

---@param part WSResultPart
---@param shown boolean
function ResultText.setShown(part, shown)
  ResultText.settings().hidden[part] = not shown or nil
  ns.events.fire("WS_RESULTS_CHANGED")
end

---@param part WSResultPart
---@param delta integer -1 moves it earlier in the line, 1 later
function ResultText.move(part, delta)
  local settings = ResultText.settings()
  settings.order = ns.ResultLayout.move(settings.order, part, delta)
  ns.events.fire("WS_RESULTS_CHANGED")
end

---Back to the default order with every part shown.
function ResultText.resetOrder()
  local settings = ResultText.settings()
  settings.order, settings.hidden = ns.ResultLayout.normalize(nil), {}
  ns.events.fire("WS_RESULTS_CHANGED")
end

---Switches between ordered parts and a typed template; the first switch starts the template from
---the current parts.
---@param advanced boolean
function ResultText.setAdvanced(advanced)
  local settings = ResultText.settings()
  if advanced then settings.template = ResultText.template() end
  settings.advanced = advanced
  ns.events.fire("WS_RESULTS_CHANGED")
end

---@param template string? nil starts again from the current parts
function ResultText.setTemplate(template)
  local settings = ResultText.settings()
  settings.template = template or ns.ResultTemplate.fromLayout(settings.order, settings.hidden)
  ns.events.fire("WS_RESULTS_CHANGED")
end
