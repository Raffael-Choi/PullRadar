-- Dungeon groups. Hostile names, types and GUIDs can all be secret. Use
-- ordinary range checks and combat transitions, never screen coordinates.
-- The limits below tune a forecast, not an NPC's actual assist radius.
local _, ns = ...
local LIMIT, MAX_PACK = 120, 12
local MAX_DEPTH, MAX_GAP = 10.5, 6
local HOLD_SECONDS, HALF_STEP = 3.2, 2.5
-- Crowds this large in several brackets included separate pulls in the
-- recorded runs. A range cluster alone is weak evidence in that case.
local CROWD = 8
local LARGE = 5 -- require more than a compact range for a large stationary pack
local SETTLE, EXTRA_WAIT = 0.4, 0.8
local PAIR_STILL, PAIR_MOVING = 2.6, 1.4 -- continuous seconds away from other candidates
local PAIR_SCAN = 0.2 -- one dungeon grouping interval
local PAIR_CLEARANCE = MAX_GAP+HALF_STEP
local ARRIVAL_GAP, RANGE_WAIT = 0.5, 1.8
local RUN_VARIATION = 0.2 -- relative speed spread for two synchronized moving rows
local SPEED_GRACE = 1.2 -- reuse a measured standstill across short API gaps
local CHARGE_GRACE = 0.7
local JOIN, OBSERVE = 0.45, 1.25
local STATIC_LIMIT, STATIC_DEPTH = 2048, 20
local RANGE_STEP = 5 -- one item range bracket
local MOTION_STEPS = 15 -- around three seconds at the dungeon scan rate
local MOTION_MARGIN = 0.1 -- ignore close ties in squared yards
local pending, closeView
local forecasts = {} -- immutable membership of the latest scan, indexed by continuous trace
local known, patterns = {}, {}
local trusted, templates = {}, {}
local peers, pooled = {}, {}
local splits,splitCache,splitCount = {},{},0
local runners = {}
local orders,orderArea

local function Read(fn,...)
  if type(fn)~="function" then return end
  local ok,value=pcall(fn,...)
  if ok then return ns.Plain(value) end
end

local function Place(value)
  if type(value)=="string" and #value<=200 and value:find("%S") and not value:find("|",1,true) then
    return value
  end
end

-- A UI map can describe a whole dungeon. Never treat a continent, a
-- duplicate of the instance name or a missing map as a named room.
local function FallbackRoom(zone,instance)
  local mini=Place(Read(GetMinimapZoneText))
  if mini and mini~=zone and mini~=instance then return mini end
  local label=Place(Read(GetZoneText))
  if label and label~=zone and label~=instance then return label end
  local id=C_Map and Read(C_Map.GetBestMapForUnit,"player")
  if ns.Number(id,1,1000000) and id%1==0 then
    local info=Read(C_Map.GetMapInfo,id)
    local kind=type(info)=="table" and ns.Plain(info.mapType)
    if kind==4 or kind==5 then return "@map:"..id end -- Dungeon or Micro
  end
  return ""
end

local function Broad(area)
  return area:sub(-2)=="||" or area:match("|@map:%d+|$")~=nil
end

local function Area()
  local real=Place(Read(GetRealZoneText))
  local zone,sub,instance=real,Place(Read(GetSubZoneText))
  if GetInstanceInfo then
    local ok, name, _, difficulty, _, _, _, _, map = pcall(GetInstanceInfo)
    if ok then
      instance=Place(ns.Plain(name))
      map, difficulty = ns.Plain(map), ns.Plain(difficulty)
      if ns.Number(map,1,1000000) and ns.Number(difficulty,0,1000000) then
        zone = map.."/"..difficulty
      end
    end
  end
  if not zone then return end
  if not sub or sub==real or sub==instance then
    if zone==real then return end
    sub=FallbackRoom(real,instance)
  end
  return zone.."|"..sub.."|"
end
ns.DungeonArea=Area

-- Level and rank describe a composition, never an identity. Keep repeated
-- ranks in the key so a pack of three is distinct from a pack of five.
local function Signature(area, group)
  if not area then return end
  local codes = {}
  for i, t in ipairs(group) do codes[i] = t.code end
  table.sort(codes)
  return area .. table.concat(codes, ",")
end

