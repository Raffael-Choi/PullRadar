-- Group pulls, stealth radius, walk-bys, colors and the extra bar.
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
math.randomseed(TEST_SEED or 11)

local origCreateFrame = CreateFrame
function CreateFrame(t, n, parent)
  local f = origCreateFrame(t, n, parent)
  if parent and not parent.child then parent.child = f end
  return f
end
local function overlay(token) return UNITS[token].plate.child end
local function fill(token) local o = overlay(token); if o and o.targetAlpha == 1 then return o.targetFill end end
local function near(a, b, tol) return a ~= nil and math.abs(a - b) < (tol or 0.02) end
local function slash(msg) SlashCmdList.PULLRADAR(msg) end
local function lastOutput() return OUTPUT[#OUTPUT] or "" end
local function outputHas(pattern) for _, line in ipairs(OUTPUT) do if line:find(pattern) then return true end end return false end
local function add(token, data) AddMob(token, data); FireEvent("NAME_PLATE_UNIT_ADDED", token) end
local function remove(token) FireEvent("NAME_PLATE_UNIT_REMOVED", token); UNITS[token] = nil end
local function settle(n) for _ = 1, (n or 15) do Tick(0.1) end end
local function ResetWorld()
  for token in pairs(UNITS) do FireEvent("NAME_PLATE_UNIT_REMOVED", token) end
  wipe(UNITS)
  PLAYER.combat = false
  NOW = NOW + 5
  Tick(0.1)
end

for id, range in pairs({ [8149] = 5, [9606] = 10, [4559] = 15, [4388] = 20, [13289] = 25,
                         [835] = 30, [1399] = 35, [4945] = 40 }) do
  ITEM_EXISTS[id], ITEM_CACHED[id] = true, true
  ITEM_RANGE[id] = range
end

-- Saved settings of someone who already uses the extra bar
PullRadarDB = { dbVersion = 1, hud = true, windows = { hud = { x = 50, y = -20 } } }
local ns = LoadAddon()
ns.BUILTIN_SAMPLES = {}
FireEvent("ADDON_LOADED", "PullRadar")
FireEvent("PLAYER_LOGIN")
Tick(0.1)

---------------------------------------------------------------------------
-- The extra bar is there again after logging in
---------------------------------------------------------------------------
local db = PullRadarDB
check(ns.hudFrame, "the extra bar is created when it was on")
local p = ns.hudFrame.points[1]
check(p and p[1] == "CENTER" and p[4] == 50 and p[5] == -20, "the extra bar is where it was moved to")
check(type(db.passes) == "table" and type(db.stealth) == "table", "lists for walk-bys and stealth pulls exist")
slash("hud")
check(db.hud == false, "/pr hud turns it off")

---------------------------------------------------------------------------
-- A full bar means: it attacks now. Not earlier (no safety margin on top of the radius).
---------------------------------------------------------------------------
check(ns.GetShownRadius(14, false, false) == 14, "the bar is full exactly at the learned radius")
check(ns.GetFill(14.1, 14) < 1 and ns.GetFill(14, 14) == 1, "... and not a moment before")

---------------------------------------------------------------------------
-- Pulls by others in your group are not logged
---------------------------------------------------------------------------
local function Approach(token, data, radius, target)
  data.distance = 30
  add(token, data)
  Tick(0.1)
  while data.distance > radius do
    data.distance = data.distance - 0.7
    if data.distance > radius then Tick(0.1) end
  end
  data.combat, data.target = true, target
  PLAYER.combat = true
  Tick(0.1)
  ResetWorld()
end
local function logSize() return #db.log end

local before = logSize()
Approach("solo", { level = 30 }, 11)
check(logSize() == before + 1 and db.log[#db.log].res == "target", "alone: a pull that goes for someone else is logged")
GROUP.party = true
before = logSize()
Approach("group1", { level = 30 }, 11)
Approach("group2", { level = 30, hiddenTarget = true }, 11)
check(logSize() == before and #db.samples == 0, "in a group: not logged and not learned")
add("group3", { level = 30, distance = 22 })      -- stands there, someone pulls it
settle(70)
UNITS.group3.combat, PLAYER.combat = true, true
Tick(0.1)
check(logSize() == before and ns.debugEvents[1]:find("went for someone else"), "pulled from afar by the group: " .. ns.debugEvents[1])
ResetWorld()
Approach("group4", { level = 30 }, 11, "player")
check(logSize() == before + 1 and #db.samples == 1, "in a group: your own pull is learned and logged")
Approach("group5", { level = 30 }, 11, "pet")
check(logSize() == before + 2 and db.log[#db.log].how == "pet", "in a group: a pull on your pet is logged")
GROUP.party = false
slash("forget")

---------------------------------------------------------------------------
-- Stealth
---------------------------------------------------------------------------
local function stealthFill()
  add("look", { level = 30, distance = 12 })      -- 12.5 yd
  settle(2)
  local value = fill("look")
  ResetWorld()
  return value
end
PLAYER.stealthed = true
for i = 1, 3 do Approach("sneak" .. i, { level = 30 }, 4, "player") end
check(#db.samples == 0 and #db.stealth == 3, "stealth pulls are kept apart, were " .. #db.stealth)
check(db.log[#db.log].res == "stealth", "... and logged as such")
check(ns.model.stealthShare == 1 and near(stealthFill(), 1), "three of them: still the normal radius")
Approach("sneak4", { level = 30 }, 4, "player")
check(near(ns.model.stealthShare, 2.5 / 14), "four at 2.5 yd: 18 % of 14 yd, was " .. ns.model.stealthShare)
check(outputHas("while stealthed: mob %+0 levels, 2.5 yd away. While stealthed, bars now use 18%%"), "chat message: " .. lastOutput())
check(near(stealthFill(), (2.5 + 15 - 12.5) / 15), "stealthed: the bar uses the shorter radius")
check(ns.PredictRadius(0) == 14, "the normal radius is not touched")
PLAYER.stealthed = false
check(near(stealthFill(), 1), "not stealthed: the normal radius")
slash("status")
check(outputHas("While stealthed: 18%% of the normal radius %(from 4 stealth pulls"), "/pr status shows it")

PLAYER.stealthed = true
Approach("sneakfar", { level = 30 }, 19, "player")
check(#db.stealth == 4, "noticed far beyond the normal radius: not because of you")
Approach("sneakcast", { level = 30 }, 4, "pet")
check(#db.stealth == 4, "stealthed, but it went for your pet: not learned")
PLAYER.stealthed = false
local realStealthed = IsStealthed
IsStealthed = function() return SECRET end
Approach("sneakunsure", { level = 30 }, 4, "player")
check(#db.stealth == 4 and #db.samples == 0, "the game hides whether you are stealthed: nothing learned")
IsStealthed = realStealthed
slash("forget")
check(#db.stealth == 0 and ns.model.stealthShare == 1, "/pr forget also forgets stealth pulls")

---------------------------------------------------------------------------
-- Walk-bys
---------------------------------------------------------------------------
-- You walk past a mob at (0, side), 60 yd along the x axis at 7 yd/s.
local function WalkBy(token, side, data)
  data = data or {}
  data.level, data.x, data.y, data.reach = 30, 0, side, 2
  PLAYER.x, PLAYER.y = -30, 0
  add(token, data)
  settle(70)   -- (a fresh spawn ignores you)
  while PLAYER.x < 30 do
    PLAYER.x = PLAYER.x + 0.7
    Tick(0.1)
  end
  remove(token)
end
local passes = db.passes
WalkBy("pass1", 12, { guid = "A" })               -- closest: 10 yd
check(#passes == 1 and passes[1].ld == 0 and passes[1].d >= 9.5 and passes[1].d <= 13,
  "a mob let you pass at 10 yd: learned " .. tostring(passes[1] and passes[1].d))
WalkBy("pass1", 12, { guid = "A" })
check(#passes == 1, "the same mob again: counts only once")
NOW = NOW + 700
WalkBy("pass1", 12, { guid = "A" })
check(#passes == 2, "... until ten minutes later")
WalkBy("pass2", 30, { guid = "B" })
check(#passes == 2, "passing at 28 yd says nothing")
PLAYER.stealthed = true
WalkBy("pass3", 12, { guid = "C" })
PLAYER.stealthed = false
check(#passes == 2, "stealthed: no walk-by")
PLAYER.taxi = true
WalkBy("passtaxi", 12, { guid = "T" })
PLAYER.taxi = nil
check(#passes == 2, "on a flight path: no walk-by")
PLAYER.hidden = true
WalkBy("pass4", 12, { guid = "D" })
PLAYER.hidden = nil
check(#passes == 2, "position unknown (instances): no walk-by")
PLAYER.x, PLAYER.y = -30, 0
add("pass5", { level = 30, x = 0, y = 12, reach = 2, guid = "E" })
settle(70)
while PLAYER.x < 5 do PLAYER.x = PLAYER.x + 0.7; Tick(0.1) end
UNITS.pass5.combat = true
Tick(0.1)
remove("pass5")
check(#passes == 2, "a mob that got into a fight: no walk-by")
check(#db.log <= 300 and db.log[#db.log].res ~= "pass", "walk-bys are not logged")
slash("status")
check(outputHas("0 non%-pulls, 2 walk%-bys and 0 built%-in"), "/pr status counts them")
PLAYER.x, PLAYER.y = nil, nil
ResetWorld()
slash("forget")
check(#passes == 0, "/pr forget also forgets walk-bys")

-- what they do to the radius
local function Radius() ns.FitModel(); return ns.PredictRadius(0) end
for _ = 1, 8 do passes[#passes + 1] = { ld = 0, d = 9 } end
check(Radius() == 14, "with hardly any pulls, walk-bys change nothing")
for i = 1, 30 do db.samples[i] = { ld = 0, d = 10 + i % 5, lo = 5, hi = 20 } end   -- 10 to 14 yd
local with = Radius()
wipe(passes)
local without = Radius()
check(with < without - 0.1, string.format("mobs that let you pass at 9 yd: smaller radius (%.2f < %.2f)", with, without))
for _ = 1, 200 do passes[#passes + 1] = { ld = 0, d = 9 } end
check(Radius() > without - 2, "... but even 200 of them (walls?) cost less than 2 yd, were " .. without - Radius())
wipe(passes)
for _ = 1, 200 do passes[#passes + 1] = { ld = 0, d = 6 } end
check(near(Radius(), without, 0.05), "passing far inside the radius does not count (a wall, or a passive mob)")
wipe(passes)
for _ = 1, 50 do passes[#passes + 1] = { ld = 0, d = 30 } end
check(near(Radius(), without, 0.05), "passing far away changes nothing, was " .. Radius() - without)
wipe(passes)
wipe(db.samples)

-- Simulated play: mobs with a radius of 10 yd on average. You run into those that notice you
-- early more often, so pulls alone come out too big; walk-bys correct that.
for _ = 1, 400 do
  local radius, closest = 10 + ns.Noise(2.5), 4 + 16 * math.random()
  if closest < radius then
    if #db.samples < 150 then db.samples[#db.samples + 1] = { ld = 0, d = radius, lo = radius - 5, hi = radius + 5 } end
  elseif #passes < 150 then
    passes[#passes + 1] = { ld = 0, d = closest }
  end
end
with = Radius()
local keep = { unpack(passes) }
wipe(passes)
without = Radius()
check(math.abs(with - 10) < math.abs(without - 10),
  string.format("walk-bys bring the radius closer to the true 10 yd: %.2f, without %.2f", with, without))
RESULTS[#RESULTS + 1] = string.format("Info: pulls alone: %.2f yd, with %d walk-bys: %.2f yd (true 10)", without, #keep, with)
slash("forget")

---------------------------------------------------------------------------
-- Colors for color-blind players
---------------------------------------------------------------------------
PLAYER.stealthed = true
add("color", { level = 30, distance = 3 })
settle(10)
local function barColor() return overlay("color").bar.barColor end
check(barColor()[1] == 1 and barColor()[2] < 0.25, "normally a full bar is red")
slash("colors")
settle(2)
check(db.colorblind and near(barColor()[1], 1) and near(barColor()[2], 0.5) and near(barColor()[3], 0),
  "/pr colors: a full bar is orange at once")
local r, g, b = ns.FillColor(0)
check(b > r and b > g, "... and an empty one blue")
ns.Flash()
slash("colors")
settle(2)
check(not db.colorblind and barColor()[2] < 0.25, "/pr colors again: red")
slash("")
ns.optionControls.colorblind.scripts.OnClick()
settle(2)
check(near(barColor()[2], 0.5), "the switch in the options works at once too")
slash("")
slash("reset")
settle(2)
check(not db.colorblind and barColor()[2] < 0.25, "/pr reset: red again")
ResetWorld()

---------------------------------------------------------------------------
-- The look of the bars
---------------------------------------------------------------------------
add("look", { level = 30, distance = 17 })
settle(5)
local look = overlay("look")
check(look.width == 90 and look.height == 10 and look.bar.texture:find("UI%-StatusBar"), "size and texture at first")
check(look.top.border.TOPLEFT:IsShown() and not look.outline:IsShown(), "... with the game's border")
check(look.yardsText:GetText() == "", "... and no yards")
db.showYards = true
settle(2)
check(look.yardsText:GetText() == "4 yd", "yards left, if you want them: " .. tostring(look.yardsText:GetText()))
slash("")
local controls = ns.optionControls
controls.barBorder.Step(1)
check(db.barBorder == "thin" and look.outline:IsShown() and not look.top.border.LEFT:IsShown(), "thin border, at once")
controls.barBorder.Step(1)
check(db.barBorder == "none" and not look.outline:IsShown() and not look.top.border.LEFT:IsShown(), "no border")
controls.barBorder.Step(1)
check(db.barBorder == "wow" and look.top.border.LEFT:IsShown(), "... and around again")
controls.barLength:SetValue(120)
controls.barThickness:SetValue(16)
check(look.width == 120 and look.height == 16, "width and thickness, at once")
local full = #ns.BarTextures()
local media = LibStub:NewLibrary("LibSharedMedia-3.0", 1)
function media:List() return { "Blizzard", "Fancy" } end
function media:Fetch(_, name, quiet)
  return name == "Fancy" and "Interface\\AddOns\\Fancy\\bar" or (not quiet and "default") or nil
end
check(#ns.BarTextures() == full + 1, "textures from other addons, each only once")
controls.barTexture.Step(-1)
check(db.barTexture == "Fancy" and look.bar.texture:find("Fancy"), "one of them")
settle(2)
check(look.colorKey, "... gets the bar's color")
function media:Fetch() end
function media:List() return {} end
ns.ApplyBars()
check(look.bar.texture:find("UI%-StatusBar"), "that addon is gone: the first texture again")
controls.barTexture.Step(1)
check(db.barTexture == "Blizzard Raid Bar", "... and the choice goes on from there")
slash("reset")
check(look.width == 90 and db.barTexture == "Blizzard", "/pr reset: as at first")
slash("")
ResetWorld()

---------------------------------------------------------------------------
-- Extra bar
---------------------------------------------------------------------------
add("danger1", { level = 30, distance = 22, name = "Wolf" })
add("danger2", { level = 30, distance = 17, name = "Bear" })
settle(5)
local bar = ns.hudBar
check(not bar:IsShown(), "extra bar off: not shown")
slash("hud")
check(lastOutput():find("Extra bar: on"), "/pr hud")
settle(10)
local yards, name = bar.yardsText, bar.nameText
check(bar:IsShown() and near(bar.targetFill, fill("danger2")), "it shows the most dangerous mob")
check(name:GetText() == "Bear" and yards:GetText() == "4 yd", "with name and yards left: " .. tostring(name:GetText()) .. ", " .. tostring(yards:GetText()))
UNITS.danger1.distance = 8
settle(5)
check(name:GetText() == "Wolf" and yards:GetText() == "0 yd", "another mob gets more dangerous: " .. name:GetText())
check(bar.glow:IsShown(), "full: it glows")
slash("focus")
settle(5)
check(bar:IsShown() and fill("danger1") == nil, "only target and mouseover: the extra bar still shows all mobs")
slash("focus")
UNITS.danger1.name = SECRET
settle(2)
check(name:GetText() == "", "hidden name: none shown")
ResetWorld()
settle(15)
check(not bar:IsShown(), "no mob: it disappears")
add("danger3", { level = 30, distance = 8 })
settle(5)
check(bar:IsShown() and near(bar:IsShown() and bar.value, 1), "a new mob: it is full right away")
slash("off")
settle(15)
check(not bar:IsShown(), "/pr off hides it as well")
slash("on")
slash("hud")
settle(15)
check(db.hud == false and not bar:IsShown(), "/pr hud turns it off")
ResetWorld()

---------------------------------------------------------------------------
-- Moving the windows
---------------------------------------------------------------------------
slash("move")
check(not ns.IsMoving() and lastOutput():find("Turn on the extra bar"), "nothing to move: " .. lastOutput())
slash("hud")
slash("move")
settle(5)
check(ns.IsMoving() and ns.hudFrame.mouseEnabled and ns.hudFrame.strata == "DIALOG", "/pr move: it can be dragged, above the options")
slash("hud")
check(not ns.IsMoving() and not ns.hudFrame.mouseEnabled and ns.hudFrame.strata == "MEDIUM", "turned off while moving: catches no clicks")
slash("hud")
slash("move")
settle(5)
check(bar:IsShown() and name:GetText() == "Drag to move", "the extra bar shows while moving, without any mob")
ns.hudFrame.GetCenter = function() return 620, 300 end
ns.hudFrame.scripts.OnDragStop(ns.hudFrame)
check(db.windows.hud.x == 120 and db.windows.hud.y == -100, "its new place is saved")
p = ns.hudFrame.points[1]
check(#ns.hudFrame.points == 1 and p[4] == 120 and p[5] == -100, "... and used")
slash("move")
settle(15)
check(not ns.IsMoving() and not ns.hudFrame.mouseEnabled and not bar:IsShown(), "/pr move again: clicks go through, the bar is gone")
slash("reset")
check(next(db.windows) == nil and ns.hudFrame.points[1][5] == 180, "/pr reset: back to the first place")
check(db.hud == false, "... and off")

---------------------------------------------------------------------------
-- Options window
---------------------------------------------------------------------------
slash("hud")
ns.hudFrame.GetCenter = function(self) return 620 / self.scale, 300 / self.scale end
ns.hudFrame.scripts.OnDragStop(ns.hudFrame)
slash("")
local window, pages = ns.optionsWindow, ns.optionPages
check(window:IsShown() and #pages == 5 and pages[1].frame:IsShown() and not pages[2].frame:IsShown(), "it opens on the first of five pages")
controls.hudScale:SetValue(2)
check(db.hudScale == 2 and ns.hudFrame.scale == 2, "size of the extra bar")
p = ns.hudFrame.points[1]
check(p[4] == 60 and p[5] == -50, "... which stays where it is on the screen")
ns.hudFrame.scripts.OnDragStop(ns.hudFrame)
check(db.windows.hud.x == 120 and db.windows.hud.y == -100, "... also when it is moved then")
for i, page in ipairs(pages) do
  page.button.scripts.OnClick(page.button)
  local open = 0
  for _, other in ipairs(pages) do if other.frame:IsShown() then open = open + 1 end end
  check(page.frame:IsShown() and open == 1, "page " .. i .. " shows alone")
  check(page.frame.used <= 590 - 66 - 16, "... and fits into the window, needs " .. page.frame.used)
end
pages[2].button.scripts.OnClick()
NOW = 6000.6
Tick(0.1)
local previewBar
for free in pairs(ns.freeBars) do if free ~= ns.hudBar and free.targetFill then previewBar = free end end
check(previewBar and previewBar.targetFill > 0.1 and previewBar.targetFill < 0.3, "the preview fills up")
NOW = 6005
Tick(0.1)
check(previewBar.targetFill == 1, "... and is full for a moment")
pages[4].button.scripts.OnClick()
NOW = 6000.6
Tick(0.1)
local hudPreview
for free in pairs(ns.freeBars) do if free ~= ns.hudBar and free.nameText then hudPreview = free end end
check(hudPreview and hudPreview.targetFill < 0.3 and hudPreview.scale == 2, "the extra bar has a preview too, in its size")
pages[1].button.scripts.OnClick()
local function texts(frame, list)
  list = list or {}
  for _, fs in ipairs(frame.fontStrings or {}) do list[#list + 1] = fs:GetText() end
  return list
end
wipe(db.log)
db.log[1] = { res = "learned", mob = "Old Wolf", ld = 0, d = 9 }
for i = 1, 6 do db.log[#db.log + 1] = { res = i % 2 == 0 and "learned" or "action", mob = "Bear " .. i, ld = i, d = 10 + i, zone = "Felwood" } end
settle(6)
local found, spawned = {}, {}
for _, f in ipairs(ALL_FRAMES) do
  for _, text in ipairs(texts(f)) do found[tostring(text)] = true end
end
check(found["Bear 6"] and found["+6"] and found["16.0 yd"] and found["Felwood"] and found["Old Wolf"] and not found["Bear 5"],
  "the overview lists the last learned pulls")
window.scripts.OnDragStop(window)
check(db.windows.options ~= nil, "the window remembers its place")
slash("")
check(not window:IsShown(), "/pr closes it")
slash("reset")

RESULTS[#RESULTS + 1] = string.format("features: %d passed, %d failed", passed, failed)
