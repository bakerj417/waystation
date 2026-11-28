local _, ns = ...

---Advanced result lines: the player types the line as a template. `{name}` is replaced by that part
---of the result (`{vendor:initial:grey}` adds a style and colour), `{red}...{/}` colours any text,
---and text in square brackets is left out when a part inside it has nothing to show,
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

---@alias WSTemplateLookup fun(part: string, modifiers: string[]): string?

---The text for one `{...}` token: a part (with any `:modifiers`), a colour that starts there
---(`{red}`, `{ff8800}`), `{/}` to end it, or, for anything else, the token as typed.
---@param token string the text between the braces
---@param lookup WSTemplateLookup
---@return string text
---@return boolean complete false for a part with nothing to show
local function expand(token, lookup)
  local words = {}
  for word in token:gmatch("[^:]+") do words[#words + 1] = word end
  local word = table.remove(words, 1) or ""
  if ResultTemplate.isPart(word) then
    local value = lookup(word, words)
    return value or "", value ~= nil and value ~= ""
  end
  if token == "/" then return "|r", true end
  local hex = #words == 0 and ns.ResultFormat.hex(word)
  if hex then return "|c" .. hex, true end
  return literal("{" .. token .. "}"), true
end

---Fills the tokens in `text` (no brackets).
---@param text string
---@param lookup WSTemplateLookup
---@return string filled
---@return boolean complete false when a part in it has no value
local function fill(text, lookup)
  local complete, out, position = true, {}, 1
  for first, token, last in text:gmatch("(){([^{}]*)}()") do
    out[#out + 1] = literal(text:sub(position, first - 1))
    local value, present = expand(token, lookup)
    complete = complete and present
    out[#out + 1] = value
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

---The line `template` describes, trimmed. `values` is a table of part texts, or a function that
---gives a part's text for its modifiers.
---@param template string
---@param values table<string, string?>|WSTemplateLookup
---@return string
function ResultTemplate.render(template, values)
  local lookup = values
  if type(values) == "table" then lookup = function(part) return values[part] end end
  ---@cast lookup WSTemplateLookup
  local out, position = {}, 1
  for first, group, last in template:gmatch("()%[([^%[%]]*)%]()") do
    out[#out + 1] = (fill(template:sub(position, first - 1), lookup))
    local text, complete = fill(group, lookup)
    if complete then out[#out + 1] = text end
    position = last
  end
  out[#out + 1] = (fill(template:sub(position), lookup))
  return (table.concat(out):match("^%s*(.-)%s*$"))
end

---Whether the template ends with the distance (the world-map search then shows it on the right).
---@param template string
---@return boolean
function ResultTemplate.distanceLast(template)
  return template:find("{distance[^{}]*}%]?%s*$") ~= nil
end

---The template without a trailing distance and the text that leads into it.
---@param template string
---@return string
function ResultTemplate.withoutTrailingDistance(template)
  local trimmed = template:gsub("%[[^%[%]]*{distance[^{}]*}[^%[%]]*%]%s*$", "")
  if trimmed ~= template then return trimmed end
  return (template:gsub("[^}%]]*{distance[^{}]*}%s*$", ""))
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
