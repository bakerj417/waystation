local _, ns = ...

---Advanced result lines: the player types the line as a template. `{name}` is replaced by that part
---of the result, and text in square brackets is left out when a part inside it has nothing to show,
---as in "{distance}[  ·  {price}]  ·  {name}[ ({vendor})]". Pure; ResultText supplies the values.
---@class WSResultTemplate
local ResultTemplate = {}
ns.ResultTemplate = ResultTemplate

ResultTemplate.OPTIONAL = { price = true, vendor = true, place = true }

---@param text string
---@return string text with WoW's "|" escape character made literal
local function literal(text)
  return (text:gsub("|", "||"))
end

---Fills the tokens in `text` (no brackets). Unknown tokens stay as typed so typos are visible.
---@param text string
---@param values table<string, string?>
---@return string filled
---@return boolean complete false when a known part in it has no value
local function fill(text, values)
  local complete, out, position = true, {}, 1
  for first, part, last in text:gmatch("(){(%a+)}()") do
    out[#out + 1] = literal(text:sub(position, first - 1))
    local value = values[part]
    if ResultTemplate.isPart(part) then
      if not value or value == "" then complete = false end
      out[#out + 1] = value or ""
    else
      out[#out + 1] = literal("{" .. part .. "}")
    end
    position = last
  end
  out[#out + 1] = literal(text:sub(position))
  return table.concat(out), complete
end

---@param part string
---@return boolean
function ResultTemplate.isPart(part)
  for _, known in ipairs(ns.ResultLayout.PARTS) do
    if known == part then return true end
  end
  return false
end

---The line `template` describes for these part values, trimmed.
---@param template string
---@param values table<string, string?>
---@return string
function ResultTemplate.render(template, values)
  local out, position = {}, 1
  for first, group, last in template:gmatch("()%[([^%[%]]*)%]()") do
    out[#out + 1] = (fill(template:sub(position, first - 1), values))
    local text, complete = fill(group, values)
    if complete then out[#out + 1] = text end
    position = last
  end
  out[#out + 1] = (fill(template:sub(position), values))
  return (table.concat(out):match("^%s*(.-)%s*$"))
end

---Whether the template ends with the distance (the world-map search then shows it on the right).
---@param template string
---@return boolean
function ResultTemplate.distanceLast(template)
  return template:find("{distance}%]?%s*$") ~= nil
end

---The template without a trailing distance and the text that leads into it.
---@param template string
---@return string
function ResultTemplate.withoutTrailingDistance(template)
  local trimmed = template:gsub("%[[^%[%]]*{distance}[^%[%]]*%]%s*$", "")
  if trimmed ~= template then return trimmed end
  return (template:gsub("[^}%]]*{distance}%s*$", ""))
end

---The template that writes the same line as the simple settings (`order` and `hidden`).
---@param order string[]?
---@param hidden table<string, boolean>?
---@return string
function ResultTemplate.fromLayout(order, hidden)
  local Layout, text, started, previous = ns.ResultLayout, "", false, nil
  for _, part in ipairs(Layout.normalize(order)) do
    if not (hidden and hidden[part]) then
      local token = "{" .. part .. "}"
      if not ResultTemplate.OPTIONAL[part] then
        text = text .. (started and Layout.SEPARATOR or "") .. token
        started = true
      elseif not started then
        text = text .. "[" .. token .. Layout.SEPARATOR .. "]"
      elseif part == "vendor" and previous == "name" then
        text = text .. "[ (" .. token .. ")]"
      elseif part == "place" and (previous == "name" or previous == "vendor") then
        text = text .. "[" .. Layout.PLACE_JOIN .. token .. "]"
      else
        text = text .. "[" .. Layout.SEPARATOR .. token .. "]"
      end
      previous = part
    end
  end
  return text
end
