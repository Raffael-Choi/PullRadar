-- English texts.
-- To translate: copy this file to Locales\<locale>.lua (e.g. deDE.lua), translate the
-- right-hand sides, wrap them in "if GetLocale() == 'deDE' then ... end" and add the
-- file to PullRadar.toc below this one. Missing keys fall back to English.

local _, ns = ...

local L = setmetatable({}, { __index = function(_, key) return key end })
ns.L = L

-- General
L.ON = "on"
L.OFF = "off"
L.YES = "yes"
L.NO = "no"
L.ACTIVE = "active"
L.NOT_AVAILABLE = "not available"
L.FINE_INACTIVE = "not available here (5-yard steps)"

-- Status
L.STATUS = "%s, %d ranges measurable, fine distance: %s, line-of-sight fade: %s, learn messages: %s."
L.NOTHING_LEARNED = "Nothing learned yet. Starting value: %s yd at equal level."
L.LEARNED_FROM = "Learned from %d pulls: %s yd at equal level, %s yd per level difference."
L.LEARNED_EXTRA = "Also using %d non-pulls, %d walk-bys and %d built-in pulls."
L.STEALTH_STATUS = "While stealthed: %d%% of the normal radius (from %d stealth pulls, used from %d on)."
L.LINK_STATUS = "Estimated assist radius of %s yd from %d nearby mobs."
L.LEARNED_PULL = "Learned a pull: mob %+d levels, %s yd away. Now %s yd at equal level (from %d pulls)."
L.LOOT_STATUS = "While looting, opening or gathering: %s yd extra (from %d looting pulls, used from %d on)."
L.LEARNED_LOOT = "Learned a pull while looting: mob %+d levels, %s yd away. While looting, bars now add %s yd (from %d looting pulls)."
L.LEARNED_STEALTH = "Learned a pull while stealthed: mob %+d levels, %s yd away. While stealthed, bars now use %d%% of the normal radius (from %d stealth pulls)."

-- Commands
L.HELP = {
  "/pr  - open the options",
  "/pr on | off  - show or hide the bars",
  "/pr minimap  - show or hide the minimap button",
  "/pr focus  - only show bars for your target and mouseover (on/off)",
  "/pr chain  - show how many others come along with a mob (on/off)",
  "/pr sound  - warning sound when a bar fills up (on/off)",
  "/pr flash  - screen flash when a bar fills up (on/off)",
  "/pr colors  - colors for color-blind players (on/off)",
  "/pr hud  - extra bar at a fixed place for the most dangerous mob (on/off)",
  "/pr move  - move the extra bar (on/off)",
  "/pr lead <yards>  - start filling this many yards before the radius (default 15)",
  "/pr size <number>  - bar size, e.g. 1.5 (default 1)",
  "/pr height <number>  - move the bar up or down (default 6)",
  "/pr los  - fade bars of mobs hidden behind walls or hills (on/off)",
  "/pr messages  - chat message for every learned pull (on/off)",
  "/pr base <yards>  - starting radius at equal level while little is learned (default 14)",
  "/pr export | import  - share what was learned (paste long exports into the import window)",
  "/pr forget  - forget everything learned",
  "/pr reset  - reset settings (keeps what was learned)",
  "/pr status  - show what PullRadar knows right now",
  "/pr debug  - debug window for your target (on/off)",
}
L.BARS_ON = "Bars on."
L.BARS_OFF = "Bars off."
L.MINIMAP_SHOWN = "Minimap button shown."
L.MINIMAP_HIDDEN = "Minimap button hidden. Bring it back with /pr minimap."
L.TOGGLED_FOCUS = "Only target and mouseover: %s"
L.TOGGLED_CHAIN = "Mobs that come along: %s"
L.TOGGLED_SOUND = "Warning sound: %s"
L.TOGGLED_FLASH = "Warning flash: %s"
L.TOGGLED_COLORS = "Color-blind colors: %s"
L.TOGGLED_HUD = "Extra bar: %s"
L.MOVE_ON = "Drag the extra bar to where you want it. Type /pr move again when you are done."
L.MOVE_OFF = "The extra bar stays where it is now."
L.MOVE_NOTHING = "Turn on the extra bar (/pr hud) first."
L.MOVE_HERE = "Drag to move"
L.TOGGLED_DEBUG = "Debug window: %s"
L.LEAD_SET = "The bar now starts filling %s yd before the radius."
L.LEAD_INVALID = "Please give a number from 5 to 40, e.g. /pr lead 15"
L.SIZE_SET = "Bar size: %s"
L.SIZE_INVALID = "Please give a number from 0.5 to 3, e.g. /pr size 1.5"
L.HEIGHT_SET = "Bar height: %s"
L.HEIGHT_INVALID = "Please give a number from -50 to 100, e.g. /pr height 10"
L.MESSAGES_SET = "Learn messages: %s"
L.BASE_SET = "Starting value: %s yd at equal level."
L.BASE_INVALID = "Please give a number from 5 to 45, e.g. /pr base 14"
L.FORGOT = "Forgot everything learned."
L.RESET_DONE = "Settings reset. What was learned is kept."
L.UPDATE_AVAILABLE = "A newer version of PullRadar is available (%s, you have %s). Update it via CurseForge."

