local _, ns = ...

---@class WSLocale
ns.L = {
  ADDON = "Waystation",
  STATUS = "%s %s — build %s — health %s",
  HEALTH_OK = "OK",
  HEALTH_FAILED = "%d check(s) failed (%s)",
  DEBUG_ON = "debug log on",
  DEBUG_OFF = "debug log off",
  UNKNOWN_COMMAND = "unknown command or station '%s'. Try /ws, /ws find <text>, /ws anvil, /ws check.",

  DISTANCE = "%d yd",
  OTHER_CONTINENT = "other continent",
  WAYPOINT_SET = "%s — %s, %s (%s)",
  WAYPOINT_FAILED = "could not set a waypoint for %s — %s",
  WAYPOINT_CLEARED = "waypoint cleared",
  TRAVEL_TO_HUB = "On another continent — travel to %s.",
  WARNING_CONTESTED = "Heads up: that spot is contested or not confirmed safe.",
  WARNING_HOSTILE = "Heads up: that spot belongs to the other faction.",
  NO_POSITION = "your position is not available here (instance or restricted area).",
  REASON_NONE_KNOWN = "%s: no known location yet. Craft once next to one and Waystation will remember it (M5).",
  REASON_NONE_ALLOWED = "%s: none open to your faction with the current settings.",

  MENU_NEAREST = "%s — %s, %s",
  MENU_POSITION_UNAVAILABLE = "Position unavailable here",
  MENU_NONE_KNOWN = "%s — no known location yet",
  MENU_NONE_ALLOWED = "%s — none open to you",
  MENU_FIND = "Find…",
  MENU_ALL = "All stations",
  MENU_CLEAR = "Clear waypoint",
  MENU_PINS = "Pins",
  MENU_ONLY_RELEVANT = "Only relevant",
  MENU_NO_RESULTS = "No matches",
  FIND_PROMPT = "Find a station, trainer or vendor",
  FIND_RESULTS = "Results for '%s':",
  FIND_ROW = "  %d. %s — %s%s",
  SETTINGS_SOON = "settings panel arrives in a later version; use /ws commands for now.",

  TOOLTIP_HINT_LEFT = "Left-click: nearest stations",
  TOOLTIP_HINT_SHIFT = "Shift-click: self-check",
  TOOLTIP_PROFESSIONS = "Professions: %s",
  TOOLTIP_NO_PROFESSIONS = "No professions",
}
