---@meta _
-- Shared Domain types (annotations only).

---A station kind id ("anvil", "tanningRack") or a service need ("trainer:202", "vendor:165").
---@alias WSNeed string
---@alias WSFaction "A"|"H"|"N"
---@alias WSPlayerFaction "Alliance"|"Horde"
---@alias WSAccess "friendly-town"|"neutral-town"|"contested-outpost"|"hostile-city"|"hostile-camp"|"instance"|"unknown"
---@alias WSConfidence "verified-focus"|"name-only"|"learned"|"manual"

---@class WSKind
---@field id WSNeed
---@field label string
---@field icon string|integer texture path or file ID
---@field aliases string[]
---@field skillLines integer[]
---@field serviceType "trainer"|"vendor"|"tool"|"reagent"|nil
---@field skillLine integer?
---@field price integer? vendor price in copper (tools and reagents)
---@field bundle integer? how many come in one purchase

---@class WSSite
---@field id string
---@field name string
---@field instanceId integer
---@field wx number
---@field wy number
---@field kinds table<WSNeed, boolean>
---@field npcNames table<WSNeed, string>
---@field faction WSFaction?
---@field access WSAccess
---@field confidence WSConfidence
---@field areaId integer

---@class WSContext
---@field instanceId integer
---@field wx number
---@field wy number
---@field uiMapID integer?
---@field faction WSPlayerFaction
---@field skillLines integer[]

---@class WSPrefs
---@field includeNeutral boolean
---@field includeContested boolean
---@field includeHostile boolean
---@field includeNameOnly boolean

---@class WSNearestResult
---@field site WSSite?
---@field distance number?
---@field sameInstance boolean
---@field hubName string?
---@field reason "none-known"|"none-allowed"|nil

---@class WSSearchHit
---@field site WSSite
---@field score number
---@field distance number?
---@field need WSNeed?