-- Export and import
L.EXPORT_TITLE = "Your learned pulls. Press Ctrl+C to copy."
L.IMPORT_TITLE = "Paste a PullRadar export with Ctrl+V, then click Import."
L.IMPORT_BUTTON = "Import"
L.IMPORTED = "Imported %d pulls and %d non-pulls."
L.DUNGEON_PROFILE = "Dungeon profile"
L.DEBUG_MULTIPLE = "Several mobs entered combat together. Radius unchanged."
L.IMPORT_FULL = "Import would displace saved data. Nothing imported."
L.IMPORT_EXTRA = "Imported %d additional observations."
L.IMPORT_INVALID = "This is not a PullRadar export or the text is incomplete (PR1 / PR2)."
L.IMPORT_NOTHING_NEW = "Nothing new: you already have all of these pulls."
L.IMPORT_TOO_LONG = "That is too long for the chat box and may be cut off. Paste it into this window instead."

-- Line of sight
L.LOS_UNAVAILABLE = "This client has no setting for hidden nameplates, so the line-of-sight fade is not available."
L.LOS_COMBAT = "Can't change this during combat. Try again after the fight."
L.LOS_ON = "Line-of-sight fade on: mobs hidden behind walls or hills (seen from your camera) get a faded nameplate and bar."
L.LOS_OFF = "Line-of-sight fade off."
L.LOS_FAILED = "Could not change the setting."

