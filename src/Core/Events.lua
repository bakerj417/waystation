local _, ns = ...

---@alias WSEventHandler fun(...: unknown)

---@class WSEvents
local Events = {}
ns.events = Events

local bus = {}
local callbacks = LibStub("CallbackHandler-1.0"):New(bus)
local frame = CreateFrame("Frame")
---@type table<string, WSEventHandler[]>
local handlers = {}

---@param event string
---@param fn WSEventHandler
function Events.register(event, fn)
  local list = handlers[event]
  if not list then
    list = {}
    handlers[event] = list
    frame:RegisterEvent(event)
  end
  list[#list + 1] = fn
end

---@param name string internal "WS_*" callback name
---@param owner table
---@param fn WSEventHandler
function Events.on(name, owner, fn)
  bus.RegisterCallback(owner, name, function(_, ...) fn(...) end)
end

---@param name string
---@param ... unknown
function Events.fire(name, ...)
  callbacks:Fire(name, ...)
end

frame:SetScript("OnEvent", function(_, event, ...)
  for _, fn in ipairs(handlers[event]) do
    fn(...)
  end
end)
