-- PullRadar: shared namespace, saved settings and small helpers.
--
-- PullRadar shows a slim bar on enemy nameplates that fills from green to red as you
-- get closer to the mob's aggro radius. A full bar means you are inside the radius.
--
--   Log.lua       quiet pull log in the saved variables, for analysis
--   Defaults.lua  built-in pulls from real play, so new users start with a good radius
--   Range.lua     coarse distance from range items (5-yard steps)
--   Tracker.lua   fine distance: your own position and a particle filter per mob, or the
--                 timing of the 5-yard marks where your position is hidden (instances)
--   Learning.lua  aggro radius model that learns from pulls, non-pulls and walk-bys
--   Loot.lua      looting, opening and gathering: the extra distance mobs notice you from
--   Stealth.lua   stealth: the shorter distance mobs notice you from then
--   BarStyle.lua  how the bars look: texture, frame, glow
--   Bar.lua       the bar on the nameplate, warning sound and flash
--   Windows.lua   where the extra bar is, and moving it (/pr move)
--   Hud.lua       extra bar at a fixed place for the most dangerous mob (/pr hud)
--   Debug.lua     debug window (/pr debug)
--   Share.lua     export and import of learned pulls
--   UI.lua        building blocks of the windows: panels, switches, sliders, buttons
--   Options.lua   slash commands, addon compartment, entry in the game's options
--   OptionsWindow.lua  the options window (/pr)
--   Minimap.lua   minimap button (LibDBIcon)
--   Version.lua   tells you when a newer version is in use in your group or guild
--   Main.lua      events and the update loop

local addonName, ns = ...

ns.name = addonName
ns.TITLE = "|cff33d6a0Pull|rRadar"
ns.DB_VERSION = 1

ns.DEFAULTS = {
  enabled = true,
  learnMessages = true,  -- chat message whenever a pull was learned
  baseRadius = 14,       -- starting value: aggro radius at equal level, until enough is learned
  perLevel = 1,          -- starting value: yards more/less per level difference
  minRadius = 5,
  maxRadius = 45,
  leadDistance = 15,     -- the bar starts filling this many yards before the aggro radius
  barTexture = "Blizzard", -- texture of the fill (BarStyle.lua)
  barBorder = "wow",     -- frame around the bars: wow, thin or none
  barLength = 90,        -- size of the bars above nameplates, in pixels
  barThickness = 10,
  showYards = false,     -- yards left until a mob attacks, next to its bar
  scale = 1,
  offsetY = 6,           -- bar height above the nameplate
  focusOnly = false,     -- only show bars for your target and mouseover
  colorblind = false,    -- blue, white and orange instead of green, yellow and red
  warnSound = false,     -- play a sound when a bar fills up
  warnFlash = false,     -- flash the screen edges when a bar fills up
  hud = false,           -- extra bar at a fixed place for the most dangerous mob
  hudScale = 1,
  debug = false,         -- show the debug window
}

-- Since Midnight some values can be "secret"; addons must not compute with those.
local issecretvalue = issecretvalue or function() return false end
ns.issecretvalue = issecretvalue

function ns.Print(msg)
  print(ns.TITLE .. ": " .. msg)
end

-- Recent events for the debug window (newest first), e.g. why a pull was not learned.
ns.debugEvents = {}
local MAX_DEBUG_EVENTS = 6
function ns.DebugEvent(text)
  local stamp = date and date("%H:%M:%S") or ""
  table.insert(ns.debugEvents, 1, stamp .. "  " .. text)
  while #ns.debugEvents > MAX_DEBUG_EVENTS do
    table.remove(ns.debugEvents)
  end
end

function ns.Num(x)
  return string.format("%.1f", x)
end

function ns.Clamp(x, low, high)
  if x < low then
    return low
  elseif x > high then
    return high
  end
  return x
end

-- Normally distributed random number (Box-Muller).
function ns.Noise(sigma)
  local u = math.random()
  if u < 1e-9 then
    u = 1e-9
  end
  return sigma * math.sqrt(-2 * math.log(u)) * math.cos(2 * math.pi * math.random())
end

-- Returns the value, or nil if it is secret.
function ns.Plain(value)
  if issecretvalue(value) then
    return nil
  end
  return value
end

-- true/false, or nil if the value is secret.
function ns.Flag(value)
  if issecretvalue(value) then
    return nil
  end
  return value and true or false
end

function ns.LoadSettings()
  PullRadarDB = PullRadarDB or {}
  local saved = PullRadarDB
  saved.dbVersion = ns.DB_VERSION
  saved.barWidth, saved.barHeight = nil, nil -- (until 1.0.1)
  for key, value in pairs(ns.DEFAULTS) do
    if saved[key] == nil then
      saved[key] = value
    end
  end
  saved.samples = saved.samples or {}  -- learned pulls: { ld, d, lo, hi }
  saved.safe = saved.safe or {}        -- learned non-pulls: { ld, d } = no pull at distance d
  saved.passes = saved.passes or {}    -- learned walk-bys: { ld, d } = a mob let you pass at distance d
  saved.loot = saved.loot or {}        -- pulls while looting, opening or gathering: { ld, d, lo, hi }
  saved.stealth = saved.stealth or {}  -- pulls while stealthed: { ld, d, lo, hi }
  saved.windows = saved.windows or {}  -- where you moved the extra bar and the options: [name] = { x, y }
  saved.log = saved.log or {}          -- pull log for analysis (Log.lua)
  saved.minimap = saved.minimap or { hide = false }  -- LibDBIcon keeps position and visibility here
  ns.db = saved
end

function ns.ResetSettings()
  for key, value in pairs(ns.DEFAULTS) do
    ns.db[key] = value
  end
end
