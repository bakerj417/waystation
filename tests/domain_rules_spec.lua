local Domain = require("helpers.domain")

describe("ProfessionRules", function()
  local ns = Domain.load()
  local function available(need) return ns.StationIndex.hasAny(need) end
  local function needs(skillLines, learned, disabled)
    return ns.ProfessionRules.needsFor(skillLines, ns.Generated.requirements, learned, disabled, available)
  end

  it("gives Blacksmithing its stations, trainer and vendor", function()
    assert.are.same({ "anvil", "forge", "trainer:164", "vendor:164" }, needs({ 164 }))
  end)

  it("gives Mining forge, trainer and vendor", function()
    assert.are.same({ "forge", "trainer:186", "vendor:186" }, needs({ 186 }))
  end)

  it("gives a profession without stations its trainer and vendor", function()
    assert.are.same({ "trainer:165", "vendor:165" }, needs({ 165 }))
    assert.are.same({ "trainer:129" }, needs({ 129 }))
  end)

  it("still offers services for a skill line missing from the requirements table", function()
    assert.are.same({ "trainer:197" }, needs({ 197 }))
  end)

  it("adds learned kinds and drops disabled ones", function()
    assert.are.same({ "forge", "loom", "trainer:186" }, needs({ 186 }, { [186] = { loom = true } }, { ["vendor:186"] = true }))
  end)

  it("lists a shared station once, under the first profession", function()
    local groups = ns.ProfessionRules.groupsFor({ 164, 186 }, ns.Generated.requirements, nil, nil, available)
    assert.are.same({ "anvil", "forge", "trainer:164", "vendor:164" }, groups[1].needs)
    assert.are.same({ "trainer:186", "vendor:186" }, groups[2].needs)
    assert.is_true(ns.ProfessionRules.relevantSet({ 186 }, ns.Generated.requirements, nil, available)["vendor:186"])
  end)
end)

describe("FactionPolicy", function()
  local ns = Domain.load()
  local prefs = Domain.PREFS
  local function site(access, faction, confidence)
    return { access = access, faction = faction, confidence = confidence or "verified-focus" }
  end

  it("applies the access matrix", function()
    assert.is_true(ns.FactionPolicy.allows(site("friendly-town", "A"), "Alliance", prefs))
    assert.is_false(ns.FactionPolicy.allows(site("friendly-town", "H"), "Alliance", prefs))
    assert.is_true(ns.FactionPolicy.allows(site("friendly-town", "H"), "Alliance", { includeHostile = true }))
    assert.is_true(ns.FactionPolicy.allows(site("neutral-town", "N"), "Horde", prefs))
    assert.is_true(ns.FactionPolicy.allows(site("contested-outpost"), "Horde", prefs))
    assert.is_false(ns.FactionPolicy.allows(site("unknown"), "Horde", { includeContested = false }))
    assert.is_true(ns.FactionPolicy.allows(site("hostile-camp"), "Alliance", { includeContested = true }))
    assert.is_false(ns.FactionPolicy.allows(site("hostile-camp"), "Alliance", { includeContested = false }))
    assert.is_false(ns.FactionPolicy.allows(site("instance"), "Alliance", { includeHostile = true, includeContested = true }))
    assert.is_false(ns.FactionPolicy.allows(site("hostile-city"), "Alliance", prefs))
    assert.is_false(ns.FactionPolicy.allows(site("friendly-town", "A", "name-only"), "Alliance", prefs))
    assert.is_true(ns.FactionPolicy.allows(site("friendly-town", "A", "name-only"), "Alliance", { includeNameOnly = true }))
  end)

  it("warns about contested and hostile sites", function()
    assert.are.equal("contested", ns.FactionPolicy.warning(site("unknown"), "Alliance"))
    assert.are.equal("contested", ns.FactionPolicy.warning(site("hostile-camp"), "Horde"))
    assert.are.equal("hostile", ns.FactionPolicy.warning(site("friendly-town", "H"), "Alliance"))
    assert.are.equal("hostile", ns.FactionPolicy.warning(site("hostile-city"), "Horde"))
    assert.is_nil(ns.FactionPolicy.warning(site("neutral-town", "N"), "Alliance"))
  end)
end)
