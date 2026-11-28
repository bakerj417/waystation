local _, ns = ...

---The Waystation page under the game's Settings → AddOns: waypoint style, how result lines look,
---map pin look and the world-map search.
---Every control is a proxy setting over ns.db.profile, so the slash commands and quick buttons
---stay in sync with it.
---@class WSOptions
local Options = {}
ns.UI.Options = Options

---@type table? the registered Settings category
Options.category = nil

---@param category table
---@param key string
---@param name string
---@param get fun(): boolean
---@param set fun(value: boolean)
---@param tooltip string
local function checkbox(category, key, name, get, set, tooltip)
  local setting = Settings.RegisterProxySetting(category, "Waystation_" .. key, Settings.VarType.Boolean, name, true, get, set)
  Settings.CreateCheckbox(category, setting, tooltip)
end

---@param category table
---@param key string
---@param name string
---@param range { min: number, max: number, step: number, default: number, format: fun(value: number): string }
---@param get fun(): number
---@param set fun(value: number)
local function slider(category, key, name, range, get, set)
  local setting = Settings.RegisterProxySetting(category, "Waystation_" .. key, Settings.VarType.Number, name, range.default, get, set)
  local options = Settings.CreateSliderOptions(range.min, range.max, range.step)
  local labels = MinimalSliderWithSteppersMixin and MinimalSliderWithSteppersMixin.Label
  if labels then options:SetLabelFormatter(labels.Right, range.format) end
  Settings.CreateSlider(category, setting, options, nil)
end

---@param category table
local function addPinControls(category)
  local L, MapPins, PinFrame = ns.L, ns.UI.MapPins, ns.UI.PinFrame
  checkbox(category, "PinsShown", L.OPT_PINS_SHOWN, MapPins.isEnabled, MapPins.setEnabled, L.OPT_PINS_SHOWN_TIP)
  checkbox(category, "PinsMine", L.OPT_PINS_MINE, function() return MapPins.settings().onlyRelevant end,
    MapPins.setOnlyRelevant, L.OPT_PINS_MINE_TIP)
  slider(category, "PinSize", L.OPT_PIN_SIZE,
    { min = PinFrame.MIN_SIZE, max = PinFrame.MAX_SIZE, step = 1, default = PinFrame.SIZE,
      format = function(value) return ("%d px"):format(value) end },
    function() return MapPins.settings().size or PinFrame.SIZE end, MapPins.setSize)
  slider(category, "PinAlpha", L.OPT_PIN_ALPHA,
    { min = PinFrame.MIN_ALPHA * 100, max = 100, step = 5, default = 100,
      format = function(value) return ("%d%%"):format(value) end },
    function() return math.floor((MapPins.settings().alpha or 1) * 100 + 0.5) end,
    function(value) MapPins.setAlpha(value / 100) end)
end

---@param category table
---@param key string
---@param name string
---@param default string
---@param get fun(): string
---@param set fun(value: string)
---@param choices string[][] { value, label } pairs in display order
---@param tooltip string
local function dropdown(category, key, name, default, get, set, choices, tooltip)
  local setting = Settings.RegisterProxySetting(category, "Waystation_" .. key, Settings.VarType.String, name, default, get, set)
  Settings.CreateDropdown(category, setting, function()
    local container = Settings.CreateControlTextContainer()
    for _, choice in ipairs(choices) do container:Add(choice[1], choice[2]) end
    return container:GetData()
  end, tooltip)
end

---@param keys string[]
---@param prefix string locale key prefix
---@return string[][]
local function choicesFor(keys, prefix)
  local choices = {}
  for i, key in ipairs(keys) do choices[i] = { key, ns.L[prefix .. key:upper()] } end
  return choices
end

---@param category table
local function addMapSearchControls(category)
  local L, Button = ns.L, ns.UI.MapSearchButton
  checkbox(category, "MapSearch", L.OPT_MAP_SEARCH, function() return Button.settings().enabled end,
    Button.setEnabled, L.OPT_MAP_SEARCH_TIP)
  dropdown(category, "MapSearchCorner", L.OPT_MAP_SEARCH_CORNER, "BOTTOMRIGHT", function() return Button.settings().corner end,
    Button.setCorner, choicesFor(Button.CORNERS, "CORNER_"), L.OPT_MAP_SEARCH_CORNER_TIP)
end

---@param category table
local function addWaypointControl(category)
  local L, profile = ns.L, ns.db.profile
  dropdown(category, "Waypoint", L.OPT_WAYPOINT, "auto", function() return profile.waypoint.strategy end,
    function(value) profile.waypoint.strategy = value end,
    { { "auto", L.OPT_WAYPOINT_TOMTOM }, { "native", L.OPT_WAYPOINT_NATIVE } }, L.OPT_WAYPOINT_TIP)
end

---@param category table
local function addResultControls(category)
  local L, ResultText = ns.L, ns.UI.ResultText
  local settings = ResultText.settings()
  checkbox(category, "DistanceFirst", L.OPT_DISTANCE_FIRST, function() return settings.distanceFirst end,
    function(value) ResultText.set("distanceFirst", value) end, L.OPT_DISTANCE_FIRST_TIP)
  dropdown(category, "Detail", L.OPT_DETAIL, "short", function() return settings.detail end,
    function(value) ResultText.set("detail", value) end, choicesFor(ResultText.DETAILS, "DETAIL_"), L.OPT_DETAIL_TIP)
  dropdown(category, "Font", L.OPT_FONT, "default", function() return settings.font end,
    function(value) ResultText.set("font", value) end, choicesFor(ResultText.FONT_KEYS, "FONT_"), L.OPT_FONT_TIP)
  dropdown(category, "TextSize", L.OPT_TEXT_SIZE, "normal", function() return settings.size end,
    function(value) ResultText.set("size", value) end, choicesFor(ResultText.SIZE_KEYS, "SIZE_"), L.OPT_TEXT_SIZE_TIP)
end

function Options.register()
  if Options.category or not Settings or not Settings.RegisterVerticalLayoutCategory then return end
  local category = Settings.RegisterVerticalLayoutCategory(ns.L.ADDON)
  addWaypointControl(category)
  checkbox(category, "MinimapButton", ns.L.OPT_MINIMAP, ns.UI.MinimapButton.isShown, ns.UI.MinimapButton.setShown,
    ns.L.OPT_MINIMAP_TIP)
  addResultControls(category)
  addPinControls(category)
  addMapSearchControls(category)
  Settings.RegisterAddOnCategory(category)
  Options.category = category
end

function Options.open()
  local category = Options.category
  if category and Settings.OpenToCategory then
    Settings.OpenToCategory(category:GetID())
  else
    ns.print(ns.L.OPT_UNAVAILABLE)
  end
end

ns.events.on("WS_LOGIN", Options, Options.register)
ns.UI.SlashCommands.register("options", Options.open)
