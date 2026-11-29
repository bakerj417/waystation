local _, ns = ...
local L = ns.L

L.PINS_BUTTON_ON = "Pins: on"
L.PINS_BUTTON_OFF = "Pins: off"
L.PINS_BUTTON_MINE = "Mine"
L.PINS_BUTTON_ALL = "All"
L.PINS_TIP_POWER = "Turn all map pins on or off"
L.PINS_TIP_SCOPE = "Pins for my professions only, or for every profession"

L.MAP_SEARCH_PROMPT = "Search stations, trainers, vendors, towns"
L.MAP_SEARCH_KEYS = "Up/Down select  ·  Enter go  ·  Esc close"
L.MAP_SEARCH_UNFOCUSED = "Click here to type  ·  click the map button to close"
L.MAP_SEARCH_TIP = "Waystation: search stations, trainers and vendors"

L.OPT_PINS_SHOWN = "Show map pins"
L.OPT_PINS_SHOWN_TIP = "Show station, trainer and vendor pins on the world map."
L.OPT_PINS_MINE = "Only my professions"
L.OPT_PINS_MINE_TIP = "Pin only what your character's professions need."
L.OPT_PIN_SIZE = "Pin size"
L.OPT_PIN_ALPHA = "Pin opacity"
L.OPT_MAP_SEARCH = "World map search button"
L.OPT_MAP_SEARCH_TIP = "A small search button on the world map that opens a quick search over the map."
L.OPT_MAP_SEARCH_CORNER = "Search button corner"
L.OPT_MAP_SEARCH_CORNER_TIP = "Snap the search button to a corner. You can also drag it anywhere on the map."
L.MAP_SEARCH_DRAG = "Drag to move"
L.OPT_UNAVAILABLE = "The settings page is not available; use /ws pins and /ws panel."
L.MENU_NOTHING_NEARBY = "Nothing known for your professions yet"
L.MENU_OPTIONS = "Options…"

L.CORNER_TOPLEFT = "Top left"
L.CORNER_TOPRIGHT = "Top right"
L.CORNER_BOTTOMLEFT = "Bottom left"
L.CORNER_BOTTOMRIGHT = "Bottom right"

L.REPORT_TITLE = "Waystation: report a problem"
L.REPORT_HINT = "Press Ctrl+C to copy this link, then open it in your browser."
L.REPORT_WHERE = "map %s, instance %d, %.0f, %.0f"
L.REPORT_NO_POSITION = "no position available"
L.REPORT_NO_PROFESSIONS = "none"

L.OPT_MINIMAP = "Minimap button"
L.OPT_MINIMAP_TIP = "Show Waystation's minimap button (when a minimap-button library is loaded). Middle-click the button to hide it."
L.OPT_WAYPOINT = "Waypoint"
L.OPT_WAYPOINT_TOMTOM = "TomTom arrow (when installed)"
L.OPT_WAYPOINT_NATIVE = "Built-in map pin"
L.OPT_WAYPOINT_TIP = "How Waystation shows the way. TomTom is used only when it is installed; otherwise the game's own map pin and arrow."

L.RESULTS_PAGE = "Search results"
L.RESULTS_INTRO = "Choose what each result line shows, how and in what order. Right-click a style or colour to go back one."
L.RESULTS_PREVIEW_PANEL = "Preview: search panel"
L.RESULTS_PREVIEW_MAP = "Preview: world map search"
L.RESULTS_PARTS = "Line parts, in order"
L.RESULTS_UP = "Up"
L.RESULTS_DOWN = "Down"
L.RESULTS_RESET = "Reset order"
L.RESULTS_ADVANCED = "Advanced: write the line yourself"
L.RESULTS_TEMPLATE = "Your line"
L.RESULTS_TEMPLATE_RESET = "Start from parts"
---Two columns of sections; each row is { what to type, what it does }.
L.RESULTS_GUIDE = {
  {
    { title = "Parts", rows = {
      { "{distance}", "Yards away" }, { "{price}", "Vendor price" }, { "{name}", "Station or item" },
      { "{vendor}", "Vendor or NPC" }, { "{place}", "Where it is" },
    } },
    { title = "Styles", rows = {
      { "{vendor:initial}", "Neal A." }, { "{vendor:first}", "Neal" }, { "{place:full}", "Zone and spot" },
    } },
  },
  {
    { title = "Colours", rows = {
      { "{name:green}", "Colour one part" }, { "{price:ff8800}", "Any hex colour" },
      { "{red}text{/}", "Colour any text" },
      { "", "white, gold, grey, green, blue, purple, orange, red" },
    } },
    { title = "Tips", rows = {
      { "[ ({vendor})]", "Hidden if a part inside is empty" },
      { "... {distance}", "At the end: yards on the right" },
    } },
  },
}
L.PART_DISTANCE = "Distance"
L.PART_PRICE = "Price"
L.PART_NAME = "Name"
L.PART_VENDOR = "Vendor / NPC"
L.PART_PLACE = "Place"
L.STYLE_VENDOR_FULL = "Neal Allen"
L.STYLE_VENDOR_INITIAL = "Neal A."
L.STYLE_VENDOR_FIRST = "Neal"
L.STYLE_PLACE_ZONE = "Zone only"
L.STYLE_PLACE_FULL = "Zone and spot"
L.COLOR_DEFAULT = "Default"
L.COLOR_WHITE = "White"
L.COLOR_GOLD = "Gold"
L.COLOR_GREY = "Grey"
L.COLOR_GREEN = "Green"
L.COLOR_BLUE = "Blue"
L.COLOR_PURPLE = "Purple"
L.COLOR_ORANGE = "Orange"
L.COLOR_RED = "Red"
L.OPT_FONT = "Result font"
L.OPT_FONT_TIP = "Font for result lines in the panel and the world-map search. The quick menu always uses the game's menu font."
L.FONT_DEFAULT = "Game default"
L.FONT_FRIZ = "Friz Quadrata"
L.FONT_ARIAL = "Arial Narrow"
L.FONT_MORPHEUS = "Morpheus"
L.FONT_SKURRI = "Skurri"
L.OPT_TEXT_SIZE = "Result text size"
L.OPT_TEXT_SIZE_TIP = "Text size for result lines in the panel and the world-map search."
L.SIZE_SMALL = "Small"
L.SIZE_NORMAL = "Normal"
L.SIZE_LARGE = "Large"
