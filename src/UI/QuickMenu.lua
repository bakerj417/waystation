local _, ns = ...

---The two-click menu (PLAN §8.1): one titled group per profession with the nearest place for each
---need that has one, then Find…, All stations, Clear waypoint, Pins and Options.
---@class WSQuickMenu
local QuickMenu = {}
ns.UI.QuickMenu = QuickMenu

---@param result WSNearestResult
---@return string
local function whereText(result)
  return result.sameInstance and ns.L.DISTANCE:format(result.distance or 0) or ns.L.OTHER_CONTINENT
end

---@class WSQuickRow
---@field need WSNeed
---@field label string
---@field result WSNearestResult

---Needs of one profession that have a reachable place; needs with none are left out.
---@param group { skillLine: integer, needs: WSNeed[] }
---@param ctx WSContext
---@return WSQuickRow[]
function QuickMenu.availableRows(group, ctx)
  local rows = {}
  for _, need in ipairs(group.needs) do
    local kind = ns.Kinds.get(need)
    local result = kind and ns.Finder.nearest(need, ctx)
    if kind and result and result.site then
      rows[#rows + 1] = { need = need, label = kind.label, result = result }
    end
  end
  return rows
end

---@param root table menu description
---@param ctx WSContext
local function addProfessions(root, ctx)
  local any = false
  for _, group in ipairs(ns.Finder.groups(ctx.skillLines)) do
    local rows = QuickMenu.availableRows(group, ctx)
    if #rows > 0 then
      any = true
      root:CreateTitle(ns.Kinds.professionName(group.skillLine) or tostring(group.skillLine))
      for _, row in ipairs(rows) do
        local result, need = row.result, row.need
        local site = result.site --[[@as WSSite]]
        local text = ns.L.MENU_NEAREST:format(row.label, site.name, whereText(result))
        root:CreateButton(text, function() ns.UI.Navigate.go(site, need, result.distance, result.hubName) end)
      end
    end
  end
  if not any then root:CreateButton(ns.L.MENU_NOTHING_NEARBY):SetEnabled(false) end
end

---@param root table
---@param ctx WSContext
local function addAllStations(root, ctx)
  local all = root:CreateButton(ns.L.MENU_ALL)
  for _, kind in ipairs(ns.Kinds.all()) do
    local rows = ns.Finder.list(kind.id, ctx)
    if #rows > 0 then
      local sub = all:CreateButton(kind.label)
      for _, row in ipairs(rows) do
        local site, distance = row.site, row.distance
        sub:CreateButton(("%s, %s"):format(site.name, ns.L.DISTANCE:format(distance)), function()
          ns.UI.Navigate.go(site, kind.id, distance, nil)
        end)
      end
    end
  end
end

---@param root table
function QuickMenu.build(root)
  root:CreateTitle(ns.L.ADDON)
  local ctx = ns.Finder.context()
  if not ctx then
    root:CreateButton(ns.L.MENU_POSITION_UNAVAILABLE):SetEnabled(false)
  else
    addProfessions(root, ctx)
  end
  root:CreateDivider()
  root:CreateButton(ns.L.MENU_FIND, function() ns.UI.Panel.openSearch() end)
  if ctx then addAllStations(root, ctx) end
  root:CreateButton(ns.L.MENU_CLEAR, function()
    ns.WaypointService.clear()
    ns.print(ns.L.WAYPOINT_CLEARED)
  end)
  if ns.UI.PinsMenu then
    root:CreateDivider()
    ns.UI.PinsMenu.build(root:CreateButton(ns.L.MENU_PINS), ctx)
  end
  root:CreateButton(ns.L.MENU_OPTIONS, function() ns.UI.Options.open() end)
end

---@param owner table? frame the menu belongs to; the cursor position is used when omitted
function QuickMenu.open(owner)
  MenuUtil.CreateContextMenu(owner or UIParent, function(_, root) QuickMenu.build(root) end)
end

---@param hits WSSearchHit[]
---@param owner table?
function QuickMenu.openResults(hits, owner)
  MenuUtil.CreateContextMenu(owner or UIParent, function(_, root)
    if #hits == 0 then
      root:CreateButton(ns.L.MENU_NO_RESULTS):SetEnabled(false)
      return
    end
    for _, hit in ipairs(hits) do
      local label = ns.UI.Navigate.label(hit.need, hit.site)
      local text = hit.distance and ("%s — %s, %s"):format(label, hit.site.name, ns.L.DISTANCE:format(hit.distance))
        or ("%s — %s"):format(label, hit.site.name)
      root:CreateButton(text, function() ns.UI.Navigate.go(hit.site, hit.need, hit.distance, nil) end)
    end
  end)
end
