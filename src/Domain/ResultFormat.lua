local _, ns = ...

---How each part of a result line can be written: name styles ("Neal Allen", "Neal A.", "Neal"),
---place length, and colours (named presets or hex). Pure.
---@class WSResultFormat
local ResultFormat = {}
ns.ResultFormat = ResultFormat

---Styles per part; the first is the default.
---@type table<string, string[]>
ResultFormat.STYLES = { vendor = { "full", "initial", "first" }, place = { "zone", "full" } }
ResultFormat.COLOR_KEYS = { "default", "white", "gold", "grey", "green", "blue", "purple", "orange", "red" }
ResultFormat.COLORS = {
  white = "ffffffff", gold = "ffffd100", grey = "ff9d9d9d", green = "ff1eff00", blue = "ff3fa7ff",
  purple = "ffc27bff", orange = "ffff8000", red = "ffff4040",
}

---The 8-digit colour for a preset name or a 6/8-digit hex code; nil for "default" or anything else.
---@param color string?
---@return string?
function ResultFormat.hex(color)
  if not color then return nil end
  local lower = color:lower()
  if ResultFormat.COLORS[lower] then return ResultFormat.COLORS[lower] end
  if lower:match("^%x%x%x%x%x%x$") then return "ff" .. lower end
  if lower:match("^%x%x%x%x%x%x%x%x$") then return lower end
  return nil
end

---@param text string?
---@param hex string? 8-digit colour; nil leaves the text as it is
---@return string?
function ResultFormat.paint(text, hex)
  if not text or not hex then return text end
  return ("|c%s%s|r"):format(hex, text)
end

---"Neal Allen" as "Neal Allen" (full), "Neal A." (initial) or "Neal" (first).
---@param name string?
---@param style string?
---@return string?
function ResultFormat.person(name, style)
  if not name or style == nil or style == "full" then return name end
  local first, last = name:match("^(%S+)"), name:match("(%S+)$")
  if not first or not name:find("%s") then return name end
  if style == "first" then return first end
  if style == "initial" then return ("%s %s."):format(first, last:sub(1, 1)) end
  return name
end

---"Duskwood - Corporal Bluth" as "Duskwood" (zone) or whole (full).
---@param placeName string
---@param style string?
---@return string
function ResultFormat.place(placeName, style)
  if style == "full" then return placeName end
  return placeName:match("^(.-) %- ") or placeName
end

---Reads `{part:mod:mod}` modifiers: a style that part knows, and/or a colour.
---@param part string
---@param modifiers string[]
---@return string? style
---@return string? color
function ResultFormat.modifiers(part, modifiers)
  local style, color
  for _, modifier in ipairs(modifiers) do
    for _, known in ipairs(ResultFormat.STYLES[part] or {}) do
      if known == modifier then style = modifier end
    end
    if ResultFormat.hex(modifier) then color = modifier end
  end
  return style, color
end
