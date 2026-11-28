-- A minimal stand-in for the WoW client: enough globals to load every TOC file, fire events and
-- record what the addon prints, which menus it builds and which waypoints it sets.
local FakeWow = {}

---@param overrides table? fields: position {wx, wy, instance}, faction, professions {{index, name, skillLine}}
function FakeWow.install(overrides)
  overrides = overrides or {}
  local state = { printed = {}, menus = {}, frames = {}, waypoint = nil, superTracked = false }
  local position = overrides.position or { -8420, 620, 0 }
  state.position = position
  local professions = overrides.professions or {
    { index = 7, name = "Mining", skillLine = 186 }, { index = 8, name = "Engineering", skillLine = 202 },
  }

  local widget
  local function run(self, script, ...)
    if self.scripts[script] then self.scripts[script](self, ...) end
  end
  local function setShown(self, shown)
    if self.shown == shown then return end
    self.shown = shown
    run(self, shown and "OnShow" or "OnHide")
  end
  local methods = {
    SetScript = function(self, name, fn) self.scripts[name] = fn end,
    RegisterEvent = function(self, event) self.events[event] = true end,
    GetText = function(self) return self.text or "" end,
    SetText = function(self, text)
      self.text = text
      run(self, "OnTextChanged", false)
    end,
    GetEffectiveScale = function() return 1 end,
    CreateFontString = function() return widget() end,
    CreateTexture = function() return widget() end,
    SetTexture = function(self, texture) self.texture = texture end,
    Show = function(self) setShown(self, true) end,
    Hide = function(self) setShown(self, false) end,
    SetShown = function(self, shown) setShown(self, shown and true or false) end,
    IsShown = function(self) return self.shown end,
    SetFocus = function(self)
      if not self.focused then self.focused = true run(self, "OnEditFocusGained") end
    end,
    ClearFocus = function(self)
      if self.focused then self.focused = false run(self, "OnEditFocusLost") end
    end,
    HasFocus = function(self) return self.focused == true end,
    SetEnabled = function(self, enabled) self.enabled = enabled end,
    IsEnabled = function(self) return self.enabled end,
    SetChecked = function(self, checked) self.checked = checked and true or false end,
    GetChecked = function(self) return self.checked end,
    SetHeight = function(self, height) self.height = height end,
    SetSize = function(self, width, height) self.width, self.height = width, height end,
    SetAlpha = function(self, alpha) self.alpha = alpha end,
    SetFont = function(self, face, size, flags) self.font = { face, size, flags } end,
    GetFont = function(self)
      local font = self.font or { "Fonts\\FRIZQT__.TTF", 12, "" }
      return font[1], font[2], font[3]
    end,
    GetHeight = function(self) return self.height end,
    GetStringHeight = function(self) return self.text and 12 * math.ceil(#self.text / 60) or 0 end,
    SetPoint = function(self, ...) self.point = { ... } end,
    GetLeft = function(self) return self.left end,
    GetTop = function(self) return self.top end,
    GetRight = function(self) return self.right end,
    GetBottom = function(self) return self.bottom end,
  }
  function widget()
    local object = { scripts = {}, events = {}, shown = true, enabled = true }
    return setmetatable(object, { __index = function(_, method)
      if methods[method] then return methods[method] end
      local isMethodName = type(method) == "string" and method:match("^%u")
      return isMethodName and function(self) return self end or nil
    end })
  end

  local function menuNode()
    local node = { children = {}, enabled = true }
    function node:CreateTitle(text) local c = menuNode() c.kind, c.text = "title", text table.insert(self.children, c) return c end
    function node:CreateDivider() table.insert(self.children, { kind = "divider", children = {} }) end
    function node:CreateButton(text, callback)
      local c = menuNode() c.kind, c.text, c.callback = "button", text, callback
      table.insert(self.children, c)
      return c
    end
    function node:CreateCheckbox(text, isSelected, setSelected)
      local c = menuNode() c.kind, c.text, c.isSelected, c.callback = "checkbox", text, isSelected, setSelected
      table.insert(self.children, c)
      return c
    end
    function node:SetEnabled(enabled) self.enabled = enabled end
    return node
  end

  _G.strmatch, _G.strfind, _G.strsub, _G.format = string.match, string.find, string.sub, string.format
  _G.tinsert, _G.tremove = table.insert, table.remove
  _G.wipe = function(t) for k in pairs(t) do t[k] = nil end return t end
  _G.geterrorhandler = function() return error end
  _G.securecallfunction = function(fn, ...) return fn(...) end
  _G.print = function(...) local parts = {} for i = 1, select("#", ...) do parts[i] = tostring((select(i, ...))) end
    table.insert(state.printed, table.concat(parts, " ")) end
  _G.GetBuildInfo = function() return "1.60.1", "71139", "Nov 24 2026", 16001 end
  _G.time, _G.GetTime = os.time, os.clock
  _G.C_AddOns = {
    IsAddOnLoaded = function(name) return name == "Waystation" or (overrides.loaded or {})[name] or false end,
    GetAddOnMetadata = function() return "@project" .. "-version@" end,
  }
  _G.C_Timer = { After = function(_, fn) fn() end }
  _G.CreateVector2D = function(x, y) return { GetXY = function() return x, y end } end
  _G.C_Map = {
    GetBestMapForUnit = function() return 1453 end,
    GetPlayerMapPosition = function() return _G.CreateVector2D(0.5, 0.5) end,
    GetWorldPosFromMapPos = function() return 0, _G.CreateVector2D(position[1], position[2]) end,
    GetMapPosFromWorldPos = function(_, vector) local x, y = vector:GetXY() return 1453, _G.CreateVector2D(-x / 10000, y / 10000) end,
    GetMapInfo = function(id) return { mapID = id, name = "Stormwind City" } end,
    CanSetUserWaypointOnMap = function() return true end,
    SetUserWaypoint = function(point) state.waypoint = point return true end,
    HasUserWaypoint = function() return state.waypoint ~= nil end,
    ClearUserWaypoint = function() state.waypoint = nil end,
  }
  _G.C_SuperTrack = { SetSuperTrackedUserWaypoint = function(on) state.superTracked = on end }
  _G.UiMapPoint = { CreateFromCoordinates = function(m, x, y) return { uiMapID = m, x = x, y = y } end }
  _G.UnitPosition = function() return position[1], position[2], 0, position[3] end
  _G.UnitFactionGroup = function() return overrides.faction or "Alliance", overrides.faction or "Alliance" end
  _G.GetProfessions = function()
    local a, b = professions[1], professions[2]
    return a and a.index, b and b.index, nil, nil, nil, nil, nil
  end
  _G.GetProfessionInfo = function(index)
    for _, p in ipairs(professions) do
      if p.index == index then return p.name, 0, 150, 300, 2, 0, p.skillLine end
    end
  end
  _G.InCombatLockdown = function() return false end
  _G.IsShiftKeyDown = function() return overrides.shift or false end
  _G.GetCursorPosition = function() return 100, 100 end
  _G.UIParent = widget()
  _G.GameTooltip = widget()
  _G.CreateFrame = function() local f = widget() table.insert(state.frames, f) return f end
  _G.MenuUtil = { CreateContextMenu = function(owner, generator)
    local root = menuNode()
    generator(owner, root)
    table.insert(state.menus, root)
    return root
  end }
  state.settings = { categories = {}, controls = {}, opened = nil }
  local function setting(kind)
    return function(_, variable, varType, name, default, get, set)
      return { kind = kind, variable = variable, varType = varType, name = name, default = default, get = get, set = set }
    end
  end
  local function control(kind)
    return function(category, s, options)
      table.insert(state.settings.controls, { kind = kind, category = category, setting = s, options = options })
    end
  end
  _G.Settings = {
    VarType = { Boolean = "boolean", String = "string", Number = "number" },
    RegisterVerticalLayoutCategory = function(name) return { name = name, GetID = function() return 77 end } end,
    RegisterAddOnCategory = function(category) table.insert(state.settings.categories, category) end,
    RegisterCanvasLayoutSubcategory = function(parent, frame, name)
      local sub = { parent = parent, frame = frame, name = name }
      state.settings.subcategories = state.settings.subcategories or {}
      table.insert(state.settings.subcategories, sub)
      return sub
    end,
    RegisterProxySetting = setting("proxy"),
    CreateCheckbox = control("checkbox"),
    CreateSlider = control("slider"),
    CreateDropdown = control("dropdown"),
    CreateSliderOptions = function(min, max, step)
      return { min = min, max = max, step = step, SetLabelFormatter = function(self, _, fn) self.format = fn end }
    end,
    CreateControlTextContainer = function()
      local data = {}
      return { Add = function(_, value, label) table.insert(data, { value = value, label = label }) end,
        GetData = function() return data end }
    end,
    OpenToCategory = function(id) state.settings.opened = id end,
  }
  _G.MinimalSliderWithSteppersMixin = { Label = { Right = 2 } }
  if not overrides.noWorldMap then
    _G.WorldMapFrame = widget()
    _G.WorldMapFrame.ScrollContainer = widget()
  else
    _G.WorldMapFrame = nil
  end
  _G.SlashCmdList = {}
  _G.WaystationDB = overrides.savedVariables

  _G.LibStub = nil
  dofile("Libs/LibStub/LibStub.lua")
  dofile("Libs/CallbackHandler-1.0/CallbackHandler-1.0.lua")
  local hbd = _G.LibStub:NewLibrary("HereBeDragons-2.0", 999)
  if hbd then hbd.GetPlayerWorldPosition = function() return position[2], position[1], position[3] end end
  _G.HBD_PINS_WORLDMAP_SHOW_PARENT, _G.HBD_PINS_WORLDMAP_SHOW_CONTINENT = 1, 2
  state.pins = {}
  local pins = _G.LibStub:NewLibrary("HereBeDragons-Pins-2.0", 999)
  if pins then
    pins.AddWorldMapIconWorld = function(_, _, icon, instance, x, y, flag)
      table.insert(state.pins, { icon = icon, instance = instance, x = x, y = y, flag = flag })
    end
    pins.RemoveAllWorldMapIcons = function() for i = #state.pins, 1, -1 do state.pins[i] = nil end end
  end
  return state
end

---Loads every Lua file listed in the TOC in order (embeds.xml is replaced by the libraries above).
---@return table ns
function FakeWow.loadAddon()
  local ns = {}
  for line in io.lines("Waystation.toc") do
    local path = line:match("^%s*([^#].-)%s*$")
    if path and path:match("%.lua$") then
      local chunk = assert(loadfile((path:gsub("\\", "/"))))
      chunk("Waystation", ns)
    end
  end
  return ns
end

---@param state table
---@param event string
function FakeWow.fire(state, event, ...)
  for _, frame in ipairs(state.frames) do
    if frame.events[event] and frame.scripts.OnEvent then frame.scripts.OnEvent(frame, event, ...) end
  end
end

---@param node table
---@param pattern string
---@return table? the first direct child whose text matches
---Text with WoW colour codes removed, so tests can match what the player reads.
---@param text string
---@return string
function FakeWow.plain(text)
  return (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
end

function FakeWow.topMenuItem(node, pattern)
  for _, child in ipairs(node.children or {}) do
    if child.text and FakeWow.plain(child.text):find(pattern) then return child end
  end
  return nil
end

---@param node table
---@param pattern string
---@return table?
function FakeWow.findMenuItem(node, pattern)
  for _, child in ipairs(node.children or {}) do
    if child.text and FakeWow.plain(child.text):find(pattern) then return child end
    local found = FakeWow.findMenuItem(child, pattern)
    if found then return found end
  end
  return nil
end

return FakeWow
