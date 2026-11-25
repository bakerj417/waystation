local _, ns = ...

---@alias WSSlashHandler fun(rest: string)

---@class WSSlashCommands
local SlashCommands = {}
ns.UI.SlashCommands = SlashCommands

---@type table<string, WSSlashHandler>
local handlers = {}
---@type WSSlashHandler?
local fallback

---@param word string
---@param fn WSSlashHandler
function SlashCommands.register(word, fn)
  handlers[word] = fn
end

---Handles any first word that no registered subcommand claims (for example a station alias).
---@param fn WSSlashHandler
function SlashCommands.setFallback(fn)
  fallback = fn
end

---@param input string
function SlashCommands.dispatch(input)
  local word, rest = (input or ""):match("^%s*(%S*)%s*(.-)%s*$")
  word = word:lower()
  local handler = handlers[word]
  if handler then
    handler(rest)
  elseif fallback then
    fallback(input)
  else
    ns.print(ns.L.UNKNOWN_COMMAND, word)
  end
end

SlashCommands.register("", function()
  ns.UI.StatusLine.show()
end)

SlashCommands.register("check", function()
  ns.Compat.SelfCheck.run()
  ns.UI.StatusLine.show()
end)

SlashCommands.register("debug", function()
  ns.debugEnabled = not ns.debugEnabled
  if ns.db then ns.db.profile.debug = ns.debugEnabled end
  ns.print(ns.debugEnabled and ns.L.DEBUG_ON or ns.L.DEBUG_OFF)
end)

SLASH_WAYSTATION1 = "/ws"
SLASH_WAYSTATION2 = "/waystation"
SlashCmdList.WAYSTATION = SlashCommands.dispatch
