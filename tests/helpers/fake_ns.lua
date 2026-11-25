local FakeNs = {}

---Returns a fresh namespace table shaped like the one WoW passes to every addon file.
---@return table
function FakeNs.new()
  return { name = "Waystation", Compat = {}, UI = {}, Generated = {}, L = {} }
end

---Loads an addon file the way the client does: as a chunk called with (addonName, ns).
---@param path string
---@param ns table
---@return table ns
function FakeNs.load(path, ns)
  local chunk = assert(loadfile(path))
  chunk("Waystation", ns)
  return ns
end

return FakeNs
