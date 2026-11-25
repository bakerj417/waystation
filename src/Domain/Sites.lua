local _, ns = ...

---@class WSPoint
---@field kind WSNeed
---@field instanceId integer
---@field wx number
---@field wy number

---@class WSCluster
---@field instanceId integer
---@field wx number centroid
---@field wy number centroid
---@field kinds table<WSNeed, boolean>
---@field points WSPoint[]

---@class WSSites
local Sites = {}
ns.Sites = Sites

Sites.RADIUS = 15

---@param a WSPoint
---@param b WSPoint
---@return boolean
local function before(a, b)
  if a.instanceId ~= b.instanceId then return a.instanceId < b.instanceId end
  if a.wx ~= b.wx then return a.wx < b.wx end
  return a.wy < b.wy
end

---@param cluster WSCluster
local function recentre(cluster)
  local sx, sy = 0, 0
  for _, p in ipairs(cluster.points) do
    sx, sy = sx + p.wx, sy + p.wy
  end
  cluster.wx, cluster.wy = sx / #cluster.points, sy / #cluster.points
end

---@param cluster WSCluster
---@param point WSPoint
---@param radius number
---@return boolean
local function reaches(cluster, point, radius)
  if cluster.instanceId ~= point.instanceId then return false end
  for _, member in ipairs(cluster.points) do
    if ns.Coords.distance(member.wx, member.wy, point.wx, point.wy) <= radius then return true end
  end
  return false
end

---Greedy single-linkage: points sorted by (instance, wx, wy) join the first cluster with a member in reach.
---@param points WSPoint[]
---@param radius number?
---@return WSCluster[]
function Sites.cluster(points, radius)
  radius = radius or Sites.RADIUS
  local ordered = {}
  for i, p in ipairs(points) do ordered[i] = p end
  table.sort(ordered, before)
  ---@type WSCluster[]
  local clusters = {}
  for _, point in ipairs(ordered) do
    local home
    for _, cluster in ipairs(clusters) do
      if reaches(cluster, point, radius) then home = cluster break end
    end
    if not home then
      home = { instanceId = point.instanceId, wx = point.wx, wy = point.wy, kinds = {}, points = {} }
      clusters[#clusters + 1] = home
    end
    home.points[#home.points + 1] = point
    home.kinds[point.kind] = true
    recentre(home)
  end
  return clusters
end
