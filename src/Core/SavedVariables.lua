local _, ns = ...

---@class WSProfile
---@field minimap { hide: boolean, minimapPos: number }
---@field panel { relativePoint: string, x: number, y: number }
---@field pins { enabled: boolean, byKind: table<string, boolean>, onlyRelevant: boolean, size: number, alpha: number }
---@field mapSearch { enabled: boolean, corner: string }
---@field strip { enabled: boolean, host: string }
---@field waypoint { strategy: string }
---@field results WSResultSettings
---@field faction { includeNeutral: boolean, includeContested: boolean, includeHostile: boolean }
---@field aznavHandoff boolean
---@field learning boolean
---@field debug boolean

---@class WSDatabase
---@field schema integer
---@field profile WSProfile
---@field learned table<string, table>
---@field learnedRequirements table<integer, table<string, boolean>>
---@field health WSHealth?

---@class WSSavedVariables
local SavedVariables = {}
ns.SavedVariables = SavedVariables

SavedVariables.SCHEMA = 3

---@return WSDatabase
function SavedVariables.defaults()
  return {
    schema = SavedVariables.SCHEMA,
    profile = {
      minimap = { hide = false, minimapPos = 220 },
      panel = { relativePoint = "CENTER", x = -130, y = 150 },
      pins = { enabled = true, byKind = {}, onlyRelevant = true, size = 14, alpha = 1 },
      mapSearch = { enabled = true, corner = "BOTTOMRIGHT" },
      strip = { enabled = true, host = "auto" },
      waypoint = { strategy = "auto" },
      results = {
        order = { "distance", "price", "name", "vendor", "place" }, hidden = {}, styles = {}, colors = {},
        font = "default", size = "normal", advanced = false,
      },
      faction = { includeNeutral = true, includeContested = true, includeHostile = false },
      aznavHandoff = true,
      learning = true,
      debug = false,
    },
    learned = {},
    learnedRequirements = {},
    health = nil,
  }
end

---Fills every key missing from `target` with the value from `defaults`, recursing into tables.
---@param target table
---@param defaults table
---@return table
function SavedVariables.deepMerge(target, defaults)
  for key, value in pairs(defaults) do
    if type(value) == "table" then
      if type(target[key]) ~= "table" then target[key] = {} end
      SavedVariables.deepMerge(target[key], value)
    elseif target[key] == nil then
      target[key] = value
    end
  end
  return target
end

---@type table<integer, fun(db: table)>
local migrations = {
  [0] = function(db)
    if type(db.settings) == "table" then
      db.profile = db.settings
      db.settings = nil
    end
  end,
  [1] = function(db)
    local results = type(db.profile) == "table" and db.profile.results
    if type(results) ~= "table" then return end
    results.order = results.distanceFirst == false and { "price", "name", "vendor", "place", "distance" }
      or { "distance", "price", "name", "vendor", "place" }
    results.hidden = results.detail == "name" and { vendor = true, place = true } or {}
    results.place = results.detail == "full" and "full" or "zone"
    results.distanceFirst, results.detail = nil, nil
  end,
  [2] = function(db)
    local results = type(db.profile) == "table" and db.profile.results
    if type(results) ~= "table" then return end
    results.styles = type(results.styles) == "table" and results.styles or {}
    results.styles.place = results.place == "full" and "full" or nil
    results.place = nil
  end,
}

---@param db table
---@return table
function SavedVariables.migrate(db)
  local schema = tonumber(db.schema) or 0
  while schema < SavedVariables.SCHEMA do
    local step = migrations[schema]
    if step then step(db) end
    schema = schema + 1
  end
  db.schema = SavedVariables.SCHEMA
  return db
end

---@param raw table?
---@return WSDatabase
function SavedVariables.prepare(raw)
  local db = type(raw) == "table" and raw or {}
  SavedVariables.migrate(db)
  SavedVariables.deepMerge(db, SavedVariables.defaults())
  return db --[[@as WSDatabase]]
end
