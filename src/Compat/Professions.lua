local _, ns = ...

---@class WSProfession
---@field skillLine integer
---@field name string
---@field rank integer
---@field maxRank integer

---@class WSCompatProfessions
local Professions = {}
ns.Compat.Professions = Professions

---GetProfessions returns up to 7 indices with nil holes (prof1, prof2, first aid, fishing, cooking, ...).
---@return WSProfession[]
function Professions.list()
  local indices = { GetProfessions() }
  local count = select("#", GetProfessions())
  local result = {}
  for slot = 1, count do
    local index = indices[slot]
    if index then
      local name, _, rank, maxRank, _, _, skillLine = GetProfessionInfo(index)
      if skillLine then
        result[#result + 1] = { skillLine = skillLine, name = name, rank = rank or 0, maxRank = maxRank or 0 }
      end
    end
  end
  return result
end

---@return integer[]
function Professions.skillLines()
  local lines = {}
  for i, profession in ipairs(Professions.list()) do lines[i] = profession.skillLine end
  return lines
end
