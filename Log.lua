-- Pull log: initial pulls, simultaneous groups (even in a party), and non-pulls, with
-- the context needed to understand odd values later: zone, mob, movement, how the pull was
-- recognized. Pulls of a mob with others next to it get a second entry (res = "link", see
-- Links.lua): who stood next to it, and whether each came along, stayed or why it did not count.
-- Stored in PullRadarDB.log (newest last, at most MAX_LOG entries).
-- PullRadarDB.sightings stores only the recent anonymous observations.
-- Nothing is shown in game; it is read from the SavedVariables file for analysis.

local _, ns = ...
local Plain = ns.Plain

local MAX_LOG = 300
local TRACE_SECONDS, TRACE_INTERVAL = 3.2, 0.2
local MAX_FRAMES, MAX_PLATES, MAX_TRACES = 16, 24, 80
local frames, cursor, nextSample, nextID = {}, 0, 0, 0
local MAX_VIEWS, VIEW_FRAMES = 48, 12
local view

local function Round(x)
  if type(x) ~= "number" then
    return nil
  end
  return math.floor(x * 10 + 0.5) / 10
end

local function Safe(fn, ...)
  if not fn then return nil end
  local ok, value = pcall(fn, ...)
  if ok then return Plain(value) end
end

-- A small reusable ring of plain values. Anonymous plate ids live only
-- until the plate goes away. Never retain a unit, frame or game object.
function ns.ClearApproach()
  wipe(frames)
  cursor, nextSample = 0, 0
  view = nil
end

local function TraceID(state)
  if not state then return end
  if not state.traceID then
    nextID = nextID+1
    state.traceID = nextID
  end
  return state.traceID
end

local function TraceSource(state)
  if state.incomplete or state.fill==nil then return "range" end
  if ns.data==ns.db.dungeon then
    if state.dPack then return state.dPack.source end
    return state.dTrace and state.packReason or "unmeasured"
  end
  if state.patrol then return state.partialPatrol and "partial" or "patrol" end
  if state.trail then return "marks"..#state.trail end
  return state.camp and "camp" or "outdoor"
end

-- Seconds relative to the observation, player speed, then anonymous plates:
-- id, level/rank, distance, speed, count, evidence, group id. '-' is hidden.
-- Measured dungeon plates append their age, including nearby bystanders.
local function FrameLine(frame, seconds, pulled)
  local line = {Round(seconds)..","..(frame.mv or "-")}
  for pass=1,pulled and 2 or 1 do
    for i=1,frame.total do
      local r = frame[i]
      if #line>MAX_PLATES then break end
      if not pulled or (pulled[r.id]==true)==(pass==1) then
        line[#line+1] = table.concat({r.id,r.code or "-",r.d or "-",r.speed or "-",
          r.count or "-",r.reason,r.pack or "-",r.age},",")
      end
    end
  end
  return table.concat(line," ")
end

