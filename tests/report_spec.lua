local Domain = require("helpers.domain")
local FakeWow = require("helpers.fake_wow")

describe("ReportLink", function()
  local ns = Domain.load()

  it("percent-encodes everything but unreserved characters", function()
    assert.are.equal("a%20b%2C%20c%26d%3D1.0_~-", ns.ReportLink.encode("a b, c&d=1.0_~-"))
  end)

  it("prefills the bug form fields by id", function()
    local url = ns.ReportLink.build({
      version = "v1.0.0", build = "1.60.1.71139", health = "OK", professions = "Mining, Engineering",
      where = "map 1453, instance 0, -8420, 620",
    })
    assert.are.equal("https://github.com/bakerj417/waystation/issues/new?template=bug.yml"
      .. "&addon-version=v1.0.0&game-build=1.60.1.71139&health=OK&professions=Mining%2C%20Engineering"
      .. "&location=map%201453%2C%20instance%200%2C%20-8420%2C%20620", url)
  end)
end)

describe("/ws report", function()
  it("shows the prefilled issue link selected in a copy box, with no character names", function()
    local state = FakeWow.install()
    local ns = FakeWow.loadAddon()
    FakeWow.fire(state, "ADDON_LOADED", "Waystation")
    FakeWow.fire(state, "PLAYER_LOGIN")
    _G.SlashCmdList.WAYSTATION("report")
    local Dialog = ns.UI.CopyDialog
    assert.is_true(Dialog.frame:IsShown())
    assert.is_true(Dialog.box:HasFocus())
    local url = Dialog.box:GetText()
    assert.is_truthy(url:find("template=bug.yml", 1, true))
    assert.is_truthy(url:find("professions=Mining%2C%20Engineering", 1, true))
    assert.is_truthy(url:find("health=OK", 1, true))
    assert.is_nil(url:find("realm", 1, true))
    Dialog.box.scripts.OnTextChanged(Dialog.box, true)
    assert.are.equal(url, Dialog.box:GetText())
    Dialog.box.scripts.OnEscapePressed(Dialog.box)
    assert.is_false(Dialog.frame:IsShown())
  end)
end)
