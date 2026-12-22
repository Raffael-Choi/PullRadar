-- Anonymous dungeon encounters through the actual range, display and pull paths.
local passed, failed = 0, 0
RESULTS = {}
local function check(ok, label)
  if ok then passed=passed+1 else
    failed=failed+1
    RESULTS[#RESULTS+1]="FAIL: "..label
  end
end
math.randomseed(TEST_SEED or 7)
for id,r in pairs({[8149]=5,[9606]=10,[4559]=15,[4388]=20,[13289]=25,[835]=30,[1399]=35,[4945]=40}) do
  ITEM_RANGE[id], ITEM_EXISTS[id], ITEM_CACHED[id] = r, true, true
end
local instance, room = 329, "The Gauntlet"
function GetInstanceInfo() return "Stratholme","party",1,nil,nil,nil,nil,instance end
function GetRealZoneText() return "Stratholme" end
function GetSubZoneText() return room end
PLAYER.instanceType, PLAYER.level, PLAYER.hidden, GROUP.party = "party",60,true,true
local ns = LoadAddon()
local bars, overlay = {}, ns.GetOverlay
function ns.GetOverlay(plate)
  local bar=overlay(plate)
  bars[plate.namePlateUnitToken]=bar
  return bar
end
FireEvent("ADDON_LOADED","PullRadar")
FireEvent("PLAYER_LOGIN")
local db=ns.db
local function unit(i) return "nameplate"..i end
local function mob(i, distance, level, rank)
  AddMob(unit(i),{name=SECRET,guid=SECRET,type=SECRET,level=level or 58,cls=rank or "elite",
    distance=distance,hiddenTarget=true,isTarget=i==1,speed=0})
  FireEvent("NAME_PLATE_UNIT_ADDED",unit(i))
  return UNITS[unit(i)]
end
local function wait(n)
  for _=1,n do Tick(0.1) end
end
local function labels(first,last,expected)
  for i=first,last do
    local f=bars[unit(i)].friends
    if (f:IsShown() and f.text:GetText() or "-")~=expected then return false end
  end
  return true
end
local function reset()
  for token in pairs(UNITS) do FireEvent("NAME_PLATE_UNIT_REMOVED",token) end
  wipe(UNITS)
  PLAYER.speed, PLAYER.combat=0,false
  NOW=NOW+5
  wait(1)
end
local function fight(first,last)
  for i=first,last do UNITS[unit(i)].combat=true end
  wait(1)
end
local function five()
  -- Sample ranges for the screenshot's mixed elite/normal group.
  mob(1,17,61)
  mob(2,18)
  mob(3,19,59)
  mob(4,22)
  mob(5,13,50,"normal")
end
local function samples() return #(db.dungeon.packs or {}) end
SlashCmdList.PULLRADAR("hud")
SlashCmdList.PULLRADAR("debug")
five()
wait(4)
check(labels(1,5,"-"),"a single distance snapshot is not a pack")
wait(3)
check(labels(1,5,"+4"),"a compact pack appears within seven tenths of a second")
wait(15)
check(labels(1,5,"+4"),"five compact mixed-level dungeon enemies with hidden identities")
check(ns.hudBar.yardsText:GetText():find("+4|r",1,true),"dungeon count reaches the extra bar")
db.focusOnly=true
wait(8)
check(labels(1,1,"+4") and labels(2,5,"-"),"focus filter retains hidden members")
db.focusOnly=false
wait(8)
local before=ns.ExportString()
fight(1,5)
local record=db.log[#db.log]
check(record and record.grp==5 and record.shownCount==4 and record.packSource=="cluster"
  and record.members[5].dungeonCount==4 and not record.mob,"pre-pull dungeon prediction recorded without names")
wait(17)
check(samples()==1 and ns.ExportString()==before and #db.links==0,"party learns one local formation, no radius change")
check(labels(1,5,"-"),"fighting enemies disappear from predictions")
reset()
-- Exercise the SavedVariables loader. Invalid rows cannot be used as evidence.
db.dungeon.packs[2]={key=19,joined="true"}
db.dungeon.packs[3]=false
ns.LoadDungeonPacks(db.dungeon)
check(samples()==1,"only valid pack observations survive reloading")
SlashCmdList.PULLRADAR("debug")
SlashCmdList.PULLRADAR("hud")
five()
wait(3)
check(labels(1,5,"+4"),"matching history recognizes the same pack earlier")
reset()
instance=777
five()
wait(3)
check(labels(1,5,"-"),"instance id separates otherwise identical packs")
instance=329
reset()
room="Market Row"
five()
wait(3)
check(labels(1,5,"-"),"no learned match across rooms")
reset()
room="The Gauntlet"
ns.ForgetLearned()
check(samples()==0,"forget wipes the separate pack history")
-- Seven plates behind the gate. A missing speed must not wipe out the
-- other six measurements, or create a group entirely from missing speeds.
local function gate()
  local levels={56,56,56,56,55,57,55}
  for i,d in ipairs({22.5,27.5,17.5,22.5,27.5,27.5,22.5}) do
    mob(i,d,levels[i],(i>=3 and i<=5) and "elite" or "normal")
  end
end
local function views() return db.sightings or {} end
local journal, profile, viewCount = #db.log, ns.ExportString(), #views()
gate()
UNITS[unit(1)].speed=SECRET
wait(4)
check(labels(1,7,"-"),"a missing speed does not skip the initial observation")
wait(20)
check(labels(1,7,"+6"),"six stationary members support one unmeasured speed")
wait(580)
check(labels(1,7,"+6"),"a minute of missing speed leaves the observed group intact")
UNITS[unit(1)].speed=0
wait(100)
local steady=true
for i=1,7 do UNITS[unit(i)].speed=SECRET end
for i=1,150 do
  wait(1)
  steady=steady and labels(1,7,"+6")
end
check(steady,"an established pack survives continuing speed gaps on every plate")
for i=1,7 do UNITS[unit(i)].speed=0 end
wait(1)
check(labels(1,7,"+6"),"returning speeds do not restart the visible pack")
wait(5)
local view=views()[#views()]
check(#views()==viewCount+1 and view and view.size==7 and view.peak==6
  and view.duration>=85 and view.missing==7 and view.dungeon and view.zone=="Stratholme",
  "one bounded sighting covers a long encounter with no pull")
check(view and #view.frames>=3 and #view.frames<=12 and table.concat(view.frames):find("56n",1,true),
  "sighting retains changes and anonymous ranks")
local initialFrame=view and view.frames[1]
for i=1,20 do
  UNITS[unit(1)].speed=i%2==1 and SECRET or 0
  wait(3)
  steady=steady and labels(1,7,"+6")
end
check(steady and view and #view.frames==12 and view.frames[1]==initialFrame,
  "frequent speed gaps retain the first sample and limit subsequent transitions")
check(#db.log==journal and samples()==0 and ns.ExportString()==profile,
  "watching a pack neither evicts pulls nor teaches a radius or composition")
UNITS[unit(1)].speed=2.5
wait(16)
check(labels(1,1,"-") and labels(2,7,"+5"),"a walking member really leaves the cluster")
check(view and view.peak==6 and view.frames[#view.frames]:find(",5,cluster,",1,true),
  "a passive sighting distinguishes the peak count from the last count")
reset()
gate()
for i=1,7 do UNITS[unit(i)].speed=SECRET end
wait(30)
check(labels(1,7,"-"),"no invented stationary group when every speed is unknown at first sight")
view=views()[#views()]
check(view and view.peak==0 and view.missing==7 and view.frames[1]:find("unknown",1,true),
  "an unrecognized group leaves a diagnostic record too")
for i=1,7 do UNITS[unit(i)].speed=0 end
wait(20)
check(labels(1,7,"+6"),"real observations can establish a previously unknown group")
UNITS[unit(1)].speed=SECRET
UNITS[unit(1)].distance=38
wait(4)
check(labels(1,1,"-"),"a large range change overrides missing speed")
wait(10)
check(labels(2,7,"+5"),"remaining compact group is recognized again")
UNITS[unit(2)].dead=true
wait(4)
check(labels(2,2,"-") and not labels(3,7,"+5"),"lost plates cannot leave a ghost member")
reset()
local previousViews=#views()
db.showLinks=false
gate()
wait(25)
check(#views()==previousViews and labels(1,7,"-"),"chain off disables idle group recording")
db.showLinks=true
reset()
-- Stratholme, The Gauntlet. No target, and some or all bars still empty.
local function gauntlet(moving)
  local speeds = {5.2,0,8.2,2.5,0}
  local levels = {50,59,61,59,59}
  for i,d in ipairs({27.5,32.5,27.5,37.5,27.5}) do
    local u=mob(i,d,levels[i],i==1 and "normal" or "elite")
    u.isTarget=false
    u.speed=moving and speeds[i] or 0
  end
end
gauntlet(false)
wait(18)
local distant = bars[unit(4)]
check(labels(1,5,"+4") and distant.targetFill==0 and distant:IsShown()
  and distant:GetAlpha()>0 and distant:GetAlpha()<0.65 and distant.bar:GetValue()==0
  and not distant.glow:IsShown() and not distant.spark:IsShown(),
  "distant count gets a faint empty frame without a spark or glow")
db.focusOnly=true
wait(3)
check(labels(1,5,"-"),"distant counts respect the focus filter")
wait(4)
check(not distant:IsShown(),"distant frame disappears with the count")
UNITS[unit(4)].isTarget=true
wait(3)
check(labels(1,3,"-") and labels(4,4,"+4") and labels(5,5,"-"),"focused count includes distant group members")
db.focusOnly=false
wait(5)
for i,speed in ipairs({5.2,0,8.2,2.5,0}) do UNITS[unit(i)].speed=speed end
wait(5)
check(labels(1,5,"+4"),"a short staggered charge preserves an established pack")
wait(7)
check(labels(1,5,"-"),"sustained speed differences expire without supporting history")
fight(1,5)
wait(15)
reset()
gauntlet(true)
wait(3)
check(labels(1,5,"+4"),"a learned pack can start at different speeds")
reset()
ns.ForgetLearned()
local prefix="329/1|The Gauntlet|"
local chain=ns.CHAIN_ICON
check(chain:find("Media\\Chain:",1,true),"static marker uses the bundled chain texture")
-- In the Scarlet Bastion one 59/60 pair had been seen. The next pull
-- contained two of each. Reusing the same observation twice split it.
room="The Scarlet Bastion"
db.dungeon.packs={{key="329/1|The Scarlet Bastion|59e,60e",joined=true}}
ns.LoadDungeonPacks(db.dungeon)
for i=1,4 do mob(i,i%2==1 and 32.5 or 37.5,i%2==1 and 59 or 60) end
wait(3)
check(labels(1,4,"-"),"one pair cannot label two pairs while the group settles")
wait(32)
check(labels(1,4,"+3"),"one historical pair does not split a dense four-pack")
fight(1,4)
local diagnosis=db.log[#db.log]
check(diagnosis.approach and #diagnosis.approach>=8 and #diagnosis.approach<=16
  and diagnosis.members[1].traceID and diagnosis.members[1].seen>3,
  "group pull stores the previous seconds with stable plate ids")
reset()
ns.ForgetLearned()
room="The Gauntlet"
mob(1,17,58)
mob(2,20,57)
wait(21)
mob(3,22,58)
wait(15)
check(labels(1,3,"+2"),"a late third plate can settle into a compact stationary group")
reset()
mob(1,17,58)
mob(2,18,57)
mob(3,19,58)
for _=1,14 do
  UNITS[unit(3)].distance=UNITS[unit(3)].distance+0.9
  wait(1)
end
check(labels(1,3,"-"),"standing evidence expires as a group spreads")
reset()
-- A known group of five can share its anonymous composition with
-- a trio and a pair. The two waves are evidence for the latter.
db.dungeon.packs={
  {key=prefix.."59n,59n,60n",joined=true},
  {key=prefix.."59n,60n",joined=true},
  {key=prefix.."59n,59n,59n,60n,60n",joined=true},
}
ns.LoadDungeonPacks(db.dungeon)
PLAYER.speed=7
local final = {15,19.5,13.2,11.2,14.5}
for step=1,49 do
  for i,d in ipairs(final) do
    if step==(i<=3 and 1 or 19) then mob(i,d,(i==1 or i==4) and 60 or 59,"normal") end
    if UNITS[unit(i)] then UNITS[unit(i)].distance=d+(49-step)*0.7 end
  end
  wait(1)
end
check(labels(1,3,chain.."+2") and labels(4,5,chain.."+1"),"walking towards two standing waves does not turn them into one moving pack")
reset()
-- Same anonymous levels and ranks, but these five arrived together and
-- no split was observed. Do not invent identities from the two old keys.
table.remove(db.dungeon.packs)
ns.LoadDungeonPacks(db.dungeon)
for i,d in ipairs({14.8,14.2,18.5,12.1,18.7}) do
  mob(i,d,(i==2 or i==5) and 60 or 59,"normal")
end
wait(14)
check(labels(1,5,"+4"),"a new cohesive group need not be an old trio and pair")
reset()
ns.ForgetLearned()
db.dungeon.packs={
  {key=prefix.."59n,60n,60n",joined=true},
  {key=prefix.."59n,59n,60n,60n,60n",joined=false},
  {key=prefix.."59n,60n",joined=true},
}
ns.LoadDungeonPacks(db.dungeon)
for i,level in ipairs({59,60,60,59,60}) do mob(i,i<=3 and 13 or 8,level,"normal") end
wait(10)
check(labels(1,3,chain.."+2") and labels(4,5,chain.."+1"),"a rejected group of five can contain two learned packs")
fight(1,3)
wait(15)
check(samples()==4 and db.dungeon.packs[4].joined and db.dungeon.packs[4].key==prefix.."59n,60n,60n",
  "pulling the trio leaves the pair's record untouched")
reset()
-- A plate with the same level and rank can be assigned to either pack.
-- An exact three-mob pull is still positive evidence for the trio.
for i,level in ipairs({59,60,60,59,60}) do mob(i,i<=3 and 13 or 8,level,"normal") end
wait(8)
local previous=samples()
UNITS[unit(1)].combat=true
UNITS[unit(2)].combat=true
fight(5,5)
wait(15)
check(samples()==previous+1 and db.dungeon.packs[previous+1].joined,
  "interchangeable plates do not erase either known composition")
reset()
mob(3,13,59,"normal")
mob(4,13,60,"normal")
mob(5,13,60,"normal")
wait(18)
mob(1,13,59,"normal")
mob(2,13,60,"normal")
wait(8)
check(labels(3,5,chain.."+2") and labels(1,2,chain.."+1"),"matching arrival times break ties in a shared range bracket")
reset()
mob(1,13,59,"normal")
mob(2,13,57)
mob(3,13,60,"normal")
mob(4,13,60,"normal")
wait(10)
check(labels(1,1,chain.."+2") and labels(2,2,"-") and labels(3,4,chain.."+2"),"unrelated bystander inside a learned trio")
reset()
mob(1,8,59,"normal")
mob(2,13,57)
mob(3,18,60,"normal")
wait(3)
check(labels(1,3,"-"),"an unrelated plate cannot bridge a gap in a learned pair")
reset()
mob(1,13,59,"normal")
mob(2,13,60,"normal")
mob(3,13,60,"normal")
mob(4,13,59,"normal")
mob(5,13,60,"normal")
db.dungeon.packs[#db.dungeon.packs+1]={key=prefix.."59n,59n,60n,60n,60n",joined=true}
db.dungeon.packs[#db.dungeon.packs+1]={key=prefix.."59n,59n,60n,60n,60n",joined=true}
ns.LoadDungeonPacks(db.dungeon)
wait(3)
check(labels(1,5,"+4"),"a confirmed whole group outranks learned subsets")
reset()
ns.ForgetLearned()
for i=1,6 do mob(i,i<=3 and 12 or 23) end
wait(20)
check(labels(1,6,"+2"),"separated packs at different ranges stay separate")
reset()
for i=1,3 do mob(i,17) end
wait(22)
for i=4,6 do mob(i,17) end
wait(20)
check(labels(1,6,"+2"),"distinct arrivals in one bracket remain separate")
reset()
for i=1,4 do mob(i,17) end
UNITS[unit(2)].speed=2.5
wait(20)
check(labels(1,1,"+2") and labels(2,2,"-") and labels(3,4,"+2"),"walker does not split a stationary pack")
reset()
mob(1,17)
mob(2,18)
wait(22)
check(labels(1,2,"-"),"two idle mobs in one range bracket are ambiguous")
fight(1,1)
wait(1)
fight(2,2)
wait(17)
check(samples()==1,"near-simultaneous combat observed across two ticks")
reset()
mob(1,17)
mob(2,18)
wait(13)
check(labels(1,2,"+1"),"confirmed pair recognized without movement")
reset()
ns.ForgetLearned()
mob(1,35).speed=2.5
mob(2,36).speed=2.5
for _=1,29 do
  for _,u in pairs(UNITS) do u.distance=u.distance-0.65 end
  PLAYER.speed=SECRET
  Tick(0.1)
end
check(labels(1,2,"+1"),"common range crossings work even with hidden player speed")
UNITS[unit(1)].speed=SECRET
wait(20)
check(labels(1,2,"+1"),"a known moving pair survives a hidden speed")
UNITS[unit(1)].speed=2.5
wait(5)
check(labels(1,2,"+1"),"returning compatible speeds do not erase a moving pair")
UNITS[unit(1)].speed=0
wait(5)
check(labels(1,2,"-"),"an actual stop breaks the moving pair")
reset()
mob(1,35)
mob(2,36)
for _=1,29 do
  for _,u in pairs(UNITS) do u.distance=u.distance-0.65 end
  PLAYER.speed=6.5
  Tick(0.1)
end
check(labels(1,2,"-"),"player motion alone cannot confirm a pair of stationary mobs")
reset()
mob(1,14).speed=2.5
mob(2,30).speed=2.5
for _=1,30 do
  UNITS[unit(1)].distance=UNITS[unit(1)].distance+0.25
  UNITS[unit(2)].distance=UNITS[unit(2)].distance-0.25
  Tick(0.1)
end
check(labels(1,2,"-"),"opposite directions cannot form a moving pair")
reset()
mob(1,17)
mob(2,18)
mob(3,18).secretRange=true
mob(4,18).dead=true
mob(5,18).controlled=true
mob(6,18).combat=true
wait(20)
check(labels(1,6,"-"),"unknown, dead, controlled or engaged mobs do not create a pack")
reset()
for i=1,3 do mob(i,17) end
wait(20)
check(labels(1,3,"+2"),"compact trio can start with an estimate")
fight(1,2)
wait(18)
reset()
for i=1,3 do mob(i,17) end
wait(20)
check(labels(1,3,"-"),"an observed split suppresses the same unsupported trio")
reset()
ns.ForgetLearned()
for i=1,3 do mob(i,17) end
wait(20)
fight(1,2)
FireEvent("NAME_PLATE_UNIT_REMOVED",unit(3))
UNITS[unit(3)]=nil
wait(17)
check(samples()==1 and db.dungeon.packs[1].joined,"removed plate cannot teach a split")
reset()
ns.ForgetLearned()
mob(1,17)
mob(2,18)
wait(22)
fight(1,1)
wait(7)
fight(2,2)
wait(17)
check(samples()==0,"late adds do not teach a pack")
reset()
for i=1,124 do db.dungeon.packs[i]={key=tostring(i),joined=true} end
ns.LoadDungeonPacks(db.dungeon)
check(samples()==120 and db.dungeon.packs[1].key=="5","bounded history keeps the newest observations")
ns.ForgetLearned()
five()
wait(20)
SlashCmdList.PULLRADAR("chain")
wait(2)
check(labels(1,5,"-"),"existing toggle immediately hides dungeon predictions")
SlashCmdList.PULLRADAR("chain")
wait(10)
fight(1,5)
ns.ForgetLearned()
wait(20)
check(samples()==0,"forget cancels pending dungeon observations")
reset()
for i=1,81 do ns.LogEntry({res="multiple",approach={"frame"..i}}) end
local traces=0
for _,row in ipairs(db.log) do if row.approach then traces=traces+1 end end
check(traces==80 and not db.log[#db.log-80].approach and db.log[#db.log].approach[1]=="frame81",
  "approach history stays bounded without deleting the pull records")
local pullCount=#db.log
for i=1,51 do
  room="Test "..i
  mob(1,14)
  mob(2,16)
  wait(15)
  reset()
end
check(#views()==48 and views()[1].sub=="Test 4" and views()[48].sub=="Test 51" and #db.log==pullCount,
  "a long run keeps the newest 48 views separate from the pull journal")

-- Real Stratholme compositions. Seed counts overlap the old journal and
-- must not be added again when a saved profile is loaded or reloaded.
ns.ForgetLearned()
room="The Scarlet Bastion"
local profile=db.dungeon
local bastion="329/1|The Scarlet Bastion|"
local pair=bastion.."59e,60e"
local function book(key) return profile.staticPacks[key] end
local function pairAt(a,b)
  mob(1,a,59)
  mob(2,b,60)
  wait(5)
end
pairAt(13,28)
check(labels(1,2,chain.."+1"),"shipped pair works on a clean profile across a range gap")
reset()
profile.staticPacks=nil
profile.packs={{key=pair,joined=true},{key=pair,joined=true},{key="bad",joined=true},
  {key=prefix.."58e,59e",joined=true},{key=prefix.."58e,59e",joined=false}}
ns.LoadDungeonPacks(profile)
check(book(pair).joined==2 and book(pair).overlap==2 and not book("bad"),
  "migration keeps real evidence and discounts the exact seed overlap")
profile.staticPacks.corrupt={joined=20,split=0}
profile.staticPacks[bastion.."50e,51e"]={joined="3",split=-1}
profile.staticPacks[bastion.."60n,61e"]={joined=2,split=0,overlap=3}
ns.LoadDungeonPacks(profile)
check(book(pair).joined==2 and not book("corrupt") and not book(bastion.."50e,51e")
  and not book(bastion.."60n,61e"),"reloading is idempotent and drops invalid counters")
SlashCmdList.PULLRADAR("hud")
SlashCmdList.PULLRADAR("debug")
local radii=ns.ExportString()
pairAt(13,28)
check(ns.hudBar.yardsText:GetText():find(chain,1,true),"static chain appears on the HUD")
fight(1,2)
local result=db.log[#db.log]
check(result.packSource=="static" and result.packConfidence==75 and not result.packVariant
  and result.members[2].packConfidence==75,"debug evidence and source captured before the charge")
wait(16)
check(book(pair).joined==3 and book(pair).overlap==2 and ns.ExportString()==radii,
  "confirmed distant pair strengthens the local record without changing radius exports")
reset()
pairAt(13,15)
for i=1,20 do
  UNITS[unit(2)].distance=15+i*1.2
  wait(2)
end
check(labels(1,2,chain.."+1"),"same continuously measured plates keep a link beyond the initial search depth")
check(PullRadarDebugFrame.fontStrings[1]:GetText():find(string.format(ns.L.PACK_STATIC,80),1,true),
  "a repeated pull increases confidence in the target debug window")
fight(1,1)
wait(16)
check(book(pair).split==1,"visible idle member counts against the fixed link")
reset()
pairAt(14,15)
wait(15)
check(labels(1,2,"-") and not ns.hudBar.yardsText:GetText():find(chain,1,true),
  "local split defeats both shipped and adjacent-level patterns on plate and HUD")
reset()
ns.LoadDungeonPacks(profile)
pairAt(13,28)
check(labels(1,2,"-"),"negative evidence survives a reload")
reset()
ns.ForgetLearned()
check(next(profile.staticPacks)==nil and #profile.packs==0,"forget wipes local aggregates and raw evidence")
mob(1,15,59)
mob(2,27,61)
wait(8)
check(labels(1,2,chain.."+1"),"one-level variations are allowed within a rank")
fight(1,2)
check(db.log[#db.log].packVariant,"approximate matches are identifiable in the pull log")
wait(16)
reset()
mob(1,15,59)
mob(2,27,62)
wait(8)
check(labels(1,2,"-"),"one inferred variant cannot extend a match by another level")
reset()
mob(1,15,59)
mob(2,27,60,"normal")
wait(8)
check(labels(1,2,"-"),"normal and elite enemies cannot substitute for each other")
reset()
pairAt(8,38)
check(labels(1,2,"-"),"distant lookalikes cannot start a link across the room")
reset()
mob(1,8,59)
mob(2,18,60)
mob(3,28,59)
wait(8)
check(labels(1,3,"-"),"two equally plausible separated pairs are left unassigned")
reset()
mob(1,17,59)
mob(2,17,60)
mob(3,17,59)
mob(4,17,60)
wait(15)
check(labels(1,4,"+3"),"two copies of the same anonymous pair give a plain four-pack estimate")
reset()
room="The Gauntlet"
pairAt(13,28)
check(labels(1,2,"-"),"Scarlet Bastion seed cannot leak into The Gauntlet")
reset()
for i,level in ipairs({59,60,60}) do mob(i,8+(i-1)*10,level,"normal") end
wait(8)
check(labels(1,3,chain.."+2"),"spread-out full trio takes precedence over a pair within it")
reset()
room="Wide groups"
for j=1,3 do
  pairAt(13,28)
  check(labels(1,2,"-"),"unconfirmed wide pulls do not enter short-term pair history")
  fight(1,2)
  wait(15)
  reset()
end
ns.LoadDungeonPacks(profile)
pairAt(13,28)
check(book("329/1|Wide groups|59e,60e").wide==3 and labels(1,2,chain.."+1"),
  "a repeatedly simultaneous spread-out pair can learn a static link from scratch")
reset()
room=""
for j=1,3 do
  pairAt(13,28)
  fight(1,2)
  wait(15)
  reset()
end
pairAt(13,28)
check(labels(1,2,"-"),"missing subzone cannot give a wide static match for the entire dungeon")
reset()
room="Local learning"
local localKey="329/1|Local learning|55e,56n,59e"
local function mixed()
  mob(1,13,55)
  mob(2,18,56,"normal")
  mob(3,18,59)
  wait(15)
end
for i=1,2 do
  mixed()
  check(labels(1,3,"+2"),"sighting or one double pull alone does not grant a chain")
  fight(1,3)
  wait(15)
  reset()
end
check(book(localKey).joined==2,"two separate pulls teach an entirely new composition")
profile.packs={}
for i=1,120 do profile.packs[i]={key=prefix.."50e,51n",joined=true} end
ns.LoadDungeonPacks(profile)
mixed()
check(labels(1,3,chain.."+2"),"static evidence survives eviction from the 120 recent records")
fight(1,2)
FireEvent("NAME_PLATE_UNIT_REMOVED",unit(3))
UNITS[unit(3)]=nil
wait(15)
check(book(localKey).split==0,"a missing plate gives no counterexample")
reset()
ns.ForgetLearned()
mixed()
check(labels(1,3,"+2"),"forget removes a learned chain, leaving the ordinary cluster prediction")
reset()
SlashCmdList.PULLRADAR("debug")
SlashCmdList.PULLRADAR("hud")
-- Two independent arrival waves shared one 59. An exchange at the
-- first pull used to record the trio as both joined and split.
do
  room="The Gauntlet"
  ns.ForgetLearned()
  local trio=prefix.."59n,59n,60n"
  local duo=prefix.."59n,60n"
  mob(1,17,60,"normal")
  mob(2,17,59,"normal")
  mob(3,18,59,"normal")
  wait(20)
  mob(4,21,60,"normal")
  mob(5,21,59,"normal")
  wait(8)
  check(labels(1,3,chain.."+2") and labels(4,5,chain.."+1"),"two identified arrival waves")
  UNITS[unit(1)].combat=true
  UNITS[unit(2)].combat=true
  fight(5,5)
  wait(19)
  check(labels(3,4,chain.."+1") and samples()==1 and book(trio).joined==1
      and book(trio).split==0 and not book(duo),"swapping two late 59s keeps the remaining pair visible")
  fight(3,4)
  wait(17)
  check(samples()==2 and book(duo).joined==1 and book(duo).split==0,
    "both compositions gain positive evidence after two separate pulls")
  reset()

  -- Recreate the two bad rows from a pre-fix profile. The repair requires
  -- the original trace IDs, two mixed groups and matching subsequent pulls.
  local function damaged()
    return {packs={{key=trio,joined=true},{key=duo,joined=false},
      {key=trio,joined=false},{key=duo,joined=true}},
      staticPacks={[trio]={joined=7,split=1,overlap=3},[duo]={joined=8,split=1,overlap=5}}}
  end
  local first,second=db.log[#db.log-1],db.log[#db.log]
  local origTime,origID=second.t,second.members[1].traceID
  second.t=first.t+3
  second.members[1].traceID=origID+1000
  local unrelated=damaged()
  ns.LoadDungeonPacks(unrelated)
  check(#unrelated.packs==4 and unrelated.staticPacks[trio].split==1,
    "adjacent positives and negatives without the same plates are left alone")
  second.members[1].traceID=origID
  local repaired=damaged()
  ns.LoadDungeonPacks(repaired)
  check(#repaired.packs==2 and repaired.packs[1].joined and repaired.packs[2].joined
    and repaired.staticPacks[trio].split==0 and repaired.staticPacks[duo].split==0
    and repaired.staticPacks[trio].joined==7 and repaired.staticPacks[duo].overlap==5,
    "matching pull evidence repairs exactly the two mistaken split penalties")
  repaired.packs=damaged().packs
  repaired.staticPacks=damaged().staticPacks
  ns.LoadDungeonPacks(repaired)
  check(#repaired.packs==4 and repaired.staticPacks[duo].split==1,"one-time repair cannot replay on new observations")
  local function laterPenalties()
    local old=damaged()
    old.splitRepair=true
    for _,key in ipairs({trio,duo}) do
      old.staticPacks[key].split=2
      old.packs[#old.packs+1]={key=key,joined=false}
    end
    return old
  end
  local late=laterPenalties()
  ns.LoadDungeonPacks(late)
  ns.LoadDungeonPacks(late)
  check(#late.packs==4 and late.packs[3].key==trio and not late.packs[3].joined
    and late.packs[4].key==duo and not late.packs[4].joined and late.staticPacks[trio].split==1
    and late.staticPacks[duo].split==1,"retry an old skipped repair once without erasing later splits")
  local duplicate=laterPenalties()
  for _,row in ipairs(damaged().packs) do table.insert(duplicate.packs,row) end
  ns.LoadDungeonPacks(duplicate)
  check(#duplicate.packs==10 and duplicate.staticPacks[duo].split==2,
    "one recorded exchange cannot repair two indistinguishable sequences")
  local oldLog=db.log
  db.log={
    {t=51,sub=room,zone="Stratholme",grp=3,res="multiple",dungeon=true,members={
      {traceID=224,packClass="59n",packSource="static",dungeonCount=1},
      {traceID=220,packClass="60n",packSource="static",dungeonCount=2},
      {traceID=222,packClass="59n",packSource="static",dungeonCount=2}}},
    {t=54,sub=room,zone="Stratholme",grp=2,res="multiple",dungeon=true,members={
      {traceID=223,packClass="60n",seen=3},{traceID=221,packClass="59n",seen=10}}}
  }
  local compact=laterPenalties()
  ns.LoadDungeonPacks(compact)
  check(#compact.packs==4 and compact.staticPacks[trio].split==1 and compact.staticPacks[duo].split==1,
    "trimmed approach retains the two different exact counts and the exchanged rank")
  db.log[2].members[1].seen=1
  local newcomer=laterPenalties()
  ns.LoadDungeonPacks(newcomer)
  check(#newcomer.packs==6,"a late plate cannot verify a past exchange")
  db.log[2].members[1].seen=3
  db.log[1].members[1].packVariant=true
  local weak=laterPenalties()
  ns.LoadDungeonPacks(weak)
  check(#weak.packs==6,"a variant is insufficient without the original trace")
  db.log=oldLog
  second.t=origTime
  ns.LoadDungeonPacks(profile)
  ns.ForgetLearned()

  -- The second half of a pull can arrive after another display update.
  -- Compare against the same pre-pull forecast for the entire join window.
  for i=1,3 do mob(i,17,59,"normal") end
  wait(20)
  for i=4,5 do mob(i,20,60,"normal") end
  wait(7)
  check(labels(1,3,chain.."+2") and labels(4,5,chain.."+1"),"variant waves before staggered combat")
  fight(1,2)
  wait(2)
  fight(5,5)
  wait(16)
  check(samples()==1 and book(trio).joined==1 and not book(prefix.."59n,59n,59n")
    and not book(prefix.."60n,60n"),"exact resulting groups protect both original level variants")
  reset()
  ns.ForgetLearned()

  -- An unfamiliar plate at the same range should not hide an established
  -- group for the duration of a new observation, or stay linked forever.
  mob(1,17,59,"normal")
  mob(2,17,60,"normal")
  wait(6)
  mob(3,18,59,"normal")
  mob(4,18,60,"normal")
  wait(3)
  check(labels(1,2,chain.."+1") and labels(3,4,"-"),"only original plates keep the known pair while newcomers settle")
  wait(15)
  check(labels(1,4,"+3"),"measured four-pack takes over after settling")
  reset()
  room="New arrivals"
  for i=1,3 do mob(i,16) end
  wait(25)
  mob(4,18)
  wait(1)
  check(not labels(1,4,"+3"),"changing membership still requires another measurement")
  wait(4)
  check(labels(1,4,"+3"),"stationary majority avoids restarting the entire wait")
  reset()
  -- Just two fresh scans after a long speed gap cannot establish a
  -- stable majority. When one plate leaves, the remaining nine must wait.
  for i=1,10 do mob(i,18).speed=SECRET end
  wait(35)
  for i=1,10 do UNITS[unit(i)].speed=0 end
  wait(4)
  FireEvent("NAME_PLATE_UNIT_REMOVED",unit(10))
  UNITS[unit(10)]=nil
  wait(2)
  check(labels(1,9,"-"),"a short observation after missing speeds gives no early group")
  wait(6)
  check(labels(1,9,"+8"),"a new stable observation can still confirm a large pack")
  reset()
end

-- Replayed movement of two groups in Stratholme. The three earliest
-- plates all had the same level. Their range changes support two exact
-- learned compositions instead of two one-level substitutions.
do
  room="The Gauntlet"
  local ready={}
  for i,age in ipairs({11.3,11.3,8.8,5.9,5.7}) do
    local s={unit=unit(i),speed=0,active=true,inCombat=false,fill=0}
    s.dTrace={state=s,code=i<=3 and "59n" or "60n",since=NOW-age,still=NOW-age}
    ready[i]=s
  end
  local function scan(distances)
    NOW=NOW+0.2
    for i,d in ipairs(distances) do
      local t=ready[i].dTrace
      t.d,t.lo,t.at=d,math.floor(d/5)*5,NOW
    end
    ns.FindDungeonPacks(ready,NOW)
  end
  local last={8.6,11.9,10.8,14.8,14.8}
  for _,frame in ipairs({
    {15.8,18.3,18.3,21.6,21.6}, {14.6,16.9,16.9,20.1,20.1},
    {13.2,15.5,15.5,19.7,18.9}, {11.8,14.7,13.9,18.4,17.5},
    {10.4,13.5,12.5,17.2,16.1}, {9,12.2,11.1,16,15}, last,
  }) do scan(frame) end
  local function resolved()
    local a,b=ready[1].dPack,ready[2].dPack
    return a and b and a~=b and not a.variant and not b.variant and a==ready[3].dPack
      and a==ready[5].dPack and b==ready[4].dPack
  end
  check(resolved(),"paired changes of distance refine the assignment of all five enemies")
  for _=1,50 do scan(last) end
  check(resolved(),"a standstill does not undo the movement-based assignment")
  ready[5].dTrace=nil
  ns.FindDungeonPacks(ready,NOW+0.2)
  check(not resolved() and not ready[5].dPack,"removed member cannot survive a refined match")
  reset()
end

do
  room="The Gauntlet"
  ns.ForgetLearned()
  local trio=prefix.."59n,59n,60n"
  local function stand()
    for i,level in ipairs({60,59,59}) do mob(i,13,level,"normal") end
    wait(18)
  end
  stand()
  mob(4,23,60,"normal")
  wait(8)
  check(labels(1,3,chain.."+2") and labels(4,4,"-"),"one known trio beside an unassigned neighbor")
  UNITS[unit(4)].combat=true
  fight(1,2)
  wait(17)
  check(samples()==0 and not book(trio) and not book(prefix.."59n,60n,60n"),
    "one plausible substitute outside a chain neither confirms nor penalizes a template")
  reset()
  stand()
  mob(4,18,59,"normal")
  mob(5,18,60,"normal")
  wait(8)
  check(labels(1,3,chain.."+2") and labels(4,5,chain.."+1"),"two intact known packs before a double pull")
  fight(1,5)
  wait(17)
  check(samples()==0,"one double pull does not turn two known groups into a new chain")
  reset()
  stand()
  fight(1,2)
  wait(17)
  check(book(trio) and book(trio).split==1,"an unambiguous partial pull still teaches a split")
  reset()
  ns.ForgetLearned()
  room="Crowds"
  for i=1,9 do mob(i,i<=3 and 32.5 or 37.5,i%2==0 and 59 or 58) end
  wait(30)
  check(labels(1,9,"-"),"two unrelated rows do not become a speculative +8")
  reset()
  for i,d in ipairs({27.5,32.5,32.5,32.5,37.5,37.5,37.5,37.5,37.5,37.5,37.5}) do mob(i,d) end
  wait(30)
  check(labels(1,11,"-"),"a crowded approach cannot produce a range-only +10")
  fight(1,11)
  wait(20)
  reset()
  for i=1,11 do mob(i,i<=4 and 32.5 or 37.5) end
  wait(15)
  check(labels(1,11,"+10"),"an observed large pull can still be displayed at its actual size")
  reset()
end

-- A common rank and one loose five-pack template once hid an independent
-- pair and trio. The saved waves are evidence for their order, even when
-- the tank pulled the smaller group first.
do
  room="The Gauntlet"
  ns.ForgetLearned()
  local journal=db.log
  db.log={}
  local three,two=prefix.."59n,59n,59n",prefix.."59n,59n"
  local loose=prefix.."59n,60n,60n,60n,60n"
  local whole=prefix.."59n,59n,59n,59n,59n"
  for _,key in ipairs({three,two,loose}) do profile.staticPacks[key]={joined=3,split=0} end
  local function addWaves(at,reverse)
    local first,second={1,2,4},{3,5}
    if reverse then first,second=second,first end
    for n,ids in ipairs({first,second}) do
      local r={t=at+2*n,dungeon=true,zone="Stratholme",sub=room,res="multiple",grp=#ids,members={},
        approach={"0.2,0 1,59n,21,0,0,-,- 2,59n,22,0,0,-,- 3,59n,23,0,0,-,- 4,59n,25,0,0,-,- 5,59n,26,0,0,-,-"}}
      for _,id in ipairs(ids) do r.members[#r.members+1]={packClass="59n",traceID=id,seen=10} end
      db.log[#db.log+1]=r
    end
  end
  local function row(extra)
    ns.LoadDungeonPacks(profile)
    local ready={}
    for i,d in ipairs({23.2,24.7,25.1,28.2,29,22.5}) do
      if i<=5 or extra then
        local s={unit=unit(i),speed=0,active=true,inCombat=false,fill=0}
        s.dTrace={state=s,code=i==6 and "50n" or "59n",since=NOW-5,still=NOW-5,
          lo=math.floor(d/5)*5,d=d,at=NOW}
        ready[i]=s
      end
    end
    ns.FindDungeonPacks(ready,NOW)
    return ready
  end
  addWaves(1)
  addWaves(11,true)
  local r=row()
  check(r[1].dPack and r[1].dPack.key==three and r[4].dPack and r[4].dPack.key==two,
    "two exact neighboring groups beat a loose five-mob variant without guessing an order")
  addWaves(21)
  db.log[5].packArea="329/2|The Gauntlet|"
  r=row()
  check(r[3].dPack==r[1].dPack,"other difficulties cannot confirm a layout")
  db.log[5].packArea=prefix
  r=row(true)
  check(r[1].dPack and r[1].dPack==r[2].dPack and r[1].dPack==r[4].dPack
    and r[3].dPack and r[3].dPack==r[5].dPack and r[3].dPack~=r[1].dPack and not r[6].dPack,
    "three separate observations place overlapping members despite a nearby bystander")
  for i=1,5 do r[i].dTrace.d=25 end
  for _=1,5 do NOW=NOW+0.2; ns.FindDungeonPacks(r,NOW) end
  check(r[1].dPack and r[1].dPack==r[4].dPack and r[1].dPack~=r[3].dPack,
    "a tie after a standstill retains the previously resolved order")
  db.log[5].forgotten=true
  r=row()
  check(r[3].dPack==r[1].dPack,"forgotten observations cannot order later encounters")
  db.log[5].forgotten=nil
  db.log[6].grp=nil
  r=row()
  check(r[3].dPack==r[1].dPack,"a damaged second wave gives no ordering evidence")
  db.log[6].grp=2
  profile.staticPacks[three]=nil
  r=row(true)
  check(r[1].dPack and r[1].dPack.variant and r[1].dPack==r[3].dPack
    and r[4].dPack and r[4].dPack==r[5].dPack,
    "one level substitution beats a four-level change without ordering evidence for the trio")
  profile.staticPacks[three]={joined=3,split=0}
  profile.staticPacks[whole]={joined=2,split=0}
  r=row()
  check(r[1].dPack and r[1].dPack.key==whole,"exact, confirmed whole pack keeps precedence")
  db.log=journal
  ns.ForgetLearned()
  reset()
end
-- Dire Maul: an empty subzone, with or without usable alternative data.
do
  ns.ForgetLearned()
  local real,info,mini,zone=GetRealZoneText,GetInstanceInfo,GetMinimapZoneText,GetZoneText
  local getMap,getInfo=C_Map.GetBestMapForUnit,C_Map.GetMapInfo
  local difficulty,mapID,mapType=1,nil,4
  instance,room=429,""
  function GetRealZoneText() return "Dire Maul" end
  function GetInstanceInfo() return "Dire Maul","party",difficulty,nil,nil,nil,nil,instance end
  function GetMinimapZoneText() return "Dire Maul" end
  function GetZoneText() return "Dire Maul" end
  function C_Map.GetBestMapForUnit(u) if u=="player" then return mapID end end
  function C_Map.GetMapInfo(id) return {mapID=id,mapType=mapType} end
  local root="429/1||"
  check(ns.DungeonArea()==root,"duplicate instance names cannot invent a room")
  mapID=500
  check(ns.DungeonArea()=="429/1|@map:500|","dungeon UI map can separate otherwise unnamed areas")
  mapType=3
  check(ns.DungeonArea()==root,"outdoor zone map cannot stand in for a dungeon floor")
  mapType=5
  check(ns.DungeonArea()=="429/1|@map:500|","micro map can identify a floor")
  function GetZoneText() return "Different wing" end
  check(ns.DungeonArea()=="429/1|Different wing|","specific zone label overrides a generic map")
  function GetMinimapZoneText() return "Lower floor" end
  check(ns.DungeonArea()=="429/1|Lower floor|","specific minimap label takes precedence")
  room="Named room"
  check(ns.DungeonArea()=="429/1|Named room|","original named rooms keep their saved keys")
  room=SECRET
  function GetMinimapZoneText() error("unavailable") end
  function GetZoneText() return SECRET end
  mapID=SECRET
  check(ns.DungeonArea()==root,"hidden and failed lookups fall back to instance and difficulty")
  room,mapID="",nil
  difficulty=SECRET
  check(ns.DungeonArea()==nil,"missing difficulty cannot create a catch-all learning key")
  difficulty=1
  for j=1,3 do
    pairAt(13,14)
    check(not labels(1,2,chain.."+1"),"unnamed room needs three close confirmations")
    fight(1,2)
    check(db.log[#db.log].packArea==root,"fallback location recorded on each pack pull")
    wait(16)
    reset()
  end
  ns.LoadDungeonPacks(profile)
  pairAt(13,14)
  check(labels(1,2,chain.."+1") and book(root.."59e,60e").joined==3,
    "three confirmed pairs in an unnamed room survive reload")
  wait(8)
  check(views()[#views()].packArea==root,"anonymous sightings record the active fallback")
  reset()
  mapID=500
  pairAt(13,14)
  check(labels(1,2,"-"),"an identified floor does not inherit unlocated pulls")
  for j=1,3 do
    fight(1,2)
    wait(16)
    reset()
    pairAt(13,14)
  end
  check(labels(1,2,chain.."+1"),"a mapped floor learns under its own key")
  reset()
  mapID=501
  pairAt(13,14)
  check(labels(1,2,"-"),"different UI maps keep separate evidence")
  reset()
  mapID,difficulty=nil,2
  pairAt(13,14)
  check(labels(1,2,"-"),"unnamed packs respect difficulty")
  reset()
  difficulty,instance=1,430
  pairAt(13,14)
  check(labels(1,2,"-"),"unnamed packs respect instance ID")
  reset()
  instance=429
  ns.ForgetLearned()
  local function nearby(a,b,far,rank)
    mob(1,13,a)
    mob(2,far and 28 or 14,b,rank)
    wait(8)
  end
  local first,second=root.."57e,58e",root.."58e,59e"
  profile.staticPacks[first]={joined=1,split=0}
  profile.staticPacks[second]={joined=1,split=0}
  ns.LoadDungeonPacks(profile)
  nearby(57,58)
  check(labels(1,2,"-"),"one pull of each level variant cannot grant a chain")
  reset()
  book(second).joined=2
  ns.LoadDungeonPacks(profile)
  nearby(57,58)
  check(labels(1,2,chain.."+1") and book(first).joined==1 and book(second).joined==2,
    "observed 57/58 and 58/59 elite pairs corroborate each other without copying observations")
  fight(1,2)
  check(db.log[#db.log].packPooled and db.log[#db.log].packConfidence==80,
    "combined evidence is identifiable in the pull log")
  reset()
  nearby(56,57)
  check(labels(1,2,"-"),"no transitive match to a third unobserved level variant")
  reset()
  nearby(57,58,false,"normal")
  check(labels(1,2,"-"),"pooled observations cannot cross ranks")
  reset()
  nearby(57,58,true)
  check(labels(1,2,"-"),"pooled pairs cannot bridge a gap between separate rows")
  reset()
  book(first).split=1
  ns.LoadDungeonPacks(profile)
  nearby(57,58)
  check(labels(1,2,"-"),"a recorded split vetoes borrowed evidence")
  reset()
  ns.ForgetLearned()
  for _,codes in ipairs({"56e,57e","57e,58e","58e,59e"}) do
    profile.staticPacks[root..codes]={joined=1,split=0}
  end
  ns.LoadDungeonPacks(profile)
  nearby(57,58)
  check(labels(1,2,"-"),"a middle level cannot connect incompatible evidence two levels apart")
  reset()
  ns.ForgetLearned()
  for _,codes in ipairs({"57n,58n,58n","57n,58n,59n","58n,58n,58n"}) do
    profile.staticPacks[root..codes]={joined=1,split=0}
  end
  ns.LoadDungeonPacks(profile)
  for i,level in ipairs({57,58,58}) do mob(i,27.5,level,"normal") end
  wait(3)
  check(labels(1,3,chain.."+2"),"three compatible Dire Maul trios share support")
  reset()
  ns.ForgetLearned()
  GetRealZoneText,GetInstanceInfo,GetMinimapZoneText,GetZoneText=real,info,mini,zone
  C_Map.GetBestMapForUnit,C_Map.GetMapInfo=getMap,getInfo
  instance,room=329,"The Gauntlet"
end

-- Measured four-pack before the 22:16 pull. The distance span crossed
-- 10.5 yards for the final 2.7 seconds while every enemy stood still.
do
  room="Gap test"
  local ready={}
  local function add(i,code)
    local s={unit=unit(i),speed=0,active=true,inCombat=false,fill=0}
    s.dTrace={state=s,code=code,since=NOW-7,still=NOW-7}
    ready[i]=s
  end
  for i,code in ipairs({"58e","58e","59e","54n"}) do add(i,code) end
  local function scan(front,third)
    NOW=NOW+0.2
    for i,d in ipairs({front,32.5,third,37.5}) do
      local t=ready[i].dTrace
      t.d,t.lo,t.at=d,math.floor(d/5)*5,NOW
    end
    ns.FindDungeonPacks(ready,NOW)
    local p=ready[1].dPack
    return p and p==ready[2].dPack and p==ready[3].dPack and p==ready[4].dPack and p
  end
  local function establish()
    for i=1,8 do scan(27.2,37.5) end
  end
  check(not scan(25,32.5),"a spread-out group cannot start with the hold allowance")
  establish()
  local ok=true
  for _,d in ipairs({26.8,26.5,25.4,25,25,25,25,25,25,25,25,25,25,25}) do
    local p=scan(d,d>25 and 37.5 or 32.5)
    ok=ok and p and p.source=="cluster" and p.heldAt
  end
  check(ok,"Dire Maul four-pack survives a small bracket crossing until combat")
  local returned=scan(27.2,37.5)
  check(returned and not returned.heldAt,"returning to normal spacing does not restart the initial wait")
  for i=1,14 do scan(25,32.5) end
  for i=1,4 do scan(25,32.5) end
  check(not scan(25,32.5),"the hold expires without a new compact measurement")
  establish()
  check(not scan(23,32.5),"large changes break the hold immediately")
  establish()
  ready[1].dTrace.walking=true
  check(not scan(25,32.5),"a departing mob cannot be kept by distance tolerance")
  ready[1].dTrace.walking=false
  establish()
  add(1,"58e")
  check(not scan(25,32.5),"a replacement with the same level is not the previous member")
  establish()
  room="Next room"
  check(not scan(25,32.5),"a room transition cancels the hold")
  establish()
  scan(25,32.5)
  ns.ObserveDungeonPacks(ready,NOW)
  ns.ObserveDungeonPacks({},NOW+1.5)
  local recorded=book("329/1|Next room|54n,58e,58e,59e")
  check(recorded and recorded.wide==1 and recorded.joined==0,
    "a held estimate cannot convert a spread-out pull into close evidence")
  ns.ForgetLearned()
  reset()
end
-- Ring of the Law. Replay the last distance samples through the trace
-- tracker, using estimated 5-yard brackets where the journal omits them.
do
  instance,room=230,"Ring of the Law"
  ns.ForgetLearned()
  local states={}
  local function begin(levels,elite)
    states={}
    NOW=NOW+2
    for i,level in ipairs(levels) do
      AddMob(unit(i),{level=level})
      states[i]={unit=unit(i),active=true,exactLevel=true,fill=0,inCombat=false,
        cls=elite and i~=5 and "elite" or "normal"}
    end
  end
  local function scan(distances,speeds)
    NOW=NOW+0.2
    local ready={}
    for i,d in ipairs(distances) do
      local s=states[i]
      s.estimate,s.speed,s.lo=d,speeds[i],math.floor(d/5)*5
      s.hi=s.lo+5
      ns.TrackDungeon(s,NOW)
      ready[i]=s
    end
    ns.FindDungeonPacks(ready,NOW)
    return states[1].dPack
  end
  local function whole(n,source)
    local pack=states[1].dPack
    if not pack or #pack.members~=n or pack.source~=source then return false end
    for i=2,n do if states[i].dPack~=pack then return false end end
    return true
  end
  local function column(tail,late)
    begin({52,51,50,51,51})
    local speeds={8.1,7.7,8.1,8.5,tail}
    for _,row in ipairs({
      {42.5},{38.7,42.5},{37.1,37.5},{35.4,37.5,37.5},{34.6,37.5,37.5,42.5},
      {33.2,34.6,37.5,37.5,42.5},{31.8,33.1,37.5,37.5,37.5},
      {29.6,31.5,33.9,37.5,37.5},{27.9,30,32.5,33.8,37.5},
      {26.3,28.9,31,32.1,late and 37.5 or 33.8},
      {25,27.5,28.8,30.5,late and 37.5 or 32.1},
    }) do scan(row,speeds) end
  end
  column(9)
  check(whole(5,"motion"),"synchronized rows at 7.7 to 9 yd/s predict one five-pack on a first visit")
  column(11)
  check(not whole(5,"motion"),"an unrelated faster runner cannot join through bracket offsets")
  column(9,true)
  check(not whole(5,"motion"),"speed and proximity cannot replace the rear row's second crossing")
  -- The new Ring of the Law waves reached the party before every rear
  -- plate crossed two marks. These are measured distances, in arrival order.
  local function rush(tail)
    begin({50,51,52,52,50})
    for _,row in ipairs({
      {37.5},{37.5,42.5},{37.5,37.5,42.5},{34.6,37.5,37.5,42.5},
      {32.9,37.5,37.5,37.5},{31.3,33.8,37.5,37.5,37.5},
      {30,32.1,33.8,37.5,37.5},{28.9,30.5,32.1,33.8,37.5},
    }) do scan(row,{8,8.2,8.4,7.8,tail}) end
  end
  rush(7.8)
  check(whole(5,"motion") and not states[1].dPack.confidence,
    "a fast five-pack with a newly visible tail has a plain +4")
  rush(0)
  check(not whole(5,"motion"),"a stationary tail cannot join the running wave")
  rush(nil)
  check(not whole(5,"motion"),"a hidden speed cannot complete an approaching column")
  rush(11)
  check(not whole(5,"motion"),"a much faster arrival cannot complete a column")
  local function braking()
    begin({52,50,52,51,51})
    for _,row in ipairs({
      {37.5,37.5,42.5},{37.5,37.5,37.5},{32.5,37.5,37.5,37.5},
      {32.5,32.5,37.5,37.5,42.5},{32.5,32.5,32.9,37.5,37.5},
      {29.5,32.5,30,34.4,37.5},
    }) do scan(row,{8.1,8.7,8.3,8.1,8.1}) end
  end
  braking()
  check(whole(5,"motion"),"the second arena wave is visible before the first stop")
  local stopped={8.1,0,0,0,0}
  scan({27.5,29.2,30,33.1,37.5},stopped)
  for i=1,3 do scan({25,32.5,30,37.5,37.5},stopped) end
  check(whole(5,"motion") and states[1].dPack.heldAt,
    "a brief split when four runners stop together keeps the original five")
  scan({25,32.5,30,37.5,37.5},stopped)
  check(not whole(5,"motion"),"continued separation cannot extend the charge grace")
  braking()
  scan({32.5,32.5,30,34,37.5},stopped)
  check(not whole(5,"motion"),"a runner reversing direction immediately ends the hold")
  braking()
  states[5].dTrace=nil
  scan({27.5,29.2,30,33.1,37.5},stopped)
  check(not whole(5,"motion"),"a replacement plate cannot inherit a braking wave")
  local function arrivals(firstSpeed)
    begin({60,60,60,60,60,60},true)
    scan({37.5},{firstSpeed})
    scan({32.5,37.5,37.5},{firstSpeed,6.5,6.7})
    scan({32.5,37.5,37.5,37.5},{firstSpeed,6.5,6.7,6.6})
    scan({32.5,32.5,37.5,37.5,37.5,37.5},{firstSpeed,6.5,6.7,6.6,10.9,6.5})
    scan({29.3,32.5,37.5,32.5,37.5,37.5},{0,6.5,6.7,6.6,10.9,6.5})
    local d={29.3,32.5,32.5,32.5,37.5,32.5}
    local partial=scan(d,{0,0,0,0,0,7.2})
    scan(d,{0,0,0,0,0,0})
    return partial
  end
  check(not arrivals(8.4) and whole(6,"cluster"),"a stopping wave is visible on the final scan without a partial +4")
  arrivals(0)
  check(not whole(6,"cluster"),"a stationary bystander cannot be credited with the approach")
  arrivals(nil)
  check(not whole(6,"cluster"),"missing speed is not an observed approach")

  local function chase(level,distance)
    begin({50,52,level or 50})
    for _,d in ipairs({37.5,34.6,32.9,31.3,29.6,27.9,26.2,25,23.2,20.6,20}) do
      scan({d,distance or 37.5,42.5},{8.1,0,0})
    end
  end
  chase()
  check(not states[1].dPack,"no first-visit guess between a runner and distant stationary enemies")
  local entry={dungeon=true,res="multiple",grp=2,packArea="230/1|Ring of the Law|",members={
    {packClass="52n",spd=0,d=42.5,seen=2.8},{packClass="50n",spd=8.1,d=20,seen=3}}}
  db.log[#db.log+1]=entry
  ns.LoadDungeonPacks(profile)
  ns.LoadDungeonPacks(profile)
  chase()
  check(whole(2,"history") and not states[3].dPack and not next(profile.staticPacks),
    "a past stretched pair predicts the runner and stationary partner without a gold chain")
  chase(50,42.5)
  check(whole(2,"history"),"a matching pair can span one extra range bracket")
  chase(52)
  check(not states[1].dPack,"two plausible stationary partners leave the runner unassigned")
  begin({50,50,52})
  for _,d in ipairs({37.5,32.5,27.5,22.5,20}) do scan({d,d,37.5},{8.1,8.1,0}) end
  check(not states[3].dPack,"a standing partner cannot attach to two possible runners")
  begin({50,52})
  for i=1,5 do scan({20,37.5},{8.1,0}) end
  check(not states[1].dPack,"speed without two approaching marks is insufficient")
  begin({50,52})
  for _,d in ipairs({37.5,32.5,27.5,22.5,20}) do scan({d,37.5},{8.1}) end
  check(not states[1].dPack,"an unknown speed cannot identify the stationary partner")
  chase(50,37.5)
  scan({15,42.5,42.5},{8.1,0,0})
  check(not states[1].dPack,"the pair cue is bounded by the recorded gap and one bracket")
  room="Other room"
  chase()
  check(not states[1].dPack,"a runner pattern cannot cross room boundaries")
  room="Ring of the Law"
  entry.members[1].packClass=false
  ns.LoadDungeonPacks(profile)
  chase()
  check(not states[1].dPack,"a malformed pair in a saved journal is ignored")
  entry.members[1].packClass="52n"
  local key=entry.packArea.."50n,52n"
  profile.staticPacks[key]={joined=0,split=1}
  ns.LoadDungeonPacks(profile)
  chase()
  check(not states[1].dPack,"a confirmed split overrides the distant pair hint")
  ns.ForgetLearned()
  chase()
  check(not states[1].dPack,"forget removes runner hints immediately")
  ns.LoadDungeonPacks(profile)
  chase()
  check(not states[1].dPack,"forgotten distant pairs cannot return after reloading")
  reset()
end
-- Scholomance: provisional pairs, crowded rows and local counterexamples.
do
  instance,room=289,"The Reliquary"
  local area="289/1|The Reliquary|"
  ns.ForgetLearned()
  local function line(levels,d)
    for i,level in ipairs(levels) do mob(i,d or 17,level) end
  end
  line({57,58,59})
  wait(7)
  mob(4,17,58)
  wait(7)
  mob(5,17,57)
  wait(40)
  check(labels(1,5,"-"),"staggered arrivals in a single range band do not justify a five-pack")
  for i=1,2 do UNITS[unit(i)].speed=2.5 end
  wait(5)
  for i=1,2 do UNITS[unit(i)].speed=0 end
  wait(48)
  check(labels(1,5,"+4"),"a synchronized start and stop corroborates an isolated row with late arrivals")
  reset()
  for i,d in ipairs({17,22,22,22,27,32,32}) do mob(i,d) end
  wait(45)
  check(labels(1,7,"-"),"a depth cut through a continuous row cannot justify a +4 or a detached pair")
  reset()
  line({57,58,59,58,57})
  wait(12)
  check(labels(1,5,"+4"),"a compact isolated row arriving together can still be a five-pack")
  reset()
  mob(1,22,58)
  mob(2,27,58)
  wait(21)
  check(labels(1,2,"-"),"an unobserved pair needs a longer continuous watch")
  wait(12)
  check(labels(1,2,"+1") and not next(profile.staticPacks),"a stable isolated pair is provisional only")
  mob(3,17,57).speed=2.5
  wait(4)
  check(labels(1,3,"-"),"a third enemy passing one bracket away invalidates the pair")
  FireEvent("NAME_PLATE_UNIT_REMOVED",unit(3))
  UNITS[unit(3)]=nil
  wait(6)
  check(labels(1,2,"-"),"a break in isolation restarts the pair timer")
  reset()
  mob(1,27,58).speed=2.5
  mob(2,17,59).speed=2.5
  wait(19)
  check(labels(1,2,"+1"),"two isolated walkers with steady separation can precede their second mark")
  UNITS[unit(2)].speed=SECRET
  wait(4)
  check(labels(1,2,"-"),"an unmeasured walker cannot maintain a weak pair")
  reset()
  mob(1,27,58).speed=2.5
  mob(2,17,59).speed=3.5
  wait(35)
  check(labels(1,2,"-"),"different walking speeds are not parallel motion")
  reset()
  for i=1,3 do mob(i,7+i*10).speed=2.5 end
  wait(25)
  check(labels(1,3,"-"),"three equally spaced walkers cannot supply an isolated pair")
  reset()
  mob(1,22,58)
  wait(11)
  mob(2,22,58)
  wait(35)
  check(labels(1,2,"-"),"isolation alone is insufficient for unrelated arrivals")
  PLAYER.speed=7
  for i=1,2 do UNITS[unit(i)].distance=17 end
  wait(6)
  check(labels(1,2,"-"),"crossing one mark while approaching does not bypass the pause")
  PLAYER.speed=0
  wait(7)
  check(labels(1,2,"+1"),"a common crossing and pause support a long isolated observation")
  fight(1,2)
  local r=db.log[#db.log]
  check(r and r.packSource=="cluster" and not r.packConfidence and r.shownCount==1,
    "an inferred pair has a count but no static score")
  check(r and r.approach and r.approach[#r.approach]:match(",cluster,%d+,[%d%.]+"),
    "anonymous dungeon traces include plate ages for replay")
  wait(15)
  reset()
  ns.ForgetLearned()

  local trio=area.."57e,58e,59e"
  profile.packs={{key=trio,joined=true}}
  ns.LoadDungeonPacks(profile)
  line({57,60,58,60,59,60,60})
  wait(16)
  check(labels(1,1,"+2") and labels(3,3,"+2") and labels(5,5,"+2")
      and labels(2,2,"-") and labels(4,4,"-") and labels(6,7,"-"),
    "one exact trio can be identified in a seven-pack without assigning the leftovers")
  reset()
  line({57,58,59,58,60,60,60})
  wait(16)
  check(not labels(1,3,"+2") and not labels(2,4,"+2"),
    "interchangeable duplicates cannot be chosen by nameplate order")
  reset()
  profile.packs[2]={key=area.."56e,60e,61e",joined=true}
  ns.LoadDungeonPacks(profile)
  line({57,58,59,60,61,56,62})
  wait(16)
  check(not labels(1,3,"+2") and not labels(4,6,"+2"),
    "two equally plausible loose cores cannot be selected by iteration order")
  reset()
  ns.ForgetLearned()
  local denied=area.."57e,58e,58e"
  profile.staticPacks[denied]={joined=0,split=1}
  ns.LoadDungeonPacks(profile)
  line({57,58,59})
  wait(20)
  check(labels(1,3,"-") and not book(trio),"a one-level split veto is local and never stored as an observation")
  reset()
  line({57,59,59})
  wait(20)
  check(labels(1,3,"+2"),"one split cannot propagate to two level changes")
  reset()
  line({57,58})
  mob(3,17,59,"normal")
  wait(20)
  check(labels(1,3,"+2"),"a rank change prevents a borrowed veto")
  reset()
  room="Other room"
  line({57,58,59})
  wait(20)
  check(labels(1,3,"+2"),"a nearby-level split remains in the same room")
  reset()
  room="The Reliquary"
  profile.staticPacks[trio]={joined=2,split=0}
  ns.LoadDungeonPacks(profile)
  line({57,58,59})
  wait(5)
  check(labels(1,3,chain.."+2"),"direct positive evidence takes precedence over a neighboring split")
  reset()
  profile.staticPacks[trio]=nil
  profile.staticPacks[area.."57e,59e,59e"]={joined=2,split=0}
  ns.LoadDungeonPacks(profile)
  line({57,58,59})
  wait(20)
  check(labels(1,3,"-"),"a nearby split also blocks borrowing a gold chain from another level variant")
  reset()
  ns.ForgetLearned()
  line({57,58,59})
  wait(20)
  check(labels(1,3,"+2"),"forget clears both the positive and the inferred negative index")
  reset()
end
-- Scholomance. Keep a negative observation local to an exact pair until
-- it has repeated in a named room. Neither the guess nor the veto is saved.
do
  instance,room=289,"The Reliquary"
  local area="289/1|The Reliquary|"
  local denied=area.."57e,59e"
  local function stand(level)
    mob(1,22,level)
    mob(2,22,59)
    wait(30)
  end
  profile.staticPacks[denied]={joined=0,split=1}
  ns.LoadDungeonPacks(profile)
  stand(57)
  check(labels(1,2,"-"),"one split still blocks the original pair")
  reset()
  stand(58)
  check(labels(1,2,"+1") and not book(area.."58e,59e"),"one split cannot veto a neighboring pair")
  reset()
  book(denied).split=2
  ns.LoadDungeonPacks(profile)
  stand(58)
  check(labels(1,2,"-"),"repeated splits transfer to an adjacent pair in the same room")
  reset()
  book(denied).wide=2
  ns.LoadDungeonPacks(profile)
  stand(58)
  check(labels(1,2,"+1"),"conflicting co-pulls prevent transferring a pair veto")
  reset()
  ns.ForgetLearned()

  -- The far pair came into combat just as one of the near plates vanished.
  room=""
  local root="289/1||"
  local trio=root.."58e,59e,59e"
  profile.staticPacks[root.."57e,59e"]={joined=1,split=3}
  profile.staticPacks[trio]={joined=3,split=0}
  ns.LoadDungeonPacks(profile)
  mob(1,22,59)
  mob(2,22,58)
  wait(18)
  mob(3,37,58)
  mob(4,37,59)
  wait(22)
  check(labels(3,4,"-"),"a stationary pair still needs a continuous watch")
  wait(4)
  check(labels(3,4,"+1"),"a tight pair is ready by 2.4 seconds despite a nearby-level veto in an unnamed room")
  FireEvent("NAME_PLATE_UNIT_REMOVED",unit(2))
  UNITS[unit(2)]=nil
  wait(3)
  check(labels(1,1,"-") and labels(3,4,"+1"),"losing a bystander cannot stretch a broad gold trio onto the far pair")
  fight(3,4)
  local r=db.log[#db.log]
  check(r and r.shownCount==1 and not r.packConfidence,"the far pair logs a plain count on the pull")
  wait(16)
  reset()
  ns.ForgetLearned()
  profile.staticPacks[trio]={joined=3,split=0}
  ns.LoadDungeonPacks(profile)
  mob(1,22,59)
  mob(2,27,58)
  mob(3,27,59)
  wait(5)
  check(labels(1,3,chain.."+2"),"an exact broad trio still starts compact")
  for _,d in ipairs({32,37}) do
    for i=2,3 do UNITS[unit(i)].distance=d end
    wait(4)
  end
  check(labels(1,3,chain.."+2"),"the original trio can stretch while all three traces remain")
  reset()
  ns.ForgetLearned()
  room="The Reliquary"
  local function stretch(level)
    mob(1,22,level)
    mob(2,37,58)
    mob(3,37,59)
    wait(8)
  end
  local exact=area.."58e,59e,59e"
  profile.staticPacks[exact]={joined=3,wide=1,split=0}
  profile.staticPacks[area.."58e,59e"]={joined=2,split=0}
  ns.LoadDungeonPacks(profile)
  stretch(60)
  check(labels(1,1,"-") and labels(2,3,chain.."+1"),"a loose level match cannot extend a known pair across a gap")
  reset()
  book(exact).wide=0
  ns.LoadDungeonPacks(profile)
  stretch(59)
  check(labels(1,1,"-") and labels(2,3,chain.."+1"),"a close-only trio cannot absorb a separate known pair")
  reset()
  book(exact).wide=1
  ns.LoadDungeonPacks(profile)
  stretch(59)
  check(labels(1,3,chain.."+2"),"an exact trio observed across a gap can start spread out")
  reset()
  ns.ForgetLearned()
end
-- Chamber of Summoning. Only the two front enemies entered combat.
do
  room="Chamber of Summoning"
  local area="289/1|Chamber of Summoning|"
  local four=area.."57e,58e,59e,59e"
  local function rows(stagger,back)
    mob(1,32,57)
    wait(stagger)
    mob(2,32,59)
    wait(stagger)
    mob(3,back,59)
    wait(3*stagger)
    mob(4,back,58)
    wait(10)
  end
  rows(2,37)
  check(labels(1,4,"-"),"staggered rows wait for stable membership without an initial +3")
  wait(8)
  check(labels(1,4,"+1") and not next(profile.staticPacks),"two stable rows get separate provisional counts")
  fight(1,2)
  check(db.log[#db.log].shownCount==1,"the front pair records one predicted companion")
  wait(16)
  check(book(area.."57e,59e") and not book(four) and not book(area.."58e,59e"),
    "only the observed pair enters the book")
  reset()
  ns.ForgetLearned()
  rows(0,37)
  wait(16)
  check(labels(1,4,"+3"),"two rows that arrived together still form a four-pack")
  reset()
  rows(2,32)
  wait(16)
  check(labels(1,4,"+3"),"arrival times alone cannot cut through a distance tie")
  reset()
  rows(2,37)
  FireEvent("NAME_PLATE_UNIT_REMOVED",unit(4))
  UNITS[unit(4)]=nil
  mob(4,37,58)
  wait(8)
  check(not labels(1,4,"+1"),"a replacement at the same distance does not inherit two settled rows")
  reset()
  profile.staticPacks[four]={joined=2,split=0}
  ns.LoadDungeonPacks(profile)
  rows(2,37)
  check(labels(1,4,chain.."+3"),"a confirmed whole group wins over apparent rows")
  reset()
  ns.ForgetLearned()
  profile.staticPacks[area.."57e,59e"]={joined=0,split=1}
  ns.LoadDungeonPacks(profile)
  rows(2,37)
  wait(12)
  check(labels(1,2,"-") and labels(3,4,"+1"),"a rejected front row does not block the back row")
  reset()
  ns.ForgetLearned()
end

-- The Shadow Vault. The tank pulled 0.4 seconds after both walkers appeared.
do
  room="The Shadow Vault"
  local key="289/1|The Shadow Vault|58e,59e"
  local function walkers(speed,offset)
    PLAYER.speed=7
    mob(1,27+(offset or 0),59).speed=speed or 2.7
    mob(2,22+(offset or 0),58).speed=2.5
    wait(2)
  end
  walkers()
  check(labels(1,2,"-"),"one moving scan without history is not a pair")
  wait(2)
  check(labels(1,2,"+1"),"two parallel scans can identify a newly visible pair")
  mob(3,27,59)
  wait(2)
  check(not labels(1,2,"+1"),"a nearby bystander cancels the fast pair")
  reset()
  walkers(3)
  UNITS[unit(1)].speed=2.7
  wait(2)
  check(labels(1,2,"-"),"both scans must qualify for an early parallel pair")
  wait(2)
  check(labels(1,2,"+1"),"the second matching scan completes the early pair")
  reset()
  mob(3,37,60)
  walkers(nil,-5)
  wait(4)
  check(labels(1,2,"-"),"a third visible enemy prevents the two-plate shortcut even at a distance")
  reset()
  room=""
  profile.staticPacks["289/1||58e,59e"]={joined=0,split=0,wide=1}
  ns.LoadDungeonPacks(profile)
  walkers()
  check(labels(1,2,"-"),"a whole-dungeon observation cannot justify an instant moving pair")
  reset()
  ns.ForgetLearned()
  room="The Shadow Vault"
  profile.staticPacks[key]={joined=0,split=0,wide=1}
  ns.LoadDungeonPacks(profile)
  walkers()
  check(labels(1,2,"+1"),"a prior wide co-pull in the same room supports the first parallel scan")
  fight(1,2)
  local r=db.log[#db.log]
  check(r.shownCount==1 and r.packSource=="motion" and not r.packConfidence,
    "a fast moving count is not a static chain")
  wait(16)
  reset()
  ns.ForgetLearned()
  profile.staticPacks[key]={joined=0,split=1,wide=1}
  ns.LoadDungeonPacks(profile)
  walkers()
  wait(8)
  check(labels(1,2,"-"),"a conflicting split vetoes even the fast moving estimate")
  reset()
  ns.ForgetLearned()
end
-- Moving between room labels must not restart a physical observation.
-- Only an uninterrupted pair can carry time, never an old room's evidence.
do
  instance,room=289,""
  local vault="289/1|Barov Family Vault|"
  local key=vault.."60e,60e"
  local function approach()
    room=""
    mob(1,37,60)
    mob(2,37,60)
    PLAYER.speed=7
    wait(6)
    UNITS[unit(2)].distance=32
    wait(2)
    UNITS[unit(1)].distance=32
    room="Barov Family Vault"
    wait(6)
    PLAYER.speed=0
    wait(8)
  end
  approach()
  check(labels(1,2,"+1"),"two stable 60s crossing into Barov retain the shared crossing and pause")
  fight(1,2)
  local entry=db.log[#db.log]
  local change=entry.areaChanges and entry.areaChanges[1]
  check(entry.shownCount==1 and change and change.from=="289/1||" and change.to==vault
       and entry.approach[change.frame],"room changes are tied to the correct approach frame")
  wait(15)
  check(book(key) and book(key).joined==1 and not book("289/1||60e,60e"),
    "only the room at combat gets the new observation")
  reset()
  ns.ForgetLearned()
  profile.staticPacks[key]={joined=0,split=1}
  ns.LoadDungeonPacks(profile)
  approach()
  wait(20)
  check(labels(1,2,"-"),"a destination-room veto takes priority over carried observation time")
  reset()
  ns.ForgetLearned()
  room="Other room"
  mob(1,22,60)
  mob(2,22,60)
  wait(20)
  instance,room=429,"Barov Family Vault"
  wait(10)
  check(labels(1,2,"-"),"the observation clock cannot follow the player into another instance")
  reset()
  instance,room=289,""
  mob(1,22,60)
  mob(2,22,60)
  wait(20)
  FireEvent("NAME_PLATE_UNIT_REMOVED",unit(2))
  UNITS[unit(2)]=nil
  room="Barov Family Vault"
  mob(2,22,60)
  wait(10)
  check(labels(1,2,"-"),"a replacement at the doorway cannot inherit another plate's timer")
  reset()
  ns.ForgetLearned()
end

-- A small bracket shift briefly merges the two front plates into a crowd.
do
  instance,room=289,""
  local area="289/1||"
  local pair=area.."58e,58e"
  profile.packs={{key=pair,joined=true}}
  ns.LoadDungeonPacks(profile)
  local function front()
    mob(1,22,58)
    mob(2,22,58)
    wait(6)
    for i=3,6 do mob(i,27,i%2==0 and 58 or 59) end
    wait(4)
    UNITS[unit(1)].distance=17
    wait(2)
  end
  front()
  check(labels(1,2,"+1") and labels(3,6,"-"),"front pair survives a range mark without absorbing the back row")
  fight(1,2)
  local entry=db.log[#db.log]
  check(entry.shownCount==1 and entry.packHeld and not entry.packConfidence,
    "a held front pair is logged as a plain count")
  wait(16)
  reset()
  front()
  wait(10)
  check(labels(1,2,"-"),"a weak hold cannot renew itself indefinitely")
  reset()
  front()
  UNITS[unit(3)].distance=22
  wait(2)
  check(not labels(1,2,"+1"),"a third enemy level with the back member immediately ends a hold")
  reset()
  front()
  FireEvent("NAME_PLATE_UNIT_REMOVED",unit(2))
  UNITS[unit(2)]=nil
  mob(2,22,58)
  wait(2)
  check(not labels(1,2,"+1"),"a reused plate cannot inherit a hold")
  reset()
  ns.ForgetLearned()
end

-- In coarse areas the same two levels occur in many different rooms.
do
  local area="289/1||"
  local a,b=area.."58e,58e",area.."59e,59e"
  local four=area.."58e,58e,59e,59e"
  local mixed=area.."58e,58e,59e,60e"
  profile.packs={{key=a,joined=true},{key=b,joined=true},{key=a,joined=true}}
  profile.staticPacks[mixed]={joined=1,split=1}
  profile.staticPacks[area.."58e,59e,59e"]={joined=3,split=0}
  ns.LoadDungeonPacks(profile)
  local function row()
    for i,l in ipairs({58,59,59,58}) do mob(i,i==4 and 22 or 27,l) end
    wait(14)
  end
  row()
  check(labels(1,4,"+3"),"two loose pair patterns and a conflicting level variant cannot split a cohesive four")
  UNITS[unit(4)].speed=2.8
  wait(15)
  check(labels(1,4,"+3"),"one member moving inside a stable four does not expose a false static trio")
  UNITS[unit(4)].distance=27
  wait(6)
  UNITS[unit(4)].speed=0
  wait(4)
  check(labels(1,4,"+3"),"the four remain together when the moving member rejoins the row")
  fight(1,4)
  wait(16)
  check(book(four) and book(four).joined==1 and book(mixed).split==1,
    "only the actual four receive positive evidence")
  reset()
  ns.ForgetLearned()
  profile.packs={{key=a,joined=true},{key=b,joined=true}}
  profile.staticPacks[four]={joined=0,split=1}
  ns.LoadDungeonPacks(profile)
  row()
  check(not labels(1,4,"+3"),"direct negative evidence still blocks an anonymous quartet")
  reset()
  ns.ForgetLearned()
  row()
  UNITS[unit(4)].speed=2.8
  UNITS[unit(4)].distance=17
  wait(10)
  check(not labels(1,4,"+3"),"a walker leaving the formation ends the four-pack hold")
  reset()
  ns.ForgetLearned()
end
-- Dungeon learning and the journal must agree on staggered pull waves.
do
  instance,room=289,"Chamber of Summoning"
  local area="289/1|Chamber of Summoning|"
  local function line(n)
    for i=1,n do mob(i,22,57+i) end
    wait(16)
  end
  local function logs()
    local last=db.log[#db.log]
    return last,db.log[#db.log-1]
  end
  line(4)
  local before=logs()
  fight(1,2)
  local first=logs()
  local approach=first.approach
  PLAYER.combat=true
  wait(2)
  fight(3,4)
  local entry,prior=logs()
  check(prior==before and entry==first and entry.res=="multiple" and entry.grp==4 and #entry.members==4,
    "staggered 2+2 in the join window is logged once even after the player enters combat")
  check(entry.waves and entry.waves[1].size==2 and entry.waves[2].size==2 and entry.waves[2].delay==0.3,
    "the merged journal keeps the original wave sizes and relative timing")
  local seen,ok,primary={},true,0
  for _,m in ipairs(entry.members) do
    if seen[m.traceID] or m.shownCount~=3 or m.packSource~="cluster" then ok=false end
    seen[m.traceID]=true
    if m.primary then primary=primary+1 end
  end
  check(ok and primary==1 and entry.approach==approach and entry.packArea==area,
    "each member uses the original +3 and the first approach even after the plates refresh")
  wait(15)
  check(samples()==1 and book(area.."58e,59e,60e,61e").joined==1,
    "a unified journal event does not double-count the learned four")
  reset()
  ns.ForgetLearned()
  line(5)
  before=logs()
  fight(1,2)
  fight(3,5)
  entry,prior=logs()
  check(prior==before and entry.grp==5 and #entry.members==5 and entry.waves[2].size==3,
    "the Chamber 2+3 counts as five enemies")
  wait(15)
  reset()
  ns.ForgetLearned()
  line(2)
  before=logs()
  fight(1,1)
  check(logs()==before,"a lone filtered party pull is still quiet")
  wait(3)
  fight(2,2)
  entry,prior=logs()
  check(prior==before and entry.grp==2 and entry.members and #entry.members==2 and entry.waves[2].delay==0.4,
    "two individually filtered singles can be logged as one pair")
  wait(16)
  reset()
  ns.ForgetLearned()
  line(4)
  fight(1,2)
  first=logs()
  wait(4)
  fight(3,4)
  entry,prior=logs()
  check(prior==first and entry.grp==2 and first.grp==2 and not entry.waves and not first.waves,
    "0.5 seconds apart is outside the join window even within one wall-clock second")
  reset()
  ns.ForgetLearned()
  line(4)
  fight(1,2)
  first=logs()
  room="Other room"
  fight(3,4)
  entry,prior=logs()
  check(prior==first and first.grp==2 and entry.grp==2 and entry.packArea~=first.packArea,
    "a room change during the pull never joins separate room records")
  reset()
  ns.ForgetLearned()
end
-- East Garrison. A later row starts its own estimate beside a stable
-- trio. No member of that row should inherit the old trio's label.
do
  instance,room=230,"East Garrison"
  local function front()
    for i=1,3 do mob(i,17,51) end
    wait(20)
    mob(4,22,50)
    mob(5,22,51)
    wait(4)
  end
  front()
  check(labels(1,3,"+2") and labels(4,5,"-"),"an older trio survives a later row entering the range bracket")
  wait(6)
  fight(1,3)
  local r=db.log[#db.log]
  check(r.packHeld and r.shownCount==2 and #r.members==3 and not r.packConfidence,
    "a held trio records its original plain count at combat")
  wait(14)
  reset()
  ns.ForgetLearned()
  front()
  wait(14)
  check(labels(1,3,"-"),"the hold does not renew itself in a persistent crowd")
  reset()
  front()
  UNITS[unit(4)].distance=17
  wait(3)
  check(not labels(1,3,"+2"),"an interleaved bystander breaks the trio hold")
  reset()
  front()
  UNITS[unit(3)].speed=3
  wait(2)
  check(not labels(1,3,"+2"),"an independently moving member breaks the trio hold")
  reset()
  ns.ForgetLearned()
end

-- A known five-pack must not borrow plates from another group of
-- the same rank standing among it on the Dark Iron Highway.
do
  room="Dark Iron Highway"
  local key="230/1|Dark Iron Highway|51e,51e,53e,53e,53e"
  profile.staticPacks[key]={joined=2,split=0}
  ns.LoadDungeonPacks(profile)
  local function pack()
    for i,l in ipairs({51,51,53,53,53}) do mob(i,i==1 and 27 or 32,l) end
  end
  pack()
  mob(6,27,54)
  mob(7,22,52)
  wait(12)
  check(not labels(1,5,chain.."+4"),"interleaved elites invalidate a five-plate subset selected only by level")
  reset()
  pack()
  wait(4)
  check(labels(1,5,chain.."+4"),"the same five on their own still earn the gold chain")
  mob(6,27,54,"normal")
  wait(6)
  check(labels(1,5,chain.."+4") and labels(6,6,"-"),"a different-rank bystander cannot hide a distinct learned group")
  reset()
  ns.ForgetLearned()
end

-- Manufactory. Ten plates were separate before the two rear plates
-- shared the last bracket with an otherwise indistinguishable level 56.
do
  instance,room=230,"The Manufactory"
  local levels={56,56,56,54,55,56,56,54,56,56,55,56}
  local initial={27.5,28.9,22.5,27.5,27.5,32.5,32.5,32.5,32.5,27.5,37.5}
  local middle={26.1,27.5,22.5,27.5,27.5,32.5,32.5,32.5,32.5,27.5,32.5,32.5}
  local closer={24.6,26,22.5,22.5,27.5,29.7,32.5,32.5,32.5,27.5,32.5,32.5}
  local final={23.2,24.6,22.5,22.5,27.5,28.4,28.9,27.5,32.5,27.5,32.5,32.5}
  local states
  local function begin()
    states={}
    NOW=NOW+2
    for i,l in ipairs(levels) do
      AddMob(unit(i),{level=l})
      states[i]={unit=unit(i),active=true,exactLevel=true,fill=0,inCombat=false,cls="normal",speed=0}
    end
  end
  local function scan(distances)
    NOW=NOW+0.2
    local ready={}
    for i,d in ipairs(distances) do
      local s=states[i]
      s.estimate,s.lo=d,math.floor(d/5)*5
      s.hi=s.lo+5
      ns.TrackDungeon(s,NOW)
      table.insert(ready,1,s)
    end
    ns.FindDungeonPacks(ready,NOW)
  end
  local function ten()
    local p=states[1].dPack
    if not p or #p.members~=10 then return false end
    for i=2,10 do if states[i].dPack~=p then return false end end
    return not states[11].dPack and not states[12].dPack
  end
  begin()
  scan(initial)
  scan(middle)
  scan(closer)
  check(not ten(),"the crowd needs movement evidence before an unlearned +9")
  scan(final)
  check(ten() and states[1].dPack.source=="cluster" and not next(profile.staticPacks),
    "the original ten retain their identities when the rear row catches up")
  begin()
  scan(middle)
  scan(closer)
  scan(final)
  check(not ten(),"a distance tie without earlier separation cannot identify ten of twelve")
  begin()
  scan(initial)
  scan(middle)
  scan(closer)
  states[9].dTrace=nil
  scan(final)
  check(not ten(),"a replacement plate cannot inherit a crowded formation")
  begin()
  scan(initial)
  scan(middle)
  scan(closer)
  states[9].speed=nil
  scan(final)
  check(not ten(),"unknown speed cannot validate a first-visit crowd")
  begin()
  scan(initial)
  for i=1,5 do scan(middle) end
  check(not ten(),"waiting in two range bands alone cannot create a large group")
  reset()
  ns.ForgetLearned()
end
-- The Barrow Deeps. One exception can demote a recurring pair to a
-- plain count without re-enabling matching subsets or nearby levels.
do
  instance,room=3052,"Blackmaw Den"
  local area="3052/1|Blackmaw Den|"
  local key=area.."61e,61e"
  local function pair(joins,splits,extra)
    reset()
    ns.ForgetLearned()
    profile.staticPacks[key]={joined=joins,split=splits,wide=1}
    ns.LoadDungeonPacks(profile)
    mob(1,27,61)
    mob(2,32,61)
    if extra then mob(3,37,62) end
    wait(4)
  end
  pair(2,1)
  check(labels(1,2,"-"),"two close pulls and a wide one cannot override a split")
  pair(5,2)
  check(labels(1,2,"-"),"a second split vetoes even a recurring pair")
  pair(5,1,true)
  check(labels(1,3,"-"),"a split pair cannot be picked out of a crowd")
  pair(5,1)
  check(labels(1,2,"+1"),"Blackmaw repeated isolated pair recovers a plain count")
  fight(1,2)
  local entry=db.log[#db.log]
  check(entry.shownCount==1 and entry.packSource=="history" and not entry.packConfidence,
    "a demoted pair has no gold chain evidence in the journal")
  wait(15)
  check(book(key).joined==6 and book(key).split==1,"a new co-pull keeps the earlier split")
  reset()
  ns.ForgetLearned()

  -- Track individual measured ranges between item marks.
  local states
  local function start(levels,normal)
    reset()
    states={}
    for i,level in ipairs(levels) do
      AddMob(unit(i),{level=level})
      states[i]={unit=unit(i),active=true,exactLevel=true,fill=0,inCombat=false,
        cls=i==normal and "normal" or "elite",speed=0}
    end
  end
  local function scan(distances,speeds,player)
    NOW=NOW+0.2
    local ready={}
    for i,d in ipairs(distances) do
      local s=states[i]
      s.estimate,s.lo=d,math.floor(d/5)*5
      s.hi,s.playerSpeed,s.speed=s.lo+5,player or 0,speeds and speeds[i] or 0
      ns.TrackDungeon(s,NOW)
      ready[i]=s
    end
    ns.FindDungeonPacks(ready,NOW)
    return states[1].dPack
  end
  local function plain(p)
    return p and p==states[2].dPack and p.source=="history" and #p.members==2
  end
  profile.packs={{key=key,joined=true}}
  ns.LoadDungeonPacks(profile)
  start({61,61})
  check(plain(scan({21.8,27.5},{2.5,0})),"a known pair is identified before the last mark")
  local p=scan({20.3,27.5},{2.5,0})
  check(plain(p) and p.heldAt and plain(scan({19.7,27.5},{2.5,0})),"a runner stopping leaves the same +1 visible")
  for _=1,5 do p=scan({19.7,27.5},{2.5,0}) end
  check(not p,"an isolated pair cannot renew the short hold")
  start({61,61})
  scan({21.8,27.5})
  states[2].dTrace=nil
  check(not scan({19.7,27.5}),"a different plate cannot inherit a hold")
  start({61,61})
  scan({21.8,27.5})
  check(not scan({18,27.5}),"a large separation cancels a held pair immediately")

  local function doorway()
    room="Blackmaw Den"
    start({61,61})
    scan({32.5,37.5},nil,7)
    scan({29.8,37.5},nil,7)
    room="Shimmering Cavern"
    return scan({28.7,32.5},nil,7)
  end
  check(plain(doorway()),"only a plain count crosses a doorway")
  for _=1,6 do p=scan({25,32.5},nil,7) end
  check(plain(p) and plain(scan({25,29.4},nil,7)),"inward crossings keep a stationary pair through the approach")
  check(not scan({25,32.5},nil,0),"the extra doorway hold ends when the player stops")
  doorway()
  check(not scan({27,32.5},{1.5,0},7),"independent movement breaks the doorway hold")
  profile.staticPacks["3052/1|Shimmering Cavern|61e,61e"]={joined=0,split=1}
  ns.LoadDungeonPacks(profile)
  check(not doorway(),"a local split beats a count carried through a doorway")
  reset()
  ns.ForgetLearned()

  room="Blackmaw Den"
  local mixed=area.."61e,61n"
  local function walkers(joins,splits,other,reverse)
    ns.ForgetLearned()
    profile.staticPacks[mixed]={joined=joins,split=splits}
    ns.LoadDungeonPacks(profile)
    start({61,61,61,61},2)
    for i=0,10 do
      local d=reverse and 25+i*0.2 or 27-i*0.2
      p=scan({d,d+1,27.5,32.5},{2.5,3.7,other or 0,0})
      if i==4 then check(not p,"unconfirmed mixed movement cannot trigger the shortcut") end
    end
    return p
  end
  check(not walkers(0,0),"unfamiliar mixed ranks do not form a pair")
  check(not walkers(1,1),"a split blocks the mixed-rank hint")
  check(not walkers(1,0,2.5),"a third walker invalidates the mixed-rank hint")
  check(not walkers(1,0,0,true),"two receding enemies are not closing together")
  check(plain(walkers(1,0)) and not states[3].dPack and not states[4].dPack,
    "the learned walkers are separated from two stationary elites despite their different speeds")
  check(walkers(2,0) and p.source=="static" and p==states[2].dPack,
    "two confirmed mixed-rank pulls can show a chain on the two walkers")
  reset()
  ns.ForgetLearned()

  profile.staticPacks[key]={joined=3,split=0}
  ns.LoadDungeonPacks(profile)
  start({61,61,61})
  p=scan({25,32.5})
  check(p and p.source=="static","an unambiguous pair can display the chain")
  scan({23.7,32.5,37.5},{0,0,1.7})
  check(not states[2].dPack and not states[3].dPack,"the chain cannot switch between three identical elites")
  for _=1,8 do scan({21.5,32.5,37.5},{1.7,0,1.7}) end
  check(not states[2].dPack and not states[3].dPack,"the ambiguous pair stays hidden on subsequent scans")
  p=scan({27,32})
  check(p and p.source=="static","the chain returns when only the pair remains")
  profile.staticPacks[area.."61e,61e,61e"]={joined=0,wide=1,split=0}
  ns.LoadDungeonPacks(profile)
  start({61,61,61})
  scan({21.5,32.5,37.5},{1.7,0,1.7})
  check(not states[2].dPack and not states[3].dPack,"an observed wide trio prevents a misleading pair on a later visit")
  profile.staticPacks[area.."61e,61e,61e"]={joined=2,split=0}
  ns.LoadDungeonPacks(profile)
  p=scan({29,32.5,37.5})
  check(p and p.source=="static" and #p.members==3,"a confirmed full trio still takes priority")
  reset()
  ns.ForgetLearned()
end
-- Blackrock Spire. Treat missing speeds as missing for the entire view.
do
  instance,room=229,"Tazz'Alaor"
  local function hiddenFour()
    for i,level in ipairs({56,56,57,55}) do mob(i,i==3 and 37 or 32,level).speed=SECRET end
  end
  hiddenFour()
  wait(16)
  check(labels(1,4,"-"),"a brief glimpse with hidden speeds is insufficient")
  UNITS[unit(3)].distance=32
  wait(6)
  check(labels(1,4,"+3"),"four close, simultaneously visible elites can receive a plain range count")
  fight(1,4)
  local pull=db.log[#db.log]
  check(pull.packSource=="range" and pull.shownCount==3 and pull.spd==nil and not pull.packConfidence,
    "the journal distinguishes a range forecast from a standstill and from a fixed chain")
  wait(15)
  reset()
  ns.ForgetLearned()
  hiddenFour()
  UNITS[unit(4)].speed=1.5
  wait(25)
  check(not labels(1,4,"+3"),"a measured walker prevents a range-only four")
  reset()
  mob(1,27,58).speed=SECRET
  mob(2,27,58,"normal").speed=SECRET
  wait(30)
  check(labels(1,2,"-"),"unknown speeds do not group mixed ranks")
  reset()
  mob(1,27,58).speed=SECRET
  wait(10)
  mob(2,27,58).speed=SECRET
  wait(30)
  check(labels(1,2,"-"),"staggered arrivals cannot qualify on range alone")
  reset()
  mob(1,27,58).speed=SECRET
  mob(2,27,58).speed=SECRET
  wait(21)
  check(labels(1,2,"+1"),"a stable same-rank pair is visible through a sustained loss of speed")
  UNITS[unit(2)].distance=37
  wait(3)
  check(labels(1,2,"-"),"a widening range breaks an unmeasured pair")
  reset()
  ns.ForgetLearned()
end

do
  local states
  local function start(levels,ages,ranks)
    reset()
    states={}
    for i,level in ipairs(levels) do
      AddMob(unit(i),{level=level})
      states[i]={unit=unit(i),active=true,exactLevel=true,fill=0,inCombat=false,
        cls=ranks and ranks[i] or "elite",addedAt=NOW-(ages and ages[i] or 0)}
    end
  end
  local function scan(distances,speeds,mv)
    NOW=NOW+0.2
    for i,d in ipairs(distances) do
      local s=states[i]
      s.estimate,s.lo=d,math.floor(d/5)*5
      s.hi,s.playerSpeed,s.speed=s.lo+5,mv,speeds and speeds[i]
      ns.TrackDungeon(s,NOW)
    end
    ns.FindDungeonPacks(states,NOW)
    return states[1].dPack
  end
  local function whole(source)
    local pack=states[1].dPack
    if not pack or #pack.members~=#states or pack.source~=source then return false end
    for _,s in ipairs(states) do if s.dPack~=pack then return false end end
    return true
  end
  start({58,58})
  for _=1,8 do scan({27,27}) end
  states[2].dTrace=nil
  for _=1,4 do scan({27,27}) end
  check(not whole("range"),"a replacement at the same range needs its own observation")
  for _=1,7 do scan({27,27}) end
  check(whole("range"),"a replacement can qualify after the full observation")
  NOW=NOW+0.5
  scan({27,27})
  check(not whole("range"),"an interruption clears the range-only estimate")
  start({58,58})
  for _=1,8 do scan({27,32}) end
  for _=1,5 do scan({32,27}) end
  check(not whole("range"),"opposite range crossings cannot confirm an unmeasured pair")
  start({58,58})
  for _=1,8 do scan({27,27}) end
  room="Different room"
  for _=1,5 do scan({27,27}) end
  check(not whole("range"),"a new room restarts a range-only estimate")
  profile.staticPacks["229/1|Different room|58e,58e"]={joined=0,split=1}
  ns.LoadDungeonPacks(profile)
  for _=1,12 do scan({27,27}) end
  check(not whole("range"),"a local split vetoes a range-only estimate")
  ns.ForgetLearned()

  -- The stadium gates open on slow, mixed-rank groups. Some sprint
  -- only in the final frame and others never run at all.
  room="Blackrock Stadium"
  local function wave(mv,late,reverse,tail)
    start({60,58,57},{0,0,late or 0},{nil,"normal","normal"})
    for i=1,11 do
      scan({i<4 and 27.5 or 22.5,i<6 and 27.5 or 22.5,
        reverse and (i<7 and 22.5 or 27.5) or 27.5},{2.2,1.8,tail},mv)
    end
  end
  wave(0,0,false,1.9)
  check(whole("motion") and not states[1].dPack.confidence,"a slow trio can close one mark at staggered times")
  scan({22.5,22.5,22.5},{8,8,8},0)
  check(whole("motion"),"a last-moment sprint keeps the slow wave")
  scan({22.5,22.5,22.5},{2.2,8,1.9},0)
  check(not whole("motion"),"a single sprint breaks the slow wave")
  wave(7,0,false,1.9)
  check(not whole("motion"),"player movement cannot supply slow-wave crossings")
  wave(nil,0,false,1.9)
  check(not whole("motion"),"unknown player speed cannot prove a shared approach")
  wave(0,1,false,1.9)
  check(not whole("motion"),"a late walker does not join a slow wave")
  wave(0,0,true,1.9)
  check(not whole("motion"),"a retreating member breaks a slow wave")
  wave(0,0,false,0)
  check(not whole("motion"),"a stationary bystander cannot join a slow wave")
  wave(0,0,false,nil)
  check(not whole("motion"),"an unmeasured bystander cannot join a slow wave")
  start({59,60,57,58,57})
  for i=1,12 do scan({i<4 and 32.5 or 27.5,i<6 and 32.5 or 27.5,32.5,32.5,32.5},
    {1.8,2.1,1.7,2.5,1.4},0) end
  check(not whole("motion"),"two inward crossings cannot confirm a five-pack")
  scan({27.5,27.5,27.5,32.5,32.5},{1.8,2.1,1.7,2.5,1.4},0)
  check(whole("motion"),"a majority closing together confirms the five-pack")

  room="Mok'Doom"
  local function duo(stagger,tail)
    start({55,55},{0,3.2})
    for i=1,16 do
      scan({i<5 and 27.5 or 22.5,i<stagger and 27.5 or tail},{0,0},7)
    end
  end
  duo(14,22.5)
  check(whole("cluster") and not states[1].dPack.confidence,"staggered stationary arrivals converge on the same step")
  for _=1,40 do scan({22.5,22.5},{0,0},0) end
  check(whole("cluster"),"a long pause after convergence does not lose a stationary pair")
  scan({22.5,22.5},{0,2.5},0)
  check(not whole("cluster"),"the count ends when one of the stationary enemies starts walking")
  duo(5,22.5)
  check(not whole("cluster"),"one simultaneous crossing while running past two plates is insufficient")
  duo(14,24.9)
  check(not whole("cluster"),"a lasting separation prevents the converging pair")
  duo(18,22.5)
  check(not whole("cluster"),"both isolated enemies must cross")

  room="Dragonspire Hall"
  local key="229/1|Dragonspire Hall|59e,59e,60e,60e"
  local near="229/1|Dragonspire Hall|59e,60e,60e,60e"
  local function hall(age)
    start({59,60,59,60,60,59,60,59},{2.7,2.6,2.6,2,2.6,age,1.3,0.8})
    scan({23.6,24.4,23.6,25.5,15,15.3,32.5,32.5},{0,0,0,0,0,0,0,0},7)
    return states[1].dPack
  end
  profile.packs={{key=key,joined=true}}
  profile.staticPacks[key]={joined=1,split=0}
  ns.LoadDungeonPacks(profile)
  check(not hall(2.6),"two similar outsiders in the next range partition veto a weak four")
  check(hall(1) and states[1].dPack.source=="history","a single matching outsider does not veto the same four")
  profile.staticPacks[near]={joined=1,split=0}
  profile.staticPacks["229/1|Dragonspire Hall|59e,59e,59e,60e"]={joined=1,split=0}
  ns.LoadDungeonPacks(profile)
  check(not hall(2.6),"a pooled chain cannot select four interchangeable elites")
  check(hall(1) and states[1].dPack.pooled,"a distinct four still benefits from pooled evidence")
  profile.staticPacks[key]={joined=2,split=0}
  ns.LoadDungeonPacks(profile)
  check(hall(2.6) and states[1].dPack.source=="static" and not states[1].dPack.pooled,
    "direct repeated evidence takes priority over the pooled-match guard")
  reset()
  ns.ForgetLearned()
end
PLAYER.instanceType=nil
wait(1)
five()
wait(20)
check(labels(1,5,"-"),"no anonymous dungeon guesses in the open world")
RESULTS[#RESULTS+1]=string.format("dungeon packs: %d passed, %d failed",passed,failed)