-- Log the view even when no pack is inferred. Keep transitions in a
-- separate journal so watching a gate cannot displace or teach pulls.
local function ObserveView(frame)
  frame.area = nil
  if frame.total<2 then view=nil; return end
  local now, dungeon = frame.at, ns.data==ns.db.dungeon
  local sub = Safe(GetSubZoneText)
  local area = dungeon and ns.DungeonArea() or nil
  frame.area = area
  local ids, shared, peak, missing, changed = {}, 0, 0, 0, false
  for i=1,frame.total do
    local r = frame[i]
    ids[r.id]=r
    local old = view and view.ids[r.id]
    if old then shared=shared+1 end
    if not old or old.count~=r.count or old.reason~=r.reason or old.pack~=r.pack
        or (old.speed==nil)~=(r.speed==nil) then changed=true end
    peak=math.max(peak,r.count or 0)
    if r.speed==nil then missing=missing+1 end
  end
  if not view or now-view.at>0.6 or view.dungeon~=dungeon or view.sub~=sub or view.area~=area
      or shared*2<math.max(view.total,frame.total) then
    view = { since=now, sub=sub, area=area, dungeon=dungeon, first=FrameLine(frame,0),
      t=Safe(time), size=0, peak=0, missing=0 }
  end
  changed = changed or view.total~=frame.total
  view.at, view.total, view.ids = now, frame.total, ids
  view.size = math.max(view.size,frame.total)
  view.peak = math.max(view.peak,peak)
  view.missing = math.max(view.missing,missing)
  local duration = now-view.since
  if not view.row then
    if duration<0.8 and peak==0 then return end
    local db = ns.db
    if type(db.sightings)~="table" then db.sightings={} end
    view.row = { t=view.t, zone=Safe(GetRealZoneText), sub=sub, packArea=area, dungeon=dungeon,
      frames={view.first} }
    db.sightings[#db.sightings+1] = view.row
    while #db.sightings>MAX_VIEWS do table.remove(db.sightings,1) end
    changed = duration>0
  end
  local row = view.row
  row.duration, row.size, row.peak, row.missing = Round(duration), view.size, view.peak, view.missing
  if changed then
    local lines = row.frames
    if #lines>=VIEW_FRAMES then table.remove(lines,2) end
    lines[#lines+1] = FrameLine(frame,duration)
  end
end

function ns.CaptureApproach(states,now,playerSpeed)
  if not ns.db.enabled or not ns.db.showLinks then
    if cursor>0 then ns.ClearApproach() end
    return
  end
  if now+0.0001<nextSample then return end
  nextSample = now+TRACE_INTERVAL
  cursor = cursor%MAX_FRAMES+1
  local frame = frames[cursor] or {}
  frames[cursor] = frame
  frame.at, frame.mv = now, Round(playerSpeed)
  local total = 0
  for _,state in pairs(states) do
    if state.active then
      total=total+1
      local r = frame[total] or {}
      frame[total] = r
      r.id, r.code = TraceID(state), state.dTrace and state.dTrace.code
      r.age=state.dTrace and Round(now-state.dTrace.since) or nil
      r.d, r.speed = Round(state.estimate), Round(state.speed)
      r.count, r.reason = state.plateCount, TraceSource(state)
      local leader = state.dPack and state.dPack.members[1].state or states[state.patrol or state.camp]
      r.pack = TraceID(leader)
    end
  end
  frame.total = total
  ObserveView(frame)
end

-- Pulls store the preceding seconds, with the actual pullers listed first.
local function Approach(now,pulls)
  if cursor==0 or not ns.db.showLinks then return end
  local result, pulled = {}, {}
  local area, changes
  for _,state in ipairs(pulls or {}) do pulled[TraceID(state)]=true end
  for offset=MAX_FRAMES-1,0,-1 do
    local frame = frames[(cursor-1-offset)%MAX_FRAMES+1]
    if frame and frame.total>0 and now-frame.at<=TRACE_SECONDS+0.0001 then
      result[#result+1] = FrameLine(frame,now-frame.at,pulled)
      if frame.area then
        if area and area~=frame.area then
          changes = changes or {}
          changes[#changes+1] = {frame=#result, from=area, to=frame.area}
        end
        area = frame.area
      end
    end
  end
  if #result>0 then return result,changes end
end

function ns.LogEntry(entry)
  local log = ns.db.log
  log[#log + 1] = entry
  local update = entry.patrolOutcomes or entry.camp
  while #log > MAX_LOG do
    local old = table.remove(log, 1)
    update = update or old.patrolOutcomes or old.camp
  end
  if entry.approach then
    local kept=0
    for i=#log,1,-1 do
      if log[i].approach then
        kept=kept+1
      if kept>MAX_TRACES then log[i].approach,log[i].areaChanges=nil,nil end
      end
    end
  end
  if update then ns.FitGroups() end
end

-- One entry for a mob state; result is "learned", "nonpull" or the reason a pull was ignored.
local function Entry(state, now, result)
  local unit = state.unit
  return {
    t = Safe(time),
    dungeon = ns.data == ns.db.dungeon,
    predicted = Round(state.shownRadius),
    error = state.shownRadius and state.estimate and Round(state.estimate - state.shownRadius),
    zone = Safe(GetRealZoneText),
    sub = Safe(GetSubZoneText),
    mob = Safe(UnitName, unit),
    type = Safe(UnitCreatureType, unit),
    cls = Safe(UnitClassification, unit),
    plvl = Safe(UnitLevel, "player"),
    ld = state.levelDiff,
    d = Round(state.estimate),
    lo = Round(state.lowest),
    hi = Round(state.highest),
    slo = state.lo,
    shi = state.hi,
    fine = state.particles ~= nil,
    spd = Round(state.speed),
    mv = Round(state.playerSpeed), -- your speed at the last measurement (at the pull it is often hidden)
    age = state.time and Round(now - state.time) or nil,
    lat = select(5, pcall(GetNetStats)),                          -- world latency in ms (pcall adds "ok" first)
    seen = state.addedAt and Round(now - state.addedAt) or nil,   -- seconds since the nameplate appeared
    calm = state.calmSince and Round(now - state.calmSince) or nil, -- seconds since its last fight ended
    timed = state.markRate ~= nil or nil, -- 5-yard steps followed by their timing (no position)
    res = result,
  }
end

-- Capture the last display before combat clears it, including confirmed
-- companions. A zero is an empty label. A missing channel was not displayed.
local function Forecast(row, state)
  row.traceID = state.traceID
  row.plateCount, row.hudCount = state.plateCount, state.hudCount
  row.shownCount = row.plateCount or row.hudCount or 0
  if state.dTrace then
    row.packSource = state.dPack and state.dPack.source or nil
    row.packConfidence = state.dPack and state.dPack.confidence or nil
    row.packVariant = state.dPack and state.dPack.variant or nil
    row.packPooled = state.dPack and state.dPack.pooled or nil
    row.packHeld = state.dPack and state.dPack.heldAt and true or nil
    row.packClass = state.dTrace.code
  end
  if row.shownCount > 0 then
    for _, friend in ipairs(state.friends or {}) do
      if friend.patrol then row.patrolCount = (row.patrolCount or 0) + 1 end
      if friend.dungeon then row.dungeonCount = (row.dungeonCount or 0) + 1 end
      if friend.bound then row.boundCount = (row.boundCount or 0) + 1 end
    end
  end
end

local function Member(other, primary, now, before)
  local member = before or {}
  member.seen = other.addedAt and Round(now-other.addedAt) or nil
  member.mob, member.spd, member.d = Safe(UnitName, other.unit), Round(other.speed), Round(other.estimate)
  member.how = ns.PullTargetKind(other.unit)
  member.selected = Safe(UnitIsUnit, other.unit, "target") or nil
  member.primary = primary or nil
  if not before then Forecast(member, other) end
  return member
end

-- This lives on the initial pull record. Party filters, missing positions,
-- a fast kill or a later UI reload can all suppress the separate assist log.
function ns.PullEntry(state, now, pulls)
  local entry = Entry(state, now)
  entry.approach, entry.areaChanges = Approach(now,pulls)
  Forecast(entry, state)
  entry.chainOff = not ns.db.showLinks or nil
  entry.inGroup = ns.InGroup() or nil
  if pulls and #pulls > 1 then
    if entry.dungeon then entry.packArea=ns.DungeonArea() end
    local members = {}
    for _, other in ipairs(pulls) do
      members[#members+1] = Member(other, other==state, now)
    end
    entry.members = members
  end
  return entry
end

-- Use the very same observation and join deadline as dungeon learning.
-- Keep the forecast from before any member entered combat. Store only
-- plain member data in the journal, never the watch or its state keys.
function ns.JoinDungeonLog(watch, entry, pulls, states, now)
  if now==watch.at then
    watch.first, watch.before = entry, {}
    if #pulls==1 then watch.single = Member(pulls[1], true, now) end
    for _,state in pairs(states) do
      if state.active and state.dTrace then
        local before = {}
        Forecast(before, state)
        watch.before[state.dTrace] = before
      end
    end
    return
  end
  local first = watch.first
  if not first or first.forgotten or #watch.joined~=(first.grp or 1)+#pulls then return end
  local quiet = not first.res
  if not first.members then
    first.members = {watch.single}
    first.how = watch.single.how
  end
  first.waves = first.waves or {{delay=0, size=#first.members}}
  first.waves[#first.waves+1] = {delay=Round(now-watch.at), size=#pulls}
  for _,state in ipairs(pulls) do
    local before = watch.before[state.dTrace] or {
      traceID=state.traceID, packClass=state.dTrace.code, shownCount=0, latePlate=true,
    }
    first.members[#first.members+1] = Member(state, false, now, before)
  end
  first.grp, first.res, first.packArea = #first.members, "multiple", watch.area
  -- Two individually suppressed party singles can still form a useful
  -- group. An already logged first wave is updated in place.
  if quiet then ns.LogEntry(first) end
  return true
end

-- Logs a pull taken with PullEntry. result: "learned", "loot" or why it was ignored.
-- info.grp: how many mobs entered combat in the same moment; info.how: "target", "threat",
-- "pet", "hidden" or "other"; info.loot: you were looting, opening or gathering;
-- info.late: seconds waited for a sign that the mob is after you;
-- info.fight: seconds from the pull until you were in combat (0: at once)
function ns.LogPull(entry, result, info)
  entry.res = result
  entry.grp = info.grp
  entry.how = info.how
  entry.loot = info.loot or nil
  entry.late = Round(info.late)
  entry.fight = Round(info.fight)
  ns.LogEntry(entry)
end

function ns.LogNonPull(state, now)
  ns.LogEntry(Entry(state, now, "nonpull"))
end

-- A sighting records movement only. No pull or distance is implied.
function ns.LogPatrol(state)
  local entry = {
    res = "patrol", t = Safe(time), zone = Safe(GetRealZoneText), sub = Safe(GetSubZoneText),
    spd = Round(state.speed), size = 0,
  }
  ns.LogEntry(entry)
  return entry
end

function ns.MergeSightings(entry, partial, window)
  local log = ns.db.log
  if not entry.t then return end
  for i = #log, 1, -1 do
    local row = log[i]
    if partial[row] and partial[row] == row.size and row.t and math.abs(row.t-entry.t) <= window then
      entry.t = math.min(entry.t, row.t)
      table.remove(log, i)
    end
  end
end
