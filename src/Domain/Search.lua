local _, ns = ...

---Name search over sites (PLAN §7.5): a need alias or label word prefix scores 3, a site-name word prefix 2,
---a substring of the site name 1. Every token must match. Ties break by distance when a context is given.
---@class WSSearch
local Search = {}
ns.Search = Search

Search.DEFAULT_LIMIT = 8
Search.SCORE_KIND, Search.SCORE_PREFIX, Search.SCORE_SUBSTRING = 3, 2, 1

---@param text string
---@return string[]
function Search.tokens(text)
  local tokens = {}
  for token in (text or ""):lower():gmatch("[%w']+") do tokens[#tokens + 1] = token end
  return tokens
end

---@param token string
---@param text string
---@return boolean
local function startsWith(text, token)
  return text:sub(1, #token) == token
end

---@param text string lowercased
---@param token string
---@return boolean
local function anyWordStartsWith(text, token)
  for word in text:gmatch("[%w']+") do
    if startsWith(word, token) then return true end
  end
  return false
end

---A token matches a need when some word of its label or an alias starts with it ("hammer" finds
---"Blacksmith Hammer").
---@param token string
---@param need WSNeed
---@return boolean
local function needMatches(token, need)
  local kind = ns.Kinds.get(need)
  if not kind then return false end
  if anyWordStartsWith(kind.label:lower(), token) then return true end
  for _, alias in ipairs(kind.aliases) do
    if anyWordStartsWith(alias, token) then return true end
  end
  return false
end

---@param token string
---@param name string lowercased site name
---@return number
local function nameScore(token, name)
  for word in name:gmatch("[%w']+") do
    if startsWith(word, token) then return Search.SCORE_PREFIX end
  end
  return name:find(token, 1, true) and Search.SCORE_SUBSTRING or 0
end

---The need matching the most tokens (ties by id) is the one a hit should navigate to.
---@param hits table<WSNeed, integer>
---@return WSNeed?
local function bestNeed(hits)
  local best, bestHits
  for need, count in pairs(hits) do
    if not bestHits or count > bestHits or (count == bestHits and need < best) then best, bestHits = need, count end
  end
  return best
end

---@param tokens string[]
---@param site WSSite
---@return number score
---@return WSNeed? need
local function score(tokens, site)
  local total, needHits = 0, {}
  local name = site.name:lower()
  for _, token in ipairs(tokens) do
    local kindPoints = 0
    for need in pairs(site.kinds) do
      if needMatches(token, need) then
        needHits[need] = (needHits[need] or 0) + 1
        kindPoints = Search.SCORE_KIND
      end
    end
    local points = math.max(kindPoints, nameScore(token, name))
    if points == 0 then return 0, nil end
    total = total + points
  end
  return total, bestNeed(needHits)
end

---@param text string
---@param index WSStationIndex
---@param ctx WSContext?
---@param limit integer?
---@return WSSearchHit[]
function Search.query(text, index, ctx, limit)
  local tokens = Search.tokens(text)
  if #tokens == 0 then return {} end
  ---@type WSSearchHit[]
  local hits = {}
  for _, site in ipairs(index.allSites()) do
    local points, need = score(tokens, site)
    if points > 0 then
      local distance = ctx and ctx.instanceId == site.instanceId and ns.Coords.distance(ctx.wx, ctx.wy, site.wx, site.wy) or nil
      hits[#hits + 1] = { site = site, score = points, distance = distance, need = need }
    end
  end
  table.sort(hits, function(a, b)
    if a.score ~= b.score then return a.score > b.score end
    local da, db = a.distance or math.huge, b.distance or math.huge
    if da ~= db then return da < db end
    return a.site.id < b.site.id
  end)
  local limited = {}
  for i = 1, math.min(limit or Search.DEFAULT_LIMIT, #hits) do limited[i] = hits[i] end
  return limited
end
