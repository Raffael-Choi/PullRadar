-- Exercises the shipped model and real event handlers with a simulated client.
local passed, failed = 0, 0
RESULTS = {}
local function check(ok, name)
  if ok then passed = passed + 1 else
    RESULTS[#RESULTS+1] = "FAIL: " .. name
    failed = failed + 1
  end
end

local function add(token, data)
  data.level = data.level or 30
  AddMob(token, data)
  FireEvent("NAME_PLATE_UNIT_ADDED", token)
end
local function reset()
  for token in pairs(UNITS) do FireEvent("NAME_PLATE_UNIT_REMOVED", token) end
  wipe(UNITS)
  PLAYER.combat, GROUP.party = false, false
  Tick(3)
end

local ns = LoadAddon()
local first = ns.BUILTIN_SAMPLES[1]
local function sample(d, cls)
  return {ld = 0, lo = d-1, hi = d+1, d = d, cls = cls}
end

PullRadarDB = {
  dbVersion = 1, warnSound = true, scale = -2, hudScale = 0/0, windows = {hud={x="bad"}},
  samples = {first, "bad", {ld=0, lo=5}, sample(14), sample(18)},
  log = { {res="learned", grp=1, fine=false, how="threat", d=14, ld=0, lo=13, hi=15},
          {res="learned", grp=6, fine=false, how="threat", d=18, ld=0, lo=17, hi=19} },
  safe = { {}, 2 }, passes = "bad", links = { {a="1"} },
}
for id,r in pairs({[8149]=5,[9606]=10,[4559]=15,[4388]=20,[13289]=25,[835]=30,[1399]=35,[4945]=40}) do
  ITEM_RANGE[id], ITEM_EXISTS[id], ITEM_CACHED[id] = r, true, r <= 10
end
FireEvent("ADDON_LOADED", "PullRadar")
FireEvent("PLAYER_LOGIN")
local db = ns.db
check(db.scale == 1 and db.hudScale == 1 and not db.windows.hud, "damaged settings repaired")
check(#db.samples == 1 and #db.links == 0 and #db.safe == 0, "invalid samples isolated")
check(ns.model.builtin == #ns.BUILTIN_SAMPLES-1, "overlap consumes one built-in copy")
check(#db.dungeon.samples == 2 and db.dungeon.samples[2].excluded, "old journal aligned, multiple pull quarantined")
ns.LoadSettings()
check(#db.dungeon.samples == 2, "one-time migration")
local world = ns.PredictRadius(0)
PLAYER.instanceType = "party"
Tick(0.1)
check(ns.data == db.dungeon and ns.model.n == 1 and ns.model.builtin == 0, "instance profile selected")
PLAYER.instanceType = nil
Tick(0.1)
check(ns.data == db and ns.PredictRadius(0) == world, "return to world restores model")

local last
local original = ns.SetBarTarget
function ns.SetBarTarget(bar, fill) last=fill; original(bar, fill) end
add("far", {distance=38})
Tick(0.1)
check((not last or last==0) and #SOUNDS==0, "partial cache cannot fire a warning")
ServerDeliversItems()
Tick(1)
local checkItem = C_Item.IsItemInRange
C_Item.IsItemInRange = function(id, unit)
  if ITEM_RANGE[id] == 10 or ITEM_RANGE[id] == 15 then return nil end
  return checkItem(id, unit)
end
UNITS.far.distance = 8
Tick(0.1)
local lo,hi=ns.GetDistanceRange("far")
check(lo==5 and hi==20 and #SOUNDS==0, "nil is unknown, not out of range")
C_Item.IsItemInRange = checkItem
reset()
local bar = ns.CreatePlateBar(UIParent)
ns.ApplyBarLayout(bar)
ns.SetBarTarget(bar, 0.995)
ns.Animate(0.1, {bar})
check(not bar.glow:IsShown(), "no glow outside the predicted radius")
ns.SetBarTarget(bar, 1)
ns.Animate(0.01, {bar})
check(bar.glow:IsShown() and bar.bar:GetValue()==1, "glow and full bar coincide")
ns.SetBarTarget(bar, 0.98)
ns.Animate(0.01, {bar})
check(not bar.glow:IsShown() and bar.bar:GetValue()<1, "leaving the radius immediately clears full")
ns.ForgetLearned()
check(#db.dungeon.samples == 0, "forget clears both profiles")
check(ns.StatusLines()[2]:find(ns.Num(ns.PredictRadius(0)),1,true), "fresh status uses real prior")
for i=1,3 do
  db.samples[i] = {ld=4,lo=19,hi=25,d=22,cls="elite"}
end
ns.FitModel()
check(ns.PredictRadius(4) <= ns.PredictRadius(5) and ns.PredictRadius(4,"elite") > ns.PredictRadius(4), "class correction without level inversion")
local oldSlope=ns.model.b
table.insert(db.samples, {ld=-27,lo=5,hi=7,d=5.8})
ns.FitModel()
check(math.abs(oldSlope-ns.model.b)<0.02, "floor does not flatten the level curve")
ns.ForgetLearned()

local function hidden()
  add("enemy",{distance=17,hiddenTarget=true})
  Tick(0.1)
  UNITS.enemy.distance=12
  Tick(0.1)
  UNITS.enemy.combat,PLAYER.combat=true,true
  Tick(0.1)
  UNITS.enemy.threatOnPlayer=true
end
hidden()
Tick(2.1)
check(#db.samples==0, "no confirmation after the deadline")
reset()
hidden()
UNITS.enemy.threatRank=1
Tick(0.1)
check(#db.samples==0,"low threat is not tanking")
ns.ForgetLearned()
UNITS.enemy.threatRank=3
Tick(0.1)
check(#db.samples==0,"forget cancels pending confirmations")
reset()
GROUP.party=true
hidden()
Tick(0.2)
check(#db.samples==0,"ambiguous group pull excluded")
reset()
hidden()
Tick(0.2)
local record=db.log[#db.log]
check(#db.samples==1 and record.res=="learned" and record.predicted and record.error, "solo tanking is confirmed and scored")
reset()

-- Winterspring: a ranged opener can make a distant mob target the player.
local learned = ns.ExportString()
add("mauler", {level=PLAYER.level-4, distance=37})
Tick(0.1)
UNITS.mauler.distance=33
Tick(0.1)
FireEvent("UNIT_SPELLCAST_SUCCEEDED","player")
UNITS.mauler.target, UNITS.mauler.combat, PLAYER.combat = "player", true, true
Tick(0.1)
record=db.log[#db.log]
check(record.res=="action" and record.how=="target" and record.dungeon==false
  and record.d>30 and ns.ExportString()==learned, "distant targeted opener stays diagnostic")
reset()

-- Dire Maul: tanking the closest of three elites does not identify a body pull.
PLAYER.instanceType, GROUP.party = "party", true
Tick(0.1)
for i=1,3 do
  add("pack"..i, {level=PLAYER.level-2, cls="elite", distance=22+i, hiddenTarget=true})
end
Tick(0.1)
UNITS.pack1.distance=17.1
Tick(0.1)
for i=1,3 do UNITS["pack"..i].combat=true end
UNITS.pack1.threatOnPlayer, PLAYER.combat = true, true
Tick(0.1)
Tick(3.1)
record=db.log[#db.log]
check(record.dungeon and record.grp==3 and record.res=="multiple" and record.how=="threat"
  and ns.ExportString()==learned, "simultaneous instance aggro leaves both profiles and links alone")
PLAYER.instanceType=nil
reset()

for _,event in ipairs({"UNIT_SPELLCAST_FAILED","UNIT_SPELLCAST_FAILED_QUIET","UNIT_SPELLCAST_INTERRUPTED"}) do
  FireEvent("UNIT_SPELLCAST_SENT","player","Copper Vein","Cast-a",2575)
  FireEvent("UNIT_SPELLCAST_STOP","player","Cast-a",2575)
  FireEvent(event,"player","Cast-a",2575)
  check(not ns.IsLooting(NOW),event.." cancels grace even after STOP")
end

ns.ForgetLearned()
for _, profile in ipairs({db,db.dungeon}) do
  for _,key in ipairs(ns.LISTS) do
    profile[key][1] = sample(10,"elite")
  end
end
db.links[1] = {a="123",b="456",an="A;B",bn="C,D",d=7.5,t=2,came=true}
local text=ns.ExportString()
ns.ForgetLearned()
check(not ns.ImportString(text:sub(1,-2)) and #db.samples==0, "truncated PR2 rejected atomically")
local p,s,extra=ns.ImportString(text)
check(p==2 and s==2 and extra==7 and ns.ExportString()==text, "all eleven lists round-trip")
check(db.links[1].an=="A;B" and db.dungeon.loot[1].cls=="elite","names and class retained")
check(ns.ImportString(text)==0,"PR2 reimport idempotent")
ns.ForgetLearned()
check(ns.ImportString("PR1:0,10.0,9.0,11.0|")==1,"PR1 still accepted")
local before=ns.ExportString()
local n,why=ns.ImportString("PR1:"..string.rep("1,11.0,10.0,12.0;",200).."|0,8.0")
check(not n and why=="full" and before==ns.ExportString(),"overflow never displaces data")
check(not ns.ImportString("PR1:0,11.0,10.0,12.0;1,20.0,15.") and before==ns.ExportString(),"invalid tail cancels whole import")
SlashCmdList.PULLRADAR("lead nan")
check(db.leadDistance==15,"NaN not stored")
TEST_VERSION = "v1.1.0"
ns.InitVersionCheck()
local notices = #OUTPUT
ns.OnAddonMessage("PullRadar","V:1.2.0","GUILD","Alice")
ns.OnAddonMessage("PullRadar","V:v1.2.0","PARTY","Alice-HomeRealm")
check(#OUTPUT==notices, "same player with and without home realm only counts once")
ns.OnAddonMessage("PullRadar","V:v1.2.0","PARTY","Bob")
check(#OUTPUT==notices+1, "normalize release prefix")

RESULTS[#RESULTS+1]=string.format("regressions: %d passed, %d failed",passed,failed)
