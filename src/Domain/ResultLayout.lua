local _, ns = ...

---The parts of a result line (distance, price, name, vendor, place), the order the player put them
---in and which are hidden, and how they join into one line. Pure; ResultText supplies the values.
---@class WSResultLayout
local ResultLayout = {}
ns.ResultLayout = ResultLayout

---@alias WSResultPart "distance"|"price"|"name"|"vendor"|"place"

---@type WSResultPart[]
ResultLayout.PARTS = { "distance", "price", "name", "vendor", "place" }
ResultLayout.SEPARATOR = "  ·  "
ResultLayout.PLACE_JOIN = " — "

---Every known part exactly once: the saved order first, then any part it is missing.
---@param order string[]?
---@return WSResultPart[]
function ResultLayout.normalize(order)
  local known, seen, result = {}, {}, {}
  for _, part in ipairs(ResultLayout.PARTS) do known[part] = true end
  for _, part in ipairs(order or {}) do
    if known[part] and not seen[part] then
      seen[part] = true
      result[#result + 1] = part
    end
  end
  for _, part in ipairs(ResultLayout.PARTS) do
    if not seen[part] then result[#result + 1] = part end
  end
  return result
end

---A copy of `order` with `part` moved `delta` places (clamped to the ends).
---@param order string[]?
---@param part WSResultPart
---@param delta integer
---@return WSResultPart[]
function ResultLayout.move(order, part, delta)
  local result = ResultLayout.normalize(order)
  for index, current in ipairs(result) do
    if current == part then
      local target = math.max(1, math.min(#result, index + delta))
      table.remove(result, index)
      table.insert(result, target, part)
      break
    end
  end
  return result
end

---Joins the shown, non-empty parts in order. A vendor right after the name goes in brackets
---("Anvil (Smith)") and a place right after the name or vendor follows a dash, as in the default
---"397 yd · 18c · Blacksmith Hammer (Neal Allen) — Menethil Harbor".
---@param values table<WSResultPart, string?>
---@param order string[]?
---@param hidden table<string, boolean>?
---@return string
function ResultLayout.compose(values, order, hidden)
  local text, previous = "", nil
  for _, part in ipairs(ResultLayout.normalize(order)) do
    local value = values[part]
    if value and value ~= "" and not (hidden and hidden[part]) then
      if not previous then
        text = value
      elseif part == "vendor" and previous == "name" then
        text = ("%s (%s)"):format(text, value)
      elseif part == "place" and (previous == "name" or previous == "vendor") then
        text = text .. ResultLayout.PLACE_JOIN .. value
      else
        text = text .. ResultLayout.SEPARATOR .. value
      end
      previous = part
    end
  end
  return text
end

---Whether the distance is shown and is the last shown part (the world-map search then puts it on
---the right-hand side of the row).
---@param order string[]?
---@param hidden table<string, boolean>?
---@return boolean
function ResultLayout.distanceLast(order, hidden)
  if hidden and hidden.distance then return false end
  local normalized = ResultLayout.normalize(order)
  for index = #normalized, 1, -1 do
    local part = normalized[index]
    if not (hidden and hidden[part]) then return part == "distance" end
  end
  return false
end
