local _, ns = ...

---One place that turns a result (need, site, distance) into a line of text, and styles the font of
---result rows, following the "Results" settings: distance first or last, how much detail, font face
---and size. Used by the quick menu, the panel, the world-map search and /ws find.
---@class WSResultText
local ResultText = {}
ns.UI.ResultText = ResultText

ResultText.DETAILS = { "full", "short", "name" }
ResultText.FONT_KEYS = { "default", "friz", "arial", "morpheus", "skurri" }
ResultText.FONTS = {
  friz = "Fonts\\FRIZQT__.TTF", arial = "Fonts\\ARIALN.TTF", morpheus = "Fonts\\MORPHEUS.TTF", skurri = "Fonts\\SKURRI.TTF",
}
ResultText.SIZE_KEYS = { "small", "normal", "large" }
ResultText.SIZE_STEPS = { small = -2, normal = 0, large = 2 }
ResultText.DISTANCE_COLOR = "ffffd100"
ResultText.SEPARATOR = "  ·  "

---@class WSResultSettings
---@field distanceFirst boolean
---@field detail "full"|"short"|"name"
---@field font string a key of ResultText.FONTS, or "default"
---@field size "small"|"normal"|"large"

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

---What the result is and where, at the chosen detail level, without the distance. Items vendors
---sell lead with their price.
---@param need WSNeed?
---@param site WSSite
---@return string
function ResultText.describe(need, site)
  local detail = ResultText.settings().detail
  local kind = need and ns.Kinds.get(need)
  if not kind then return site.name end
  local text
  if detail == "name" then
    text = kind.label
  else
    local place = detail == "full" and site.name or ResultText.zone(site.name)
    text = ns.L.RESULT_WHAT_WHERE:format(ns.UI.Navigate.label(need, site), place)
  end
  local price = ResultText.price(kind)
  return price and price .. ResultText.SEPARATOR .. text or text
end

---Puts the (coloured) distance before or after `text`, as set.
---@param text string
---@param distance number?
---@return string
function ResultText.withDistance(text, distance)
  local yards = ResultText.distance(distance)
  if ResultText.settings().distanceFirst then return yards .. ResultText.SEPARATOR .. text end
  return text .. ResultText.SEPARATOR .. yards
end

---@param need WSNeed?
---@param site WSSite
---@param distance number?
---@return string
function ResultText.line(need, site, distance)
  return ResultText.withDistance(ResultText.describe(need, site), distance)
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

---@param key "distanceFirst"|"detail"|"font"|"size"
---@param value boolean|string
function ResultText.set(key, value)
  ResultText.settings()[key] = value
  ns.events.fire("WS_RESULTS_CHANGED")
end
