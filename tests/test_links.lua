-- Mobs that come along (Links.lua): what is shown and what is learned.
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
math.randomseed(TEST_SEED or 3)

local origCreateFrame = CreateFrame
function CreateFrame(t, n, parent)
  local f = origCreateFrame(t, n, parent)
  if parent and not parent.child then parent.child = f end
  return f
end
local function overlay(token) return UNITS[token].plate.child end
local function plus(token) -- the number next to its bar
  local friends = overlay(token).friends
  return friends:IsShown() and friends.text:GetText() or nil
end
local function slash(msg) SlashCmdList.PULLRADAR(msg) end
local function outputHas(pattern) for _, line in ipairs(OUTPUT) do if line:find(pattern) then return true end end return false end
local function add(token, data) data.level = data.level or 30; AddMob(token, data); FireEvent("NAME_PLATE_UNIT_ADDED", token) end
local function remove(token) FireEvent("NAME_PLATE_UNIT_REMOVED", token); UNITS[token] = nil end
local function settle(n) for _ = 1, n do Tick(0.1) end end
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
local ns = LoadAddon()
ns.BUILTIN_SAMPLES = {}
FireEvent("ADDON_LOADED", "PullRadar")
FireEvent("PLAYER_LOGIN")
Tick(0.1)
local db = PullRadarDB
check(db.showLinks == true and type(db.links) == "table" and ns.model.linkRadius == 10, "on by default, 10 yd at first")

---------------------------------------------------------------------------
-- With the real distance tracking: you walk up to a mob, another one stands near it
---------------------------------------------------------------------------
local function Share(gap)
  local shown = 0
  -- Sample the entire circle once per seed. Random clumps in front of
  -- the player would test the self-aggro filter instead of link detection.
  for sector = 0, 29 do
    PLAYER.x, PLAYER.y = 0, 0
    local angle = 2 * math.pi * (sector + math.random()) / 30
    add("a", { x = 42, y = 0, reach = 2.5 })
    add("b", { x = 42 + gap * math.cos(angle), y = gap * math.sin(angle), reach = 2.5 })
    while PLAYER.x < 26 do PLAYER.x = PLAYER.x + 0.66; Tick(0.1) end
    if plus("a") == "+1" then shown = shown + 1 end
    ResetWorld()
  end
  return shown / 30
