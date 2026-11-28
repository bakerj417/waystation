local _, ns = ...

---Changes to the "Search results" settings. Each one tells every open result list and the preview
---to redraw (WS_RESULTS_CHANGED).
---@class WSResultOptions
local ResultOptions = {}
ns.UI.ResultOptions = ResultOptions

---@return WSResultSettings
local function settings()
  return ns.UI.ResultText.settings()
end

local function changed()
  ns.events.fire("WS_RESULTS_CHANGED")
end

---@param key "font"|"size"
---@param value string
function ResultOptions.set(key, value)
  settings()[key] = value
  changed()
end

---@param part WSResultPart
---@param shown boolean
function ResultOptions.setShown(part, shown)
  settings().hidden[part] = not shown or nil
  changed()
end

---@param part WSResultPart
---@param delta integer -1 moves it earlier in the line, 1 later
function ResultOptions.move(part, delta)
  settings().order = ns.ResultLayout.move(settings().order, part, delta)
  changed()
end

---Back to the default order with every part shown.
function ResultOptions.resetOrder()
  settings().order, settings().hidden = ns.ResultLayout.normalize(nil), {}
  changed()
end

---@param list string[]
---@param current string?
---@param delta integer
---@return string
local function step(list, current, delta)
  local index = 1
  for i, key in ipairs(list) do if key == current then index = i end end
  return list[(index - 1 + delta) % #list + 1]
end

---Moves a part to its next (1) or previous (-1) style.
---@param part WSResultPart
---@param delta integer
function ResultOptions.stepStyle(part, delta)
  local styles = ns.ResultFormat.STYLES[part]
  if not styles then return end
  settings().styles[part] = step(styles, settings().styles[part], delta)
  changed()
end

---Moves a part to its next (1) or previous (-1) colour.
---@param part WSResultPart
---@param delta integer
function ResultOptions.stepColor(part, delta)
  local color = step(ns.ResultFormat.COLOR_KEYS, settings().colors[part], delta)
  settings().colors[part] = color ~= "default" and color or nil
  changed()
end

---Switches between ordered parts and a typed template; the first switch starts the template from
---the current parts.
---@param advanced boolean
function ResultOptions.setAdvanced(advanced)
  if advanced then settings().template = ns.UI.ResultText.template() end
  settings().advanced = advanced
  changed()
end

---@param template string? nil starts again from the current parts
function ResultOptions.setTemplate(template)
  settings().template = template or ns.ResultTemplate.fromLayout(settings().order, settings().hidden)
  changed()
end
