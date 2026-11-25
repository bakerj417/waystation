local _, ns = ...

---"Pins ▸" submenu of the quick menu: master switch, Only relevant, then one checkbox per station kind
---with data and per profession trainer/supplies checkboxes.
---@class WSPinsMenu
local PinsMenu = {}
ns.UI.PinsMenu = PinsMenu

---@param parent table menu description
---@param need WSNeed
---@param text string
local function needCheckbox(parent, need, text)
  local MapPins = ns.UI.MapPins
  parent:CreateCheckbox(text, function() return MapPins.isVisible(need) end,
    function() MapPins.setVisible(need, not MapPins.isVisible(need)) end)
end

---@param parent table menu description
function PinsMenu.build(parent)
  local L, MapPins = ns.L, ns.UI.MapPins
  parent:CreateCheckbox(L.PINS_MENU_SHOW, MapPins.isEnabled, function() MapPins.setEnabled(not MapPins.isEnabled()) end)
  parent:CreateCheckbox(L.MENU_ONLY_RELEVANT, function() return MapPins.settings().onlyRelevant end,
    function() MapPins.setOnlyRelevant(not MapPins.settings().onlyRelevant) end)
  local stations = parent:CreateButton(L.PINS_MENU_STATIONS)
  for _, kind in ipairs(ns.Kinds.all()) do
    if ns.StationIndex.hasAny(kind.id) then needCheckbox(stations, kind.id, kind.label) end
  end
  local services = parent:CreateButton(L.PINS_MENU_SERVICES)
  for _, skillLine in ipairs(ns.Finder.knownSkillLines()) do
    local profession = services:CreateButton(ns.Kinds.professionName(skillLine) or tostring(skillLine))
    for _, serviceType in ipairs({ "trainer", "vendor" }) do
      local need = ns.Kinds.serviceNeed(serviceType, skillLine)
      local kind = ns.Kinds.get(need)
      if kind and ns.StationIndex.hasAny(need) then needCheckbox(profession, need, kind.label) end
    end
  end
end
