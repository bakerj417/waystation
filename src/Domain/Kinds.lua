local _, ns = ...

---Registry of needs: station kinds from Kinds.generated.lua, one trainer and one supplies-vendor need
---per profession skill line ("trainer:202", "vendor:165"), and one need per profession tool or recipe
---reagent sold by vendors ("tool:5956", "reagent:4536"), labelled from the generated names.
---@class WSKinds
local Kinds = {}
ns.Kinds = Kinds

Kinds.RESERVED_WORDS = {
  find = true, pins = true, mark = true, export = true, check = true, debug = true, report = true,
  panel = true, minimap = true, help = true,
}
Kinds.SERVICE_LABELS = { trainer = "%s Trainer", vendor = "%s Supplies" }
Kinds.SERVICE_ALIASES = { trainer = { "trainer" }, vendor = { "vendor", "supplies" } }

---@type WSKind[]
local stations = {}
---@type table<WSNeed, WSKind>
local byId = {}
---@type table<integer, string>
local skillLineNames = {}
---@type table<integer, integer>
local skillLineIcons = {}
---@type table<integer, table> item ID -> { name, icon, skillLines, aliases }
local tools = {}
---@type table<integer, table> item ID -> { name, icon, skillLines }
local reagents = {}

---@param aliases string[]
---@return string[] accepted
function Kinds.acceptedAliases(aliases)
  local accepted = {}
  for _, alias in ipairs(aliases) do
    if not Kinds.RESERVED_WORDS[alias:lower()] then accepted[#accepted + 1] = alias:lower() end
  end
  return accepted
end

---@param generated { kinds: table[]?, skillLineNames: table<integer, string>?, skillLineIcons: table<integer, integer>?, tools: table<integer, table>?, reagents: table<integer, table>? }
function Kinds.load(generated)
  stations, byId = {}, {}
  skillLineNames = generated.skillLineNames or {}
  skillLineIcons = generated.skillLineIcons or {}
  tools = generated.tools or {}
  reagents = generated.reagents or {}
  for _, row in ipairs(generated.kinds or {}) do
    ---@type WSKind
    local kind = { id = row[1], label = row[2], icon = row[3], aliases = Kinds.acceptedAliases(row[4]), skillLines = row[5] }
    stations[#stations + 1] = kind
    byId[kind.id] = kind
  end
end

---@param serviceType "trainer"|"vendor"|"tool"|"reagent"
---@param skillLine integer skill line, or item ID for a tool or reagent
---@return WSNeed
function Kinds.serviceNeed(serviceType, skillLine)
  return serviceType .. ":" .. skillLine
end

---A need for buying an item: a profession tool or a recipe reagent.
---@param need WSNeed
---@param serviceType "tool"|"reagent"
---@param item table? { name, icon, skillLines, aliases? }
---@return WSKind?
local function itemKind(need, serviceType, item)
  if not item then return nil end
  local aliases = { item[1]:lower() }
  for _, alias in ipairs(item[4] or {}) do aliases[#aliases + 1] = alias end
  ---@type WSKind
  local kind = {
    id = need, label = item[1], icon = item[2], aliases = aliases, skillLines = item[3], serviceType = serviceType,
    price = item[5], bundle = item[6],
  }
  byId[need] = kind
  return kind
end

---@param need WSNeed
---@return WSKind?
local function serviceKind(need)
  local serviceType, skillLineText = need:match("^(%a+):(%d+)$")
  local itemId = tonumber(skillLineText)
  if serviceType == "tool" then return itemKind(need, "tool", itemId and tools[itemId]) end
  if serviceType == "reagent" then return itemKind(need, "reagent", itemId and reagents[itemId]) end
  local template = serviceType and Kinds.SERVICE_LABELS[serviceType]
  local skillLine = tonumber(skillLineText)
  local profession = skillLine and skillLineNames[skillLine]
  if not template or not profession then return nil end
  local aliases = { profession:lower() .. " " .. serviceType }
  for _, word in ipairs(Kinds.SERVICE_ALIASES[serviceType]) do aliases[#aliases + 1] = word end
  ---@type WSKind
  local kind = {
    id = need, label = template:format(profession), icon = skillLineIcons[skillLine] or 0, aliases = aliases,
    skillLines = { skillLine }, serviceType = serviceType, skillLine = skillLine,
  }
  byId[need] = kind
  return kind
end

---@return WSKind[] station kinds in registry order
function Kinds.all()
  return stations
end

---@param need WSNeed
---@return WSKind?
function Kinds.get(need)
  return byId[need] or serviceKind(need)
end

---@param skillLine integer
---@return string?
function Kinds.professionName(skillLine)
  return skillLineNames[skillLine]
end

---Exact alias or label match, case-insensitive; station kinds first.
---@param text string
---@return WSNeed?
function Kinds.matchAlias(text)
  local wanted = text:lower():gsub("^%s+", ""):gsub("%s+$", "")
  for _, kind in ipairs(stations) do
    if kind.label:lower() == wanted then return kind.id end
    for _, alias in ipairs(kind.aliases) do
      if alias == wanted then return kind.id end
    end
  end
  for skillLine in pairs(skillLineNames) do
    for serviceType in pairs(Kinds.SERVICE_LABELS) do
      local kind = Kinds.get(Kinds.serviceNeed(serviceType, skillLine))
      if kind and (kind.label:lower() == wanted or kind.aliases[1] == wanted) then return kind.id end
    end
  end
  return nil
end
