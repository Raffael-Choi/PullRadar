-- Startup scenarios, each in a fresh Lua state (SCENARIO is set by run.py):
--   learned      saved pulls from an earlier session are used
--   custombase   an own starting radius is kept
--   brokenpanel  a client whose options API differs: bars and commands still work
--   brokenminimap  the minimap button library fails: bars and commands still work
--   builtin      built-in starting data (Defaults.lua) is used until you learn your own
--   shipped      the built-in data that actually ships is plausible and used
--   version, devversion  the version check (a dev build sends and shows nothing)
local passed, failed = 0, 0
RESULTS = {}
local function check(cond, msg)
  if cond then passed = passed + 1 else failed = failed + 1; RESULTS[#RESULTS + 1] = "FAIL: " .. msg end
end
local origCreateFrame = CreateFrame
function CreateFrame(t, n, parent)
  local f = origCreateFrame(t, n, parent)
  if parent and not parent.child then parent.child = f end
  return f
end
for id, range in pairs({ [8149] = 5, [9606] = 10, [4559] = 15, [4388] = 20, [13289] = 25 }) do
  ITEM_EXISTS[id] = true; ITEM_RANGE[id] = range; ITEM_CACHED[id] = true
end

if SCENARIO == "learned" then
  PullRadarDB = { dbVersion = 1, baseRadius = 14, perLevel = 1, samples = {
    { ld = 0, lo = 5, hi = 10 }, { ld = 0, lo = 5, hi = 10 }, { ld = 2, lo = 10, hi = 15 },
  } }
elseif SCENARIO == "custombase" then
  PullRadarDB = { dbVersion = 1, baseRadius = 17 }
elseif SCENARIO == "brokenpanel" then
  Settings.RegisterVerticalLayoutCategory = function() error("this client's options work differently") end
  local realCreateFrame = CreateFrame
  function CreateFrame(kind, ...)
    if kind == "Slider" then error("this client builds sliders differently") end
    return realCreateFrame(kind, ...)
  end
end

function geterrorhandler() return function(problem) REPORTED = problem end end
if SCENARIO == "version" then TEST_VERSION = "1.2.0" elseif SCENARIO == "devversion" then TEST_VERSION = "1.2.0-dev" end
local ns = LoadAddon()
local shipped = ns.BUILTIN_SAMPLES
if SCENARIO == "builtin" then
  ns.BUILTIN_SAMPLES = {}
  for i = 1, 10 do ns.BUILTIN_SAMPLES[i] = { ld = 0, d = 9, lo = 5, hi = 10 } end
elseif SCENARIO ~= "shipped" then
  ns.BUILTIN_SAMPLES = {}  -- the other scenarios use their own numbers
end
if SCENARIO == "brokenminimap" then
  LibStub("LibDBIcon-1.0").Register = function() error("minimap library broken") end
end
FireEvent("ADDON_LOADED", "PullRadar")
FireEvent("PLAYER_LOGIN")
AddMob("nameplate1", { level = 30, distance = SCENARIO == "learned" and 12 or 22 })
FireEvent("NAME_PLATE_UNIT_ADDED", "nameplate1")
Tick(0.1)
local o = UNITS.nameplate1.plate.child
local fill = o.targetAlpha == 1 and o.targetFill or nil

if SCENARIO == "learned" then
  -- Fit the shared slope rather than forcing each level into a separate bucket.
  check(fill and math.abs(fill - ns.GetFill(12.5, ns.PredictRadius(0))) < 0.001 and ns.PredictRadius(0) < 12, "learned radius used, fill was " .. tostring(fill))
  SlashCmdList.PULLRADAR("status")
  local ok = false
  for _, line in ipairs(OUTPUT) do if line:find("Learned from 3 pulls") then ok = true end end
  check(ok, "status shows 3 learned pulls")
elseif SCENARIO == "custombase" then
  check(PullRadarDB.baseRadius == 17, "own starting value is kept")
  check(fill and math.abs(fill - (17 + 15 - 22.5) / 15) < 0.01, "bar uses own starting value, fill was " .. tostring(fill))
elseif SCENARIO == "brokenpanel" then
  check(fill and math.abs(fill - (14 + 15 - 22.5) / 15) < 0.01, "bars work without an options panel")
  SlashCmdList.PULLRADAR("")
  check(SETTINGS.opened == nil and OUTPUT[#OUTPUT]:find("/pr debug"), "/pr falls back to the command list")
  check(tostring(REPORTED):find("sliders differently"), "... and the error is reported")
  SlashCmdList.PULLRADAR("lead 20")
  check(PullRadarDB.leadDistance == 20, "commands still work")
elseif SCENARIO == "version" or SCENARIO == "devversion" then
  local function msg(text, sender) FireEvent("CHAT_MSG_ADDON", "PullRadar", text, "GUILD", sender) end
  local function notices() local n = 0 for _, line in ipairs(OUTPUT) do if line:find("newer version") then n = n + 1 end end return n end
  GROUP.guild, GROUP.party = true, true
  FireEvent("PLAYER_ENTERING_WORLD")
  if SCENARIO == "devversion" then
    check(#SENT == 0, "dev build sends nothing")
    msg("V:1.3.0", "Alice"); msg("V:1.3.0", "Bob")
    check(notices() == 0, "dev build shows no update notice")
  else
    check(#SENT == 2 and SENT[1][2] == "V:1.2.0" and SENT[1][3] == "PARTY" and SENT[2][3] == "GUILD", "announces its version to group and guild")
    FireEvent("GROUP_ROSTER_UPDATE")
    check(#SENT == 2, "sends at most once a minute per channel")
    msg("V:1.4.0", "Mallory"); msg("V:1.4.0", "Mallory")
    check(notices() == 0, "one player alone (even twice) is not enough")
    msg("V:9.0.0", "Eve"); msg("V:9.0.0", "Trent")
    check(notices() == 0, "implausible version jump is ignored")
    msg("hello", "Zed"); msg("V:1.3.0; /run x", "Zed"); msg("V:1.3.0", "Hero"); msg("V:1.3.0", "Hero-OtherRealm")
    check(notices() == 0, "junk and own messages are ignored")
    msg("V:1.1.0", "Old1"); msg("V:1.1.0", "Old2")
    check(notices() == 0, "older versions are ignored")
    FireEvent("CHAT_MSG_ADDON", "PullRadar", "V:1.3.0", "WHISPER", "Whisperer1")
    FireEvent("CHAT_MSG_ADDON", "PullRadar", "V:1.3.0", "WHISPER", "Whisperer2")
    check(notices() == 0 and #SENT == 2, "whispers neither count nor get an answer")
    msg("V:1.3.0", "Alice")
    check(notices() == 0, "one reporter: no notice yet")
    msg("V:1.3.0", "Bob-OtherRealm")
    check(notices() == 1 and OUTPUT[#OUTPUT]:find("1%.3%.0") and OUTPUT[#OUTPUT]:find("1%.2%.0"), "two players with 1.3.0: one notice")
    msg("V:1.3.0", "Carol"); msg("V:1.4.0", "Dave")
    check(notices() == 1, "the notice comes only once")
  end
elseif SCENARIO == "builtin" then
  -- 10 half-weight observations at 9 and the two-pull prior at 14.
  check(fill and math.abs(fill - ((5*9 + 2*14)/7 + 15 - 22.5) / 15) < 0.01, "built-in data used, fill was " .. tostring(fill))
  SlashCmdList.PULLRADAR("status")
  local ok = false
  for _, line in ipairs(OUTPUT) do if line:find("Also using 0 non%-pulls, 0 walk%-bys and 10 built%-in pulls") then ok = true end end
  check(ok, "status mentions the built-in pulls")
elseif SCENARIO == "shipped" then
  -- the built-in data in Defaults.lua: plausible, and used until you learn your own
  local plausible = #shipped > 0
  for _, s in ipairs(shipped) do
    if s.ld ~= math.floor(s.ld) or s.d < 3 or s.lo > s.d or s.d > s.hi or s.hi > 45 then plausible = false end
  end
  check(plausible, #shipped .. " built-in pulls, all plausible (whole levels, 3 yd or more, lo <= d <= hi)")
  check(ns.model.builtin == #shipped and ns.model.n == 0, "built-in pulls used, nothing of your own yet")
  local radius = ns.PredictRadius(0)
  check(radius >= 8 and radius <= 20, "starting radius at equal level is sensible: " .. radius)
  SlashCmdList.PULLRADAR("status")
  local ok = false
  for _, line in ipairs(OUTPUT) do if line:find("and " .. #shipped .. " built%-in pulls") then ok = true end end
  check(ok, "status mentions the shipped pulls")
elseif SCENARIO == "brokenminimap" then
  check(fill and math.abs(fill - (14 + 15 - 22.5) / 15) < 0.01, "bars work without a minimap button")
  SlashCmdList.PULLRADAR("minimap")
  check(PullRadarDB.minimap.hide == true, "/pr minimap still works without a button")
end

RESULTS[#RESULTS + 1] = string.format("%s: %d passed, %d failed", SCENARIO, passed, failed)
