local _, ns = ...

---Axis convention, in one place: stored (wx, wy) = UnitPosition returns 1 and 2 = C_Map world vector (x, y).
---HereBeDragons world coordinates are swapped: HBD (x, y) = (wy, wx).
---@class WSCoords
local Coords = {}
ns.Coords = Coords

---@param ax number
---@param ay number
---@param bx number
---@param by number
---@return number yards
function Coords.distance(ax, ay, bx, by)
  local dx, dy = ax - bx, ay - by
  return math.sqrt(dx * dx + dy * dy)
end

---@param wx number
---@param wy number
---@return number hbdX
---@return number hbdY
function Coords.toHbd(wx, wy)
  return wy, wx
end

---@param hbdX number
---@param hbdY number
---@return number wx
---@return number wy
function Coords.fromHbd(hbdX, hbdY)
  return hbdY, hbdX
end
