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
--   Learning.lua  aggro radius model that learns from pulls and non-pulls
--   Loot.lua      looting, opening and gathering: the extra distance mobs notice you from
--   Bar.lua       the bar on the nameplate, warning sound and flash
--   Debug.lua     debug window (/pr debug)
--   Share.lua     export and import of learned pulls
--   Options.lua   options panel, slash commands, addon compartment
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
  barWidth = 64,         -- bar size in pixels
  barHeight = 5,
  scale = 1,
  offsetY = 6,           -- bar height above the nameplate
  focusOnly = false,     -- only show bars for your target and mouseover
  warnSound = false,     -- play a sound when a bar fills up
  warnFlash = false,     -- flash the screen edges when a bar fills up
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
  for key, value in pairs(ns.DEFAULTS) do
    if saved[key] == nil then
      saved[key] = value
    end
  end
  saved.samples = saved.samples or {}  -- learned pulls: { ld, d, lo, hi }
  saved.safe = saved.safe or {}        -- learned non-pulls: { ld, d } = no pull at distance d
  saved.loot = saved.loot or {}        -- pulls while looting, opening or gathering: { ld, d, lo, hi }
  saved.log = saved.log or {}          -- pull log for analysis (Log.lua)
  saved.minimap = saved.minimap or { hide = false }  -- LibDBIcon keeps position and visibility here
  ns.db = saved
end

function ns.ResetSettings()
  for key, value in pairs(ns.DEFAULTS) do
    ns.db[key] = value
  end
end