-- Sort levels within rank, including duplicates. Spacing ranks by 1000
-- prevents an elite from substituting for a normal enemy at any level.
local function Composition(key)
  if type(key)~="string" or #key>512 then return end
  local area,codes = key:match("^([^|]+|[^|]*|)([^|]+)$")
  if not area or codes:find(",,") or codes:match("^,") or codes:match(",$") then return end
  local levels = {}
  for code in codes:gmatch("[^,]+") do
    local level, rank = code:match("^([1-9]%d?%d?)([ernstm])$")
    if not level or #levels>=MAX_PACK then return end
    levels[#levels+1] = rank:byte()*1000 + tonumber(level)
  end
  if #levels<2 then return end
  table.sort(levels)
  return area, levels
end

-- Long-term evidence is separate from the rolling list of recent pulls.
-- Leave room for new observations by retiring weak one-offs first.
local function Record(book,key,field)
  if not book[key] then
    if not Composition(key) then return end
    local size,weakest,low = 0,nil,math.huge
    for k,row in pairs(book) do
      size=size+1
      local total=row.joined+row.split+row.wide
      if total<low or (total==low and k<weakest) then weakest,low=k,total end
    end
    if size>=STATIC_LIMIT then book[weakest]=nil end
    book[key]={joined=0,split=0,overlap=0,wide=0}
  end
  book[key][field]=math.min(1000000,book[key][field]+1)
end

local function Counter(n)
  return ns.Number(n,0,1000000) and n%1==0
end

local function LoadBook(profile)
  local book = {}
  if type(profile.staticPacks)~="table" then
    for _,row in ipairs(profile.packs) do Record(book,row.key,row.joined and "joined" or "split") end
    -- Some of the original journal supplied the shipped examples. Subtract
    -- that overlap once. Subsequent play always adds fresh evidence.
    for key,row in pairs(book) do
      row.overlap=math.min(row.joined,ns.BUILTIN_PACKS[key] or 0)
    end
  else
    local size=0
    for key,row in pairs(profile.staticPacks) do
      if type(row)=="table" and Composition(key) and Counter(row.joined) and Counter(row.split)
          and Counter(row.wide or 0) and Counter(row.overlap or 0) and (row.overlap or 0)<=row.joined then
        book[key]={joined=row.joined,split=row.split,overlap=row.overlap or 0,wide=row.wide or 0}
        size=size+1
        if size>=STATIC_LIMIT then break end
      end
    end
  end
  profile.staticPacks=book
end

-- Once the approach frames expire, the two pull records still contain
-- per-plate counts. Only accept one exchange between different sizes:
-- exact static forecasts, a continuous run of IDs, and a like-for-like
-- replacement from the second wave that was already present at the first.
local function TrimmedSwap(first,second,area,keyA,keyB)
  if first.grp==second.grp then return false end
  local seen,low,high,exchange,partner={},math.huge,0
  for i,entry in ipairs({first,second}) do
    local group={}
    for _,m in ipairs(entry.members) do
      if type(m)~="table" or not Counter(m.traceID) or seen[m.traceID]
          or type(m.packClass)~="string" or not m.packClass:match("^%d%d?%d?[ernstm]$") then return false end
      seen[m.traceID]=true
      low,high=math.min(low,m.traceID),math.max(high,m.traceID)
      group[#group+1]={code=m.packClass}
      if i==1 then
        if m.packSource~="static" or m.packVariant then return false end
        if m.dungeonCount==second.grp-1 and not exchange then exchange=m.packClass
        elseif m.dungeonCount~=first.grp-1 then return false end
      else
        if type(m.seen)~="number" or m.seen<second.t-first.t then return false end
        if m.packClass==exchange then partner=true end
      end
    end
    if Signature(area,group)~=(i==1 and keyA or keyB) then return false end
  end
  return partner and high-low+1==first.grp+second.grp
end

-- Early builds could record +A, -A, -B, +B when two adjacent packs
-- exchanged identical plates. Require two complete waves and a matching
-- forecast. Never fall back to counts if a detailed frame contradicts it.
local function RecordedSwap(first,second,keyA,keyB)
  if type(first)~="table" or type(second)~="table" or first.forgotten or second.forgotten
      or first.res~="multiple" or second.res~="multiple" or not first.dungeon or not second.dungeon
      or type(first.t)~="number" or type(second.t)~="number" or second.t-first.t<1 or second.t-first.t>4
      or first.zone~=second.zone or not first.sub or first.sub~=second.sub then return false end
  local area=Composition(keyA)
  if not area or area~=Composition(keyB) or area:match("|([^|]+)|$")~=first.sub then return false end
  for _,entry in ipairs({first,second}) do
    if (entry.packArea and entry.packArea~=area) or type(entry.members)~="table"
        or #entry.members~=entry.grp or entry.grp>MAX_PACK then return false end
  end
  if first.approach==nil then return TrimmedSwap(first,second,area,keyA,keyB) end
  if type(first.approach)~="table" then return false end
  local line=first.approach[#first.approach]
  if type(line)~="string" or #line>2048 then return false end
  local plates={}
  for id,code,leader in line:gmatch(" (%d+),(%d+[ernstm]),[^, ]+,[^, ]+,%d+,static,(%d+)") do
    plates[id]={code=code,leader=leader}
  end
  local groups,seen={},{}
  for i,entry in ipairs({first,second}) do
    local actual={}
    for _,m in ipairs(entry.members) do
      if type(m)~="table" or type(m.traceID)~="number" then return false end
      local p=plates[tostring(m.traceID)]
      if not p or seen[p] or p.code~=m.packClass then return false end
      seen[p]=true
      actual[#actual+1]=p
      local g=groups[p.leader] or {wave=i}
      if g.wave~=i then g.mixed=true end
      g[#g+1]=p
      groups[p.leader]=g
    end
    if Signature(area,actual)~=(i==1 and keyA or keyB) then return false end
  end
  for _,p in pairs(plates) do if groups[p.leader] and not seen[p] then return false end end
  local found={}
  for _,g in pairs(groups) do
    if not g.mixed then return false end
    found[Signature(area,g)]=true
  end
  return found[keyA] and found[keyB]
end

local function RepairSplits(profile,log)
  local rows,book=profile.packs,profile.staticPacks
  local candidates={}
  for i=#rows-3,1,-1 do
    local a,x,y,b=rows[i],rows[i+1],rows[i+2],rows[i+3]
    if a.joined and b.joined and not x.joined and not y.joined and a.key~=b.key
        and ((x.key==a.key and y.key==b.key) or (x.key==b.key and y.key==a.key))
        and book[a.key] and book[b.key] and book[a.key].split>0 and book[b.key].split>0 then
      local pair=a.key.."\n"..b.key
      candidates[pair]=candidates[pair] and -1 or i
    end
  end
  -- The old journal has no timestamps. Skip duplicate sequences rather
  -- than applying the same proof to multiple neighboring pulls.
  local remove={}
  for _,i in pairs(candidates) do
    if i>0 then
      local a,b=rows[i].key,rows[i+3].key
      for j=1,#log-1 do
        if RecordedSwap(log[j],log[j+1],a,b) then
          remove[i+1],remove[i+2]=true,true
          break
        end
      end
    end
  end
  for i=#rows,1,-1 do
    if remove[i] then
      local entry=book[rows[i].key]
      entry.split=math.max(0,entry.split-1)
      table.remove(rows,i)
    end
  end
end

-- The rank is encoded in the thousands. Only neighboring levels of the
-- same rank can match, with duplicates compared in sorted order.
local function LevelCost(a,b)
  if #a~=#b then return end
  local cost=0
  for i,level in ipairs(a) do
    local d=math.abs(level-b[i])
    if d>1 then return end
    cost=cost+d
  end
  return cost
end

local function Trust(area,key,levels,joined,score)
  local candidate={levels=levels,confidence=math.floor(score*100+0.5),key=key}
  trusted[key]=candidate
  known[key]=joined
  templates[area]=templates[area] or {}
  local choices=templates[area][#levels] or {}
  choices[#choices+1]=candidate
  templates[area][#levels]=choices
end

local function IndexStatic(key,row)
  local area,levels=Composition(key)
  if not area then return end
  local broad=Broad(area)
  -- Unnamed areas need an instance and difficulty, never just a zone name.
  if broad and not area:match("^%d+/%d+|") then return end
  local base=ns.BUILTIN_PACKS[key] or 0
  local close=base+(row and row.joined-math.min(base,row.overlap) or 0)
  -- Require three independent wide pulls instead of two close ones.
  local joined=close+(row and row.wide*2/3 or 0)
  local split=row and row.split or 0
  -- A smoothed evidence score, not a measured probability. Splits carry
  -- extra weight because a double pull can look just like a fixed pack.
  local score=(joined+1)/(joined+2+2*split)
  if score>=(broad and 0.8 or 0.75) and (not broad or close>0) then
    Trust(area,key,levels,joined,score)
  elseif split>0 then
    known[key]=0
    -- In a coarse area a mixed record may describe different rooms.
    -- Pairs need repeated negative evidence in a named room.
    local negative=split>close+row.wide
    if (#levels~=2 and (not broad or negative)) or (#levels==2 and not broad and split>=2 and negative) then
      local bucket=area..#levels
      splits[bucket]=splits[bucket] or {}
      splits[bucket][#splits[bucket]+1]=levels
    end
  end
  -- Only actual, unsplit close pulls can corroborate another observation.
  -- Do not count shipped examples or second-hand matches as new pulls.
  if row and row.joined>0 and split==0 then
    local bucket=area..#levels
    local list=peers[bucket] or {}
    peers[bucket]=list
    list[key]={levels=levels,close=row.joined}
  end
end

-- Require three close pulls for a complete compact group. Do not feed
-- the derived score into the book, subset searches or further variants.
-- Cache per observed key, avoiding pairwise work at login and after pulls.
local function PoolNeighbors(area,key,size)
  if not key then return end
  if pooled[key]~=nil then return pooled[key] end
  local list=peers[area..size]
  local p=list and list[key]
  if not p then return end
  local low,high={unpack(p.levels)},{unpack(p.levels)}
  local extra,conflict=0,false
  for _,other in pairs(list) do
    if other~=p and LevelCost(p.levels,other.levels) then
      if p.close+other.close>=3 then extra,conflict=other.close,false; break end
      extra=extra+other.close
      for i,l in ipairs(other.levels) do
        low[i],high[i]=math.min(low[i],l),math.max(high[i],l)
        if high[i]-low[i]>1 then conflict=true end
      end
    end
  end
  pooled[key]=not conflict and extra>0 and p.close+extra>=3 and
    {key=key,confidence=80,pooled=true} or false
  return pooled[key]
end

-- The permanent book deliberately ignores pulls beyond STATIC_DEPTH.
-- A recent simultaneous pull can still identify a more specific pattern:
-- one enemy running towards us and one standing far behind. Preserve the
-- observed roles. This evidence alone must never create a gold chain.
local function RememberRunner(row)
  if type(row)~="table" or row.forgotten or not row.dungeon or row.res~="multiple"
      or row.grp~=2 or type(row.members)~="table" or #row.members~=2 then return end
  local area=row.packArea
  if type(area)~="string" or not area:match("^%d+/%d+|[^|]+|$") or Broad(area) then return end
  for i=1,2 do
    local m=row.members[i]
    if type(m)~="table" or not ns.Number(m.d,0,45) or not ns.Number(m.seen,SETTLE,1000000)
        or type(m.packClass)~="string" or not m.packClass:match("^[1-9]%d?%d?[ernstm]$") then return end
  end
  local a,b=row.members[1],row.members[2]
  if a.d>b.d then a,b=b,a end
  local gap=b.d-a.d
  if gap<=STATIC_DEPTH or gap>STATIC_DEPTH+RANGE_STEP or b.spd~=0
      or type(a.spd)~="number" or a.spd<=0 then return end
  local hints=runners[area] or {}
  hints[a.packClass..","..b.packClass]=gap
  runners[area]=hints
end

local function Index(profile)
  orders,orderArea=nil,nil
  wipe(known)
  wipe(patterns)
  wipe(trusted)
  wipe(templates)
  wipe(runners)
  for _,row in ipairs(ns.db.log) do RememberRunner(row) end
  for _, row in ipairs(profile.packs) do
    known[row.key] = (known[row.key] or 0) + (row.joined and 1 or -1)
  end
  wipe(peers)
  wipe(pooled)
  wipe(splits)
  wipe(splitCache)
  splitCount=0
  for key,row in pairs(profile.staticPacks) do IndexStatic(key,row) end
  for key in pairs(ns.BUILTIN_PACKS) do
    if not profile.staticPacks[key] then IndexStatic(key) end
  end
  -- Parse the handful of learned compositions once, outside the update loop.
  for key, votes in pairs(known) do
    local area, codes = key:match("^(.*|)([^|]+)$")
    if votes > 0 and area then
      local pattern = { key=key, size=0, counts={} }
      for code in codes:gmatch("[^,]+") do
        pattern.size = pattern.size+1
        pattern.counts[code] = (pattern.counts[code] or 0)+1
      end
      if pattern.size >= 2 and pattern.size <= MAX_PACK then
        local choices = patterns[area] or {}
        choices[#choices+1] = pattern
        patterns[area] = choices
      end
    end
  end
end

function ns.LoadDungeonPacks(profile)
  local clean = {}
  if type(profile.packs) == "table" then
    for _, row in ipairs(profile.packs) do
      if type(row) == "table" and type(row.key) == "string" and #row.key <= 512
          and type(row.joined) == "boolean" then
        clean[#clean+1] = { key=row.key, joined=row.joined }
        if #clean > LIMIT then table.remove(clean,1) end
      end
    end
  end
  profile.packs = clean
  local repair=type(profile.staticPacks)=="table" and profile.splitRepair~=2
  LoadBook(profile)
  if repair then RepairSplits(profile,ns.db.log) end
  profile.splitRepair=2
  Index(profile)
end

function ns.CancelDungeonPacks(forget)
  pending,closeView = nil,nil
  forecasts = {}
  if forget then
    wipe(ns.db.dungeon.packs)
    wipe(ns.db.dungeon.staticPacks)
    Index(ns.db.dungeon)
    wipe(runners)
  end
end

local function Save(key, joined)
  if not key or #key > 512 then return end
  local list = ns.db.dungeon.packs
  list[#list+1] = { key=key, joined=joined }
  if #list > LIMIT then table.remove(list,1) end
  Record(ns.db.dungeon.staticPacks,key,joined and "joined" or "split")
end

-- A rejected formation can recur with one enemy a level higher or lower.
-- Limit the veto to a single level in total. Never copy a split into the
-- book or let an inferred veto propagate to another level or another room.
local function Rejected(area,key,size)
  if not area or not key or key:sub(1,#area)~=area then return false end
  if known[key]~=nil then return known[key]<=0 end
  if splitCache[key]~=nil then return splitCache[key] end
  local bucket=area..size
  local rows=splits[bucket]
  if not rows or (peers[bucket] and peers[bucket][key]) then return false end
  local _,levels=Composition(key)
  if not levels then return false end
  local veto=false
  for _,row in ipairs(rows) do
    if LevelCost(levels,row)==1 then veto=true; break end
  end
  if splitCount>=STATIC_LIMIT then wipe(splitCache); splitCount=0 end
  splitCache[key]=veto
  splitCount=splitCount+1
  return veto
end

-- Compare with original observations only. A 59 can match a 60, but
-- the inferred match itself can never turn that 59 into a 61.
local function StaticMatch(area,key,size)
  if trusted[key] then return trusted[key],0 end
  local choices=templates[area] and templates[area][size]
  if not choices or Broad(area) or Rejected(area,key,size) then return end
  local _,levels=Composition(key)
  if not levels then return end
  local best,cost
  for _,p in ipairs(choices) do
    local delta=LevelCost(levels,p.levels)
    if delta and (not best or delta<cost or (delta==cost and
        (p.confidence>best.confidence or (p.confidence==best.confidence and p.key<best.key)))) then
      best,cost=p,delta
    end
  end
  return best,cost
end

local function Evidence(area,group)
  local key=Signature(area,group)
  if Rejected(area,key,#group) then return key,0 end
  local match,cost=StaticMatch(area,key,#group)
  return key,known[key] or (match and known[match.key]),match,cost
end

local ranks = { elite="e", rareelite="r", normal="n", rare="s", trivial="t", minus="m" }

-- Keep the last three signed range crossings for each continuous, idle
-- nameplate. Missing speeds never replace real measurements in the log.
function ns.TrackDungeon(state, now)
  local rank = ranks[state.cls]
  if not state.active or not state.fill or state.incomplete or not state.exactLevel
      or not rank or not state.estimate or ns.JustReset(state,now) then
    state.dTrace, state.dPack = nil, nil
    return
  end
  local t = state.dTrace
  local lo, hi = state.lo, state.hi
  if not t or now-t.at > 0.5 or (lo ~= t.lo and lo ~= t.hi and hi ~= t.lo) then
    local level = ns.Plain(UnitLevel(state.unit))
    if not level or level <= 0 then state.dTrace, state.dPack = nil, nil; return end
    -- Plates often appear before the first bounded item range. Preserve
    -- their actual arrival order when approaching from beyond that range.
    local arrival = math.max(state.addedAt or now,state.calmSince or 0)
    t = { code=tostring(level)..rank, since=arrival, state=state }
    state.dTrace, state.dPack = t, nil
  elseif t.lo ~= lo then
    local mark = lo > t.lo and lo or -t.lo
    if #t > 0 and mark*t[#t].mark < 0 then
      t[1],t[2],t[3] = nil,nil,nil
    elseif #t == 3 then table.remove(t,1) end
    t[#t+1] = { mark=mark, at=now }
  end
  t.at, t.lo, t.hi, t.d = now, lo, hi, state.estimate
  -- The player can cross two range marks on the way to stationary enemies.
  -- Require the NPC itself to have moved throughout the measured interval.
  if state.speed and state.speed>0 then
    t.movingSince = t.movingSince or now
    t.runStart = nil
  else
    if state.speed==nil then t.runStart=nil
    elseif t.movingSince then t.runStart=t.movingSince end
    t.movingSince = nil
  end
  -- The first mob can start charging before combat is reported on the
  -- plates. Only carry forward an already established stationary group.
  if state.speed ~= nil then t.walking = state.speed>0 end
  if state.speed == 0 then
    t.still, t.lastStill = t.still or now, now
  elseif t.walking then
    if not state.dPack or not t.lastStill or now-t.lastStill>CHARGE_GRACE then t.still=nil end
  elseif not t.lastStill or now-t.lastStill>SPEED_GRACE then
    t.still = nil
  end
end

local function Together(a,b,now,offset)
  if not a.movingSince or not b.movingSince then return false end
  local i,j = #a,#b
  if i < 2 or j < 2 then return false end
  if offset then
    -- One row can still be one bracket behind the other at combat start.
    -- Only compare parallel crossings when each row has its own witnesses.
    if a[i].mark*b[j].mark<=0 or math.abs(a[i].mark-b[j].mark)~=RANGE_STEP
        or a[i].mark-b[j].mark~=a[i-1].mark-b[j-1].mark then return false end
  else
    if a[i].mark > b[j].mark then i=i-1
    elseif a[i].mark < b[j].mark then j=j-1 end
    if i<2 or j<2 or a[i].mark~=b[j].mark or a[i-1].mark~=b[j-1].mark then return false end
  end
  if a[i-1].at<a.movingSince or b[j-1].at<b.movingSince then return false end
  local first, last = a[i-1].at-b[j-1].at, a[i].at-b[j].at
  local dt = math.min(a[i].at-a[i-1].at, b[j].at-b[j-1].at)
  return now-math.min(a[i].at,b[j].at) <= 5 and dt <= 4
    and math.max(math.abs(first),math.abs(last)) <= math.min(1.5,0.15+dt)
    and math.abs(last-first) <= 0.2+0.25*dt
end

-- Permit a single offset between two independently synchronized rows.
-- Never use an offset to infer a pair, an end member or a longer chain.
local function MovingTogether(group,now)
  local bridged=false
  for i=2,#group do
    local a,b=group[i-1],group[i]
    if not Together(a,b,now) then
      if bridged or i<3 or i>=#group or b.d-a.d>RANGE_STEP or not Together(a,b,now,true) then return false end
      bridged=true
    end
  end
  return true
end

local function Compatible(a,b,now,checkSpeed)
  if math.abs(a.d-b.d) > MAX_DEPTH then return false end
  if #a>0 and #b>0 and now-math.min(a[#a].at,b[#b].at)<3
      and a[#a].mark*b[#b].mark < 0 then return false end
  if not checkSpeed then return true end
  local sa,sb = a.still and 0 or a.state.speed, b.still and 0 or b.state.speed
  return not sa or not sb or math.abs(sa-sb) <= 0.75
end

local function Compact(group)
  if #group < 2 or #group > MAX_PACK or group[#group].d-group[1].d > MAX_DEPTH then return false end
  for i=2,#group do if group[i].d-group[i-1].d > MAX_GAP then return false end end
  return true
end

local function Mark(group,key,source,otherKey,match)
  match=match or trusted[key]
  local pack = { key=key, members=group, source=match and "static" or source, otherKey=otherKey }
  if match then
    pack.confidence=match.confidence
    pack.variant=match.key~=key
    pack.pooled=match.pooled
  end
  for _,t in ipairs(group) do t.state.dPack = pack end
end

-- Track a continuous observation of these exact plates. A temporary
-- bracket crossing should not fuse two already distinct stationary packs.
local function Window(group,now,area)
  local w = group[1].window
  if not w or w.area~=area or w.size~=#group or now-w.at>0.5 then return end
  for i=2,#group do if group[i].window~=w then return end end
  return w
end

local function CloseRanks(group)
  local a,b = group[1],group[#group]
  return #group>=4 or b.d-a.d<=MAX_GAP or b.lo-a.lo<=5
end

local function Tight(group,now,area)
  if CloseRanks(group) then return true end
  local w = Window(group,now,area)
  return w and now-w.tight<=CHARGE_GRACE
end

-- Carry some observation time over when a late plate joins or leaves.
-- Require the same stationary majority in BOTH groups, and at least one
-- more scan of the new membership. Missing speeds still get the full wait.
local function StableCore(group,now,area)
  local counts={}
  for _,t in ipairs(group) do
    local w=t.window
    if w and w.area==area and now-w.at<=0.5 and w.at<now and w.at-w.since+0.0001>=SETTLE
        and t.still and t.still<=w.at then
      counts[w]=(counts[w] or 0)+1
      if counts[w]>=3 and counts[w]*2>math.max(#group,w.size) then return w end
    end
  end
end

-- A genuine new formation supersedes its subsets once settled. In the
-- meantime keep a previously recognized group on its original plates only.
local function HoldKnown(group,area)
  for _,t in ipairs(group) do
    local pack=t.previous
    if pack and not t.state.dPack then
      local present={}
      for _,other in ipairs(group) do
        if other.previous==pack then present[#present+1]=other end
      end
      if #present==#pack.members and Compact(present) and Signature(area,present)==pack.key then
        local match=StaticMatch(area,pack.key,#present)
        if match then Mark(present,pack.key,"static",nil,match) end
      end
    end
  end
end

-- A common item-range bracket does not establish a link between rows.
-- Leave mixed crowds unassigned until a smaller group, movement or real
-- co-pulls provide support. A tight, single row can still be large.
local function Crowded(group)
  if #group<CROWD then return false end
  return group[#group-1].lo>group[2].lo or group[#group].d-group[1].d>MAX_GAP
end

-- A small wave can stop and enter combat before the usual stationary
-- timer expires. Credit the approach only when everyone was running at
-- the same time and a majority crossed a boundary towards the player.
local function JustArrived(group,now)
  if #group<4 or #group>=CROWD then return false end
  local start,stop,crossed,settled=-math.huge,now,0,0
  for _,t in ipairs(group) do
    if not t.runStart or not t.still or t.state.speed~=0 or now-t.still>CHARGE_GRACE
        or not t.steps[2] then return false end
    start,stop=math.max(start,t.runStart),math.min(stop,t.still)
    if now-t.still+0.0001>=SETTLE/2 then settled=settled+1 end
    local last=t[#t]
    if last and last.at>=t.runStart and now-last.at<=1 then
      if last.mark>0 then return false end
      crossed=crossed+1
    end
  end
  return start+0.1<=stop+0.0001 and now-start+0.0001>=SETTLE
    and crossed*2>#group and settled*2>#group
end

-- A late plate need not be an outsider if members of an otherwise
-- isolated row actually start and stop together. Retain the observation
-- only within the same continuous traces, not across a speed gap.
local function SharedStop(group,now)
  for i,t in ipairs(group) do
    if t.runStart and t.still and now-t.still<=3 then
      for j=1,i-1 do
        local u=group[j]
        if u.runStart and u.still and math.abs(t.runStart-u.runStart)<=0.2
            and math.abs(t.still-u.still)<=0.2 then return true end
      end
    end
  end
end

local function Assign(area, group, now)
  if not Compact(group) then return end
  local key,votes,match=Evidence(area,group)
  if votes and votes <= 0 then return end
  local first, last, motion = now, -math.huge, MovingTogether(group,now)
  local still, unknown, moving = 0, 0, 0
  for _, t in ipairs(group) do
    first, last = math.min(first,t.since), math.max(last,t.since)
    if t.still then still=still+1
    elseif t.walking then moving=moving+1
    else unknown=unknown+1 end
  end
  -- The end plates know whether the row extends beyond this partition.
  -- A range cut through a crowd is not evidence that the first five
  -- members form a pack. A measured run-in can corroborate mixed arrivals.
  local window = Window(group,now,area)
  local established=window and window.source=="cluster"
  local unsupported=#group>=LARGE and (group[1].leftNear or group[#group].rightNear
    or (last-first>SETTLE+0.0001 and not established and not SharedStop(group,now)))
  if not motion and not votes and (Crowded(group) or (unsupported and not JustArrived(group,now))) then
    for _,t in ipairs(group) do t.window=nil; t.state.packReason="crowd" end
    HoldKnown(group,area)
    return
  end
  -- Only carry a forecast across missing speeds while the same plates
  -- stay measurable and compact. A real change in direction, range or
  -- membership is handled by Partition/Compact and breaks this window.
  local anchored = #group>=3 and moving==0 and still*2>#group
  local holding = window and ((window.source=="cluster" and moving==0)
    or (window.source=="motion" and moving==#group))
  if not votes and (anchored or motion or holding) then
    if not window then
      local core=anchored and unknown==0 and StableCore(group,now,area)
      window = { area=area, size=#group, since=core and core.since or now,
        changed=core and now, tight=-math.huge }
      for _,t in ipairs(group) do t.window=window end
    end
    window.at=now
    if CloseRanks(group) then window.tight=now end
  elseif window then
    window.source, window.since = nil, now
  end
  -- A majority of measured stationary members can support a new group
  -- with missing speeds, but only after the longer observation period.
  local wait = SETTLE + (unknown>0 and EXTRA_WAIT or math.min(EXTRA_WAIT,(last-first)*0.3))
  local source
  if votes then source = "history"
  elseif motion then source = "motion"
  elseif holding and (window.source=="motion" or Tight(group,now,area)) then source=window.source
  elseif anchored and ((now-window.since+0.0001>=wait and window.changed~=now) or JustArrived(group,now))
      and Tight(group,now,area) then
    source="cluster"
  end
  if window then window.source=source end
  if source then Mark(group,key,source,nil,match)
  elseif anchored and window and (now-window.since<wait or window.changed==now) then HoldKnown(group,area) end
  local reason = source or (moving>0 and "moving" or unknown>0 and "unknown"
    or #group==2 and "pair" or (window and (now-window.since<wait or window.changed==now)) and "settling" or "spread")
  for _,t in ipairs(group) do t.state.packReason=reason end
end

local function ByRange(a,b)
  if a.d ~= b.d then return a.d < b.d end
  if a.since ~= b.since then return a.since < b.since end
  return a.state.unit < b.state.unit
end

-- Keep the strict speed partition unless the complete moving column
-- has matching range changes. Avoid swallowing a walker or a nearby
-- standing group just because it has the same distance from the player.
local function MovingColumn(front,rear,now)
  if #front+#rear<3 or #front+#rear>MAX_PACK or front[#front].d>rear[1].d
      or rear[#rear].d-front[1].d>MAX_DEPTH or rear[1].d-front[#front].d>MAX_GAP then return end
  local column,slow,fast={},math.huge,0
  for _,row in ipairs({front,rear}) do
    for _,t in ipairs(row) do
      if t.still or not t.movingSince or not t.state.speed then return end
      slow,fast=math.min(slow,t.state.speed),math.max(fast,t.state.speed)
      column[#column+1]=t
    end
  end
  if fast-slow<=RUN_VARIATION*slow and MovingTogether(column,now) then return column end
end

local function Partition(list,now,checkSpeed)
  local groups = {}
  for _, t in ipairs(list) do
    -- A walker passing between two stationary mobs must not split them.
    local best, gap
    for _,group in ipairs(groups) do
      local distance = t.d-group[#group].d
      if distance <= MAX_GAP and (not gap or distance < gap) then
        local fits = true
        for _, other in ipairs(group) do
          if not Compatible(t,other,now,checkSpeed) then fits=false; break end
        end
        if fits then best,gap = group,distance end
      end
    end
    if not best then best={}; groups[#groups+1]=best end
    best[#best+1]=t
  end
  if checkSpeed and #groups>=2 then
    for i=#groups,2,-1 do
      local column=MovingColumn(groups[i-1],groups[i],now)
      if column then groups[i-1]=column; table.remove(groups,i) end
    end
  end
  return groups
end

local function ArrivalSpan(group)
  local first,last = group[1].since,group[1].since
  for i=2,#group do
    first = math.min(first,group[i].since)
    last = math.max(last,group[i].since)
  end
  return last-first
end

-- A common change in range can just be the player moving. Compare only
-- differences in those changes, and only among two already known packs.
-- Reset on a missing scan rather than comparing different time intervals.
local function TrackChanges(t,now)
  local steps=t.steps or {}
  if t.scanAt and now>t.scanAt and now-t.scanAt<=0.35 then
    table.insert(steps,1,t.d-t.scanDistance)
    steps[MOTION_STEPS+1]=nil
  else
    wipe(steps)
  end
  t.steps,t.scanDistance,t.scanAt=steps,t.d,now
end

-- Sum of squared deviations from each formation's mean range change.
-- A one-plate exchange only changes the sums, not the sum of squares.
local function MotionTotals(group,n)
  local totals,travel={},0
  for k=1,n do
    local sum=0
    for _,t in ipairs(group) do sum=sum+t.steps[k] end
    totals[k]=sum
    travel=travel+math.abs(sum)/#group
  end
  return totals,travel
end

local function Replace(group,index,t)
  local out={unpack(group)}
  out[index]=t
  table.sort(out,ByRange)
  return out
end

-- Two packs can be interleaved in range order. Infer the ordering only
-- from separate combat waves in which every member was already visible.
-- Use the larger group as A regardless of which group was pulled first.
local function ObservedOrder(first,second,area,zone,sub)
  if first.res~="multiple" or second.res~="multiple" or first.forgotten or second.forgotten
      or not first.dungeon or not second.dungeon or first.sub~=sub or second.sub~=sub
      or first.zone~=zone or second.zone~=zone or (first.packArea and first.packArea~=area)
      or (sub=="" and (first.packArea~=area or second.packArea~=area))
      or (second.packArea and second.packArea~=area) or type(first.approach)~="table"
      or type(first.t)~="number" or type(second.t)~="number" or second.t-first.t<1
      or second.t-first.t>5 or first.grp==second.grp
      or not ns.Number(first.grp,2,MAX_PACK) or not ns.Number(second.grp,2,MAX_PACK)
      or first.grp+second.grp>MAX_PACK then return end
  local line=first.approach[#first.approach]
  if type(line)~="string" or #line>2048 then return end
  local plates={}
  for id,code,d in line:gmatch(" (%d+),(%d+[ernstm]),([%d%.]+),") do
    plates[id]={code=code,d=tonumber(d)}
  end
  local all,rank,low,high={},nil,math.huge,0
  for _,e in ipairs({first,second}) do
    if type(e.members)~="table" or #e.members~=e.grp then return end
    local group={}
    for _,m in ipairs(e.members) do
      local p=type(m)=="table" and plates[tostring(m.traceID)]
      if not p or not p.d or p.side or m.packClass~=p.code or type(m.seen)~="number" then return end
      rank=rank or p.code:sub(-1)
      if rank~=p.code:sub(-1) then return end
      local level=tonumber(p.code:sub(1,-2))
      low,high=math.min(low,level),math.max(high,level)
      p.side=e.grp==math.max(first.grp,second.grp) and "A" or "B"
      p.age=m.seen-(e.t-first.t)
      group[#group+1],all[#all+1]=p,p
    end
    -- Older logs omit the difficulty. Require local evidence for both
    -- compositions in the current instance and difficulty as well.
    local row=ns.db.dungeon.staticPacks[Signature(area,group)]
    if not row or row.joined==0 then return end
  end
  if high-low>1 then return end
  table.sort(all,function(a,b) return a.d<b.d or (a.d==b.d and a.age>b.age) end)
  if not Compact(all) then return end
  local chars={}
  for i,t in ipairs(all) do
    local prev=all[i-1]
    if prev and prev.side~=t.side and prev.d==t.d and prev.age-t.age<SETTLE then return end
    chars[i]=t.side
  end
  return {rank=rank,low=low,high=high,size=math.max(first.grp,second.grp),order=table.concat(chars)}
end

local function Interleaved(area,a,b)
  if #a==#b or not GetRealZoneText or not GetSubZoneText then return end
  local list,rank,low,high={},a[1].code:sub(-1),math.huge,0
  for _,group in ipairs({a,b}) do
    for _,t in ipairs(group) do
      if t.code:sub(-1)~=rank or (t.walking and not t.still) then return end
      local level=tonumber(t.code:sub(1,-2))
      low,high=math.min(low,level),math.max(high,level)
      list[#list+1]=t
    end
  end
  if high-low>1 then return end
  if orderArea~=area then
    local zone,sub=ns.Plain(GetRealZoneText()),ns.Plain(GetSubZoneText())
    if not zone or not sub then return end
    local log=ns.db.log
    orders,orderArea={},area
    for i=1,#log-1 do
      local row=ObservedOrder(log[i],log[i+1],area,zone,sub)
      if row then orders[#orders+1]=row end
    end
  end
  local votes,total,best,count={},0,nil,0
  for _,row in ipairs(orders) do
    if row.rank==rank and row.size==math.max(#a,#b) and #row.order==#list
        and math.max(row.high,high)-math.min(row.low,low)<=1 then
      total=total+1
      votes[row.order]=(votes[row.order] or 0)+1
      if votes[row.order]>count then count,best=votes[row.order],row.order end
    end
  end
  if count<3 or count*4<total*3 then return end
  -- Break range ties by the previous scan or a clear difference in
  -- arrival times. Unit tokens and table order are not physical clues.
  table.sort(list,function(x,y)
    if x.d~=y.d then return x.d<y.d end
    if (x.steps[1] or 0)~=(y.steps[1] or 0) then return (x.steps[1] or 0)>(y.steps[1] or 0) end
    return x.since<y.since
  end)
  local left,right={},{}
  for i,t in ipairs(list) do
    local prev=list[i-1]
    if prev and prev.d==t.d and best:sub(i-1,i-1)~=best:sub(i,i)
        and (not prev.steps[1] or not t.steps[1] or prev.steps[1]==t.steps[1])
        and math.abs(t.since-prev.since)<SETTLE then return end
    local group=best:sub(i,i)=="A" and left or right
    group[#group+1]=t
  end
  if not Compact(left) or not Compact(right) then return end
  -- Only resolve membership, never change the predicted compositions.
  if #left~=#a then left,right=right,left end
  if Signature(area,left)==Signature(area,a) and Signature(area,right)==Signature(area,b) then
    return left,right
  end
end

local function Refine(area,a,b,waves)
  local keyA,_,matchA=Evidence(area,a)
  local keyB,_,matchB=Evidence(area,b)
  if not matchA or not matchB then return end
  -- Distinct arrivals plus two exact matches outweigh minor differences
  -- caused by the player crossing item-range thresholds while walking.
  if waves and trusted[keyA] and trusted[keyB] then return end
  -- Keep a resolved tie through a standstill. Check trace identity,
  -- composition, area and ordering again before reusing either side.
  local last=a[1].previous
  if last and last.refined then
    local other,left,right=nil,{},{}
    for _,group in ipairs({a,b}) do
      for _,t in ipairs(group) do
        if t.previous==last then left[#left+1]=t
        elseif t.previous and t.previous.refined and (not other or t.previous==other) then
          other=t.previous
          right[#right+1]=t
        end
      end
    end
    table.sort(left,ByRange)
    table.sort(right,ByRange)
    if other and last.otherKey==other.key and other.otherKey==last.key
        and #left+#right==#a+#b and (#left==#a or #left==#b)
        and #left==#last.members and #right==#other.members
        and Compact(left) and Compact(right) and Signature(area,left)==last.key and Signature(area,right)==other.key
        and StaticMatch(area,last.key,#left) and StaticMatch(area,other.key,#right) then
      for _,t in ipairs(left) do t.state.dPack=last end
      for _,t in ipairs(right) do t.state.dPack=other end
      return true
    end
  end
  local n=MOTION_STEPS
  for _,group in ipairs({a,b}) do
    for _,t in ipairs(group) do n=math.min(n,#t.steps) end
  end
  if n<4 then return end
  local sumsA,travelA=MotionTotals(a,n)
  local sumsB,travelB=MotionTotals(b,n)
  if math.max(travelA,travelB)<MAX_GAP/2 then return end

  local function Strength(x,y)
    return (trusted[x] and 1 or 0)+(trusted[y] and 1 or 0)
  end
  local original=Strength(keyA,keyB)
  local best,runner,first,second=0,0
  -- At most one swap. Never change the pack sizes, separate true ranks
  -- or substitute a level variant for a better supported composition.
  for i,t in ipairs(a) do
    for j,u in ipairs(b) do
      if t.code:sub(-1)==u.code:sub(-1) then
        local gain=0
        for k=1,n do
          local delta=u.steps[k]-t.steps[k]
          gain=gain+delta*((2*sumsA[k]+delta)/#a-(2*sumsB[k]-delta)/#b)
        end
        if gain>0.0001 then
          local left,right=Replace(a,i,u),Replace(b,j,t)
          local x,_,mx=Evidence(area,left)
          local y,_,my=Evidence(area,right)
          local grade=Strength(x,y)
          if mx and my and grade>=original and Compact(left) and Compact(right) then
            -- Prefer exact levels over variants when their movement agrees.
            gain=gain+MOTION_MARGIN*(grade-original)
            if gain>best then
              runner,best,first,second=best,gain,left,right
            elseif gain>runner then runner=gain end
          end
        end
      end
    end
  end
  if not first or best-runner<MOTION_MARGIN then return end
  local x,_,mx=Evidence(area,first)
  local y,_,my=Evidence(area,second)
  Mark(first,x,"static",y,mx)
  Mark(second,y,"static",x,my)
  first[1].state.dPack.refined=true
  second[1].state.dPack.refined=true
  return true
end

-- One exact prior trio or quartet can help inside a larger row. Repeated
-- levels do not identify a plate. Reject the choice if exchanging any
-- duplicate could give a comparably tight group. In particular, two
-- identical packs or a tie within one range bracket stay ambiguous.
local function DistinctCore(part,rest)
  local low,high=part[1].d,part[#part].d
  if high-low>MAX_GAP then return false end
  for _,t in ipairs(part) do
    if not t.still or t.walking then return false end
  end
  for _,outside in ipairs(rest) do
    for i,inside in ipairs(part) do
      if outside.code==inside.code then
        -- A duplicate in the same arrival wave cannot be identified
        -- from a slightly shorter measured distance.
        if math.abs(outside.since-inside.since)<=2*SETTLE then return false end
        local a=math.min(outside.d,i==1 and part[2].d or low)
        local b=math.max(outside.d,i==#part and part[#part-1].d or high)
        if b-a<=high-low+HALF_STEP then return false end
      end
    end
  end
  return true
end

-- Level pairs repeat all over a dungeon. In a coarse area, require a
-- separate range band and arrival wave before carving a weak pair out
-- of a larger group. A named room can also be ambiguous when all four
-- arrived together and stand in one band. Leave exact chains alone.
local function DistinctPair(area,group,part,rest,key)
  if #part~=2 or trusted[key] then return true end
  if not Broad(area) then
    return #group~=4 or ArrivalSpan(group)>SETTLE+0.0001
      or group[4].d-group[1].d>MAX_GAP
  end
  -- The only two normals among elites (or vice versa) are identifiable
  -- even when the two rows overlap in measured range.
  local rank=part[1].code:sub(-1)
  local unique=rank==part[2].code:sub(-1)
  for _,t in ipairs(rest) do
    if t.code:sub(-1)==rank then unique=false; break end
  end
  if unique then return true end
  local gap=math.max(rest[1].d-part[2].d,part[1].d-rest[#rest].d)
  if gap<HALF_STEP then return false end
  local first,last=math.min(part[1].since,part[2].since),math.max(part[1].since,part[2].since)
  local before,after=true,true
  for _,t in ipairs(rest) do
    if t.since>first-SETTLE then before=false end
    if t.since<last+SETTLE then after=false end
  end
  return before or after
end

-- A common five-pack can be assembled by picking levels out of two
-- overlapping rows of elites. Do not start a chain from that subset
-- unless the other plates can be separated by range, rank or arrival.
local function DistinctChain(part,rest,key)
  if #part<LARGE or not trusted[key] then return true end
  local ranksHere,first,last={},math.huge,-math.huge
  for _,t in ipairs(part) do
    ranksHere[t.code:sub(-1)]=true
    first,last=math.min(first,t.since),math.max(last,t.since)
  end
  for _,t in ipairs(rest) do
    if ranksHere[t.code:sub(-1)] and t.d>part[1].d-HALF_STEP and t.d<part[#part].d+HALF_STEP
        and t.since>first-EXTRA_WAIT and t.since<last+EXTRA_WAIT then return false end
  end
  return true
end

-- Scan the sorted ranges from each possible first member, skipping
-- unrelated ranks. Never reuse a mob in two forecasts.
local function Subgroup(area,group,rejected)
  if #group < 3 or #group > MAX_PACK or not patterns[area] then return end
  local available = {}
  for _,t in ipairs(group) do available[t.code] = (available[t.code] or 0)+1 end
  local best, remainder, bestKey, otherKey, top, width, delay
  local core,coreKey,conflict
  for _,p in ipairs(patterns[area]) do
    local fits, ambiguous = p.size < #group, false
    for code,n in pairs(p.counts) do
      if (available[code] or 0) < n then fits=false; break end
      if available[code] > n then ambiguous=true end
    end
    if fits then
      for first=1,#group-p.size+1 do
        if p.counts[group[first].code] then
          local part, rest, used = {}, {}, {}
          for i,t in ipairs(group) do
            local n = used[t.code] or 0
            if i>=first and n < (p.counts[t.code] or 0) then
              used[t.code] = n+1
              part[#part+1] = t
            else
              rest[#rest+1] = t
            end
          end
          if #part==p.size and Compact(part) and Signature(area,part)==p.key then
            local restKey = Compact(rest) and Signature(area,rest)
            local both = restKey and (known[restKey] or 0)>0
            -- A known pair alone cannot pick two of three identical mobs.
            -- If both halves match, prefer the tightest complete partition.
            -- When both sides share ranks, require independent evidence
            -- of a split. Distinct arrivals were already handled by Waves.
            local supported = rejected or (both and restKey~=p.key and not ambiguous)
              or (not both and known[p.key]>=2)
            if supported and (both or not ambiguous) and DistinctPair(area,group,part,rest,p.key)
                and DistinctChain(part,rest,p.key) and (not both or
                  (DistinctPair(area,group,rest,part,restKey) and DistinctChain(rest,part,restKey))) then
              local score = both and #group or #part
              local span, lag = part[#part].d-part[1].d, ArrivalSpan(part)
              if both then
                span = span+(rest[#rest].d-rest[1].d)
                lag = lag+ArrivalSpan(rest)
              end
              local tighter = top and (span<width or (span==width and
                (lag<delay or (lag==delay and p.key<bestKey))))
              if not top or score>top or (score==top and tighter) then
                best, remainder, bestKey = part, rest, p.key
                otherKey = both and ambiguous and restKey or nil
                top, width, delay = score, span, lag
              end
            elseif not best and not both and #group>=LARGE and p.size>=3 and p.size<LARGE
                and DistinctCore(part,rest) then
              -- No arbitrary tie breaker for two plausible small packs.
              -- Leave unassigned plates outside the forecast.
              if core then conflict=true end
              core,coreKey=part,p.key
            end
          end
          if not ambiguous then break end
        end
      end
    end
  end
  if not best and core and not conflict then return core,nil,coreKey end
  return best, remainder, bestKey, otherKey
end

-- Two distinct batches of plates can occupy the same range bracket.
-- Only split on an arrival gap if each side can stand on its own.
local function Waves(area,group,now)
  if #group<4 or #group>MAX_PACK then return end
  local times = {}
  for i,t in ipairs(group) do
    if t.walking and not t.still then return end
    times[i] = t.since
  end
  table.sort(times)
  local gap, cut = 2*SETTLE
  for i=2,#times-2 do
    local delta = times[i+1]-times[i]
    if delta>gap and delta>math.max(times[i]-times[1],times[#times]-times[i+1]) then
      gap,cut = delta,times[i]
    end
  end
  if not cut then return end
  local early, late = {}, {}
  for _,t in ipairs(group) do
    local batch = t.since<=cut and early or late
    batch[#batch+1] = t
  end
  for _,batch in ipairs({early,late}) do
    local _,evidence = Evidence(area,batch)
    if not Compact(batch) or (evidence and evidence<=0)
        or (not evidence and (#batch<3 or not Tight(batch,now,area))) then
      return
    end
  end
  return early,late
end

-- A five-pack can match a loose level variant even when an adjacent
-- trio and pair match much better. Compare whole partitions before
-- accepting that variant. Restrict the search to range cuts, and keep
-- an exact full match or a lone historical pair out of this decision.
local function BetterSplit(area,group,cost)
  if #group<4 or #group>MAX_PACK or not templates[area] then return end
  local bestA,bestB,bestCost,bestGap,bestLag
  for i=2,#group-2 do
    if templates[area][i] and templates[area][#group-i] then
      local a,b={unpack(group,1,i)},{unpack(group,i+1)}
      if Compact(a) and Compact(b) then
        local x,_,mx,dx=Evidence(area,a)
        local y,_,my,dy=Evidence(area,b)
        if mx and my and x~=y and mx.key~=my.key and dx+dy<=1 and dx+dy<cost then
          local gap=b[1].d-a[i].d
          local lag=ArrivalSpan(a)+ArrivalSpan(b)
          if not bestCost or dx+dy<bestCost or (dx+dy==bestCost and
              (gap>bestGap or (gap==bestGap and lag<bestLag))) then
            bestA,bestB,bestCost,bestGap,bestLag=a,b,dx+dy,gap,lag
          end
        end
      end
    end
  end
  return bestA,bestB
end

local function NeighborPacks(area,group,votes,cost)
  if not ((cost and cost>=2) or (votes and votes<=0) or (not votes and Crowded(group))) then return end
  local a,b=BetterSplit(area,group,cost or math.huge)
  if not a then return end
  local left,right=Interleaved(area,a,b)
  if left then a,b=left,right
  elseif Refine(area,a,b) then return true end
  local x,_,mx=Evidence(area,a)
  local y,_,my=Evidence(area,b)
  Mark(a,x,"static",y,mx)
  Mark(b,y,"static",x,my)
  if left then
    a[1].state.dPack.refined=true
    b[1].state.dPack.refined=true
  end
  return true
end

-- A bystander can move into the same range bucket as two known packs.
-- Recheck the whole majority of similar plates, never a handpicked
-- subset of interchangeable mobs. Only a supported two-way split wins.
local function WithoutBystanders(area,group)
  if #group<5 or #group>MAX_PACK or not templates[area] then return end
  local counts,first,second={}
  for _,t in ipairs(group) do counts[t.code]=(counts[t.code] or 0)+1 end
  -- Require an isolated band. Do not select either half of a continuous
  -- run of three levels depending on which enemy happens to be closer.
  for code,n in pairs(counts) do
    local rank,level=code:sub(-1),tonumber(code:sub(1,-2))
    local nextCode=(level+1)..rank
    local size=n+(counts[nextCode] or 0)
    if size>=4 and size*2>#group and size<#group and not counts[(level-1)..rank]
        and not (counts[nextCode] and counts[(level+2)..rank]) then
      first,second=code,nextCode
      break
    end
  end
  if not first then return end
  local core,rest={},{}
  for _,t in ipairs(group) do
    local same=t.code==first or t.code==second
    local batch=same and core or rest
    batch[#batch+1]=t
  end
  if not Compact(core) then return end
  local _,votes,_,cost=Evidence(area,core)
  if NeighborPacks(area,core,votes,cost) then return rest end
end

-- Two distinct rows at adjacent range marks can overlap the normal
-- four-pack window. Require separate arrival waves and stable membership.
-- Ties within one row are fine. Never choose between tied middle plates.
local function PairRows(area,group,now)
  if #group~=4 or not area then return end
  local a,b,c,d=unpack(group)
  if a.leftNear or d.rightNear or b.d-a.d>HALF_STEP/2 or d.d-c.d>HALF_STEP/2
      or c.d-b.d<RANGE_STEP-HALF_STEP/2 or a.code:sub(-1)~=b.code:sub(-1)
      or c.code:sub(-1)~=d.code:sub(-1) then return end
  for _,t in ipairs(group) do if t.state.speed~=0 then return end end
  local first,last=math.min(a.since,b.since),math.max(a.since,b.since)
  local otherFirst,otherLast=math.min(c.since,d.since),math.max(c.since,d.since)
  local front,back=last-first,otherLast-otherFirst
  if math.max(front,back)>EXTRA_WAIT+0.0001 or math.min(front,back)>SETTLE+0.0001
      or (first<=otherLast and otherFirst<=last)
      or math.abs(first+last-otherFirst-otherLast)+0.0001<2*SETTLE then return end
  local w=a.rows
  if not w or w.area~=area or now-w.at>0.35 or b.rows~=w or c.rows~=w or d.rows~=w
      or not a.frontRow or not b.frontRow then
    w={area=area,since=now}
    for i,t in ipairs(group) do t.rows,t.frontRow=w,i<=2 end
  end
  w.at=now
  for i=1,3,2 do
    local pair={group[i],group[i+1]}
    local key,votes,match=Evidence(area,pair)
    if votes and votes>0 then
      Mark(pair,key,"history",nil,match)
    elseif not votes and now-w.since+0.0001>=PAIR_MOVING then
      Mark(pair,key,"cluster")
    end
  end
  return true
end

-- Keep an established row of four intact while one member walks within
-- it. Never add a walker to a stationary trio or carry this across a
-- membership change. A widening gap or sustained movement ends the hold.
local function HoldFour(area,group,now)
  if #group~=4 or group[1].leftNear or group[4].rightNear
      or group[4].d-group[1].d>MAX_GAP or ArrivalSpan(group)>SETTLE+0.0001 then return end
  local w=Window(group,now,area)
  if not w or w.source~="cluster" then return end
  local walker,lo,hi=nil,math.huge,-math.huge
  for _,t in ipairs(group) do
    if not t.state.speed or not t.steps[1] then return end
    if t.state.speed>0 then
      if walker then return end
      walker=t
    else
      lo,hi=math.min(lo,t.d),math.max(hi,t.d)
    end
  end
  if not walker then return end
  local gap=math.max(0,lo-walker.d,walker.d-hi)
  if not walker.movingSince or now-walker.movingSince>HOLD_SECONDS or gap>RANGE_STEP
      or (walker.d<lo and walker.steps[1]<0) or (walker.d>hi and walker.steps[1]>0) then return end
  w.at=now
  Mark(group,Signature(area,group),"cluster")
  return true
end

local function Resolve(area,group,now,whole)
  if #group < 2 then return end
  local early, late = Waves(area,group,now)
  if early then
    if Refine(area,early,late,true) then return end
    -- Another wave can contain two adjacent known packs. Apply the
    -- same checks even while unrelated plates enter the range bracket.
    Resolve(area,early,now)
    Resolve(area,late,now)
    return
  end
  local fullKey,votes,match,cost = Evidence(area,group)
  if NeighborPacks(area,group,votes,cost) then return end
  if whole and not match and Compact(group) and not Crowded(group) then
    local peer=PoolNeighbors(area,fullKey,#group)
    if peer then Mark(group,fullKey,"history",nil,peer); return end
  end
  if votes and votes>0 and Compact(group) then
    Mark(group,fullKey,"history",nil,match)
    return
  end
  if whole and PairRows(area,group,now) then return end
  if whole and not votes and HoldFour(area,group,now) then return end
  local others=WithoutBystanders(area,group)
  if others then Resolve(area,others,now); return end
  -- Negative evidence applies to the whole composition, not its subsets.
  local part, rest, key, otherKey = Subgroup(area,group,known[fullKey] and known[fullKey]<=0)
  if part then
    if otherKey and Refine(area,part,rest) then return end
    Mark(part,key,"history",otherKey)
    if otherKey then Mark(rest,otherKey,"history",key)
    elseif rest then Resolve(area,rest,now) end
  elseif not votes then
    if patterns[area] then
      for _,batch in ipairs(Partition(group,now,true)) do Assign(area,batch,now) end
    else
      Assign(area,group,now)
    end
  else
    for _,t in ipairs(group) do t.state.packReason="split" end
  end
end

-- A nearby plate disappearing can leave a lone enemy and a complete
-- pair across a gap. A level variant, a broad location or an already
-- identifiable subgroup needs direct evidence of a stretched co-pull.
-- An uninterrupted chain is handled separately by the caller.
local function CanBridge(area,groups,first,last,key,match,now)
  local row=ns.db.dungeon.staticPacks[key]
  local observed=row and row.wide>0 and row.split==0
  for i=first,last do
    local fragment=groups[i]
    if #fragment>=2 then
      if match.key~=key then return false end
      local duo=fragment[1].duo
      if not observed and (Broad(area) or (known[Signature(area,fragment)] or 0)>0
          or (#fragment==2 and duo and duo==fragment[2].duo and duo.ready
            and duo.area==area and now-duo.at<=0.35)) then return false end
    end
  end
  return true
end

-- A fixed pack can outgrow the normal range brackets. Match whole
-- fragments only. Never take two arbitrary plates out of a larger pack.
-- Reuse an established match beyond the initial search depth only while
-- every one of its original traces is still present.
local function Separated(area,groups,now)
  local used={}
  if not templates[area] or #groups<2 then return used end
  local candidates,best,tied={},{},{}
  for first,group in ipairs(groups) do
    local part,previous={},group[1].previous
    local independent=0
    for last=first,#groups do
      local fragment=groups[last]
      if #part+#fragment>MAX_PACK then break end
      if #fragment>=3 or (#fragment==2 and (known[Signature(area,fragment)] or 0)>0) then
        independent=independent+1
      end
      if last>first and fragment[1].d<part[#part].d then break end
      for _,t in ipairs(fragment) do
        if t.previous~=previous then previous=nil end
        part[#part+1]=t
      end
      local same=previous and #previous.members==#part
      local separate=independent>1 or part[#part].d-part[1].d>STATIC_DEPTH
      if separate and not previous then break end
      if last>first and templates[area][#part] and (same or not separate) then
        local key=Signature(area,part)
        same=same and previous.key==key
        local match=StaticMatch(area,key,#part)
        -- Interleaved groups split by opposite movement are not a gap.
        if match and (same or (not separate and not Compact(part)
            and CanBridge(area,groups,first,last,key,match,now))) then
          -- Prefer uninterrupted membership, then exact ranks and levels,
          -- then the full formation over a smaller subset. Equal competing
          -- assignments cannot identify a plate, so neither should win.
          local priority=(same and 2 or match.key==key and 1 or 0)*(MAX_PACK+1)+#part
          local c={first=first,last=last,key=key,match=match,group={unpack(part)},priority=priority}
          candidates[#candidates+1]=c
          for i=first,last do
            if not best[i] or priority>best[i] then best[i],tied[i]=priority,nil
            elseif priority==best[i] then tied[i]=true end
          end
        end
      end
    end
  end
  for _,c in ipairs(candidates) do
    local unique=true
    for i=c.first,c.last do
      if tied[i] or best[i]~=c.priority then unique=false; break end
    end
    if unique then
      Mark(c.group,c.key,"static",nil,c.match)
      for i=c.first,c.last do used[i]=true end
    end
  end
  return used
end

-- A small change at a range boundary can split a stationary pack just
-- before the pull. Only retain an existing forecast on its original
-- traces. Never bridge unrelated rows or relax the learning thresholds.
local function HoldAcrossGap(area,groups,used,previous,now)
  if #groups<2 or not area then return end
  for i,group in ipairs(groups) do
    local old=previous[group[1]]
    if not used[i] and old and (old.source=="cluster" or old.source=="history" or old.pooled)
        and #old.members>=3 and #old.members<CROWD and #group<#old.members
        and (not old.heldAt or now-old.heldAt<=HOLD_SECONDS)
        and not Rejected(area,old.key,#old.members) then
      local part,valid={},true
      for j=i,#groups do
        if used[j] or #part+#groups[j]>#old.members then break end
        for _,t in ipairs(groups[j]) do
          local last=part[#part]
          if previous[t]~=old or not t.still or t.walking or not t.steps[1]
              or (last and (last.d>t.d or t.d-last.d>MAX_GAP+HALF_STEP
                or t.d-part[1].d>MAX_DEPTH+HALF_STEP)) then
            valid=false
            break
          end
          part[#part+1]=t
        end
        if not valid then break end
        if #part==#old.members then
          if not Compact(part) and Signature(area,part)==old.key then
            local peer=old.pooled and PoolNeighbors(area,old.key,#part)
            if not old.pooled or peer then
              local w=Window(part,now,area)
              if w and w.source=="cluster" then w.at=now end
              Mark(part,old.key,old.source,nil,peer)
              part[1].state.dPack.heldAt=old.heldAt or now
              for k=i,j do used[k]=true end
            end
          end
          break
        end
      end
    end
  end
end

-- A runner must cross two marks during its own approach. Look for an
-- unambiguous counterpart after ordinary packs have been resolved.
-- Two equal candidates on either side invalidate the assignment.
local function MatchRunner(area,list,now)
  local hints=runners[area]
  if not hints then return end
  local partners={}
  for i,a in ipairs(list) do
    if a.movingSince and #a>=2 and a[#a].mark<0 and a[#a-1].at>=a.movingSince
        and now-a[#a].at<=SPEED_GRACE then
      for j=i+1,#list do
        local b=list[j]
        local gap=b.d-a.d
        if gap>STATIC_DEPTH+RANGE_STEP then break end
        if gap>STATIC_DEPTH-RANGE_STEP then
          local prior=hints[a.code..","..b.code]
          if prior and math.abs(gap-prior)<=RANGE_STEP and b.still and b.state.speed==0
              and now-b.still>=SETTLE then
            partners[a]=partners[a]==nil and b or false
            partners[b]=partners[b]==nil and a or false
          end
        end
      end
    end
  end
  for a,b in pairs(partners) do
    if b and a.d<b.d and partners[b]==a and not a.state.dPack and not b.state.dPack then
      local group={a,b}
      local key=Signature(area,group)
      if not trusted[key] and not Rejected(area,key,2) then Mark(group,key,"history") end
    end
  end
end

-- Two stationary plates in the same range bracket are weak evidence.
-- Require continuous isolation and either simultaneous arrival or a
-- shared crossing followed by a pause. Player movement alone cannot
-- establish a pair. Preserve the count through the next approach.
-- Parallel walkers can also be found before either crosses two marks.
-- This only produces a plain count. Learning still requires combat.
local function IsolatedPairs(area,list,now,onlyTwo)
  if not area then return end
  for i=1,#list-1 do
    local a,b=list[i],list[i+1]
    local gap=b.d-a.d
    local sa,sb=a.state.speed,b.state.speed
    local still=sa==0 and sb==0 and gap<=MAX_GAP
    local moving=sa and sb and sa>0 and sb>0 and math.abs(sa-sb)<=RUN_VARIATION*math.min(sa,sb)
    local clearance=moving and MAX_DEPTH or PAIR_CLEARANCE
    if (still or moving) and not a.state.dPack and not b.state.dPack
        and (i==1 or a.d-list[i-1].d>clearance)
        and (i+1==#list or list[i+2].d-b.d>clearance)
        and a.code:sub(-1)==b.code:sub(-1)
        and Compatible(a,b,now,true) then
      local w=a.duo
      if not w or w~=b.duo or now-w.at>0.35 or w.still~=still
          or (moving and math.abs(w.gap-gap)>HALF_STEP) then
        w={area=area,since=now,still=still,gap=gap,key=Signature(area,{a,b})}
        a.duo,b.duo=w,w
      elseif w.area~=area then
        -- Crossing a doorway changes the lookup key. Only carry physical
        -- observation time for the same two continuously stationary plates.
        local instance=area:match("^%d+/%d+|")
        local same=instance and w.area:sub(1,#instance)==instance
        local keep=same and still
        w={area=area,since=keep and w.since or now,still=still,gap=gap,key=Signature(area,{a,b}),
          changed=keep and w.changed or nil,maxGap=keep and w.maxGap or nil}
        a.duo,b.duo=w,w
      end
      w.at=now
      w.maxGap=math.max(w.maxGap or 0,gap)
      if still and ((a.state.playerSpeed and a.state.playerSpeed>0)
          or (b.state.playerSpeed and b.state.playerSpeed>0)
          or math.abs(a.steps[1] or 0)>HALF_STEP or math.abs(b.steps[1] or 0)>HALF_STEP) then
        w.changed=now
      end
      local together=math.abs(a.since-b.since)<=SETTLE+0.0001
      local crossing=still and #a>0 and #b>0 and a[#a].mark==b[#b].mark
        and math.min(a[#a].at,b[#b].at)>w.since and math.abs(a[#a].at-b[#b].at)<=SETTLE
      local wait=still and not (together and crossing) and PAIR_STILL or PAIR_MOVING
      local simultaneous=math.abs(a.since-b.since)<=PAIR_SCAN+0.0001
      local early=false
      if still and simultaneous and w.maxGap<=HALF_STEP then
        wait=math.min(wait,PAIR_STILL-PAIR_SCAN)
      elseif moving and simultaneous and onlyTwo and w.maxGap<=MAX_GAP
          and math.abs(sa-sb)<=0.35 and w.since-math.min(a.since,b.since)<=SETTLE+0.0001 then
        -- Newly visible parallel walkers: require a second scan, unless
        -- this exact pair previously entered combat together in this room.
        local row=ns.db.dungeon.staticPacks[w.key]
        local prior=not Broad(area) and row and (row.wide>0 or row.joined>0) and row.split==0
        early=prior or (w.parallelAt and now-w.parallelAt+0.0001>=PAIR_SCAN)
        w.parallelAt=now
      else
        w.parallelAt=nil
      end
      if (together or crossing) and now-w.since+0.0001>=wait
          and (not w.changed or now-w.changed+0.0001>=SETTLE) then
        w.ready=true
      end
      if (w.ready or early) and not Rejected(area,w.key,2) then
        Mark({a,b},w.key,still and "cluster" or "motion")
      end
    end
  end
end

-- Recognize a tight front row that appeared together before every
-- stationary witness behind it. A passing walker is not one.
-- One split still rules out a chain, variants and picking two out of a
-- crowd. Repeated close pulls can support a plain count on two plates.
local function RecoverPair(area,list,previous,now)
  local a,b=list[1],list[2]
  if a.state.dPack or b.state.dPack or not a.state.speed or not b.state.speed
      or b.d-a.d>PAIR_CLEARANCE or not Compatible(a,b,now,false) then return end
  local key=Signature(area,list)
  if trusted[key] then return end
  local row=ns.db.dungeon.staticPacks[key]
  local familiar=not Broad(area) and row and row.split==1 and row.joined-(row.overlap or 0)>=3
  if familiar and b.d-a.d<=MAX_GAP then
    Mark(list,key,"history")
    return
  end
  if not familiar and Rejected(area,key,2) then return end

  -- Keep the original pair across a short bracket change. At a doorway
  -- carry only a plain count and only while both plates remain stationary.
  local old=previous[a]
  if not old or old~=previous[b] or old.source~="history" or #old.members~=2
      or not a.steps[1] or not b.steps[1] then return end
  local doorway=old.doorway or old.key~=key
  local grace=CHARGE_GRACE
  if doorway then
    local instance=area:match("^%d+/%d+|")
    if not instance or old.key:sub(1,#instance)~=instance
        or a.state.speed~=0 or b.state.speed~=0 then return end
    -- Walking through a doorway can cross several brackets in succession.
    -- Require independent inward crossings before extending the short hold.
    if (a.state.playerSpeed or 0)>0 and #a>0 and #b>0
        and a[#a].mark<0 and b[#b].mark<0
        and now-math.min(a[#a].at,b[#b].at)<=PAIR_STILL then grace=PAIR_STILL end
  end
  if old.heldAt and now-old.heldAt>grace then return end
  Mark(list,key,"history")
  local pack=a.state.dPack
  pack.heldAt,pack.doorway=old.heldAt or now,doorway
end

-- A normal mob can travel alongside an elite at a different speed.
-- Only use a local, unsplit observation and two unambiguous walkers.
local function MixedPair(area,list,now)
  if Broad(area) then return end
  local a,b
  for _,t in ipairs(list) do
    if not t.state.speed then return end
    if t.state.speed>0 then
      if t.state.dPack or b then return end
      if not a then a=t else b=t end
    end
  end
  if not b or b.d-a.d>HALF_STEP or not a.movingSince or not b.movingSince
      or now-math.max(a.movingSince,b.movingSince)<PAIR_MOVING
      or not a.steps[2] or not b.steps[2] or not Compatible(a,b,now,false) then return end
  local ranks=a.code:sub(-1)..b.code:sub(-1)
  if ranks~="en" and ranks~="ne" then return end
  local da,db=a.steps[1]+a.steps[2],b.steps[1]+b.steps[2]
  if da>MOTION_MARGIN or db>MOTION_MARGIN or math.min(da,db)>=-MOTION_MARGIN then return end
  local pair={a,b}
  local key=Signature(area,pair)
  local row=ns.db.dungeon.staticPacks[key]
  if row and row.joined>(row.overlap or 0) and row.split==0 then Mark(pair,key,"history") end
end

-- With three identical plates a learned pair can silently switch partners.
-- Remember ambiguity only for these three continuous traces in this room.
local function GuardPair(area,list,previous,now)
  local a,b,c=list[1],list[2],list[3]
  if a.code~=b.code or b.code~=c.code or c.d-a.d>STATIC_DEPTH then return end
  local mark=a.ambiguous
  local same=mark and mark==b.ambiguous and mark==c.ambiguous and mark.area==area and now-mark.at<=0.35
  if same then mark.at=now end
  local pack=a.state.dPack or b.state.dPack
  if not pack or #pack.members~=2 or (pack.source~="static" and pack.source~="history") then return end
  local x,y=pack.members[1],pack.members[2]
  local oldX,oldY=previous[x],previous[y]
  local swapped=oldX~=oldY and ((oldX and #oldX.members==2) or (oldY and #oldY.members==2))
  local row=ns.db.dungeon.staticPacks[Signature(area,list)]
  if not (same or swapped or Broad(area) or (row and row.wide>0)) then return end
  mark=same and mark or {area=area}
  mark.at=now
  a.ambiguous,b.ambiguous,c.ambiguous=mark,mark,mark
  x.state.dPack,y.state.dPack=nil,nil
  x.state.packReason,y.state.packReason="ambiguous","ambiguous"
end

local function FrontRow(a,b,list,now)
  local last=math.max(a.since,b.since)
  if b.d-a.d>HALF_STEP or math.abs(a.since-b.since)>PAIR_SCAN+0.0001
      or now-last<SETTLE then return false end
  local witnesses=0
  for i=3,#list do
    local t=list[i]
    if t.state.speed==0 then
      if t.since-last+0.0001<PAIR_SCAN then return false end
      witnesses=witnesses+1
    end
  end
  return witnesses>=3
end

-- At the edge of a crowd a single bracket change can hide a known
-- front pair. Never borrow a replacement, override a new assignment or
-- prolong the hold by starting the clock again on the next scan.
local function HoldFrontPair(area,list,previous,now)
  if not area or #list<LARGE then return end
  local a,b=list[1],list[2]
  if a.state.dPack or b.state.dPack or a.state.speed~=0 or b.state.speed~=0
      or not a.steps[1] or not b.steps[1] or b.d-a.d>MAX_GAP or list[3].d-b.d<HALF_STEP
      or not Compatible(a,b,now,true) then return end
  local reason=a.state.packReason
  if b.state.packReason~=reason or (reason~="crowd" and reason~="settling") then return end
  local pair={a,b}
  local key=Signature(area,pair)
  if (known[key] or 0)<=0 or trusted[key] then return end
  if reason=="crowd" and FrontRow(a,b,list,now) then
    Mark(pair,key,"history")
    return
  end
  local old=previous[a]
  if old and old==previous[b] and #old.members==2 and old.source=="history" and old.key==key then
    if old.heldAt and now-old.heldAt>CHARGE_GRACE then return end
    Mark(pair,key,"history")
    a.state.dPack.heldAt=old.heldAt or now
  end
end

-- The back row of a running wave may have only one range crossing
-- before combat. Require the whole visible column to run together,
-- a majority closing across marks, and no movement away from us.
local function RunningWave(list,now)
  if not Compact(list) or ArrivalSpan(list)>2*EXTRA_WAIT then return false end
  local slow,fast,crossed,closing=math.huge,0,0,0
  for i,t in ipairs(list) do
    local speed=t.state.speed
    if t.state.dPack or not speed or speed<RANGE_STEP or not t.movingSince
        or now-t.movingSince+0.0001<SETTLE or not t.steps[2] then return false end
    slow,fast=math.min(slow,speed),math.max(fast,speed)
    if t.steps[1]>MOTION_MARGIN or t.steps[2]>MOTION_MARGIN then return false end
    local last=t[#t]
    if last and last.at>=t.movingSince and last.mark>0 then return false end
    if last and last.at>=t.movingSince and now-last.at<=1 then crossed=crossed+1 end
    if t.steps[1]+t.steps[2]<=-HALF_STEP/2 then
      closing=closing+1
    elseif (not last or last.at<t.movingSince or now-last.at>CHARGE_GRACE)
        and (i~=#list or now-t.since>CHARGE_GRACE) then return false end
  end
  return fast-slow<=RUN_VARIATION*slow and crossed*2>#list and closing*2>#list
end

-- When most runners stop at once, the leading mob may take another
-- step. Preserve only this exact wave, for the normal charge grace.
local function CheckRunningWave(area,list,previous,now)
  if not area or #list<4 or #list>=CROWD then return end
  local old=previous[list[1]]
  local braking
  if not RunningWave(list,now) then
    if not old or not old.running or #old.members~=#list
        or list[#list].d-list[1].d>MAX_DEPTH+HALF_STEP then return end
    local stopped=0
    for i,t in ipairs(list) do
      if previous[t]~=old or not t.steps[1] or not t.state.speed
          or (i>1 and t.d-list[i-1].d>MAX_GAP+HALF_STEP)
          or (t.state.dPack and t.state.dPack.source~="cluster") then return end
      if t.state.speed==0 and t.runStart then stopped=stopped+1 end
      if t.state.speed>0 and t.steps[1]>MOTION_MARGIN then return end
    end
    braking=old.heldAt or now
    if stopped*2<=#list or now-braking>CHARGE_GRACE or Signature(area,list)~=old.key then return end
  end
  local key=Signature(area,list)
  if known[key] or Rejected(area,key,#list) then return end
  Mark(list,key,"motion")
  local pack=list[1].state.dPack
  pack.running,pack.heldAt=true,braking
end

-- A later row entering the same bracket can restart the ordinary
-- stationary timer. Keep an existing front trio only on its own plates.
local function HoldTrio(area,list,previous,now)
  if not area or #list<4 or list[4].d-list[3].d<HALF_STEP/2 then return end
  local old=previous[list[1]]
  if not old or #old.members~=3 or (old.source~="cluster" and old.source~="history")
      or (old.heldAt and now-old.heldAt>SPEED_GRACE) then return end
  local trio={list[1],list[2],list[3]}
  if not Compact(trio) or Signature(area,trio)~=old.key or Rejected(area,old.key,3) then return end
  local last=0
  for _,t in ipairs(trio) do
    if previous[t]~=old or t.state.dPack or t.state.speed~=0 or not t.steps[1] then return end
    last=math.max(last,t.since)
  end
  for i=4,#list do
    if list[i].d-trio[3].d>MAX_GAP then break end
    if list[i].since-last<EXTRA_WAIT then return end
  end
  Mark(trio,old.key,old.source)
  trio[1].state.dPack.heldAt=old.heldAt or now
end

-- While approaching a dense room we may see a compact front group and
-- a distant rear row for just one scan. Remember that separation before
-- their ranges overlap. Do not select a fixed number of nearest plates.
local function TrackLargeFront(area,list,groups,now)
  if not area or #list<=CROWD or #list>MAX_PACK+3 then return end
  local rank=list[1].code:sub(-1)
  for _,t in ipairs(list) do
    if t.state.speed~=0 or t.code:sub(-1)~=rank then return end
  end
  local front,rear=groups[1],groups[2]
  if #groups==2 and #front>=CROWD and #front<=MAX_PACK and #rear<=3
      and rear[1].d-front[#front].d>=RANGE_STEP and Compact(front) then
    local key=Signature(area,front)
    if Rejected(area,key,#front) then return end
    local pack=front[1].state.dPack
    if pack and (#pack.members~=#front or pack.key~=key or pack.variant or pack.pooled) then return end
    for _,t in ipairs(front) do if t.state.dPack~=pack then return end end
    local w={area=area,at=now,since=now,size=#front,back=#rear,key=key,
      learned=pack and (pack.source=="history" or pack.source=="static"),high=front[#front].d}
    for i,t in ipairs(list) do
      t.band,t.inFront,t.initialRange=w,i<=#front,t.d
    end
    return
  end
  local w=list[1].band
  if not w or not list[1].inFront or w.area~=area or now-w.at>0.35
      or now-w.since>HOLD_SECONDS or #list-w.size>3 then return end
  local core,behind,original,closing={},math.huge,0,0
  for _,t in ipairs(list) do
    if t.state.dPack then return end
    if t.band==w and t.inFront then
      if not t.steps[1] or t.d>t.initialRange+HALF_STEP then return end
      core[#core+1]=t
      if t.initialRange-t.d>=HALF_STEP then closing=closing+1 end
    else
      if t.band==w then
        original=original+1
      elseif t.since+PAIR_SCAN<w.since or t.d<w.high-HALF_STEP then return end
      behind=math.min(behind,t.d)
    end
  end
  if #core~=w.size or original~=w.back or not Compact(core) or behind<core[#core].d
      or Signature(area,core)~=w.key or Rejected(area,w.key,#core) then return end
  w.at=now
  -- On a first encounter require several scans of movement relative
  -- to the player. At most one original member can share the rear band.
  if not w.learned and (now-w.since+0.0001<SETTLE or closing*2<=#core
      or behind-core[#core-1].d<HALF_STEP) then return end
  Mark(core,w.key,w.learned and "history" or "cluster")
  core[1].state.dPack.heldAt=w.since
end

-- A compact view is evidence only for the entire uninterrupted set. The
-- first lower bounds are indexed by trace, so sorting or reusing a plate
-- cannot transfer a range crossing to a different enemy.
local function ObserveClose(area,list,old,now)
  local size=#list
  if size>=CROWD or list[size].d-list[1].d>MAX_GAP then return end
  local rank=list[1].code:sub(-1)
  local together=ArrivalSpan(list)<=ARRIVAL_GAP+0.0001
  local mode=list[1].state.speed==nil and "range" or size==2 and "pair" or "motion"
  if mode~="pair" and not together then return end
  if old and (old.area~=area or old.mode~=mode or old.size~=size or now-old.at>0.35) then old=nil end
  local slow,fast=math.huge,0
  for _,t in ipairs(list) do
    local speed=t.state.speed
    if t.state.dPack or not t.lo then return end
    if mode=="motion" then
      if not speed or speed<=0 or t.state.playerSpeed~=0 then return end
      slow,fast=math.min(slow,speed),math.max(fast,speed)
    elseif t.code:sub(-1)~=rank or (mode=="range" and speed~=nil)
        or (mode=="pair" and speed~=0) then return end
    if old and not old[t] then old=nil end
  end
  -- Fast charges have their own checks. Preserve a slow wave that
  -- accelerates together, never a single runner passing the walkers.
  if fast>=RANGE_STEP and (not old or fast-slow>RUN_VARIATION*slow) then return end
  if not old then
    old={area=area,mode=mode,size=size,since=now}
    for _,t in ipairs(list) do old[t]=t.lo end
  end
  old.at=now
  local age=now-old.since+0.0001
  local inward,outward=0,0
  for _,t in ipairs(list) do
    local last=t[#t]
    if last and last.at>old.since then
      if last.mark>0 then outward=outward+1
      elseif t.lo<old[t] and now-last.at<=HOLD_SECONDS then inward=inward+1 end
    end
  end
  if outward>0 and (mode~="range" or inward>0) then return end
  closeView=old
  if mode=="range" then
    -- Unknown speed is not a measured standstill. Require the entire
    -- same-rank group to stay inside one narrow band for longer.
    if age<RANGE_WAIT then return end
  elseif mode=="motion" then
    -- Slow arena waves may reach combat after a single crossing.
    if age<PAIR_MOVING or inward*2<=size then return end
  else
    -- Two stationary plates can appear far apart in time. Require
    -- separate inward crossings and convergence before a moving player
    -- sees the count. One simultaneous step alone proves nothing.
    local a,b=list[1],list[2]
    if b.d-a.d>=2 then old.converged=nil; return end
    if not old.converged then
      if inward<2 or age<(together and PAIR_MOVING or PAIR_STILL) or a[#a].mark~=b[#b].mark
          or math.abs(a[#a].at-b[#b].at)<=SETTLE+0.0001 then return end
      -- The marks can expire while the player waits. Keep only the
      -- same two stationary, continuously measured plates together.
      old.converged=true
    end
  end
  local key=Signature(area,list)
  if known[key] or Rejected(area,key,size) then return end
  Mark(list,key,mode=="pair" and "cluster" or mode)
end

-- A range partition can assemble a plausible four by taking members
-- from adjacent rows. Check the full view before promoting a weak or
-- pooled match, even when the four were alone in their partition.
local function GuardQuartet(list,pack)
  if #pack.members~=4 or (pack.source~="history" and not pack.pooled) then return end
  local alternatives=0
  for _,outside in ipairs(list) do
    if outside.state.dPack~=pack then
      for _,t in ipairs(pack.members) do
        if outside.code==t.code and math.abs(outside.since-t.since)<=SETTLE+0.0001
            and math.abs(outside.d-t.d)<=MAX_DEPTH then
          alternatives=alternatives+1
          break
        end
      end
      if alternatives>=2 then
        for _,t in ipairs(pack.members) do
          t.state.dPack,t.state.packReason=nil,"ambiguous"
        end
        return
      end
    end
  end
end

function ns.FindDungeonPacks(ready,now)
  local oldView=closeView
  closeView=nil
  local previous=forecasts
  forecasts={}
  local list = {}
  for _,state in ipairs(ready) do
    if state.dTrace and not state.ownerGUID then
      TrackChanges(state.dTrace,now)
      state.dTrace.previous=state.dPack and state.dPack.source=="static" and state.dPack or nil
      list[#list+1]=state.dTrace
    end
    state.dPack = nil
    state.packReason = state.dTrace and "alone" or "unmeasured"
  end
  if #list<2 then
    if list[1] then list[1].previous=nil end
    return
  end
  table.sort(list,ByRange)
  local area = Area()
  local lastIdle
  for _,t in ipairs(list) do
    t.leftNear,t.rightNear=nil,nil
    if not t.walking or t.still then
      if lastIdle and t.d-lastIdle.d<=MAX_GAP then
        t.leftNear,lastIdle.rightNear=true,true
      end
      lastIdle=t
    end
  end
  -- Combat can start at different speeds. Check learned groups before the
  -- speed filter, but still enforce range gaps and opposing travel directions.
  local groups=Partition(list,now,not patterns[area])
  local used=Separated(area,groups,now)
  HoldAcrossGap(area,groups,used,previous,now)
  for i,group in ipairs(groups) do
    if not used[i] then Resolve(area,group,now,true) end
  end
  if #ready==#list then
    CheckRunningWave(area,list,previous,now)
    TrackLargeFront(area,list,groups,now)
  end
  HoldTrio(area,list,previous,now)
  MatchRunner(area,list,now)
  IsolatedPairs(area,list,now,#ready==2)
  HoldFrontPair(area,list,previous,now)
  if area and #ready==#list then
    if #list==2 then RecoverPair(area,list,previous,now) end
    MixedPair(area,list,now)
    ObserveClose(area,list,oldView,now)
  end
  if area and #list==3 then GuardPair(area,list,previous,now) end
  if #list>=6 then
    for _,t in ipairs(list) do
      local pack=t.state.dPack
      if pack and pack.members[1]==t then GuardQuartet(list,pack) end
    end
  end
  for _,t in ipairs(list) do
    t.previous=nil
    forecasts[t]=t.state.dPack
  end
end

-- The first combat transition freezes the forecasts. If a whole observed
-- composition fits one of them, a plate swap can explain every apparent
-- split, even when the groups came from separate range or arrival batches.
local function Exchange(watch,confirmed)
  if not confirmed then return false end
  local count,matchingSize=0,false
  for pack in pairs(watch.predictions) do
    if pack.key==confirmed then return true end
    if pack.source=="static" and #pack.members==#watch.joined then matchingSize=true end
    count=count+1
  end
  -- The predictions may have used one-level variants. Require exact
  -- independent support for both resulting compositions in that case.
  if count~=2 or not matchingSize or not trusted[confirmed] then return false end
  local rest={}
  for pack in pairs(watch.predictions) do
    if pack.source~="static" then return false end
    for _,t in ipairs(pack.members) do
      if not watch.seen[t] then rest[#rest+1]=t end
    end
  end
  for _,t in ipairs(watch.joined) do if not watch.original[t] then return false end end
  return trusted[Signature(watch.area,rest)]~=nil
end

-- One unassigned neighbor can take the place of an otherwise identical
-- member. A simultaneous pull of two intact chains can also be the
-- tank bringing both. Neither is evidence for changing the templates.
local function Ambiguous(watch)
  local complete=0
  for pack in pairs(watch.predictions) do
    if pack.source=="static" then
      local missing,other=0,nil
      for _,t in ipairs(pack.members) do
        if not watch.seen[t] then missing,other=missing+1,t end
      end
      if missing==0 then
        complete=complete+1
      elseif missing==1 and #pack.members==#watch.joined then
        for _,t in ipairs(watch.joined) do
          if watch.original[t]~=pack and t.code:sub(-1)==other.code:sub(-1)
              and math.abs(tonumber(t.code:sub(1,-2))-tonumber(other.code:sub(1,-2)))<=1
              and math.abs(t.d-other.d)<=MAX_DEPTH then return true end
        end
      end
    end
  end
  return complete>=2
end

-- Learn a local co-pull pattern, never a distance or an outdoor friendship.
-- The tank can be a party member. No target, name, or GUID is required.
local function Finish(watch)
  if Area() ~= watch.area then return end
  local group, confirmed = watch.joined
  local swapped
  if #group >= 2 then
    table.sort(group,ByRange)
    confirmed = Signature(watch.area,group)
    swapped=Exchange(watch,confirmed)
    if not swapped and Ambiguous(watch) then return end
    local original=watch.original[group[1]]
    local complete=original and original.source=="static" and not original.heldAt and #original.members==#group
    for _,t in ipairs(group) do if watch.original[t]~=original then complete=false; break end end
    if Compact(group) or complete then
      Save(confirmed,true)
    elseif group[#group].d-group[1].d<=STATIC_DEPTH then
      -- Keep these out of the one-shot history. A single tank pulling
      -- two separate groups together must not teach an immediate link.
      Record(ns.db.dungeon.staticPacks,confirmed,"wide")
    end
  end
  -- Penalize a forecast only if the other members remained observable
  -- and idle throughout. Late, missing or secret units are inconclusive.
  local penalized={}
  for pack in pairs(watch.predictions) do
    local stayed, valid = false, true
    for _, t in ipairs(pack.members) do
      if not watch.seen[t] then
        if t.state.removed or t.state.dTrace ~= t or t.state.inCombat ~= false
            or not t.state.active or t.state.fill == nil or t.state.incomplete then valid=false end
        stayed=true
      end
    end
    -- If two learned groups share ranks, an exchange of identical plates
    -- can explain the entire pull. Do not unlearn either composition.
    if valid and stayed and not swapped and not (pack.otherKey and confirmed==pack.otherKey)
        and not penalized[pack.key] then
      Save(pack.key,false)
      penalized[pack.key]=true
    end
  end
  if confirmed or next(penalized) then Index(ns.db.dungeon) end
end

function ns.ObserveDungeonPacks(pulls,now)
  if ns.data ~= ns.db.dungeon or not ns.db.enabled then pending=nil; return end
  if pending and now-pending.at >= OBSERVE then
    Finish(pending)
    pending=nil
  end
  if #pulls==0 then return end
  if not pending and not ns.WasInCombat() then
    local area = Area()
    if not area then return end
    pending = { area=area, at=now, joined={}, seen={}, predictions={},
      original=ns.db.showLinks and forecasts or {} }
  end
  if not pending or now-pending.at > JOIN then return end
  if pending.at~=now and Area()~=pending.area then pending=nil; return end
  for _,state in ipairs(pulls) do
    local t = state.dTrace
    if not t or now-t.at > 0.5 or state.ownerGUID or #pending.joined >= MAX_PACK then
      pending=nil
      return
    end
    if not pending.seen[t] then
      pending.seen[t] = true
      pending.joined[#pending.joined+1] = t
      local pack=pending.original[t]
      if pack and pack.key and pack.key:sub(1,#pending.area)==pending.area then
        pending.predictions[pack]=true
      end
    end
  end
  return pending
end
