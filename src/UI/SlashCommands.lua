local _, ns = ...

---@alias WSSlashHandler fun(rest: string)

---/ws dispatcher (PLAN §8.5). Subcommand words are reserved; anything else is tried as a station alias.
---@class WSSlashCommands
local SlashCommands = {}
ns.UI.SlashCommands = SlashCommands

---@type table<string, WSSlashHandler>
local handlers = {}

---@param word string
---@param fn WSSlashHandler
function SlashCommands.register(word, fn)
  handlers[word] = fn
end

---@param input string
function SlashCommands.dispatch(input)
  local word, rest = (input or ""):match("^%s*(%S*)%s*(.-)%s*$")
  word = word:lower()
  local handler = handlers[word]
  if handler then
    handler(rest)
    return
  end
  local need = ns.Kinds.matchAlias(input)
  if need then
    ns.UI.Navigate.nearest(need)
  else
    ns.print(ns.L.UNKNOWN_COMMAND, input)
  end
end

---Pretends the player's continent has nothing, to exercise the hub/AzNav path anywhere.
---@param alias string
local function debugCrossInstance(alias)
  local need, ctx = ns.Kinds.matchAlias(alias), ns.Finder.context()
  if not need or not ctx then return end
  ns.print(ns.L.DEBUG_CROSS_INSTANCE)
  local elsewhere = {}
  for k, v in pairs(ctx) do elsewhere[k] = v end
  elsewhere.instanceId = -1
  local result = ns.Finder.nearest(need, elsewhere)
  if result.site then ns.UI.Navigate.go(result.site, need, nil, result.hubName) end
end

---@param rest string
local function debugCommand(rest)
  local crossAlias = rest:match("^crossinstance%s+(.+)$")
  if crossAlias then return debugCrossInstance(crossAlias) end
  local alias = rest:match("^nearest%s+(.+)$")
  if not alias then
    ns.debugEnabled = not ns.debugEnabled
    if ns.db then ns.db.profile.debug = ns.debugEnabled end
    ns.print(ns.debugEnabled and ns.L.DEBUG_ON or ns.L.DEBUG_OFF)
    return
  end
  local need, ctx = ns.Kinds.matchAlias(alias), ns.Finder.context()
  if not need or not ctx then
    ns.print("debug nearest: %s", not need and ("unknown station '" .. alias .. "'") or ns.L.NO_POSITION)
    return
  end
  local result = ns.Finder.nearest(need, ctx)
  ns.print("you: instance %d, %.1f, %.1f (map %s)", ctx.instanceId, ctx.wx, ctx.wy, tostring(ctx.uiMapID))
  if result.site then
    local s = result.site
    ns.print("nearest %s: %s [%s] at %.1f, %.1f — %.1f yd, %s", need, s.name, s.id, s.wx, s.wy,
      result.distance or -1, s.access)
  else
    ns.print("nearest %s: none (%s)", need, result.reason or "?")
  end
end

---@param rest string
local function findCommand(rest)
  local ctx = ns.Finder.context()
  local hits = ns.Finder.search(rest, ctx)
  ns.print(ns.L.FIND_RESULTS, rest)
  for i, hit in ipairs(hits) do
    local where = hit.distance and (", " .. ns.L.DISTANCE:format(hit.distance)) or ""
    ns.print(ns.L.FIND_ROW, i, ns.UI.Navigate.label(hit.need, hit.site), hit.site.name, where)
  end
  ns.UI.QuickMenu.openResults(hits)
end

SlashCommands.register("", function() ns.UI.QuickMenu.open() end)
SlashCommands.register("status", function() ns.UI.StatusLine.show() end)
SlashCommands.register("check", function()
  ns.Compat.SelfCheck.run()
  ns.UI.StatusLine.show()
end)
SlashCommands.register("panel", function() ns.UI.Panel.toggle() end)
SlashCommands.register("debug", debugCommand)
SlashCommands.register("find", findCommand)
SlashCommands.register("clear", function()
  ns.WaypointService.clear()
  ns.print(ns.L.WAYPOINT_CLEARED)
end)

SLASH_WAYSTATION1 = "/ws"
SLASH_WAYSTATION2 = "/waystation"
SlashCmdList.WAYSTATION = SlashCommands.dispatch
