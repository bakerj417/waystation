# Prompt 07 — M5: Learning mode, camping hints, settings, self-check, attribution, polish

## Context (self-contained)
- Waystation is a Forever addon (interface 16001). M4 exists. New Forever zones (Mount Hyjal, Riverglades, Shen'dralas, Zephras Isle, Darkspear Islands, Dalaran in Alterac) have **no upstream station data**.
- Forever obfuscates object GUIDs, and no API enumerates world objects.
- Verified API: `C_TradeSkillUI.GetRecipeRequirements(recipeID)` returns `{name, met, type}`, where `type` is `Enum.RecipeRequirementType.SpellFocus` = 0, `Totem` = 1 or `Area` = 2.
- Camping (warcraft.wiki.gg):
  - Blueprint: Anvil (BS 140, item 273086) places an Anvil "with all the benefits of a Sharpening Wheel". Whether it satisfies "Requires Anvil" is **unverified**.
  - Master Forge (BS 300, blueprint item 273113) "is usable for recipes that require it".
  - Molten Foundry (Mining 300) is needed for Smelt Heavy Thorium.
  - All camp items need a Campfire nearby and share a 1-hour cooldown.
- SavedVariables schema: PLAN §6.5 (`learned`, `learnedRequirements`, `health`).
- Owner preferences: files of about 200 lines or fewer, LuaLS strict annotations, minimal settings.

## Files
```
src/Compat/TradeSkill.lua     currentRecipeIDs(limit) ; requirements(recipeID) → {name, met, type}[]  (verify event names TRADE_SKILL_SHOW / TRADE_SKILL_LIST_UPDATE / TRADE_SKILL_CLOSE exist in BIR forever Events.lua before use)
src/Services/Learning.lua     onTradeSkillUpdate(): for up to 5 recipes per kind with a SpellFocus requirement whose enUS name matches a registry kind (alias match) → record learnedRequirements[skillLine][focusId]=true; a SpellFocus name that matches no kind is kept as a learned kind (focusId = normalized enUS name), never dropped; if met==true → observe(kind, ctx, "requirement-met")
                              mark(kind) ; observe(kind, ctx, method) merges within 15 yd ; export() → JSON string ; fires WS_DATA_CHANGED
src/Domain/LearnedMerge.lua   pure merge logic (tested)
src/UI/ExportDialog.lua       read-only EditBox with JSON, auto-highlight, Ctrl+C hint
src/UI/Settings.lua           Settings.RegisterVerticalLayoutCategory(...) with checkboxes from PLAN §8.4 + About (version, data build, attribution lines from ATTRIBUTION.md summary)
src/Compat/SelfCheck.lua      (extend) required symbols present; HBD loaded; position readable outside instances; TomTom/AzNav detection; memory (UpdateAddOnMemoryUsage + GetAddOnMemoryUsage) < 250 KB; prints one line on login: "Waystation 1.0.0 OK (1.60.1.71037)" or "Waystation: 2 checks failed — /ws check"
src/UI/CampHint.lua           if Q6 confirmed: menu hint line when the player carries the camp item (C_Item.GetItemCount(id)) and nearest station > 300 yd
tools/etl/import_learned.py   data/learned/*.json → merged into normalized stations with confidence "learned"
```

## Verification tasks inside this milestone (record results in ENVIRONMENT.md › Open items)
1. **Q6**: place a camp Anvil next to a campfire, open Blacksmithing, select a recipe that requires an Anvil, and run `/dump C_TradeSkillUI.GetRecipeRequirements(<recipeID>)`. Record `met`. Repeat for Master Forge if available.
   - If `met == true`, enable CampHint and record the **placed item** ID (not the blueprint) by inspecting bags with `/dump C_Container.GetContainerItemInfo(bag, slot)`.
2. Confirm that `requirement-met` positions are within about 10 yd of the station, by standing at known Stormwind stations.

## Acceptance criteria
- Crafting once in a new-zone town records a learned station. Its pin appears after `WS_DATA_CHANGED`, and `/ws anvil` there uses it.
- `/ws mark anvil` and `/ws export` work, and `import_learned.py` round-trips the export into `normalized/stations.json`.
- The settings panel has 12 controls or fewer, and every control persists.
- The login line prints once per session.
- `ATTRIBUTION.md` is complete (every source, license and SHA), and About shows the summary.
- The full in-game QA checklist in PLAN §12 passes. Record the date and result in `QA.md`.

## Non-goals
Tooltip-scrape detection (stretch only), sharing learned data with other players (addon messages are restricted on Forever), localization.
