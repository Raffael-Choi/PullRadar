-- Exercise the moving group detector through the real tracker and both displays.
local passed, failed = 0, 0
RESULTS = {}
local function check(ok, msg)
  if ok then passed = passed + 1 else
    failed = failed + 1
    RESULTS[#RESULTS + 1] = "FAIL: " .. msg
  end
end
math.randomseed(TEST_SEED or 7)
for id,r in pairs({[8149]=5,[9606]=10,[4559]=15,[4388]=20,[13289]=25,[835]=30,[1399]=35,[4945]=40}) do
  ITEM_RANGE[id], ITEM_EXISTS[id], ITEM_CACHED[id] = r, true, true
end
local ns = LoadAddon()
local bars, getOverlay = {}, ns.GetOverlay
function ns.GetOverlay(plate)
  local bar = getOverlay(plate)
  bars[plate.namePlateUnitToken] = bar
  return bar
end
FireEvent("ADDON_LOADED", "PullRadar")
FireEvent("PLAYER_LOGIN")
local db = ns.db
local function unit(i) return "nameplate" .. i end
local function count(i)
  local label = bars[unit(i)].friends
  return label:IsShown() and label.text:GetText() or "-"
end
local function all(first, last, expected)
  for i = first, last do if count(i) ~= expected then return false end end
  return true
end
local function start(n, offset)
  PLAYER.x, PLAYER.y, PLAYER.level, PLAYER.speed = 0, 0, 60, 0
  for i = 1, n do
    AddMob(unit(i), { level=58, type=6, name="Guard", speed=2.5, reach=2.5,
      x=42 + i%2*0.45 + (i>4 and offset or 0), y=(i-4.5)*0.4,
      guid="Creature-0-1-2-3-100-"..i, isTarget=i==1 })
    FireEvent("NAME_PLATE_UNIT_ADDED",unit(i))
  end
end
local function move(ticks, playerSpeed)
  PLAYER.speed = playerSpeed or 0
  for _ = 1, ticks do
    PLAYER.x = PLAYER.x + PLAYER.speed * 0.1
    for _, mob in pairs(UNITS) do mob.x = mob.x - (mob.velocity or mob.speed)*0.1 end
    Tick(0.1)
  end
end
local function reset(keepLog)
  for token in pairs(UNITS) do FireEvent("NAME_PLATE_UNIT_REMOVED", token) end
  wipe(UNITS)
  PLAYER.instanceType, PLAYER.combat = nil, false
  NOW = NOW + 5
  Tick(0.1)
  if not keepLog then wipe(db.log) end
end
local function sightings()
  local s = {}
  for _, e in ipairs(db.log) do if e.res == "patrol" then s[#s+1]=e end end
  return s
end

SlashCmdList.PULLRADAR("hud")
SlashCmdList.PULLRADAR("debug")
start(8)
move(20)
check(#sightings()==0, "one crossing is insufficient")
move(64)
check(all(1,8,"+7"), "eight moving guards, player standing still")
check(ns.hudBar.yardsText:GetText():find("+7|r",1,true), "patrol count on HUD")
local log = sightings()
check(#log==1 and log[1].size==8, "one sighting without a pull")
check(#db.links==0 and #db.samples==0, "no learning from a sighting")
db.focusOnly=true
move(6)
check(count(1)=="+7" and all(2,8,"-"), "focus only still considers the whole patrol")
db.focusOnly=false
UNITS[unit(8)].dead=true
move(6)
check(all(1,7,"+6") and count(8)=="-", "dead member leaves the formation")
FireEvent("NAME_PLATE_UNIT_REMOVED",unit(7))
UNITS[unit(7)]=nil
move(6)
check(all(1,6,"+5"), "despawned member leaves the formation")
SlashCmdList.PULLRADAR("chain")
move(6)
check(all(1,6,"-") and not ns.hudBar.yardsText:GetText():find("+",1,true), "toggle hides patrols")
SlashCmdList.PULLRADAR("chain")
SlashCmdList.PULLRADAR("debug")
SlashCmdList.PULLRADAR("hud")
reset()

start(8)
move(22,7)
check(all(1,8,"+7"), "player walking toward eight guards")
for i=1,8 do
  local mob = UNITS[unit(i)]
  mob.combat, mob.target=true, "player"
end
PLAYER.combat=true
Tick(0.1)
Tick(3.1)
local pull
for _, e in ipairs(db.log) do if e.res=="link" then pull=e end end
check(pull and pull.predictedCount==7 and pull.patrolCount==7 and pull.grp==8,
  "actual group pull recorded with the previous patrol prediction")
check(pull and pull.hits==7 and pull.patrolOutcomes and pull.patrolOutcomes["100+100"]==true,
  "seven confirmed joiners provide one group observation")
check(#db.links==0 and ns.model.linkRadius==10, "moving pack never teaches guessed distances")
check(#db.samples==0, "pack aggro is never normal radius evidence")
local saved = pull
reset()
db.log[1]=saved
ns.FitLinks()
start(2)
move(84)
check(all(1,2,"+1") and #sightings()==1, "verified group pull supports a future pair after reload")
ns.ForgetLearned()
reset()

start(8,-12)
move(79)
local groups=sightings()
check(#groups==2 and groups[1].size==4 and groups[2].size==4, "two separate formations at the same speed")
check(all(1,4,"+3") and all(5,8,"+3"), "no long-range chaining between formations")
reset()

start(8)
for i=5,8 do
  local u=UNITS[unit(i)]
  u.x,u.velocity=5,-2.5
end
move(80)
check(all(1,4,"+3") and all(5,8,"+3"), "crossing formations move in opposite directions")
reset()

-- A lateral pass slows down in range space, then switches signed marks.
start(8)
for i=1,8 do
  local u=UNITS[unit(i)]
  u.y=u.y+20
end
move(125)
local stable=true
for _=1,16 do
  move(5)
  stable=stable and all(1,8,"+7")
end
check(stable, "a passing patrol stays together at closest approach and as it recedes")
check(#sightings()==1 and sightings()[1].size==8, "one sighting across direction change")
reset()

start(8)
move(72)
for i=5,8 do UNITS[unit(i)].velocity=-2.5 end
move(30)
check(all(1,4,"+3") and count(5)~="+7", "a diverging group loses previous matches")
reset()

start(8)
move(84)
for i=5,8 do UNITS[unit(i)].speed=0 end
move(6)
check(all(1,4,"+3") and count(8)~="+7", "stopped members lose their previous matches")
reset()

start(8)
move(84)
for i=1,8 do UNITS[unit(i)].velocity=0 end
move(155)
check(count(1)~="+7", "without fresh crossings a match expires despite equal speeds")
reset()

start(8)
for i=1,8 do UNITS[unit(i)].speed=0 end
move(30,7)
check(#sightings()==0, "walking past stationary NPCs is not a patrol")
reset()

local lead=db.leadDistance
db.leadDistance=1
start(5)
move(70)
check(all(1,5,"+4") and bars[unit(3)]:IsShown() and bars[unit(3)].targetFill==0
  and bars[unit(3)].bar:GetValue()==0, "distant patrol shows a dim frame without actual fill")
db.leadDistance=lead
reset()

-- A courier enters nameplate range late. Its first crossing agrees with
-- four guards that already crossed two boundaries.
local function courier(lateSpeed, direction)
  start(4)
  move(64)
  AddMob(unit(5), {level=58,type=6,name="Courier",speed=lateSpeed,velocity=direction,
    reach=2.5,x=25.9,y=0,guid="Creature-0-1-2-3-101-5"})
  FireEvent("NAME_PLATE_UNIT_ADDED",unit(5))
  move(22)
end
courier(2.6,2.6)
check(all(1,5,"+4") and #sightings()==1 and sightings()[1].size==5,
  "one late crossing can join an independently confirmed patrol")
UNITS[unit(5)].speed=0
move(6)
check(all(1,4,"+3") and count(5)~="+4","a partial match does not bind a stopped mob")
reset()
courier(2.5,-2.5)
check(all(1,4,"+3") and count(5)~="+4","a reverse crossing cannot attach to a patrol")
reset()
courier(1,1)
check(all(1,4,"+3") and count(5)~="+4","a late mover must match the patrol speed")
reset()

-- Reproduce the lateral approaches from a profile with an 11.5 yd
-- assist radius. Turning must resolve groups on opposite sides.
local function campWalk(turn, split, sameSide)
  start(8)
  ns.model.linkRadius=11.5
  for i=1,8 do
    local u=UNITS[unit(i)]
    u.speed=0
    u.y=split and ((i<=4 and -8 or 8)+(i-4.5)*1.6/7) or u.y+8
    if sameSide then u.y=u.y+8 end
  end
  for j=0,50 do
    PLAYER.x=math.min(j,36)*0.7
    PLAYER.y=turn and math.min(0,-6.3+math.max(0,j-18)*0.35) or 0
    PLAYER.speed=j<=36 and 7 or 0
    Tick(0.1)
  end
end
campWalk(false,false)
check(all(1,8,"+7"), "tight standing pack beside a straight path")
reset()
campWalk(true,false)
check(all(1,8,"+7"), "turn retains earlier stationary crossings")
reset()
campWalk(true,true)
check(all(1,8,"+3"), "turn separates two camps on opposite sides")
reset()
campWalk(true,true,true)
local overcount=false
for i=1,8 do
  if (tonumber(count(i)) or 0)>3 then overcount=true end
end
check(not overcount, "no extra labels across two separated camps on one side of the path")
reset()
ns.FitLinks()

-- With no baseline only a repeated, verified local pack is usable.
local function stationary(size)
  start(size)
  for i=1,size do
    local u=UNITS[unit(i)]
    u.x,u.speed=20,0
  end
  move(25)
end
local function campPull()
  for i=1,5 do
    local u=UNITS[unit(i)]
    u.combat,u.target=true,"player"
  end
  PLAYER.combat=true
  Tick(0.1)
  reset(true)
end
stationary(5)
check(all(1,5,"-"), "same bracket alone is insufficient")
campPull()
ns.FitLinks()
stationary(5)
check(all(1,5,"-"), "one group pull cannot label a standing pack")
campPull()
ns.FitLinks()
stationary(5)
check(all(1,5,"+4"), "two verified encounters support an exact stationary pack after reload")
local sub=GetSubZoneText
GetSubZoneText=function() return "Other camp" end
move(10)
check(all(1,5,"-"), "known camp does not apply to a different area")
GetSubZoneText=sub
reset(true)
stationary(4)
check(all(1,4,"-"), "a different group size is not the same camp")
reset(true)
ns.ForgetLearned()
stationary(5)
check(all(1,5,"-"), "forget removes camp evidence")
reset()
start(8)
PLAYER.instanceType="party"
move(84)
check(#sightings()==0 and all(1,8,"+7"), "instance uses synchronized range steps without an outdoor sighting")
reset()
start(2)
move(84)
check(#sightings()==0, "two unrelated movers are not enough")
reset()

-- Long lines of guards in arbitrary nameplate order.
start(8)
for i,slot in ipairs({0,7,3,1,6,2,4,5}) do
  local u=UNITS[unit(i)]
  u.x,u.y=42+1.5*slot,0
end
move(108)
check(all(1,8,"+7"), "eight guards spread over 10.5 yards still have a connected line")
check(#sightings()==1 and sightings()[1].size==8, "temporary front and rear sightings merge")
reset()

-- A party observation can check the label without teaching the radius.
start(5)
GROUP.party=true
for i,slot in ipairs({0,4,2,1,3}) do
  local u=UNITS[unit(i)]
  u.x,u.y=42+1.5*slot,0
end
move(108)
check(all(1,5,"+4"), "five staggered guards include both ends of a column")
for i=1,5 do
  local u=UNITS[unit(i)]
  u.combat,u.target=true,"player"
end
PLAYER.combat=true
Tick(0.1)
local pack=db.log[#db.log]
check(pack and pack.res=="multiple" and pack.grp==5 and pack.inGroup and pack.shownCount==4
  and pack.patrolCount==4 and #pack.members==5, "snapshot survives party filter")
check(pack and pack.members and pack.members[1].plateCount==4 and pack.members[5].shownCount==4,
  "individual forecasts match the previous visible labels")
check(#db.links==0 and #db.samples==0, "group snapshot cannot train either radius")
check(pack.approach and #pack.approach>0 and #pack.approach<=16 and pack.members[1].traceID,
  "a patrol pull keeps a bounded pre-combat trace")
local frozen=pack.approach and pack.approach[1]
move(40)
check(frozen and pack.approach[1]==frozen,"recorded traces survive later measurements")
GROUP.party=false
reset()

start(5)
db.focusOnly=true
SlashCmdList.PULLRADAR("hud")
move(84)
local expected={}
for i=1,5 do
  local u=UNITS[unit(i)]
  u.name,u.combat,u.target="Guard "..i,true,"player"
  expected[u.name]=count(i)
end
Tick(0.1)
pack=db.log[#db.log]
local plates,huds=0,0
for _,row in ipairs(pack.members or {}) do
  if row.plateCount then plates=plates+1 end
  if row.hudCount==4 then huds=huds+1 end
  check(expected[row.mob]==(row.plateCount and "+"..row.plateCount or "-"), "only visible contributions recorded")
end
check(plates==1 and huds==1, "HUD and focus-only plate tracked separately")
db.focusOnly=false
SlashCmdList.PULLRADAR("hud")
reset()

start(5)
db.showLinks=false
move(84)
PLAYER.combat=true
Tick(0.1)
for i=1,5 do UNITS[unit(i)].combat=true end
Tick(0.1)
pack=db.log[#db.log]
check(pack and pack.grp==5 and pack.res=="combat" and pack.chainOff and pack.shownCount==0
  and not pack.plateCount, "simultaneous adds retain the hidden display state")
check(not pack.approach,"the count toggle also disables approach recording")
db.showLinks=true
reset()

start(8,-6)
move(84)
check(all(1,8,"+3"), "a gap between two compact four-mob packs breaks a column")
reset()

db.links[1]={a="100",b="100",came=true,d=6}
ns.FitLinks()
start(2)
move(84)
check(all(1,2,"+1") and #sightings()==1, "confirmed previous assist supports a moving pair")
reset()
wipe(db.links)
for i=1,3 do db.links[i]={a="100",b="100",d=5} end
ns.FitLinks()
start(8)
move(84)
check(#sightings()==0 and all(1,8,"-"), "repeated evidence against assistance wins")
reset()
RESULTS[#RESULTS+1]=string.format("patrol: %d passed, %d failed",passed,failed)
