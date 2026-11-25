local _, ns = ...

---Addon compartment entry named in the TOC (`AddonCompartmentFunc`); the one allowed global function.
function Waystation_OnCompartmentClick()
  ns.UI.StatusLine.show()
end
