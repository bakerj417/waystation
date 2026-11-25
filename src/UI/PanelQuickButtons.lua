local _, ns = ...

---The panel's quick buttons: one "nearest" button per need, under a header per profession.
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

---@param need WSNeed
---@param ctx WSContext
---@return WSPanelRowSpec?
local function buttonSpec(need, ctx)
  local L = ns.L
  local kind = ns.Kinds.get(need)
  if not kind then return nil end
  local icon = kind.icon ~= 0 and kind.icon or nil
  local result = ns.Finder.nearest(need, ctx)
  local site = result.site
  if not site then
    local template = result.reason == "none-allowed" and L.PANEL_NONE_ALLOWED or L.PANEL_NONE_KNOWN
    return { text = template:format(kind.label), icon = icon }
  end
  local where = result.sameInstance and L.DISTANCE:format(result.distance or 0) or L.OTHER_CONTINENT
  return {
    text = L.PANEL_QUICK:format(kind.label, where), icon = icon,
    onClick = function() ns.UI.Panel.navigate(site, need, result.distance, result.hubName) end,
  }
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
  local buttons = 0
  for _, group in ipairs(ns.Finder.groups(ctx.skillLines)) do
    if buttons >= PanelQuickButtons.MAX_BUTTONS then break end
    local title = ns.Kinds.professionName(group.skillLine) or tostring(group.skillLine)
    y = PanelRow.add(rows, y, { text = title, header = true })
    for _, need in ipairs(group.needs) do
      local spec = buttons < PanelQuickButtons.MAX_BUTTONS and buttonSpec(need, ctx)
      if spec then
        y = PanelRow.add(rows, y, spec)
        buttons = buttons + 1
      end
    end
  end
  return y
end
