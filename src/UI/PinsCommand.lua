local _, ns = ...

---/ws pins [on|off] | /ws pins relevant on|off | /ws pins <station alias> on|off
---@class WSPinsCommand
local PinsCommand = {}
ns.UI.PinsCommand = PinsCommand

---@param word string?
---@return boolean?
local function onOff(word)
  if word == "on" then return true end
  if word == "off" then return false end
  return nil
end

---@param flag boolean
---@return string
local function word(flag)
  return flag and ns.L.ON or ns.L.OFF
end

---@param rest string
function PinsCommand.run(rest)
  local L, MapPins = ns.L, ns.UI.MapPins
  local text = (rest or ""):lower()
  local target, state = text:match("^(.-)%s*(%a+)$")
  local flag = onOff(state)
  if text == "" then
    local settings = MapPins.settings()
    ns.print(L.PINS_STATUS, word(MapPins.isEnabled()), word(settings.onlyRelevant), ns.UI.PinFrame.count())
  elseif flag == nil then
    ns.print(L.PINS_USAGE)
  elseif target == "" then
    MapPins.setEnabled(flag)
    ns.print(L.PINS_SET, L.MENU_PINS, word(flag))
  elseif target == "relevant" then
    MapPins.setOnlyRelevant(flag)
    ns.print(L.PINS_SET, L.MENU_ONLY_RELEVANT, word(flag))
  else
    local need = ns.Kinds.matchAlias(target)
    if not need then
      ns.print(L.PINS_USAGE)
      return
    end
    MapPins.setVisible(need, flag)
    ns.print(L.PINS_SET, ns.Kinds.get(need).label, word(flag))
  end
end

ns.UI.SlashCommands.register("pins", PinsCommand.run)
