local _, ns = ...

---Which needs a character has: for each profession, the station kinds its recipes require (generated
---requirements plus learned ones, minus the ones the user disabled), then its trainer and supplies vendor
---when the data knows any.
---@class WSProfessionRules
local ProfessionRules = {}
ns.ProfessionRules = ProfessionRules

---@class WSNeedGroup
---@field skillLine integer
---@field needs WSNeed[]

---@alias WSServiceAvailable fun(need: WSNeed): boolean

---@param skillLines integer[]
---@param requirements table<integer, WSNeed[]>
---@param learnedRequirements table<integer, table<WSNeed, boolean>>?
---@param disabledNeeds table<WSNeed, boolean>?
---@param serviceAvailable WSServiceAvailable
---@return WSNeedGroup[]
function ProfessionRules.groupsFor(skillLines, requirements, learnedRequirements, disabledNeeds, serviceAvailable)
  learnedRequirements, disabledNeeds = learnedRequirements or {}, disabledNeeds or {}
  local seen, groups = {}, {}
  ---@param list WSNeed[]
  ---@param need WSNeed
  local function add(list, need)
    if not seen[need] and not disabledNeeds[need] then
      seen[need] = true
      list[#list + 1] = need
    end
  end
  for _, skillLine in ipairs(skillLines) do
    local needs = {}
    for _, kind in ipairs(requirements[skillLine] or {}) do add(needs, kind) end
    local learned = {}
    for kind in pairs(learnedRequirements[skillLine] or {}) do learned[#learned + 1] = kind end
    table.sort(learned)
    for _, kind in ipairs(learned) do add(needs, kind) end
    for _, serviceType in ipairs({ "trainer", "vendor" }) do
      local need = ns.Kinds.serviceNeed(serviceType, skillLine)
      if serviceAvailable(need) then add(needs, need) end
    end
    if #needs > 0 then groups[#groups + 1] = { skillLine = skillLine, needs = needs } end
  end
  return groups
end

---Flat list of every need, in group order.
---@param skillLines integer[]
---@param requirements table<integer, WSNeed[]>
---@param learnedRequirements table<integer, table<WSNeed, boolean>>?
---@param disabledNeeds table<WSNeed, boolean>?
---@param serviceAvailable WSServiceAvailable
---@return WSNeed[]
function ProfessionRules.needsFor(skillLines, requirements, learnedRequirements, disabledNeeds, serviceAvailable)
  local flat = {}
  for _, group in ipairs(ProfessionRules.groupsFor(skillLines, requirements, learnedRequirements, disabledNeeds, serviceAvailable)) do
    for _, need in ipairs(group.needs) do flat[#flat + 1] = need end
  end
  return flat
end

---@param skillLines integer[]
---@param requirements table<integer, WSNeed[]>
---@param learnedRequirements table<integer, table<WSNeed, boolean>>?
---@param serviceAvailable WSServiceAvailable
---@return table<WSNeed, boolean>
function ProfessionRules.relevantSet(skillLines, requirements, learnedRequirements, serviceAvailable)
  local set = {}
  for _, need in ipairs(ProfessionRules.needsFor(skillLines, requirements, learnedRequirements, nil, serviceAvailable)) do
    set[need] = true
  end
  return set
end
