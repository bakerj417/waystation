local addonName, ns = ...

ns.events.register("ADDON_LOADED", function(loaded)
  if loaded ~= addonName then return end
  WaystationDB = ns.SavedVariables.prepare(WaystationDB)
  ns.db = WaystationDB
  ns.debugEnabled = ns.db.profile.debug
  ns.Finder.init()
  ns.PlayerContext.listen(ns.events)
  ns.events.fire("WS_DB_READY", ns.db)
end)

ns.events.register("PLAYER_LOGIN", function()
  ns.Compat.SelfCheck.run()
  ns.UI.StatusLine.show()
  ns.UI.MinimapButton.register()
  ns.events.fire("WS_LOGIN")
end)
