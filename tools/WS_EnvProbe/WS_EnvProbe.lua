local function pack(...) return { n = select("#", ...), ... } end
local function xy(v) return v and { v:GetXY() } or nil end

local function mapChain(id)
  local chain = {}
  while id and id > 0 and #chain < 10 do
    local info = C_Map.GetMapInfo(id)
    if not info then break end
    chain[#chain + 1] = { id = info.mapID, name = info.name, mapType = info.mapType, parent = info.parentMapID }
    id = info.parentMapID
  end
  return chain
end

local function capture(d)
  d.build, d.projectId, d.projectCamelot = pack(GetBuildInfo()), WOW_PROJECT_ID, WOW_PROJECT_CAMELOT
  d.faction, d.unitPosition = pack(UnitFactionGroup("player")), pack(UnitPosition("player"))
  local map = C_Map.GetBestMapForUnit("player")
  d.mapId, d.mapChain = map, mapChain(map)
  local pos = map and C_Map.GetPlayerMapPosition(map, "player")
  d.mapPos = xy(pos)
  if pos then
    local continent, world = C_Map.GetWorldPosFromMapPos(map, pos)
    d.worldFromMapPos = { continent = continent, xy = xy(world) }
  end
  d.azerothChildren = {}
  for _, c in ipairs(C_Map.GetMapChildrenInfo(947, nil, true) or {}) do
    d.azerothChildren[#d.azerothChildren + 1] = { c.mapID, c.name, c.mapType, c.parentMapID }
  end
  local p = pack(GetProfessions())
  d.professionSlots, d.professions = p, {}
  for slot = 1, p.n do
    if p[slot] then d.professions[slot] = pack(GetProfessionInfo(p[slot])) end
  end
end

local function run()
  local d = { capturedAt = date("%Y-%m-%d %H:%M:%S") }
  local ok, err = pcall(capture, d)
  d.ok, d.err = ok, err and tostring(err)
  WS_EnvProbeDB = d
  print("WS_EnvProbe: captured (ok=" .. tostring(ok) .. "). /reload or log out to save.")
end

SLASH_WSENVPROBE1 = "/wsprobe"
SlashCmdList.WSENVPROBE = run
if EventRegistry and EventRegistry.RegisterFrameEventAndCallback then
  EventRegistry:RegisterFrameEventAndCallback("PLAYER_ENTERING_WORLD", run)
end
