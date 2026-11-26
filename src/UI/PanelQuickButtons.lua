local _, ns = ...

---The panel's quick buttons: one "nearest" button per need that has a reachable place, under a
---header per profession. Needs with nowhere to go are left out.
---@class WSPanelQuickButtons
local PanelQuickButtons = {}
ns.UI.PanelQuickButtons = PanelQuickButtons

PanelQuickButtons.MAX_BUTTONS = 12

---@type WSPanelRowList?
PanelQuickButtons.rows = nil

---@param parent table the panel frame
---@param inset number
---@param width number
function PanelQuickButtons.attach(parent, inset, width)
  PanelQuickButtons.rows = ns.UI.PanelRow.newList(parent, inset, width)
end

---@param y number distance of the first row below the panel's top edge
---@param ctx WSContext?
---@return number nextY
function PanelQuickButtons.render(y, ctx)
  local rows = PanelQuickButtons.rows
  if not rows then return y end
  local PanelRow = ns.UI.PanelRow
  PanelRow.reset(rows)
  if not ctx then return PanelRow.add(rows, y, { text = ns.L.MENU_POSITION_UNAVAILABLE }) end
  local L, buttons = ns.L, 0
  for _, group in ipairs(ns.Finder.groups(ctx.skillLines)) do
    local available = ns.UI.QuickMenu.availableRows(group, ctx)
    if buttons >= PanelQuickButtons.MAX_BUTTONS then break end
    if #available > 0 then
      local title = ns.Kinds.professionName(group.skillLine) or tostring(group.skillLine)
      y = PanelRow.add(rows, y, { text = title, header = true })
    end
    for _, row in ipairs(available) do
      if buttons >= PanelQuickButtons.MAX_BUTTONS then break end
      local result, need, kind = row.result, row.need, ns.Kinds.get(row.need)
      local site = result.site --[[@as WSSite]]
      local where = result.sameInstance and L.DISTANCE:format(result.distance or 0) or L.OTHER_CONTINENT
      y = PanelRow.add(rows, y, {
        text = L.PANEL_QUICK:format(row.label, where), icon = kind and kind.icon ~= 0 and kind.icon or nil,
        onClick = function() ns.UI.Panel.navigate(site, need, result.distance, result.hubName) end,
      })
      buttons = buttons + 1
    end
  end
  if buttons == 0 then y = PanelRow.add(rows, y, { text = L.MENU_NOTHING_NEARBY }) end
  return y
end
