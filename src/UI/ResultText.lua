local _, ns = ...

---One place that turns a result (need, site, distance) into a line of text, and styles the font of
---result rows, following the "Search results" settings: which parts show, in what order, in which
---style and colour, or the player's own template. Used by the quick menu, the panel, the world-map
---search, /ws find and the live preview on the settings page. ResultOptions changes the settings.
---@class WSResultText
local ResultText = {}
ns.UI.ResultText = ResultText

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
---@field styles table<string, string> per part, a key of ResultFormat.STYLES[part]
---@field colors table<string, string> per part, a key of ResultFormat.COLORS ("default" or absent: built in)
---@field font string a key of ResultText.FONTS, or "default"
---@field size "small"|"normal"|"large"
---@field advanced boolean the line is written as a template instead of ordered parts
---@field template string? the advanced template (see ResultTemplate)

---@alias WSResultPick fun(part: string): string?, string?

---@return WSResultSettings
function ResultText.settings()
  return ns.db.profile.results
end

---The saved style and colour for a part.
---@type WSResultPick
local function fromSettings(part)
  local settings = ResultText.settings()
  return settings.styles[part], settings.colors[part]
end

---@param distance number? nil when the place is on another continent
---@param pick WSResultPick?
---@return string
function ResultText.distance(distance, pick)
  local _, color = (pick or fromSettings)("distance")
  local text = distance and ns.L.DISTANCE:format(distance) or ns.L.OTHER_CONTINENT
  return ns.ResultFormat.paint(text, ns.ResultFormat.hex(color) or ResultText.DISTANCE_COLOR) --[[@as string]]
end

---What a vendor charges for an item: "25c", or "25c for 5" when it comes in a bundle.
---@param kind WSKind
---@param hex string? a colour instead of coin colours
---@return string?
local function price(kind, hex)
  if not kind.price or kind.price <= 0 then return nil end
  local text = ns.Money.text(kind.price, hex ~= nil)
  if (kind.bundle or 1) > 1 then text = ns.L.PRICE_BUNDLE:format(text, kind.bundle) end
  return ns.ResultFormat.paint(text, hex)
end

---The text of every part of a result line; parts that don't apply are nil.
---@param need WSNeed?
---@param site WSSite
---@param distance number?
---@param pick WSResultPick? styles and colours (default: the saved ones)
---@return table<WSResultPart, string?>
function ResultText.values(need, site, distance, pick)
  pick = pick or fromSettings
  local F = ns.ResultFormat
  local function color(part)
    local _, key = pick(part)
    return F.hex(key)
  end
  local values = { distance = ResultText.distance(distance, pick) }
  local kind = need and ns.Kinds.get(need)
  if not kind then
    values.name = F.paint(site.name, color("name"))
    return values
  end
  values.price = price(kind, color("price"))
  values.name = F.paint(kind.label, color("name"))
  values.vendor = F.paint(F.person(site.npcNames[need], (pick("vendor"))), color("vendor"))
  values.place = F.paint(F.place(site.name, (pick("place"))), color("place"))
  return values
end

---Writes a line from `build`, which makes the part values for a given style/colour pick.
---@param build fun(pick: WSResultPick): table<WSResultPart, string?>
---@param withoutDistance boolean? drop a trailing distance from an advanced template
---@return string
local function compose(build, withoutDistance)
  local settings = ResultText.settings()
  if not settings.advanced then return ns.ResultLayout.compose(build(fromSettings), settings.order, settings.hidden) end
  local template = ResultText.template()
  if withoutDistance then template = ns.ResultTemplate.withoutTrailingDistance(template) end
  return ns.ResultTemplate.render(template, function(part, modifiers)
    local style, color = ns.ResultFormat.modifiers(part, modifiers)
    return build(function(p)
      local savedStyle, savedColor = fromSettings(p)
      if p ~= part then return savedStyle, savedColor end
      return style or savedStyle, color or savedColor
    end)[part]
  end)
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
  return compose(function(pick) return ResultText.values(need, site, distance, pick) end)
end

---The line without the distance.
---@param need WSNeed?
---@param site WSSite
---@return string
function ResultText.describe(need, site)
  return compose(function(pick)
    local values = ResultText.values(need, site, nil, pick)
    values.distance = nil
    return values
  end, true)
end

---`text` with the distance where the chosen order puts it.
---@param text string
---@param distance number?
---@return string
function ResultText.withDistance(text, distance)
  return compose(function(pick) return { distance = ResultText.distance(distance, pick), name = text } end)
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
