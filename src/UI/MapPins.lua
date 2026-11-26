local _, ns = ...

---Puts one HereBeDragons world-map pin on each visible site. Refreshes only on login, toggles
---(internal WS_PINS_CHANGED) and profession changes; never per frame.
---@class WSMapPins
local MapPins = {}
ns.UI.MapPins = MapPins

---@return table? HereBeDragons-Pins-2.0
local function hbdPins()
  return LibStub("HereBeDragons-Pins-2.0", true)
end

---@return table<WSNeed, integer>
local function stationOrder()
  local order = {}
  for i, kind in ipairs(ns.Kinds.all()) do order[kind.id] = i end
  return order
end

---@return WSPinSettings
function MapPins.settings()
  return ns.db.profile.pins
end

function MapPins.refresh()
  local pins = hbdPins()
  if not pins or not ns.db then return end
  pins:RemoveAllWorldMapIcons(MapPins)
  ns.UI.PinFrame.releaseAll()
  local faction = ns.Finder.faction()
  if not faction then return end
  local settings, prefs, order = MapPins.settings(), ns.Finder.prefs(), stationOrder()
  local relevant = ns.Finder.relevant(ns.Finder.skillLines())
  local flags = { continent = HBD_PINS_WORLDMAP_SHOW_CONTINENT, parent = HBD_PINS_WORLDMAP_SHOW_PARENT }
  for _, site in ipairs(ns.StationIndex.allSites()) do
    if ns.FactionPolicy.allows(site, faction, prefs) then
      local needs = ns.PinRules.visibleNeeds(site, settings, relevant, order)
      if #needs > 0 then
        local hx, hy = ns.Coords.toHbd(site.wx, site.wy)
        local button = ns.UI.PinFrame.acquire(site, needs)
        pins:AddWorldMapIconWorld(MapPins, button, site.instanceId, hx, hy, flags[ns.PinRules.zoomLevel(needs)])
      end
    end
  end
  ns.log("map pins: %d", ns.UI.PinFrame.count())
end

---@param need WSNeed
---@param visible boolean
function MapPins.setVisible(need, visible)
  if visible then
    MapPins.settings().byKind[need] = nil
  else
    MapPins.settings().byKind[need] = false
  end
  ns.events.fire("WS_PINS_CHANGED")
end

---@param need WSNeed
---@return boolean
function MapPins.isVisible(need)
  return MapPins.settings().byKind[need] ~= false
end

---@param on boolean
function MapPins.setOnlyRelevant(on)
  MapPins.settings().onlyRelevant = on
  ns.events.fire("WS_PINS_CHANGED")
end

---@param on boolean
function MapPins.setEnabled(on)
  MapPins.settings().enabled = on
  ns.events.fire("WS_PINS_CHANGED")
end

---@param size number pixels, clamped to the PinFrame limits
function MapPins.setSize(size)
  local PinFrame = ns.UI.PinFrame
  MapPins.settings().size = math.max(PinFrame.MIN_SIZE, math.min(PinFrame.MAX_SIZE, math.floor(size + 0.5)))
  ns.events.fire("WS_PINS_CHANGED")
end

---@param alpha number 0..1, clamped so pins never vanish completely
function MapPins.setAlpha(alpha)
  MapPins.settings().alpha = math.max(ns.UI.PinFrame.MIN_ALPHA, math.min(1, alpha))
  ns.events.fire("WS_PINS_CHANGED")
end

---@return boolean
function MapPins.isEnabled()
  return MapPins.settings().enabled ~= false
end

ns.events.on("WS_LOGIN", MapPins, MapPins.refresh)
ns.events.on("WS_PINS_CHANGED", MapPins, MapPins.refresh)
ns.events.register("SKILL_LINES_CHANGED", MapPins.refresh)

ns.UI.PinFrame.onShiftClick = function(site)
  local destination = site.name:match("^(.-) %- ") or site.name
  if not ns.AzNavAdapter.routeTo(destination) then ns.print(ns.L.AZNAV_HINT, destination) end
end
