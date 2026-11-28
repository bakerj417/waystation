local _, ns = ...

---Copper amounts as coin-coloured "1g 2s 3c" text. Pure, so it works without Blizzard's coin helpers.
---@class WSMoney
local Money = {}
ns.Money = Money

Money.COLORS = { g = "ffffd700", s = "ffc7c7cf", c = "ffeda55f" }

---@param amount integer
---@param unit "g"|"s"|"c"
---@return string
local function coin(amount, unit)
  return ("|c%s%d%s|r"):format(Money.COLORS[unit], amount, unit)
end

---@param copper integer
---@return string
function Money.text(copper)
  local gold, silver, rest = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
  local parts = {}
  if gold > 0 then parts[#parts + 1] = coin(gold, "g") end
  if silver > 0 then parts[#parts + 1] = coin(silver, "s") end
  if rest > 0 or #parts == 0 then parts[#parts + 1] = coin(rest, "c") end
  return table.concat(parts, " ")
end
