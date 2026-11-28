local FakeWow = require("helpers.fake_wow")

---Installs fake LibDataBroker and LibDBIcon so the minimap button registers.
---@return table icon fake LibDBIcon recording shown state
local function fakeIconLibraries()
  local ldb = _G.LibStub:NewLibrary("LibDataBroker-1.1", 999)
  ldb.objects = {}
  function ldb:NewDataObject(name, object) self.objects[name] = object return object end
  local icon = _G.LibStub:NewLibrary("LibDBIcon-1.0", 999)
  icon.registered, icon.shown = {}, {}
  function icon:Register(name, object, db)
    self.registered[name], self.shown[name] = object, not db.hide
  end
  function icon:IsRegistered(name) return self.registered[name] ~= nil end
  function icon:Show(name) self.shown[name] = true end
  function icon:Hide(name) self.shown[name] = false end
  return icon
end

describe("the minimap button", function()
  it("hides on middle-click and comes back with /ws minimap or the setting", function()
    local state = FakeWow.install()
    local icon = fakeIconLibraries()
    local ns = FakeWow.loadAddon()
    FakeWow.fire(state, "ADDON_LOADED", "Waystation")
    FakeWow.fire(state, "PLAYER_LOGIN")
    local launcher = icon.registered.Waystation
    assert.is_true(icon.shown.Waystation)
    launcher.OnClick({}, "MiddleButton")
    assert.is_false(icon.shown.Waystation)
    assert.is_true(_G.WaystationDB.profile.minimap.hide)
    assert.is_truthy(state.printed[#state.printed]:find("/ws minimap", 1, true))
    _G.SlashCmdList.WAYSTATION("minimap")
    assert.is_true(icon.shown.Waystation)
    _G.Waystation_OnCompartmentClick("Waystation", "MiddleButton")
    assert.is_true(icon.shown.Waystation)
    for _, c in ipairs(state.settings.controls) do
      if c.setting.variable == "Waystation_MinimapButton" then c.setting.set(false) end
    end
    assert.is_false(icon.shown.Waystation)
    assert.is_false(ns.UI.MinimapButton.isShown())
  end)
end)
