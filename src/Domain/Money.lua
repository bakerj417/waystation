local _, ns = ...

---Copper amounts as "1g 2s 3c" text, coin-coloured unless asked for plain. Pure, so it works without Blizzard's coin helpers.
---@class WSMoney
local Money = {}
ns.Money = Money

Money.COLORS = { g = "ffffd700", s = "ffc7c7cf", c = "ffeda55f" }

---@param amount integer
---@param unit "g"|"s"|"c"
---@param plain boolean?
---@return string
local function coin(amount, unit, plain)
  if plain then return amount .. unit end
  return ("|c%s%d%s|r"):format(Money.COLORS[unit], amount, unit)
end

---@param copper integer
---@param plain boolean? without coin colours
---@return string
function Money.text(copper, plain)
  local gold, silver, rest = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
  local parts = {}
  if gold > 0 then parts[#parts + 1] = coin(gold, "g", plain) end
  if silver > 0 then parts[#parts + 1] = coin(silver, "s", plain) end
  if rest > 0 or #parts == 0 then parts[#parts + 1] = coin(rest, "c", plain) end
  return table.concat(parts, " ")
end
