local _, ns = ...

---Addon compartment entry named in the TOC (`AddonCompartmentFunc`); the one allowed global function.
---@param _ string addon name
---@param button string mouse button
function Waystation_OnCompartmentClick(_, button)
  ns.UI.MinimapButton.click(nil, button)
end