end
local near, far = Share(5), Share(22)
check(near >= 0.6, "a mob 5 yd next to it is mostly found: " .. near)
check(far <= 0.05, "a mob 22 yd next to it is not: " .. far)
RESULTS[#RESULTS + 1] = string.format("Info: 16 yd before the pull, a mob 5 yd next to it is found in %d%%, one 22 yd next to it in %d%%", 100 * near, 100 * far)

-- The identical range history of mirror images cannot tell 2 yd from 18 yd.
for _,side in ipairs({10,-10}) do
  PLAYER.x,PLAYER.y=0,0
  add("a",{x=42,y=8,reach=2.5,isTarget=true})
  add("b",{x=42,y=side,reach=2.5})
  for i=1,40 do PLAYER.x=i*0.7; Tick(0.1) end
  check(not plus("a"), "ambiguous side is hidden, offset "..side)
  ResetWorld()
end

-- ... and learns from it: you run up, a notices you, b (gap yards from it) comes along
local function Learned(gap)
  local learned = 0
  -- Sample the entire circle once per seed. Random clumps in front of
  -- the player would test the self-aggro filter instead of link detection.
  for sector = 0, 29 do
    PLAYER.x, PLAYER.y = 0, 0
    local angle = 2 * math.pi * (sector + math.random()) / 30
    add("a", { x = 40, y = 0, reach = 2.5, isTarget = true, guid = "Creature-0-1-2-3-100-A" })
    add("b", { x = 40 + gap * math.cos(angle), y = gap * math.sin(angle), reach = 2.5, guid = "Creature-0-1-2-3-200-B" })
    while 40 - PLAYER.x > ns.PredictRadius(0) do PLAYER.x = PLAYER.x + 0.7; Tick(0.1) end
    UNITS.a.combat, UNITS.a.target, PLAYER.combat = true, "player", true
    for step = 1, 40 do
      if step == 5 then UNITS.b.combat, UNITS.b.target = true, 'player' end
      Tick(0.1)
    end
    if db.links[1] and db.links[1].came then learned = learned + 1 end
    ResetWorld()
    ns.ForgetLearned() -- each trial starts from the same model
  end
  slash("forget")
  return learned / 30
end
local learned5, learned8 = Learned(5), Learned(8)
check(learned5 + learned8 >= 0.2, "a pull about 3 s after the camp showed up is learned from")
RESULTS[#RESULTS + 1] = string.format("Info: running up and pulling, a friend 5 yd away is learned in %d%%, one 8 yd away in %d%%", 100 * learned5, 100 * learned8)

---------------------------------------------------------------------------
-- From here on positions are exact: only the rules count
---------------------------------------------------------------------------
PLAYER.x, PLAYER.y = 0, 0
local blind = false
function ns.MeasureMob(unit, state)
  local u = UNITS[unit]
  local d = math.sqrt((u.x - PLAYER.x) ^ 2 + (u.y - PLAYER.y) ^ 2)
  state.lo, state.hi = math.max(0, d - 2.5), d + 2.5
  state.particles = not blind and { { u.x, u.y, 0, 0, 0 } } or nil
  return d, d, d
end

add("a", { x = 20, y = 0 })
add("b", { x = 28, y = 0 })
add("c", { x = 20, y = 9 })
add("far", { x = 20, y = -12 })
settle(20)
check(plus("a") == "+2", "two within 10 yd: " .. tostring(plus("a")))
check(plus("b") == "+1" and plus("far") == nil, "each mob shows its own number")
UNITS.c.combat = true
settle(10)
check(plus("a") == "+1", "a mob that already fights does not count")
UNITS.c.combat = false
UNITS.a.combat = true
settle(10)
check(plus("a") == nil and plus("b") == nil, "a mob in a fight shows nothing and does not count")
UNITS.a.combat = false
settle(20)
blind = true
settle(10)
check(plus("a") == nil, "position hidden (instances): nothing")
blind = false
settle(20)
check(plus("a") == "+2", "... and back again")
slash("chain")
settle(6)
check(db.showLinks == false and plus("a") == nil, "/pr chain turns it off")
slash("")
ns.optionControls.showLinks.scripts.OnClick()
slash("")
settle(20)
check(db.showLinks and plus("a") == "+2", "the check box in the options turns it on")
slash("off")
settle(6)
check(plus("a") == nil, "/pr off hides it")
slash("on")
slash("focus")
settle(20)
check(plus("a") == nil, "only target and mouseover: not on others")
UNITS.a.isTarget = true
settle(20)
check(plus("a") == "+2", "... but on the target")
slash("focus")
PLAYER.x = -16
settle(20)
check(overlay("a").targetAlpha ~= 1 and plus("a") == "+2", "your target shows it before its bar appears")
check(plus("b") == nil, "... others do not")
PLAYER.x = 0
remove("b")
settle(10)
check(plus("a") == "+1", "a mob that is gone does not count")
slash("hud")
settle(6)
check(ns.hudBar.yardsText:GetText():find("+1|r  6 yd", 1, true), "the extra bar shows it too: " .. ns.hudBar.yardsText:GetText())
slash("hud")
slash("debug")
settle(6)
slash("debug")
ResetWorld()

-- who helps whom
local function Pair(one, two)
  one.x, one.y, two.x, two.y = 20, 0, 24, 0
  add("a", one)
  add("b", two)
  settle(20)
  local shown = plus("a") == "+1"
  ResetWorld()
  return shown
end
check(Pair({ type = 7, name = "Scout" }, { type = 7, name = "Mage" }), "two humanoids: yes")
check(not Pair({ type = 7 }, { type = 6 }), "a humanoid and an undead: no")
check(not Pair({ type = 1, name = "Wolf", family = "Wolf" }, { type = 1, name = "Bear", family = "Bear" }), "a wolf and a bear: no")
check(Pair({ type = 1, name = "Wolf", family = "Wolf" }, { type = 1, name = "Old Wolf", family = "Wolf" }), "two wolves: yes")
check(not Pair({ type = 4 }, { type = 4 }), "two elementals: not before it was seen")
check(not Pair({ type = false, name = "Thing" }, { type = false, name = "Thing" }), "type unknown: no")
check(not Pair({ type = 7, name = SECRET }, { type = 7 }), "hidden name: no")

-- A summoned pet and its owner are a fixed pair. No type or distance match is needed.
do
  local owner = "Creature-0-1-2-3-140-A"
  add("a", {x=20, y=0, type=7, name="Warlock", guid=owner, isTarget=true})
  add("b", {x=52, y=0, type=3, name="Imp", ownerGUID=owner, isMouseover=true})
  slash("hud")
  slash("debug")
  settle(10)
  check(plus("a")=="+1" and plus("b")=="+1", "owner and imp 32 yd apart count each other")
  check(ns.hudBar.yardsText:GetText():find("+1|r",1,true), "fixed companion in the HUD")
  slash("debug")
  slash("hud")
  add("c", {x=22, y=0, type=7, name="Scout"})
  settle(6)
  check(plus("a")=="+2" and plus("c")=="+1", "ordinary neighbor and pet stack once on the correct owner")
  remove("c")
  UNITS.b.combat=true
  settle(6)
  check(not plus("a"), "an already fighting pet does not count")
  UNITS.b.combat=false
  UNITS.b.dead=true
  settle(6)
  check(not plus("a"), "dead pet does not count")
  UNITS.b.dead=false
  UNITS.b.controlled=true
  settle(6)
  check(not plus("a"), "player-controlled pet does not count")
  remove("b")
  add("b", {x=23, y=0, type=7, ownerGUID=owner})
  settle(6)
  check(plus("a")=="+1", "a nearby same-type pet counts only once")
  remove("b")
  add("b", {x=52, y=0, type=3, name="Imp", ownerGUID="Creature-0-1-2-3-140-B"})
  settle(6)
  check(not plus("a"), "different spawn of the same warlock is not the owner")
  UNITS.b.ownerGUID, UNITS.b.controller = SECRET, SECRET
  settle(6)
  check(not plus("a"), "hidden ownership does not imply a pet")
  local guidAPI, controllerAPI = UnitOwnerGUID, UnitIsOwnerOrControllerOfUnit
  UnitOwnerGUID = function() error("ownership unavailable") end
  UnitIsOwnerOrControllerOfUnit = nil
  settle(6)
  check(not plus("a"), "restricted and missing APIs are safe")
  UnitOwnerGUID, UnitIsOwnerOrControllerOfUnit = guidAPI, controllerAPI
  UNITS.b.ownerGUID, UNITS.b.controller = nil, "a"
  UNITS.b.name, UNITS.b.reaction = SECRET, 4
  PLAYER.instanceType="party"
  blind=true
  slash("debug")
  settle(6)
  check(plus("a")=="+1", "explicit control works without names, positions or a hostile pet bar")
  UNITS.a.level=SECRET
  settle(6)
  check(plus("a")=="+1", "focused owner needs no distance measurement")
  UNITS.a.level=30
  slash("debug")
  slash("chain")
  settle(6)
  check(not plus("a"), "chain toggle hides confirmed companions too")
  slash("chain")
  PLAYER.instanceType, blind = nil, false
  remove("b")
  settle(6)
  check(not plus("a"), "removed pet clears the count")
  AddMob("apet", {name="Voidwalker", ownerGUID=owner, type=3})
  settle(6)
  check(plus("a")=="+1", "a confirmed live pet token alone is enough")
  add("b", {x=32, y=0, type=3, name="Voidwalker", ownerGUID=owner})
  settle(6)
  check(plus("a")=="+1", "pet token and nameplate are one pet")
  ResetWorld()
end

---------------------------------------------------------------------------
-- Learning
---------------------------------------------------------------------------
local function guid(id, spawn) return "Creature-0-1-2-3-" .. id .. "-" .. spawn end
-- You pull a; b (gap yards from it) comes along after "delay" seconds, or not at all.
local function Pull(gap, delay, options)
  options = options or {}
  local x = options.at or 22
  add("a", { x = x, y = 0, type = options.type or 7, name = "Puller", guid = guid(100, "A"), isTarget = true })
  add("b", { x = x + gap, y = 0, type = options.type or 7, name = "Friend", guid = guid(options.id or 200, "B"),
             ownerGUID = options.pet and guid(100, "A") or nil })
  settle(30) -- you mostly pull a few seconds after a camp shows up
  if options.reset then UNITS.b.combat = true; settle(5); UNITS.b.combat = false; settle(35) end
  if options.fighting then PLAYER.combat = true; settle(2) end
  UNITS.a.combat, PLAYER.combat = true, true
  if options.hideOwner then UNITS.b.ownerGUID, UNITS.b.controller = SECRET, SECRET end
  if not options.notYours then UNITS.a.target = "player" end
  for step = 1, 40 do
    if delay and step >= delay * 10 and UNITS.b then UNITS.b.combat, UNITS.b.target = true, options.otherTarget or 'player' end
    if options.walkTo and step >= (options.walkAt or 1) then PLAYER.x = options.walkTo end
    if options.dies and step == 10 then remove("a") end
    Tick(0.1)
  end
  PLAYER.x = 0
  ResetWorld()
end
-- what the pull log says about it (then the log is emptied for the next one)
local function Logged()
  local found
  for i = #db.log, 1, -1 do
    if db.log[i].res == "link" then found = db.log[i]; break end
  end
  wipe(db.log)
  return found or { near = {} }
end
local function Row() return Logged().near[1] or {} end
wipe(db.log)

Pull(8, 0.1, {pet=true})
check(#db.links==0 and Row().res=="bound", "a pet cannot teach the social radius")
Pull(8, 0.1, {pet=true, hideOwner=true})
check(#db.links==0 and Row().res=="bound", "combat restrictions cannot turn a confirmed pet into a social observation")
slash("chain")
Pull(8, 1, {pet=true})
check(#db.links==0 and Row().res=="bound", "disabling the display still excludes pets from learning")
slash("chain")

Pull(8, 1.5)
local link = db.links[1] or {}
check(#db.links == 1 and link.came and link.d == 8 and link.a == "100" and link.b == "200", "came along after 1.5 s: learned")
check(link.an == "Puller" and link.bn == "Friend" and link.t == 7, "... with names and type")
check(ns.debugEvents[1] and ns.debugEvents[1]:find("Came along: Friend, 8.0 yd"), "... and in the debug window: " .. ns.debugEvents[1])
local logged = Logged()
local row = logged.near[1] or {}
check(logged.why == nil and logged.mob == "Puller" and logged.grp == 1 and logged.shift == 0 and #logged.near == 1, "... and in the pull log")
check(row.res == "came" and row.n == "Friend" and row.ty == 7 and row.d == 8 and row.out == 16 and row.at >= 1 and row.at <= 2,
  "... who came along, from where and when")
Pull(8, 0.1)
check(#db.links == 2 and db.links[2].came, "at the same moment: learned as well")
logged = Logged()
check(logged.grp == 2 and logged.near[1].res == "came" and logged.near[1].at == 0, "... in the log: two at once, at once")
Pull(8)
check(#db.links == 3 and not db.links[3].came, "stayed: learned as well")
check(Row().res == "stayed", "... in the log too")
Pull(8, 3.8)
check(#db.links == 4 and not db.links[4].came, "much later: that was something else")
local before = #db.links
wipe(db.log)
Pull(30, 1)
logged = Logged()
check(#db.links == before and logged.why == "nobody" and logged.near[1].res == "far", "far away: says nothing (log: far)")
Pull(8, 1, { fighting = true })
check(#db.links == before and Logged().res == nil, "a pull during a fight: nothing (not in the log)")
Pull(8, 1, { notYours = true })
check(#db.links == before and Logged().why == "notYours", "not your pull: nothing (log: not yours)")
Pull(8, 1, {otherTarget="unrelated"})
check(#db.links == before and Row().res == "notYours", "foreign combat is not a link or a negative")
Pull(8, 1, {otherTarget="pet"})
local confirmed = Logged()
check(#db.links == before+1 and confirmed.hits==1 and confirmed.near[1].predicted, "pet aggro confirms and scores the prediction")
table.remove(db.links)
ns.FitLinks()
Pull(8, 1.5, { walkTo = 18 })
check(#db.links == before and Row().res == "close", "you came close to the other mob yourself: nothing (log: close)")
Pull(8, 2.5, { walkTo = 18, walkAt = 5 })
logged = Logged()
check(#db.links == before and logged.why == "nobody" and logged.near[1].res == "closer", "... also before it came (log: closer)")
Pull(8, 2, { dies = true })
check(#db.links == before and Logged().why == "died", "dead at once: nothing (log: died)")
GROUP.party = true
Pull(8, 1)
GROUP.party = false
check(#db.links == before and Logged().res == nil, "in a group: nothing (not in the log)")
blind = true
Pull(8, 0.1)
blind = false
logged = Logged()
check(#db.links == before and logged.why == "unmeasured" and #logged.near == 2, "no candidate positions: nothing (log: unmeasured)")
slash("status")
check(outputHas("Estimated assist radius of %d+%.%d yd from 4 nearby mobs"), "/pr status tells about it")
slash("forget")
check(#db.links == 0 and ns.model.linkRadius == 10, "/pr forget forgets it")

-- whether the other mob could have noticed you itself (the radius is 14 yd here)
Pull(4.5, 1, { at = 10 })
check(#db.links == 1 and db.links[1].came, "noticed 4 yd closer than expected: a mob 4.5 yd behind it counts")
Pull(1, 1, { at = 10 })
check(#db.links == 1 and Row().res == "close", "... one 1 yd behind it does not")
Pull(1.5, 1)
check(#db.links == 2 and db.links[2].came, "attacked from 22 yd: a mob right behind it is still far outside its radius")
Pull(8, 1, { reset = true })
check(#db.links == 2 and Row().res == "reset", "a mob that just left a fight: nothing")
wipe(db.links)
ns.FitLinks()

-- what it changes
local function Shown(kind, id)
  add("a", { x = 20, y = 0, type = kind, guid = guid(100, "A") })
  add("b", { x = 24, y = 0, type = kind, guid = guid(id, "B") })
  settle(20)
  local shown = plus("a") == "+1"
  ResetWorld()
  return shown
end
Pull(5, 1, { type = 4 })
check(Shown(4, 200), "an elemental that came along once: shown from then on")
check(not Shown(4, 300), "... but not others")
for i = 1, 2 do Pull(5, nil, { id = 400 }) end
check(Shown(7, 400), "a humanoid that stayed twice: still shown")
Pull(5, nil, { id = 400 })
check(not Shown(7, 400), "three times: not anymore")
Pull(5, 1, { id = 400 })
Pull(5, 1, { id = 400 })
check(Shown(7, 400), "then it came along twice: shown again")

wipe(db.links)
for i = 1, 40 do db.links[i] = { a = "1", b = "2", d = 6 + i % 10, came = true } end
for i = 1, 20 do db.links[#db.links + 1] = { a = "1", b = "2", d = 17 + i % 5 } end
ns.FitLinks()
check(ns.model.linkRadius >= 14 and ns.model.linkRadius <= 18, "friends come from up to 15 yd: " .. ns.model.linkRadius)
wipe(db.links)
for i = 1, 20 do db.links[i] = { a = "1", b = "2", d = 2 + i % 4, came = true } end
for i = 1, 40 do db.links[#db.links + 1] = { a = "1", b = "2", d = 7 + i % 8 } end
ns.FitLinks()
check(ns.model.linkRadius >= 5 and ns.model.linkRadius <= 7.5, "friends come from up to 5 yd: " .. ns.model.linkRadius)
wipe(db.links)
for i = 1, 60 do db.links[i] = { a = "1", b = tostring(i + 10), d = 8 } end
ns.FitLinks()
check(ns.model.linkRadius == 10, "mobs that never come along say nothing about the distance")
for i = 1, 300 do db.links[i] = { a = "1", b = "2", d = 8 } end
Pull(8, 1)
check(#db.links == 300 and db.links[300].came, "the list does not grow forever")

RESULTS[#RESULTS + 1] = string.format("links: %d passed, %d failed", passed, failed)