-- Options panel
L.SECTION_DISPLAY = "Display"
L.SECTION_WARNINGS = "Warnings"
L.SECTION_WINDOWS = "Extra bar"
L.SECTION_LEARNING = "Learning"
L.TAB_OVERVIEW = "Overview"
L.TAB_BARS = "Bars"
L.SECTION_GENERAL = "General"
L.TILE_RADIUS = "yards at equal level"
L.TILE_PER_LEVEL = "yards per level"
L.TILE_PULLS = "pulls learned"
L.TILE_PASSES = "walk-bys"
L.CHART_TITLE = "Aggro radius by level difference"
L.CHART_NOTE = "Bright: from your own pulls"
L.RECENT_TITLE = "Last learned pulls"
L.RECENT_NONE = "Nothing yet. Let a few mobs notice you."
L.PREVIEW = "Preview"
L.OPT_TEST = "Try the warning"
L.OPT_TEST_BUTTON = "Test"
L.OPT_TEST_TIP = "Plays the sound and the flash once."
L.OPT_OPEN = "PullRadar options"
L.OPT_OPEN_BUTTON = "Open"
L.OPT_COMMANDS = "Slash commands"
L.OPT_COMMANDS_BUTTON = "Show"
L.OPT_COMMANDS_TIP = "Lists all commands in the chat window."
L.OPT_ENABLED = "Show bars"
L.OPT_ENABLED_TIP = "Show a bar above enemy nameplates that fills up as you approach their aggro radius."
L.OPT_FOCUS = "Only target and mouseover"
L.OPT_FOCUS_TIP = "Show bars only for your target and the mob under your mouse. Less clutter in busy areas; PullRadar still measures and learns from all mobs."
L.OPT_LINKS = "Show who comes along"
L.OPT_LINKS_TIP = "“+2” means two more enemies may join. A gold chain marks a dungeon group that has repeatedly entered combat together. Outdoors this includes patrols. Confirmed NPC pets count at any distance."
L.OPT_COLORS = "Color-blind colors"
L.OPT_COLORS_TIP = "Blue, white and orange instead of green, yellow and red."
L.OPT_LEAD = "Start filling"
L.OPT_LEAD_TIP = "How many yards before the aggro radius the bar starts to fill."
L.OPT_TEXTURE = "Texture"
L.OPT_TEXTURE_TIP = "The look of the fill. Textures from your other addons, such as Details, are in the list too."
L.OPT_BORDER = "Frame"
L.OPT_BORDER_TIP = "The frame around the bars."
L.BORDER_WOW = "WoW"
L.BORDER_THIN = "Thin"
L.BORDER_NONE = "None"
L.OPT_LENGTH = "Bar width"
L.OPT_LENGTH_TIP = "Width of the bars above nameplates, in pixels."
L.OPT_THICKNESS = "Bar thickness"
L.OPT_THICKNESS_TIP = "Thickness of the bars above nameplates, in pixels."
L.OPT_YARDS = "Show yards"
L.OPT_YARDS_TIP = "Next to the bar: how many yards are left until the mob attacks."
L.OPT_SIZE = "Bar size"
L.OPT_SIZE_TIP = "Scale of the bar."
L.OPT_HEIGHT = "Bar height"
L.OPT_HEIGHT_TIP = "Distance of the bar above the nameplate, in pixels."
L.OPT_LOS = "Fade hidden mobs"
L.OPT_LOS_TIP = "Uses WoW's own setting to fade nameplates (and bars) of mobs hidden behind walls or hills, seen from your camera. Addons can't know what a mob can really see, so this is an approximation."
L.OPT_MINIMAP = "Show minimap button"
L.OPT_MINIMAP_TIP = "Show the PullRadar button at the minimap. Left-click opens the options, right-click shows or hides the bars, drag to move it."
L.OPT_SOUND = "Warning sound"
L.OPT_SOUND_TIP = "Play a sound when a bar fills up, i.e. when you are about to pull. At most once every few seconds."
L.OPT_FLASH = "Screen flash"
L.OPT_FLASH_TIP = "Briefly flash the screen edges red when a bar fills up."
L.OPT_HUD = "Extra bar for the most dangerous mob"
L.OPT_HUD_TIP = "A larger bar at a fixed place on the screen for the mob that is closest to attacking, with its name and the yards left until the bar is full."
L.OPT_MOVE = "Move extra bar"
L.OPT_MOVE_BUTTON = "Move"
L.OPT_MOVE_TIP = "Drag it with the mouse; click again when you are done. Same as /pr move."
L.OPT_MESSAGES = "Chat message per learned pull"
L.OPT_MESSAGES_TIP = "Print a short chat line whenever PullRadar learns from a pull."
L.OPT_BASE = "Starting radius"
L.OPT_BASE_TIP = "Aggro radius at equal level used until enough pulls are learned."
L.OPT_EXPORT = "Export learned pulls"
L.OPT_EXPORT_BUTTON = "Export"
L.OPT_EXPORT_TIP = "Show everything learned as one line of text to copy and share."
L.OPT_IMPORT = "Import pulls"
L.OPT_IMPORT_BUTTON = "Import"
L.OPT_IMPORT_TIP = "Add pulls from someone else's export to yours."
L.OPT_FORGET = "Forget learned pulls"
L.OPT_FORGET_BUTTON = "Forget"
L.OPT_FORGET_TIP = "Delete everything PullRadar has learned and start over."
L.OPT_FORGET_CONFIRM = "Forget everything PullRadar has learned?"
L.OPT_RESET = "Reset settings"
L.OPT_RESET_BUTTON = "Reset"
L.OPT_RESET_TIP = "Reset all settings to their defaults. What was learned is kept."
L.OPT_DEBUG = "Debug window"
L.OPT_DEBUG_TIP = "Show what PullRadar measures and believes about your target, and why pulls were or were not learned. Useful for bug reports."
L.FORMAT_YARDS = "%d yd"
L.FORMAT_SCALE = "%.1fx"

