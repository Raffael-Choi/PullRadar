-- Main scenarios: bars, filters, colors, commands, options panel, learning and fine distance.
local passed, failed = 0, 0
RESULTS = {}
local function check(cond, msg)
  if cond then
    passed = passed + 1
  else
    failed = failed + 1
    RESULTS[#RESULTS + 1] = "FAIL: " .. msg
  end
end
math.randomseed(TEST_SEED or 7)

local origCreateFrame = CreateFrame
function CreateFrame(t, n, parent)
  local f = origCreateFrame(t, n, parent)
  if parent and not parent.child then parent.child = f end
  return f
end
local function overlay(token) return UNITS[token].plate.child end
-- Should the bar be visible? (target of the fade)
local function shown(token) local o = overlay(token); return o ~= nil and o.targetAlpha == 1 end
-- Target fill, only when the bar should be visible
local function fill(token) local o = overlay(token); if o and o.targetAlpha == 1 then return o.targetFill end end
local function near(a, b, tol) return a ~= nil and math.abs(a - b) < (tol or 0.02) end
local function f(token) return tostring(fill(token)) end
local function slash(msg) SlashCmdList.PULLRADAR(msg) end
local function lastOutput() return OUTPUT[#OUTPUT] or "" end
local function samples() return #PullRadarDB.samples end
local function add(token, data) AddMob(token, data); FireEvent("NAME_PLATE_UNIT_ADDED", token) end
local function settle(n) for _ = 1, (n or 15) do Tick(0.1) end end
local function outputHas(pattern) for _, line in ipairs(OUTPUT) do if line:find(pattern) then return true end end return false end

for id, range in pairs({ [8149] = 5, [9606] = 10, [4559] = 15, [4388] = 20, [13289] = 25,
                         [835] = 30, [1399] = 35, [4945] = 40 }) do
  ITEM_EXISTS[id] = true
  ITEM_RANGE[id] = range
end
ITEM_RANGE[1191] = 20

---------------------------------------------------------------------------
-- Loading
---------------------------------------------------------------------------
local ns = LoadAddon()
ns.BUILTIN_SAMPLES = {}  -- these tests use their own numbers; the shipped data: test_startup "shipped"
FireEvent("ADDON_LOADED", "SomeOtherAddon")
check(PullRadarDB == nil, "foreign ADDON_LOADED changes nothing")
FireEvent("ADDON_LOADED", "PullRadar")
check(PullRadarDB and PullRadarDB.dbVersion == 2 and PullRadarDB.baseRadius == 14, "settings created with defaults")
check(PullRadarDB.leadDistance == 15 and PullRadarDB.offsetY == 6 and type(PullRadarDB.samples) == "table", "all defaults present")

-- Stealthed while testing the display: standing next to calm mobs would otherwise (correctly)
-- teach non-pulls and shift the expected numbers. Stealth does not change the bars.
PLAYER.stealthed = true
AddMob("nameplate1", { level = 30, distance = 8 })
FireEvent("PLAYER_LOGIN")
check(ITEM_REQUESTED[8149] and not ITEM_REQUESTED[1191], "only existing items are requested")
Tick(0.1)
check(not shown("nameplate1"), "no range items yet: no bar")
local o1 = overlay("nameplate1")
check(o1.text == nil, "no text on the nameplate")
check(o1.bar.texture and o1.bar.max == 1, "bar set up (texture, 0 to 1)")

ServerDeliversItems()
Tick(1.0)
settle(3)
check(shown("nameplate1") and near(fill("nameplate1"), 1), "8 yd at 14 yd radius: bar full, was " .. f("nameplate1"))
check(o1:IsShown() and o1.fadeAlpha > 0.9, "bar faded in")
check(o1.glow:IsShown() and not o1.spark:IsShown(), "full bar: glow on, no spark")

---------------------------------------------------------------------------
-- Bars and filters (no position: 5-yard steps)
---------------------------------------------------------------------------
add("nameplate2", { level = 25, distance = 22 })                     -- 9 yd, 20-25 away
add("nameplate3", { level = 35, distance = 22 })                     -- 19 yd, 20-25 away
add("nameplate4", { level = 30, distance = 10, reaction = 4 })
add("nameplate5", { level = 30, distance = 10, isPlayer = true })
add("nameplate6", { level = 30, distance = 10, combat = true })
add("nameplate7", { level = -1, distance = 50 })                     -- ??: 24 yd
add("nameplate8", { level = SECRET, distance = 10 })
add("nameplate9", { level = 30, distance = 10, secretRange = true })
add("nameplate10", { level = 1, distance = 3 })                      -- minimum 5 yd
add("nameplate11", { level = 70, distance = 41 })                    -- maximum 45 yd
add("nameplate12", { level = 30, distance = 10, controlled = true })
add("nameplate13", { level = 30, distance = 10, combat = SECRET })
add("nameplate14", { level = 30, distance = 10, dead = true })
add("nameplate15", { level = 30, distance = 33 })                    -- far: 30-35
settle(5)

check(near(fill("nameplate2"), 0.1), "5 levels below, 22 yd: 10 %, was " .. f("nameplate2"))
check(near(fill("nameplate3"), 0.767), "5 levels above, 22 yd: 77 %, was " .. f("nameplate3"))
check(overlay("nameplate3").spark:IsShown() and not overlay("nameplate3").glow:IsShown(), "partly filled: spark, no glow")
check(not shown("nameplate4"), "neutral mob: no bar")
check(not shown("nameplate5"), "player: no bar")
check(not shown("nameplate6"), "mob already in combat: no bar")
check(not shown("nameplate7"), "?? mob 50 yd away: bar empty, hidden")
check(not shown("nameplate8"), "secret level: no bar")
check(not shown("nameplate9"), "secret range: no bar")
check(near(fill("nameplate10"), 1), "minimum radius 5 yd, 3 yd away: full")
check(not shown("nameplate11"), "beyond the last range item: no false full bar")
check(not shown("nameplate12"), "player pet: no bar")
check(not shown("nameplate13"), "secret combat state: no bar")
check(not shown("nameplate14"), "dead mob: no bar")
check(not shown("nameplate15") and not overlay("nameplate15"):IsShown(), "far mob (30-35 yd): no bar")

UNITS.nameplate2.combat = true
Tick(0.1)
check(not shown("nameplate2") and overlay("nameplate2"):IsShown(), "entering combat: fading out")
settle(10)
check(not overlay("nameplate2"):IsShown(), "faded out completely")
UNITS.nameplate2.combat = false
settle(3)
check(shown("nameplate2") and overlay("nameplate2"):IsShown(), "out of combat again: bar back")

add("glide", { level = 30, distance = 27 })
settle(2)
local startValue = overlay("glide").bar:GetValue()
UNITS.glide.distance = 18
Tick(0.1)
local midValue = overlay("glide").bar:GetValue()
UNITS.glide.distance = 8
Tick(0.1)
check(overlay("glide").glow:IsShown() and overlay("glide").bar:GetValue() == 1, "full immediately, same tick as glow")
check(near(startValue, 0.1) and midValue > startValue and midValue < 1 and near(overlay("glide").bar:GetValue(), 1),
  "bar glides: " .. tostring(startValue) .. " -> " .. tostring(midValue) .. " -> " .. tostring(overlay("glide").bar:GetValue()))
FireEvent("NAME_PLATE_UNIT_REMOVED", "glide")

---------------------------------------------------------------------------
-- Slash commands
---------------------------------------------------------------------------
slash("lead 30")
add("lead", { level = 30, distance = 22 })
settle(2)
check(near(fill("lead"), (14 + 30 - 22.5) / 30), "/pr lead 30, was " .. f("lead"))
slash("lead 99")
check(PullRadarDB.leadDistance == 30 and lastOutput():find("5 to 40"), "invalid lead rejected")
slash("lead 15")
FireEvent("NAME_PLATE_UNIT_REMOVED", "lead")
slash("size 1,5")
check(overlay("nameplate1").scale == 1.5, "/pr size 1,5")
slash("height 10")
local p = overlay("nameplate1").points[1]
check(p[1] == "BOTTOM" and p[3] == "TOP" and p[5] == 10, "/pr height 10")
slash("base abc")
check(lastOutput():find("5 to 45"), "invalid base rejected")
slash("off")
settle(10)
check(not overlay("nameplate1"):IsShown(), "/pr off hides the bars")
slash("on")
settle(3)
check(shown("nameplate1"), "/pr on shows them again")
slash("help")
check(outputHas("/pr lead <yards>"), "/pr help lists the commands")
slash("whatever")
check(lastOutput():find("/pr debug") and outputHas("/pr status"), "unknown command shows the help")
PLAYER.dead = true
Tick(0.1)
check(not shown("nameplate1"), "player dead: no bar")
PLAYER.dead = false
FireEvent("NAME_PLATE_UNIT_REMOVED", "nameplate1")
Tick(0.1)
check(not overlay("nameplate1"):IsShown(), "removed nameplate stays hidden")
check(samples() == 0, "nothing learned so far")

---------------------------------------------------------------------------
-- Colors, fading with the nameplate, line of sight
---------------------------------------------------------------------------
settle(10)
local function barColor(token) return overlay(token).bar.barColor end
local c2, c3, c10 = barColor("nameplate2"), barColor("nameplate3"), barColor("nameplate10")
check(c2 and c2[2] > c2[1] and c2[2] > 0.8, string.format("10 %% filled: green (%.2f %.2f %.2f)", c2[1], c2[2], c2[3]))
check(c3 and c3[1] == 1 and c3[2] > 0.35 and c3[2] < 0.6, string.format("77 %% filled: orange (%.2f %.2f %.2f)", c3[1], c3[2], c3[3]))
check(c10 and c10[1] == 1 and c10[2] < 0.25, string.format("full: red (%.2f %.2f %.2f)", c10[1], c10[2], c10[3]))
local glowColor = overlay("nameplate10").glow.border.LEFT.vertexColor
check(glowColor and glowColor[1] == 1 and glowColor[2] < 0.25, "glow red when full")

local plate3 = UNITS.nameplate3.plate
plate3.UnitFrame = { GetAlpha = function() return 0.4 end }
settle(2)
check(overlay("nameplate3").fadeAlpha > 0.9 and overlay("nameplate3"):GetAlpha() < 0.45, "hidden mob: bar fades with its nameplate, alpha " .. overlay("nameplate3"):GetAlpha())
plate3.UnitFrame = { GetAlpha = function() return SECRET end }
settle(2)
check(overlay("nameplate3"):GetAlpha() > 0.9, "secret nameplate alpha: bar stays visible")
plate3.UnitFrame = nil
settle(2)
check(overlay("nameplate3"):GetAlpha() > 0.9, "visible again")

slash("status")
check(outputHas("line%-of%-sight fade: off"), "status shows line-of-sight fade off")
slash("los")
check(CVARS.nameplateOccludedAlphaMult == "0.4" and PullRadarDB.losPrevious == "1", "/pr los turns the fade on")
check(lastOutput():find("Line%-of%-sight fade on"), "message: " .. lastOutput())
PLAYER.combat = true
slash("los")
check(CVARS.nameplateOccludedAlphaMult == "0.4" and lastOutput():find("during combat"), "no change during combat")
PLAYER.combat = false
slash("los")
check(CVARS.nameplateOccludedAlphaMult == "1" and PullRadarDB.losPrevious == nil, "/pr los again restores the old value")
CVARS.nameplateOccludedAlphaMult = nil
slash("los")
check(lastOutput():find("not available"), "client without the setting: clear message")
CVARS.nameplateOccludedAlphaMult = "1"

---------------------------------------------------------------------------
-- Options panel, addon compartment
---------------------------------------------------------------------------
check(SETTINGS.registered[1] and SETTINGS.registered[1].name == "PullRadar", "entry in the game's options")
check(#SETTINGS.initializers == 1 and SETTINGS.initializers[1].kind == "button", "... with a button")
SETTINGS.initializers[1].onClick()
check(ns.optionsWindow and ns.optionsWindow:IsShown(), "... that opens the options window")
slash("")
check(not ns.optionsWindow:IsShown(), "/pr closes it again")
slash("")
check(ns.optionsWindow:IsShown(), "... and opens it")
local C = ns.optionControls
local function click(control) control.scripts.OnClick(control) end
for _, key in ipairs({ "enabled", "leadDistance", "scale", "offsetY", "los", "minimap", "learnMessages", "baseRadius",
                       "hudScale", "move", "test", "export", "import", "forget", "commands", "reset" }) do
  check(C[key] ~= nil, "option exists: " .. key)
end
-- the sliders allow what the commands allow (and their error messages name)
for key, range in pairs({ leadDistance = { 5, 40 }, scale = { 0.5, 3 }, offsetY = { -50, 100 }, baseRadius = { 5, 45 } }) do
  check(C[key].min == range[1] and C[key].max == range[2],
    string.format("slider %s: %s to %s, was %s to %s", key, range[1], range[2], tostring(C[key].min), tostring(C[key].max)))
end
for _, key in ipairs({ "focusOnly", "colorblind", "warnSound", "warnFlash", "hud", "debug" }) do
  check(C[key] ~= nil and not C[key].Get(), "option exists and is off by default: " .. key)
end
C.leadDistance:SetValue(20.4)
check(PullRadarDB.leadDistance == 20, "lead slider rounds to whole yards")
C.scale:SetValue(1.26)
check(math.abs(PullRadarDB.scale - 1.3) < 1e-9 and overlay("nameplate3").scale == PullRadarDB.scale, "size slider applies at once")
slash("lead 33")
settle(6)
check(C.leadDistance:GetValue() == 33 and PullRadarDB.leadDistance == 33, "the open window follows changes made by command")
click(C.enabled)
check(PullRadarDB.enabled == false and C.enabled.Get() == false, "switch writes the setting")
click(C.enabled)
click(C.los)
check(CVARS.nameplateOccludedAlphaMult == "0.4" and C.los.Get() == true, "line-of-sight switch")
click(C.los)
check(CVARS.nameplateOccludedAlphaMult == "1", "line-of-sight switch off")
click(C.forget)
check(SETTINGS.popup == "PULLRADAR_FORGET" and StaticPopupDialogs.PULLRADAR_FORGET.OnAccept, "forget asks for confirmation")
click(C.test)
check(#SOUNDS == 1, "the test button plays the warning")
wipe(SOUNDS)
click(C.reset)
check(PullRadarDB.leadDistance == 15 and PullRadarDB.scale == 1, "reset button resets")
slash("")
PullRadar_OnAddonCompartmentClick("PullRadar", "LeftButton")
check(ns.optionsWindow:IsShown(), "minimap addon menu opens the options")
slash("")
PullRadar_OnAddonCompartmentEnter("PullRadar", UIParent)
check(GameTooltip.shown and GameTooltip.title:find("Radar") and #GameTooltip.lines >= 3, "minimap addon menu tooltip with status")
PullRadar_OnAddonCompartmentLeave("PullRadar", UIParent)
check(not GameTooltip.shown, "tooltip hides")

---------------------------------------------------------------------------
-- Minimap button (real LibDBIcon)
---------------------------------------------------------------------------
local LDBIcon = LibStub("LibDBIcon-1.0")
local mm = LDBIcon:GetMinimapButton("PullRadar")
check(mm ~= nil, "minimap button registered with LibDBIcon")
check(mm and mm:IsShown(), "minimap button shown after login")
check(mm and mm.icon.texturePath:find("PullRadarMinimap"), "round minimap icon")
mm.scripts.OnEnter(mm)
local tipText = table.concat(LDBIcon.tooltip.lines or {}, " | ")
check(tipText:find("Radar") and tipText:find("Left%-click: options") and tipText:find("Right%-click"), "minimap tooltip: " .. tipText)
mm.scripts.OnLeave(mm)
mm.scripts.OnClick(mm, "LeftButton")
check(ns.optionsWindow:IsShown(), "left-click opens the options")
slash("")
mm.scripts.OnClick(mm, "RightButton")
check(PullRadarDB.enabled == false and lastOutput():find("Bars off"), "right-click hides the bars")
mm.scripts.OnClick(mm, "RightButton")
check(PullRadarDB.enabled == true and lastOutput():find("Bars on"), "right-click again shows them")
slash("minimap")
check(not mm:IsShown() and PullRadarDB.minimap.hide == true and lastOutput():find("hidden"), "/pr minimap hides the button")
slash("minimap")
check(mm:IsShown() and PullRadarDB.minimap.hide == false, "/pr minimap shows it again")
click(C.minimap)
check(not mm:IsShown() and C.minimap.Get() == false, "the switch in the options hides the button")
click(C.reset)
check(mm:IsShown() and PullRadarDB.minimap.hide == false, "reset shows the button again")
mm.scripts.OnDragStart(mm)
mm.scripts.OnUpdate(mm)
mm.scripts.OnDragStop(mm)
check(type(PullRadarDB.minimap.minimapPos) == "number", "dragging saves the position: " .. tostring(PullRadarDB.minimap.minimapPos))

---------------------------------------------------------------------------
-- Learning from pulls (no position)
---------------------------------------------------------------------------
local function ResetWorld()
  for token in pairs(UNITS) do FireEvent("NAME_PLATE_UNIT_REMOVED", token) end
  wipe(UNITS)
  PLAYER.combat = false
  NOW = NOW + 5
  Tick(0.1)
end

local function Approach(token, data, trueRadius, opts)
  opts = opts or {}
  local step = opts.step or 0.7
  data.distance = data.distance or 30
  add(token, data)
  for _, extra in ipairs(opts.extra or {}) do add(extra.token, extra.data) end
  Tick(0.1)
  while true do
    data.distance = data.distance - step
    for _, extra in ipairs(opts.extra or {}) do extra.data.distance = extra.data.distance - step end
    if data.distance <= trueRadius then break end
    Tick(0.1)
  end
  if opts.beforePull then opts.beforePull() end
  data.combat = true
  local target = opts.target or "player"
  data.target = target ~= "none" and target or nil
  for _, extra in ipairs(opts.extra or {}) do extra.data.combat = true; extra.data.target = "player" end
  PLAYER.combat = true
  Tick(0.1)
  ResetWorld()
end

PLAYER.stealthed = false
ResetWorld()
Approach("np1", { level = 30 }, 11)
check(samples() == 1, "proximity pull is learned")
local s = PullRadarDB.samples[1]
check(s and s.ld == 0 and s.lo == 10 and s.hi == 15 and s.d == 12.5, "pull at 11 yd lands in 10-15 yd")
check(lastOutput():find("Learned a pull: mob %+0 levels, 12.5 yd away"), "chat message: " .. lastOutput())

Approach("np2", { level = 30 }, 11, { beforePull = function() FireEvent("UNIT_SPELLCAST_SUCCEEDED", "player") end })
check(samples() == 1, "after your own cast: nothing learned")
Approach("np3", { level = 30 }, 11, { beforePull = function() FireEvent("PLAYER_ENTER_COMBAT") end })
check(samples() == 1, "after your own melee attack: nothing learned")
PLAYER.combat = true
local logBeforeFight = #PullRadarDB.log
Approach("np4", { level = 30 }, 11)
check(samples() == 1, "already in combat: nothing learned")
check(#PullRadarDB.log == logBeforeFight, "already in combat: not logged either (adds would flood the log)")
Approach("np5", { level = 30 }, 11, { target = "pet" })
check(samples() == 1, "mob attacks your pet: nothing learned")
Approach("np6", { level = -1 }, 11)
check(samples() == 1, "?? mob: nothing learned")
Approach("np7", { level = 30 }, 11, { target = "none" })
check(samples() == 1, "no target, no threat: nothing learned")
Approach("np8", { level = 30, threatOnPlayer = true }, 11, { target = "none" })
check(samples() == 2, "no target but threat on you: learned")
Approach("np9", { level = 32 }, 13, { extra = { { token = "np9b", data = { level = 30, distance = 42 } } } })
check(samples() == 2 and PullRadarDB.log[#PullRadarDB.log].res == "multiple", "simultaneous aggro recorded separately")

slash("messages")
local before = #OUTPUT
Approach("np10", { level = 30 }, 11)
check(samples() == 3 and #OUTPUT == before, "messages off: learned silently")
slash("messages")

StaticPopupDialogs.PULLRADAR_FORGET.OnAccept()
check(samples() == 0, "confirming the forget popup clears everything")
slash("messages")
local function trueRadius(ld) return 9 + 0.5 * ld end
for i = 1, 60 do
  local ld = math.random(-4, 4)
  Approach("learn" .. i, { level = 30 + ld, distance = 25 + math.random() * 10 }, trueRadius(ld),
    { step = 0.3 + math.random() * 0.7 })
end
check(samples() == 60, "60 pulls learned, were " .. samples())
slash("status")
local found
for i = #OUTPUT, 1, -1 do
  local a, b = OUTPUT[i]:match("Learned from 60 pulls: ([%d.]+) yd at equal level, (%-?[%d.]+) yd per level")
  if a then found = { tonumber(a), tonumber(b) } break end
end
check(found ~= nil, "status shows what was learned")
if found then
  check(math.abs(found[1] - 9) <= 2.5, "equal level: learned " .. found[1] .. " yd, true 9")
  check(math.abs(found[2] - 0.5) <= 0.5, "per level: learned " .. found[2] .. ", true 0.5")
  RESULTS[#RESULTS + 1] = string.format("Info: 5-yard steps only, 60 pulls: learned %.1f yd (true 9), %.2f yd/level (true 0.5)", found[1], found[2])
end

for i = 1, 3 do
  Approach("high" .. i, { level = 36, distance = 20 }, 6, { step = 0.5 })
end
add("high", { level = 36, distance = 17 })
settle(2)
check(ns.PredictRadius(6) >= ns.PredictRadius(5) and ns.PredictRadius(6) <= ns.PredictRadius(7), "a noisy bucket must not invert the level curve")
ResetWorld()

local n = samples()
Approach("far", { level = 30, distance = 45 }, 37)
check(samples() == n, "outlier at 37 yd ignored")

slash("base 18")
check(PullRadarDB.baseRadius == 18, "/pr base 18")
slash("reset")
check(PullRadarDB.baseRadius == 14 and samples() == n, "/pr reset keeps what was learned")

for i = 1, 210 do
  Approach("cap" .. i, { level = 30 }, 9)
end
check(samples() == 200, "at most 200 pulls stored, were " .. samples())

---------------------------------------------------------------------------
-- Fine distance from your own position
---------------------------------------------------------------------------
slash("forget")
slash("base 5")      -- radius 5 yd at equal level ...
slash("lead 40")     -- ... and 40 yd lead: the fill shows the distance from 5 to 45 yd
local function estimate(token)
  local o = overlay(token)
  if o.targetFill and o.targetFill > 0 and o.targetFill < 1 then return 45 - 40 * o.targetFill end
end

-- You walk past a mob at an angle; after the first 5-yard marks it should be within ~1 yd. The
-- candidate positions are random, so a single walk may be lucky or not: this takes nine.
local maxErr, sumErr, count, passedMarks, lastBracket = 0, 0, 0, 0, nil
local largest = {}
local function WalkPast()
  PLAYER.x, PLAYER.y = -30, 0
  add("fine", { level = 30, x = 20, y = 4, reach = 2.5 })
  maxErr, passedMarks, lastBracket = 0, 0, nil
  while PLAYER.x < 14 do
    PLAYER.x = PLAYER.x + 0.7
    Tick(0.1)
    local edge = EdgeDistance(UNITS.fine)
    local bracket = math.ceil(edge / 5)
    if lastBracket and bracket ~= lastBracket then passedMarks = passedMarks + 1 end
    lastBracket = bracket
    local est = estimate("fine")
    if passedMarks >= 2 and est and edge > 6 then
      local err = math.abs(est - edge)
      maxErr = math.max(maxErr, err)
      sumErr = sumErr + err
      count = count + 1
    end
  end
  largest[#largest + 1] = maxErr
end
for walk = 1, 9 do
  if walk > 1 then
    FireEvent("NAME_PLATE_UNIT_REMOVED", "fine")
    UNITS.fine = nil
  end
  WalkPast()
end
table.sort(largest)
maxErr = largest[5] -- of a typical walk
check(count > 90, "enough fine measurements: " .. count)
check(count > 0 and sumErr / count <= 1.0, string.format("fine distance mean error <= 1 yd, was %.2f", count > 0 and sumErr / count or -1))
check(maxErr <= 2.0, string.format("fine distance largest error of a typical walk <= 2 yd, was %.2f", maxErr))
RESULTS[#RESULTS + 1] = string.format("Info: fine distance on approach: mean error %.2f yd, max %.2f yd in a typical walk (5-yard steps alone: up to 2.5)", count > 0 and sumErr / count or -1, maxErr)
slash("status")
check(outputHas("fine distance: active"), "status says fine distance is active")

UNITS.fine.y = UNITS.fine.y + 15
Tick(0.1)
local edge = EdgeDistance(UNITS.fine)
local est = estimate("fine")
check(est and est > math.floor(edge / 5) * 5 - 0.5 and est <= math.ceil(edge / 5) * 5 + 0.5,
  "after the mob moved: estimate " .. tostring(est) .. " within its 5-yard step (true " .. edge .. ")")

PLAYER.instance = 2
Tick(0.1)
est = estimate("fine")
edge = EdgeDistance(UNITS.fine)
check(est and math.abs(est - edge) <= 5, "after zone change: estimate still sensible")
ResetWorld()

slash("base 14")
slash("lead 15")
slash("forget")
local function ApproachGeo(token, ld, radius)
  local angle = math.random() * 2 * math.pi
  local offset = (math.random() - 0.5) * 8
  local dist = 30
  local mob = { level = 30 + ld, x = 0, y = 0, reach = 1.5 + math.random() * 2 }
  PLAYER.x = dist * math.cos(angle) - offset * math.sin(angle)
  PLAYER.y = dist * math.sin(angle) + offset * math.cos(angle)
  local dirX, dirY = -math.cos(angle), -math.sin(angle)
  local step = 0.4 + math.random() * 0.5
  add(token, mob)
  Tick(0.1)
  for _ = 1, 200 do
    PLAYER.x, PLAYER.y = PLAYER.x + dirX * step, PLAYER.y + dirY * step
    if EdgeDistance(mob) <= radius then break end
    Tick(0.1)
  end
  mob.combat, mob.target = true, "player"
  PLAYER.combat = true
  Tick(0.1)
  ResetWorld()
end
for i = 1, 40 do
  local ld = math.random(-4, 4)
  ApproachGeo("geo" .. i, ld, trueRadius(ld))
end
slash("status")
found = nil
for i = #OUTPUT, 1, -1 do
  local a, b, c = OUTPUT[i]:match("Learned from (%d+) pulls: ([%d.]+) yd at equal level, (%-?[%d.]+) yd per level")
  if a then found = { tonumber(a), tonumber(b), tonumber(c) } break end
end
check(found and found[1] >= 35, "most geometric pulls learned: " .. tostring(found and found[1]))
if found then
  check(math.abs(found[2] - 9) <= 1.0, "with position: learned " .. found[2] .. " yd at equal level, true 9")
  RESULTS[#RESULTS + 1] = string.format("Info: with position, %d pulls: learned %.1f yd (true 9), %.2f yd/level (true 0.5)", found[1], found[2], found[3])
end
PLAYER.x, PLAYER.y = nil, nil

---------------------------------------------------------------------------
-- Stealth: pulls say nothing about the normal radius (more: test_features.lua)
---------------------------------------------------------------------------
slash("forget")
PLAYER.stealthed = true
Approach("sneak", { level = 30 }, 11)
check(samples() == 0, "pull while stealthed: the normal radius does not learn from it")
check(ns.debugEvents[1] and ns.debugEvents[1]:find("stealth pull"), "debug log says so: " .. tostring(ns.debugEvents[1]))
PLAYER.stealthed = false
slash("forget")

---------------------------------------------------------------------------
-- Non-pulls: standing well inside the expected radius without a pull
---------------------------------------------------------------------------
add("calm", { level = 30, distance = 8 })     -- expected radius 14, measured step 5-10
settle(90)                                     -- 3 s, nothing happens
local safe = PullRadarDB.safe
check(#safe == 1 and safe[1].ld == 0 and safe[1].d == 10, "non-pull learned: radius below 10 yd")
check(ns.debugEvents[1]:find("Learned non%-pull"), "debug log shows the non-pull: " .. ns.debugEvents[1])
local radiusAfter = ns.PredictRadius(0)
check(radiusAfter < 14, "radius shrinks after a non-pull: " .. radiusAfter)
settle(30)
check(#safe == 1, "only once per mob")
ResetWorld()
PLAYER.stealthed = true
add("calm2", { level = 30, distance = 8 })
settle(90)
check(#safe == 1, "no non-pull while stealthed")
PLAYER.stealthed = false
ResetWorld()
PLAYER.combat = true
add("calm3", { level = 30, distance = 8 })
settle(90)
check(#safe == 1, "no non-pull while in combat")
PLAYER.combat = false
ResetWorld()
add("calm4", { level = 30, distance = 12 })   -- step 10-15: not clearly inside ~13 yd
settle(90)
check(#safe == 1, "no non-pull when not clearly inside")
ResetWorld()
slash("status")
check(outputHas("Also using 1 non%-pulls, 0 walk%-bys and 0 built%-in pulls"), "status mentions non-pulls")

---------------------------------------------------------------------------
-- Export and import
---------------------------------------------------------------------------
Approach("share1", { level = 30 }, 11)
Approach("share2", { level = 33 }, 13)
local pullsBefore, safesBefore = samples(), #PullRadarDB.safe
slash("export")
local exported = PullRadarShareDialog.child:GetText()
check(exported:sub(1, 4) == "PR2:" and PullRadarShareDialog:IsShown() and PullRadarShareDialog.child.highlighted,
  "export dialog shows the selected text")
slash("forget")
slash("import " .. exported)
check(samples() == pullsBefore and #PullRadarDB.safe == safesBefore, "import restores everything")
check(lastOutput():find("Imported " .. pullsBefore .. " pulls and " .. safesBefore .. " non%-pulls"), "import message: " .. lastOutput())
check(ns.ExportString() == exported, "export, import, export gives the same text")
slash("import hello")
check(lastOutput():find("not a PullRadar export") and samples() == pullsBefore, "invalid import is rejected")
slash("import")
check(PullRadarShareDialog:IsShown() and PullRadarShareDialog.child:GetText() == "", "/pr import opens the paste box")
PullRadarShareDialog:Hide()
local parsedPulls, parsedSafes = ns.ParseExport("PR1:0,12.5,10.0,15.0;999,1.0,1.0,1.0;2,30.0,10.0,20.0|0,8.0;x")
check(parsedPulls and #parsedPulls == 1 and #parsedSafes == 1, "broken entries are skipped")

---------------------------------------------------------------------------
-- Patrols: a mob walking back and forth; the game tells its speed
---------------------------------------------------------------------------
slash("forget")
slash("base 5")
slash("lead 40")
PLAYER.x, PLAYER.y = 0, 0
local patrol = { level = 30, x = -15, y = 9, reach = 2, speed = 2.5 }
add("patrol", patrol)
local dir, fineErr, stepErr, count2 = 1, 0, 0, 0
for i = 1, 400 do
  patrol.x = patrol.x + dir * 0.25
  if patrol.x >= 15 or patrol.x <= -15 then dir = -dir end
  PLAYER.x = 2 * math.sin(i / 25)               -- you shuffle around a little
  Tick(0.1)
  if i > 50 then
    local edgeNow = EdgeDistance(patrol)
    local est = estimate("patrol")
    if est and edgeNow > 5 then
      fineErr = fineErr + math.abs(est - edgeNow)
      stepErr = stepErr + math.abs((math.ceil(edgeNow / 5) * 5 - 2.5) - edgeNow)
      count2 = count2 + 1
    end
  end
end
local fineMean, stepMean = fineErr / math.max(count2, 1), stepErr / math.max(count2, 1)
check(count2 > 100, "enough patrol measurements: " .. count2)
check(fineMean < 0.8 * stepMean, string.format("patrol: fine distance %.2f yd vs 5-yard steps %.2f yd", fineMean, stepMean))
RESULTS[#RESULTS + 1] = string.format("Info: patrol at 2.5 yd/s: mean error %.2f yd (5-yard steps alone: %.2f yd)", fineMean, stepMean)
ResetWorld()
PLAYER.x, PLAYER.y = nil, nil
slash("base 14")
slash("lead 15")
slash("forget")

---------------------------------------------------------------------------
-- Less clutter: only target and mouseover (off by default)
---------------------------------------------------------------------------
PLAYER.stealthed = true
add("t1", { level = 30, distance = 22, isTarget = true })
add("t2", { level = 30, distance = 22 })
add("t3", { level = 30, distance = 22, isMouseover = true })
settle(3)
check(shown("t1") and shown("t2") and shown("t3"), "focus option off: all bars")
slash("focus")
check(PullRadarDB.focusOnly == true and lastOutput():find("Only target and mouseover: on"), "/pr focus turns it on")
settle(3)
check(shown("t1") and not shown("t2") and shown("t3"), "focus on: only target and mouseover")
UNITS.t3.isMouseover = false
settle(2)
check(not shown("t3"), "mouse moves away: its bar goes")
ResetWorld()
PLAYER.stealthed = false
local beforeFocus = samples()
Approach("unfocused", { level = 30 }, 11)
check(samples() == beforeFocus + 1, "focus on: pulls of other mobs are still learned")
slash("focus")
check(PullRadarDB.focusOnly == false, "/pr focus turns it off again")

---------------------------------------------------------------------------
-- Warnings (off by default)
---------------------------------------------------------------------------
PLAYER.stealthed = true
local flashes = 0
local realFlash = ns.Flash
ns.Flash = function() flashes = flashes + 1; realFlash() end
local function walkIn(...)
  local mobs = {}
  for i, token in ipairs({ ... }) do
    mobs[i] = { level = 30, distance = 24 + i }
    add(token, mobs[i])
  end
  for _ = 1, 30 do
    for _, mob in ipairs(mobs) do mob.distance = math.max(mob.distance - 1, 3) end
    Tick(0.1)
  end
  ResetWorld()
end
walkIn("w0")
check(#SOUNDS == 0 and flashes == 0, "no warning by default")
slash("sound")
slash("flash")
walkIn("w1")
check(#SOUNDS == 1 and SOUNDS[1] == SOUNDKIT.UI_RAID_BOSS_WHISPER_WARNING and flashes == 1, "one warning when a bar fills")
walkIn("w2a", "w2b")
check(#SOUNDS == 2 and flashes == 2, "two bars filling together: one warning (cooldown)")
slash("sound")
slash("flash")
walkIn("w3")
check(#SOUNDS == 2 and flashes == 2, "warnings off again")
ns.Flash = realFlash

---------------------------------------------------------------------------
-- Debug window
---------------------------------------------------------------------------
slash("debug")
check(PullRadarDB.debug == true and PullRadarDebugFrame:IsShown(), "/pr debug shows the window")
add("dbg", { level = 35, distance = 22, isTarget = true })
settle(2)
local debugText = PullRadarDebugFrame.fontStrings[1]:GetText()
check(debugText:find("Target: level %+5") and debugText:find("Range step: 20%-25 yd") and debugText:find("Aggro radius:")
  and debugText:find("Recent:"), "debug window shows target details:\n" .. debugText)
UNITS.dbg.isTarget = false
settle(1)
check(PullRadarDebugFrame.fontStrings[1]:GetText():find("Target: none"), "no target: the window says so")
slash("debug")
check(PullRadarDB.debug == false and not PullRadarDebugFrame:IsShown(), "/pr debug hides it again")
ResetWorld()
PLAYER.stealthed = false

---------------------------------------------------------------------------
-- Review fixes
---------------------------------------------------------------------------
-- 1) non-pulls are upper bounds: they may only pull the radius down
slash("forget")
local fivePulls = "PR1:-2,5.0,4.0,6.0;-1,5.5,4.5,6.5;0,6.0,5.0,7.0;1,6.5,5.5,7.5;2,7.0,6.0,8.0"
slash("import " .. fivePulls)
local pullsOnly = ns.PredictRadius(0)
slash("import PR1:|0,10.0")
check(math.abs(ns.PredictRadius(0) - pullsOnly) < 1e-9,
  string.format("non-pull above the fitted radius changes nothing (%.2f vs %.2f)", ns.PredictRadius(0), pullsOnly))
slash("import PR1:|0,6.5")
check(ns.PredictRadius(0) < pullsOnly - 0.1, string.format("non-pull below it lowers the radius (%.2f < %.2f)", ns.PredictRadius(0), pullsOnly))

-- 6) importing the same export twice changes nothing
local countBefore = samples()
slash("import " .. fivePulls)
check(samples() == countBefore and lastOutput():find("Nothing new"), "importing twice adds nothing: " .. lastOutput())
slash("forget")
slash("import PR1:0,12.5,10.0,15.0;0,12.5,10.0,15.0")
check(samples() == 2, "the same pull twice in one export (5-yard steps): both added, were " .. samples())
slash("import PR1:0,12.5,10.0,15.0;0,12.5,10.0,15.0;0,12.5,10.0,15.0")
check(samples() == 3, "the same export with one more: only that one is new, were " .. samples())

-- 7) a chat import that may be cut off is refused; cut-off entries never parse
slash("import PR1:" .. string.rep("0,6.0,5.0,7.0;", 20))
check(lastOutput():find("too long for the chat box") and PullRadarShareDialog:IsShown(), "long chat import opens the paste window")
PullRadarShareDialog:Hide()
check(ns.ParseExport("PR1:0,12.5,10.0,15.") == nil, "cut-off entry is rejected")

-- 2) beyond the measurable range there is no upper bound: no non-pull, debug shows "?"
slash("forget")
NOW = NOW + 30
add("far1", { level = 60, distance = 42, isTarget = true })   -- +30 levels: radius 44
slash("debug")
settle(30)
check(#PullRadarDB.safe == 0, "mob beyond 40 yd: no non-pull")
check(PullRadarDebugFrame.fontStrings[1]:GetText():find("Distance: 40%.0 yd %(40%.0%-%?%)"),
  "debug window copes with no upper bound:\n" .. PullRadarDebugFrame.fontStrings[1]:GetText())

-- 3) reset closes the debug window
slash("reset")
check(not PullRadarDebugFrame:IsShown() and PullRadarDB.debug == false, "reset closes the debug window")
ResetWorld()

-- 4) a gap in measuring restarts the non-pull wait
NOW = NOW + 30
add("gap", { level = 30, distance = 8 })
settle(10)              -- 1 s inside
PLAYER.dead = true
settle(50)              -- 5 s dead: not measured
PLAYER.dead = false
Tick(0.1)
check(#PullRadarDB.safe == 0, "after a gap the wait starts over")
settle(30)
check(#PullRadarDB.safe == 1, "... and the non-pull comes 2.5 s later")
ResetWorld()

-- 5) at most one non-pull per 20 s, even for several mobs or returning nameplates
NOW = NOW + 30
add("cool1", { level = 30, distance = 8 })
add("cool2", { level = 30, distance = 8 })
settle(90)
check(#PullRadarDB.safe == 2, "two calm mobs at once: one non-pull, total " .. #PullRadarDB.safe)
NOW = NOW + 25
settle(30)
check(#PullRadarDB.safe == 3, "after the cooldown the other one counts, total " .. #PullRadarDB.safe)
ResetWorld()

---------------------------------------------------------------------------
-- Pull log
---------------------------------------------------------------------------
slash("forget")
Approach("logged", { level = 31, name = "Gnoll Brute", cls = "elite" }, 11)
local entry = PullRadarDB.log[#PullRadarDB.log]
check(entry and entry.res == "learned" and entry.mob == "Gnoll Brute" and entry.cls == "elite" and entry.ld == 1
  and entry.d == 12.5 and entry.slo == 10 and entry.shi == 15 and entry.how == "target" and entry.grp == 1
  and entry.zone == "Elwynn Forest" and entry.sub == "Jasperlode Mine" and entry.plvl == 30 and type(entry.t) == "number",
  "learned pull is logged with its context")
Approach("logged2", { level = 30 }, 11, { beforePull = function() FireEvent("UNIT_SPELLCAST_SUCCEEDED", "player") end })
check(PullRadarDB.log[#PullRadarDB.log].res == "action", "ignored pull is logged with its reason")
Approach("logged3", { level = 30 }, 11, { target = "pet" })
entry = PullRadarDB.log[#PullRadarDB.log]
check(entry.res == "target" and entry.how == "pet", "pull on your pet is logged as such")
Approach("logged4", { level = 30 }, 11, { extra = { { token = "logged4b", data = { level = 30, distance = 40 } } } })
check(PullRadarDB.log[#PullRadarDB.log].grp == 2, "group size is logged")
NOW = NOW + 30
add("logcalm", { level = 30, distance = 8 })
settle(90)
check(PullRadarDB.log[#PullRadarDB.log].res == "nonpull", "non-pull is logged")
ResetWorld()
slash("forget")
check(#PullRadarDB.log > 0, "forget keeps the log")
for _ = 1, 400 do ns.LogEntry({ res = "x" }) end
check(#PullRadarDB.log == 300, "log keeps at most 300 entries")
---------------------------------------------------------------------------
-- Fresh spawns and reset mobs ignore you for a few seconds
---------------------------------------------------------------------------
NOW = NOW + 30
local pullsBeforeSpawn = samples()
local fresh = { level = 30, distance = 3 }
add("fresh", fresh)                       -- spawns right next to you
settle(40)                                -- stands still for 4 s
fresh.combat, fresh.target = true, "player"
PLAYER.combat = true
Tick(0.1)                                 -- wakes up and attacks
local freshEntry = PullRadarDB.log[#PullRadarDB.log]
check(samples() == pullsBeforeSpawn and freshEntry.res == "spawn", "fresh spawn that wakes up and attacks: not learned")
check(freshEntry.seen and freshEntry.seen >= 4, "log records how long it was visible: " .. tostring(freshEntry.seen))
ResetWorld()

NOW = NOW + 30
local safeBeforeSpawn = #PullRadarDB.safe
add("fresh2", { level = 30, distance = 8 })
settle(50)
check(#PullRadarDB.safe == safeBeforeSpawn, "fresh spawn standing next to you: no non-pull in its first seconds")
settle(50)
check(#PullRadarDB.safe == safeBeforeSpawn + 1, "awake and still calm after that: the non-pull counts")
ResetWorld()

NOW = NOW + 30
safeBeforeSpawn = #PullRadarDB.safe
local resetMob = { level = 30, distance = 8, combat = true }
add("reset", resetMob)
settle(100)                               -- fighting someone else
resetMob.combat = false                   -- fight over, it resets
settle(50)
check(#PullRadarDB.safe == safeBeforeSpawn, "just reset mob: no non-pull right away")
settle(50)
check(#PullRadarDB.safe == safeBeforeSpawn + 1, "a few seconds later it counts")
local resetEntry = PullRadarDB.log[#PullRadarDB.log]
check(resetEntry.res == "nonpull" and resetEntry.calm and resetEntry.calm >= 6, "log records time since its last fight")
ResetWorld()

---------------------------------------------------------------------------
-- Plausibility filters
---------------------------------------------------------------------------
NOW = NOW + 30
slash("forget")
Approach("touch", { level = 30 }, 2)                    -- "pull" at 2 yd: you were touching it
check(samples() == 0 and PullRadarDB.log[#PullRadarDB.log].res == "odd", "pull closer than 3 yd is ignored")
Approach("runner", { level = 30, speed = 8 }, 11)       -- running: fleeing, charging or scripted
check(samples() == 0 and PullRadarDB.log[#PullRadarDB.log].res == "odd", "pull of a running mob is ignored")
Approach("walker", { level = 30, speed = 2.5 }, 11)     -- a walking patrol
check(samples() == 1, "pull of a walking patrol counts")
check(PullRadarDB.log[#PullRadarDB.log].lat == 80, "log records the world latency")
local radiusBeforeOld, countBeforeOld = ns.PredictRadius(0), ns.model.n
PullRadarDB.samples[#PullRadarDB.samples + 1] = { ld = 0, d = 0.1, lo = 0, hi = 1 }   -- old bad entries
PullRadarDB.safe[#PullRadarDB.safe + 1] = { ld = 0, d = 2.1 }
ns.FitModel()
check(math.abs(ns.PredictRadius(0) - radiusBeforeOld) < 1e-9, "old implausible entries are skipped when fitting")
check(ns.model.n == countBeforeOld, "... and not counted as learned pulls")
NOW = NOW + 30
local safeBeforeClose = #PullRadarDB.safe
add("closecalm", { level = 30, distance = 3 })          -- calm right next to you: passive or scripted
settle(100)
check(#PullRadarDB.safe == safeBeforeClose, "no non-pull from a mob that ignores you up close")
ResetWorld()

---------------------------------------------------------------------------
-- Looting, opening and gathering
---------------------------------------------------------------------------
NOW = NOW + 30
slash("forget")
check(ns.PredictRadius(0) == 14 and ns.model.lootBonus == 0, "nothing learned: 14 yd, no looting extra")

-- A mob 17 yd away (step 15-20, 17.5 yd) is awake; you stand still and loot or open something.
-- how: "window" (loot window), "chest" (opening cast at an object) or a function that starts it.
local function LootPull(token, how, opts)
  opts = opts or {}
  local mob = { level = 30, distance = 17 }
  add(token, mob)
  settle(opts.wait or 70)
  local guid = "Cast-" .. token
  if how == "window" then
    FireEvent("LOOT_OPENED", false, false)
  elseif how == "chest" then
    FireEvent("UNIT_SPELLCAST_SENT", "player", "Battered Chest", guid, 3365)
    FireEvent("UNIT_SPELLCAST_START", "player", guid, 3365)
  else
    how(guid)
  end
  Tick(0.1)
  mob.combat, mob.target = true, "player"
  PLAYER.combat = true
  Tick(0.1)
  local entry = PullRadarDB.log[#PullRadarDB.log]
  FireEvent("LOOT_CLOSED")
  FireEvent("UNIT_SPELLCAST_STOP", "player", guid, 3365)
  ResetWorld()
  return entry
end

add("lootview", { level = 30, distance = 17 })
settle(3)
check(near(fill("lootview"), (14 + 15 - 17.5) / 15), "not looting: normal bar, was " .. f("lootview"))
ResetWorld()

local e = LootPull("loot1", "window")
check(#PullRadarDB.loot == 1 and samples() == 0, "pull while the loot window is open: kept apart from normal pulls")
check(e.res == "loot" and e.loot == true and e.d == 17.5, "log: res loot, loot flag, 17.5 yd")
check(PullRadarDB.loot[1].d == 17.5 and PullRadarDB.loot[1].lo == 15 and PullRadarDB.loot[1].hi == 20, "looting pull stored with its step")
check(lastOutput():find("Learned a pull while looting: mob %+0 levels, 17.5 yd away"), "chat message: " .. lastOutput())
check(ns.model.lootBonus == 0 and ns.PredictRadius(0) == 14, "one looting pull: no extra yet, normal radius unchanged")

e = LootPull("loot2", "window", { wait = 10 })
check(#PullRadarDB.loot == 1 and e.res == "spawn" and e.loot == true, "looting pull from a mob that just appeared: ignored")

e = LootPull("loot3", "chest")
check(#PullRadarDB.loot == 2 and e.res == "loot", "pull while opening a chest: a looting pull (the opening cast is no attack)")

NAMED_UNITS.target = { name = "Kobold", dead = false }
e = LootPull("loot4", function(guid)
  FireEvent("UNIT_SPELLCAST_SENT", "player", "Kobold", guid, 133)
  FireEvent("UNIT_SPELLCAST_START", "player", guid, 133)
end)
check(#PullRadarDB.loot == 2 and e.res == "action" and e.loot == nil, "spell at a living target: not looting")
NAMED_UNITS.target = { name = "Kobold", dead = true }
e = LootPull("loot5", function(guid)
  FireEvent("UNIT_SPELLCAST_SENT", "player", "Kobold", guid, 8613)
  FireEvent("UNIT_SPELLCAST_START", "player", guid, 8613)
end)
check(#PullRadarDB.loot == 3 and e.res == "loot", "skinning your dead target: looting")
NAMED_UNITS.target = nil
GROUP_MEMBERS.Ally = true
for _, target in ipairs({ "Ally", "Hero", "" }) do
  FireEvent("UNIT_SPELLCAST_SENT", "player", target, "Cast-x", 2061)
  check(not ns.IsLooting(NOW), "cast at '" .. target .. "' (group member, yourself, nobody): not looting")
end
GROUP_MEMBERS.Ally = nil

FireEvent("UNIT_SPELLCAST_SENT", "player", "Copper Vein", "Cast-vein", 2575)
check(ns.IsLooting(NOW), "gathering cast at a node: looting")
FireEvent("UNIT_SPELLCAST_FAILED", "player", "Cast-other", 116)
Tick(3)
check(ns.IsLooting(NOW), "another spell failing meanwhile does not end it")
FireEvent("UNIT_SPELLCAST_STOP", "player", "Cast-vein", 2575)
check(ns.IsLooting(NOW), "right after the cast: still counts for a moment")
Tick(2.1)
check(not ns.IsLooting(NOW), "2 s later: over")
FireEvent("UNIT_SPELLCAST_SENT", "player", "Copper Vein", "Cast-lost", 2575)
Tick(16)
check(not ns.IsLooting(NOW), "a gathering cast whose end was missed is over after 15 s")

e = LootPull("loot6", "window")
check(#PullRadarDB.loot == 4 and near(ns.model.lootBonus, 3.5, 1e-6),
  "four looting pulls at 17.5 yd: 3.5 yd extra, was " .. ns.model.lootBonus)
check(ns.PredictRadius(0) == 14, "looting pulls never change the normal radius")
check(outputHas("Learned a pull while looting: mob %+0 levels, 17.5 yd away. While looting, bars now add 3.5 yd"),
  "chat message names the extra")

add("lootview2", { level = 30, distance = 17 })
settle(3)
check(near(fill("lootview2"), (14 + 15 - 17.5) / 15), "not looting: still the normal bar, was " .. f("lootview2"))
FireEvent("LOOT_OPENED", false, false)
settle(2)
check(near(fill("lootview2"), 1), "looting: bar full at 17.5 yd (14 + 3.5), was " .. f("lootview2"))
FireEvent("LOOT_CLOSED")
settle(25)
check(near(fill("lootview2"), (14 + 15 - 17.5) / 15), "after looting: normal again, was " .. f("lootview2"))
ResetWorld()

slash("status")
check(outputHas("While looting, opening or gathering: 3.5 yd extra %(from 4 looting pulls, used from 4 on%)"),
  "/pr status shows the looting extra")

NOW = NOW + 30
local safeBeforeLoot = #PullRadarDB.safe
add("lootcalm", { level = 30, distance = 8 })
settle(70)
FireEvent("LOOT_OPENED", false, false)
settle(50)
check(#PullRadarDB.safe == safeBeforeLoot, "calm mob close by while you loot: no non-pull")
FireEvent("LOOT_CLOSED")
settle(60)
check(#PullRadarDB.safe == safeBeforeLoot + 1, "after looting the non-pull counts again")
ResetWorld()

Approach("afterloot", { level = 30 }, 11)
check(PullRadarDB.log[#PullRadarDB.log].res == "learned" and PullRadarDB.log[#PullRadarDB.log].loot == nil,
  "normal pull: learned, no loot flag")

for i = 1, 8 do PullRadarDB.loot[#PullRadarDB.loot + 1] = { ld = 0, d = 40, lo = 40, hi = 40 } end
ns.FitModel()
check(ns.model.lootBonus == 10, "looting extra is capped at 10 yd, was " .. ns.model.lootBonus)
slash("forget")
check(#PullRadarDB.loot == 0 and ns.model.lootBonus == 0 and ns.model.loot == 0, "/pr forget also forgets looting pulls")

-- A well-calibrated ordinary radius can have less scatter than the loot effect.
-- Replay the narrow measurement from Darkmist Cavern with a 9 yd normal radius.
do
  for i = 1, 5 do
    PullRadarDB.samples[i] = { ld = 0, d = 12.6, lo = 12, hi = 13 }
  end
  ns.FitModel()
  local normal = ns.PredictRadius(-4)
  local function recluse(looting, speed, distance, target)
    local d = distance or 17
    AddMob("recluse", { level = 26, combat = true, target = target or "player" })
    if looting then FireEvent("LOOT_OPENED") end
    local state = {
      unit = "recluse", levelDiff = -4, exactLevel = true, cls = "normal",
      estimate = d, lowest = d - 0.7, highest = d + 0.4,
      lo = math.floor(d / 5) * 5, hi = math.floor(d / 5) * 5 + 5,
      time = NOW - 0.1, addedAt = NOW - 14.5, approachedAt = NOW - 0.1,
      speed = 0, playerSpeed = speed, shownRadius = normal,
    }
    ns.LearnFromPulls({state}, NOW)
    if looting then FireEvent("LOOT_CLOSED") end
    ResetWorld()
    return PullRadarDB.log[#PullRadarDB.log].res
  end
  check(near(normal, 9) and recluse(false, 0) == "outlier", "ordinary pulls keep the tighter filter")
  check(recluse(true, 0) == "loot", "stationary loot pull 8 yd beyond normal is retained")
  check(recluse(true, 0, 20.8) == "outlier", "distant loot outliers stay excluded")
  check(recluse(true, 7) == "outlier" and recluse(true, nil) == "outlier", "need confirmed standstill")
  check(recluse(true, 0, 17, "other") == "outlier", "need direct targeting for the wider filter")
  ns.OnPlayerAction()
  check(recluse(true, 0) == "outlier", "recent player action keeps the tighter filter")
  check(#PullRadarDB.loot == 1 and ns.model.lootBonus == 0 and ns.PredictRadius(-4) == normal,
    "one such pull changes neither radius nor loot bonus")
  slash("forget")
end

---------------------------------------------------------------------------
-- Inside instances: your position is unknown and mobs hide whom they target
---------------------------------------------------------------------------
do
  NOW = NOW + 30
  slash("base 5")      -- (estimate() reads the distance from the fill, as above)
  slash("lead 40")
  PLAYER.hidden = true

  -- Walking at a mob at a slight angle: the timing of the 5-yard marks follows the distance.
  PLAYER.x, PLAYER.y, PLAYER.speed = -30, 0, 7
  add("timed", { level = 30, x = 20, y = 4, reach = 2.5, isTarget = true })
  slash("debug")
  local timedErr, stepErr, count, marks, lastStep, label = 0, 0, 0, 0, nil, nil
  while PLAYER.x < 14 do
    PLAYER.x = PLAYER.x + 0.7
    Tick(0.1)
    local edge = EdgeDistance(UNITS.timed)
    local stepNow = math.ceil(edge / 5)
    if lastStep and stepNow ~= lastStep then marks = marks + 1 end
    lastStep = stepNow
    local est = estimate("timed")
    if marks >= 2 and est and edge > 6 then
      timedErr = timedErr + math.abs(est - edge)
      stepErr = stepErr + math.abs(stepNow * 5 - 2.5 - edge)
      count = count + 1
      label = PullRadarDebugFrame.fontStrings[1]:GetText():match("Distance: [^\n]*")   -- (the last one)
    end
  end
  slash("debug")
  local timedMean, stepMean = timedErr / math.max(count, 1), stepErr / math.max(count, 1)
  check(count > 10, "enough measurements without position: " .. count)
  check(timedMean < 0.5 * stepMean,
    string.format("without position: mark timing %.2f yd vs middle of the step %.2f yd", timedMean, stepMean))
  check(label and label:find("5%-yard steps %+ timing"), "debug window names the mark timing: " .. tostring(label))
  RESULTS[#RESULTS + 1] = string.format("Info: without position, walking at a mob: mean error %.2f yd (middle of the step: %.2f yd)", timedMean, stepMean)
  ResetWorld()

  -- Before two marks: the middle of the step. Standing still keeps the estimate. A jump over
  -- several steps starts over.
  PLAYER.x, PLAYER.y, PLAYER.speed = -22.1, 0, 7
  local still = { level = 30, x = 0, y = 0, reach = 0 }
  add("still", still)
  Tick(0.1)
  check(near(estimate("still"), 22.5), "no mark crossed yet: middle of the step, was " .. tostring(estimate("still")))
  while PLAYER.x < -11.2 do
    PLAYER.x = PLAYER.x + 0.7
    Tick(0.1)
  end
  PLAYER.speed = 0
  Tick(0.1)   -- (stopped somewhere in the last tenth of a second: counts half a step)
  local walked = estimate("still")
  check(walked and math.abs(walked - 11.2) < 0.6, "after two marks: about 11.2 yd, was " .. tostring(walked))
  settle(20)
  check(near(estimate("still"), walked, 1e-6), "standing still keeps the estimate, was " .. tostring(estimate("still")))
  still.x = 16
  Tick(0.1)
  check(near(estimate("still"), 27.5), "jump over several steps: middle of the step again, was " .. tostring(estimate("still")))
  ResetWorld()

  -- Your speed hidden (as often in combat): unknown is no standstill, back to the middle.
  PLAYER.x, PLAYER.y, PLAYER.speed = -22.1, 0, 7
  add("hidspeed", { level = 30, x = 0, y = 0, reach = 0 })
  Tick(0.1)
  while PLAYER.x < -11.5 do
    PLAYER.x = PLAYER.x + 0.7
    Tick(0.1)
  end
  local before = estimate("hidspeed")
  PLAYER.speed = SECRET
  PLAYER.x = PLAYER.x + 0.7
  Tick(0.1)
  check(before and before < 12.5 and near(estimate("hidspeed"), 12.5),
    string.format("speed hidden: middle of the step (was %s, then %s)", tostring(before), tostring(estimate("hidspeed"))))
  PLAYER.speed = 7
  for _ = 1, 3 do
    PLAYER.x = PLAYER.x + 0.7
    Tick(0.1)
  end
  check(near(estimate("hidspeed"), 7.5), "speed back: middle of the step until two marks, was " .. tostring(estimate("hidspeed")))
  ResetWorld()

  slash("base 14")
  slash("lead 15")
  slash("forget")

  -- A pull inside an instance: you walk at a mob, its target is hidden. opts.threatAfter: seconds
  -- until you show up on its threat list (nil: never); opts.during(t): runs every tick after the
  -- pull. Returns the log entry and the distance at the last measurement before the pull.
  local function ApproachHidden(token, ld, radius, opts)
    opts = opts or {}
    local angle = math.random() * 2 * math.pi
    local offset = (math.random() - 0.5) * 8
    local mob = { level = 30 + ld, x = 0, y = 0, reach = 1.5 + math.random() * 2, hiddenTarget = true }
    PLAYER.x = 30 * math.cos(angle) - offset * math.sin(angle)
    PLAYER.y = 30 * math.sin(angle) + offset * math.cos(angle)
    local step = 0.4 + math.random() * 0.5
    PLAYER.speed = step * 10
    add(token, mob)
    Tick(0.1)
    local measured
    for _ = 1, 200 do
      measured = EdgeDistance(mob)
      PLAYER.x, PLAYER.y = PLAYER.x - math.cos(angle) * step, PLAYER.y - math.sin(angle) * step
      if EdgeDistance(mob) <= radius then break end
      Tick(0.1)
    end
    mob.combat = true
    PLAYER.combat = true
    PLAYER.speed = 0
    local t = 0
    for _ = 1, 30 do
      Tick(0.1)
      t = t + 0.1
      if opts.threatAfter and t >= opts.threatAfter - 1e-9 then mob.threatOnPlayer = true end
      if opts.during then opts.during(t, token) end
    end
    local entry = PullRadarDB.log[#PullRadarDB.log]
    ResetWorld()
    return entry, measured
  end

  local entry = ApproachHidden("hid1", 0, 9, { threatAfter = 0.3 })
  check(samples() == 1 and entry.res == "learned" and entry.how == "threat", "hidden target, on its threat list a moment later: learned")
  check(entry.late and entry.late > 0 and entry.late <= 0.5 and entry.fight == 0 and entry.timed == true,
    "log: waited " .. tostring(entry.late) .. " s, in combat at once, mark timing")
  check(entry.mv and entry.mv >= 4, "log: your speed from the last measurement before the pull, was " .. tostring(entry.mv))

  entry = ApproachHidden("hid2", 0, 9)
  check(samples() == 1 and entry.res == "target" and entry.how == "hidden" and entry.late >= 2,
    "hidden target, never on its threat list: not learned after 2 s (" .. tostring(entry.res) .. ", " .. tostring(entry.how) .. ")")
  check(ns.debugEvents[1]:find("went for someone else"), "debug log says why: " .. ns.debugEvents[1])

  entry = ApproachHidden("hid3", 0, 9, { threatAfter = 0.3, during = function(t)
    if math.abs(t - 0.2) < 0.05 then FireEvent("UNIT_SPELLCAST_SUCCEEDED", "player") end
  end })
  check(samples() == 1 and entry.res == "acted", "you cast before it was clear: not learned (" .. tostring(entry.res) .. ")")
  check(ns.debugEvents[1]:find("before it was clear"), "debug log says why: " .. ns.debugEvents[1])

  entry = ApproachHidden("hid4", 0, 9, { threatAfter = 0.5, during = function(t, token)
    if math.abs(t - 0.2) < 0.05 then FireEvent("NAME_PLATE_UNIT_REMOVED", token) end
  end })
  check(samples() == 1 and entry.res == "target", "nameplate gone while waiting: not learned (" .. tostring(entry.res) .. ")")

  -- while looting, the opening cast finishing after the pull is expected
  PLAYER.x, PLAYER.y, PLAYER.speed = nil, nil, 0
  local lootBefore = #PullRadarDB.loot
  local lootMob = { level = 30, distance = 17, hiddenTarget = true }
  add("hidloot", lootMob)
  settle(70)
  FireEvent("LOOT_OPENED", false, false)
  Tick(0.1)
  lootMob.combat, PLAYER.combat = true, true
  Tick(0.1)
  FireEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
  Tick(0.1)
  lootMob.threatOnPlayer = true
  Tick(0.1)
  FireEvent("LOOT_CLOSED")
  check(#PullRadarDB.loot == lootBefore + 1 and PullRadarDB.log[#PullRadarDB.log].res == "loot",
    "looting pull with hidden target: confirmed despite the opening cast")
  ResetWorld()

  -- many pulls inside an instance: learned about as well as with your position
  slash("forget")
  local dErr, midErr, n = 0, 0, 0
  for i = 1, 40 do
    local ld = math.random(-4, 4)
    local e, measured = ApproachHidden("inst" .. i, ld, trueRadius(ld), { threatAfter = 0.3 })
    if e.res == "learned" then
      dErr = dErr + math.abs(e.d - measured)
      midErr = midErr + math.abs(math.ceil(measured / 5) * 5 - 2.5 - measured)
      n = n + 1
    end
  end
  slash("status")
  local learned
  for i = #OUTPUT, 1, -1 do
    local a, b, c = OUTPUT[i]:match("Learned from (%d+) pulls: ([%d.]+) yd at equal level, (%-?[%d.]+) yd per level")
    if a then learned = { tonumber(a), tonumber(b), tonumber(c) } break end
  end
  check(learned and learned[1] >= 35, "most pulls inside an instance learned: " .. tostring(learned and learned[1]))
  check(n > 0 and dErr / n < 0.5 * midErr / n,
    string.format("pull distance from mark timing %.2f yd off vs middle of the step %.2f yd", dErr / math.max(n, 1), midErr / math.max(n, 1)))
  if learned then
    check(math.abs(learned[2] - 9) <= 1.0, "inside an instance: learned " .. learned[2] .. " yd at equal level, true 9")
    RESULTS[#RESULTS + 1] = string.format("Info: inside an instance, %d pulls: learned %.1f yd (true 9), %.2f yd/level (true 0.5); pull distance %.2f yd off (middle of the step: %.2f)",
      learned[1], learned[2], learned[3], dErr / math.max(n, 1), midErr / math.max(n, 1))
  end
  PLAYER.x, PLAYER.y, PLAYER.speed, PLAYER.hidden = nil, nil, nil, nil
  slash("forget")
end

RESULTS[#RESULTS + 1] = string.format("main: %d passed, %d failed", passed, failed)
