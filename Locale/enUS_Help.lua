local _, ns = ...
local L = ns.L

L.HELP_TITLE = "Waystation — %s"
L.HELP_PAGE = "Page %d of %d"
L.HELP_BACK = "Back"
L.HELP_NEXT = "Next"

L.HELP_PAGES = {
  {
    title = "Getting started",
    rows = {
      { key = "1. Click", text = "Click the Waystation button by your minimap. You'll see the closest anvil, trainer and supplies for each of your professions." },
      { key = "2. Pick one", text = "Click a line to get a waypoint arrow. Follow it." },
      { key = "Search", text = "Right-click the button to type what you need, like \"tanning rack\" or \"apple\"." },
      { key = "World map", text = "Open your map and click the small search button in its corner to search right on the map." },
      { key = "Clear", text = "Done? Type /ws clear to remove the arrow." },
    },
  },
  {
    title = "Searching",
    rows = {
      { key = "anvil", text = "The closest anvil (or forge, loom, alchemy lab...)." },
      { key = "leatherworking trainer", text = "The closest trainer for a profession. \"supplies\" finds its vendor." },
      { key = "org forge", text = "Add a town to search there: Orgrimmar's forge." },
      { key = "hammer", text = "Tools like a Blacksmith Hammer, Mining Pick or Skinning Knife: the closest vendor selling one." },
      { key = "apple", text = "Recipe reagents vendors sell, like Shiny Red Apples or Refreshing Spring Water." },
      { key = "Any word", text = "Any part of a name works: \"water\" finds Refreshing Spring Water." },
    },
  },
  {
    title = "Commands",
    rows = {
      { key = "/ws", text = "Open the quick menu of nearest places." },
      { key = "/ws panel", text = "Open the search panel." },
      { key = "/ws find <text>", text = "Search from chat, e.g. /ws find tanning rack." },
      { key = "/ws anvil", text = "Go straight to the nearest anvil (any station name works)." },
      { key = "/ws pins on / off", text = "Show or hide the map pins." },
      { key = "/ws clear", text = "Remove the waypoint arrow." },
      { key = "/ws options", text = "Open the settings page." },
      { key = "/ws minimap", text = "Show the minimap button again after hiding it." },
      { key = "/ws report", text = "Get a link to report a problem, with your details filled in." },
      { key = "/ws help", text = "Open these help pages." },
    },
  },
  {
    title = "Mouse and buttons",
    rows = {
      { key = "Minimap: click", text = "Nearest places for your professions." },
      { key = "Right-click", text = "Search panel with quick buttons." },
      { key = "Shift-click", text = "Health check (are all game features working?)." },
      { key = "Middle-click", text = "Hide the minimap button (/ws minimap brings it back)." },
      { key = "Map search button", text = "Click to search the map. Drag it anywhere so it doesn't cover anything." },
      { key = "Pins: on / Mine", text = "Buttons in the panel and map search: turn pins off, or show only your professions or everything." },
    },
  },
}