-- Addon compartment (minimap addon menu)
L.COMPARTMENT_CLICK = "Click to open the options."

-- Minimap button tooltip
L.MINIMAP_LEFT = "Left-click: options"
L.MINIMAP_RIGHT = "Right-click: show or hide bars"
L.MINIMAP_DRAG = "Drag: move this button"

-- Debug window
L.DEBUG_TITLE = "debug"
L.DEBUG_YOU = "You: in combat %s, stealthed %s, fine distance %s"
L.DEBUG_MODEL = "Model: %s yd at equal level, %s yd/level (%d pulls, %d non-pulls, %d walk-bys, %d built-in)"
L.DEBUG_NO_TARGET = "Target: none (target a red mob to see details)"
L.DEBUG_TARGET = "Target: level %+d%s"
L.DEBUG_STEP = "Range step: %s-%s yd"
L.DEBUG_DISTANCE = "Distance: %s yd (%s-%s), %s"
L.DEBUG_FINE = "fine"
L.DEBUG_STEPS = "5-yard steps"
L.DEBUG_TIMED = "5-yard steps + timing"
L.DEBUG_TRACKING = "Candidates: %d, mob speed: %s yd/s, restarts: %d"
L.DEBUG_RADIUS = "Aggro radius: %s yd, bar full at %s yd, bar: %d%%"
L.DEBUG_RECENT = "Recent:"
L.DEBUG_IGNORED_COMBAT = "Pull not learned: you were already in combat"
L.DEBUG_IGNORED_STEALTH = "Pull not learned: you were stealthed"
L.DEBUG_IGNORED_ACTION = "Pull not learned: you attacked or cast %.1f s before"
L.DEBUG_IGNORED_UNMEASURED = "Pull not learned: mob was not measured just before"
L.DEBUG_IGNORED_FAR = "Pull not learned: mob was beyond the measurable range"
L.DEBUG_IGNORED_LEVEL = "Pull not learned: ?? level"
L.DEBUG_IGNORED_TARGET = "Pull not learned: mob went for someone else"
L.DEBUG_IGNORED_ACTED = "Pull not learned: you attacked or cast before it was clear the mob was after you"
L.DEBUG_IGNORED_ODD = "Pull not learned: implausible (closer than 3 yd, or the mob was running)"
L.DEBUG_IGNORED_SPAWN = "Pull not learned: nobody closed in just before (the mob may have just spawned or reset)"
L.DEBUG_IGNORED_OUTLIER = "Pull not learned: %s yd is far off (group aggro?)"
L.DEBUG_LEARNED_PULL = "Learned pull: mob %+d, %s yd"
L.DEBUG_LEARNED_NONPULL = "Learned non-pull: mob %+d stayed calm at %s yd, radius now %s yd"
L.DEBUG_LOOT = "Looting: %s, extra %s yd (%d looting pulls, used from %d on)"
L.DEBUG_STEALTH = "Stealth: %d%% of the radius (%d stealth pulls, used from %d on)"
L.DEBUG_LINKS = "Assist radius %s yd · %s"
L.DEBUG_BOUND = "linked"
L.DEBUG_PATROL = "Patrol +%d"
L.PACK_HISTORY = "Past pulls"
L.PACK_STATIC = "Fixed pack %d/100"
L.PACK_MOTION = "Shared movement"
L.PACK_CLUSTER = "Close group"
L.DEBUG_LEARNED_LOOT = "Learned looting pull: mob %+d, %s yd, extra now %s yd"
L.DEBUG_LEARNED_STEALTH = "Learned stealth pull: mob %+d, %s yd, now %d%% of the radius"
L.DEBUG_CAME = "Came along: %s, %s yd from the mob you pulled"
