-- Moving formations. Independent position estimates can scatter widely when the
-- player stands still. Compare the times mobs crossed the same item range marks.
-- These thresholds describe the detector, not server aggro rules.
local _, ns = ...
local MAX_GAP = 0.5       -- lost samples break continuity
local FRESH = 3.5         -- seconds since the latest shared crossing
local WINDOW = 8          -- maximum age of the preceding mark
local SPEED_DIFF = 0.35   -- yd/s, tolerate small variations in walking speed
local MAX_LAG = 5         -- a 12-yard column at 2.5 yd/s plus sampling error
local NEIGHBOR = 3.25     -- maximum projected gap between consecutive walkers
local DEPTH = 12          -- bound the entire formation, even if each gap is small
local MAX_BRACKETS = math.ceil(DEPTH / 5)
local MIN_GROUP = 3       -- a pair alone needs previous evidence of assistance
-- A sideways pass can cover 30 yards in the 20-25 bracket alone. At a
-- simulated walk of 2.5 yd/s that takes 12 s. Allow two more for formation depth.
local PASS_WINDOW = 14

-- Retain three shared marks even when the leader is several range
-- brackets ahead of the last guard.
function ns.TrackPatrol(state, now)
  local speed, lo = state.speed, state.lo
  if not state.active or state.fill == nil or state.incomplete or not state.particles
      or not speed or speed <= 0 or not lo or ns.JustReset(state, now) then
    state.trail = nil
    return
  end
  local t = state.trail
  if not t or now - t.at > MAX_GAP or math.abs(speed - t.speed) > SPEED_DIFF
      or (lo ~= t.lo and lo ~= t.hi and state.hi ~= t.lo) then
    state.trail = { at=now, lo=lo, hi=state.hi, speed=speed }
    return
  end
  if lo ~= t.lo then
    -- Signed boundary: positive when receding, negative when approaching.
    local mark = lo > t.lo and lo or -t.lo
    if #t > 0 and mark * t[#t].mark < 0 then
      -- Range reverses when a patrol walks past. Keep prior matches, but
      -- require two new crossings to prove a match in the new direction.
      for i = #t, 1, -1 do t[i] = nil end
    elseif #t == MAX_BRACKETS+3 then table.remove(t, 1) end
    t[#t+1] = { mark=mark, at=now }
  end
  t.at, t.lo, t.hi, t.speed = now, lo, state.hi, speed
end

local function SharedCrossing(a, b, now)
  local i, j = #a, #b
  if i < 2 or j < 2 then return false end
  -- Match the latest common boundary in the same direction. The signed
  -- values increase monotonically on either leg of a pass.
  while i >= 2 and a[i].mark > b[j].mark do i = i-1 end
  while j >= 2 and b[j].mark > a[i].mark do j = j-1 end
  if a[i].mark ~= b[j].mark then return false end
  if i < 2 or j < 2 or a[i-1].mark ~= b[j-1].mark then return false end
  local lastA, lastB = a[i].at, b[j].at
  local prevA, prevB = a[i-1].at, b[j-1].at
  local latest = math.max(lastA, lastB)
  if now - latest > FRESH or now - math.max(prevA, prevB) > WINDOW then return false end
  local dtA, dtB = lastA - prevA, lastB - prevB
  local dt = math.min(dtA, dtB)
  if dt <= 0 or math.abs(dtA-dtB) > 0.2 + 0.25 * dt then return false end
  -- Convert the delay to projected depth using the observed crossing
  -- rate, so the player's own approach speed is included.
  local lag = math.max(math.abs(lastA-lastB), math.abs(prevA-prevB))
  local depth = math.max(0, lag - 0.1) * 5 / dt
  if lag > MAX_LAG or depth > DEPTH then return false end
  if depth > NEIGHBOR then
    -- Require a consistent lead over three marks for distant members.
    if i < 3 or j < 3 or a[i-2].mark ~= b[j-2].mark
        or math.abs((a[i-2].at-b[j-2].at) - (lastA-lastB)) > 0.2 + 0.25 * dt then return false end
  end
  return { at=latest, near=depth <= NEIGHBOR }
end

local function Fits(group, state, now, compatible)
  for _, member in ipairs(group) do
    local a, b = member.trail, state.trail
    local gap = math.abs(a.lo - b.lo)
    if math.abs(a.speed - b.speed) > SPEED_DIFF or gap > MAX_BRACKETS*5
        or not compatible(member.kind, state.kind) then return false end
    local last = a.matched and a.matched[b]
    local match = SharedCrossing(a, b, now)
    if not match and last and now - last.at <= PASS_WINDOW and (not last.near or gap <= 5) then
      match = last
    end
    if not match then return false end
    a.current[b] = match
  end
  return true
end

-- Retain only the pairs still together on this scan. As ready is sorted,
-- only the earlier member needs to remember the other's movement history.
-- Only actual crossings can extend the window.
local function Remember(group)
  for i, member in ipairs(group) do
    member.patrol = group[1].unit
    local a, matches = member.trail, {}
    for j = i + 1, #group do
      local b = group[j].trail
      matches[b] = a.current[b]
    end
    a.matched = matches
  end
end

-- Long matches alone cannot bridge empty space between separate patrols.
-- Split the bounded set into connected components of short neighbour gaps.
local function Split(group)
  local labels, packs = {}, {}
  for i, member in ipairs(group) do
    local label = i
    for j = 1, i-1 do
      if group[j].trail.current[member.trail].near then
        local other = labels[j]
        if label == i then label = other
        elseif label ~= other then
          for k = 1, i-1 do if labels[k] == other then labels[k] = label end end
        end
      end
    end
    labels[i] = label
  end
  for i, member in ipairs(group) do
    local label = labels[i]
    local pack = packs[label] or {}
    pack[#pack+1] = member
    packs[label] = pack
  end
  return packs
end

-- Keep a compact sighting even for patrols the player never pulls. Update
-- its peak size as more nameplates qualify instead of logging every scan.
local function Sighting(group)
  local entry, partial
  for _, member in ipairs(group) do
    local old = member.sighting
    if old then
      entry = entry or old
      if old ~= entry then
        partial = partial or {}
        partial[old] = (partial[old] or 0) + 1
      end
    end
  end
  if not entry then
    entry = ns.LogPatrol(group[1])
  elseif partial then
    -- The front and rear can each qualify before they have three marks
    -- in common. Fold a recent fragment only if all of it is present.
    ns.MergeSightings(entry, partial, PASS_WINDOW)
  end
  if #group > entry.size then
    local names = {}
    for _, member in ipairs(group) do names[#names+1] = member.kind.name end
    entry.size, entry.members = #group, names
  end
  for _, member in ipairs(group) do
    local old = member.sighting
    if not old or old == entry or partial[old] == old.size then member.sighting = entry end
  end
end

-- A late plate may have crossed just one mark. Two independent members
-- of the established formation must have crossed that very mark nearby,
-- in the same direction. Use their measured rate (including player motion).
local function SupportsLateMember(pack, state, now, compatible)
  local t = state.trail
  local crossing = t[1]
  if now-crossing.at > FRESH then return false end
  local witnesses = 0
  for _, member in ipairs(pack) do
    local other = member.trail
    local gap = math.abs(other.lo-t.lo)
    if not compatible(state.kind, member.kind) or math.abs(other.speed-t.speed)>SPEED_DIFF
        or gap>MAX_BRACKETS*5 or #other<2 or other[#other].mark*crossing.mark<0 then return false end
    if gap<=5 then
      for i=#other,1,-1 do
        if other[i].mark==crossing.mark then
          local neighbor = other[i-1] or other[i+1]
          local dt = math.abs(other[i].at-neighbor.at)
          local lag = math.abs(other[i].at-crossing.at)
          if dt>0 and dt<=WINDOW and now-other[i].at<=FRESH
              and math.max(0,lag-0.1)*5 <= NEIGHBOR*dt then
            witnesses=witnesses+1
          end
          break
        end
      end
    end
  end
  return witnesses>=2
end

-- Only fully matched members can support newcomers. Do not retain a
-- one-mark guess in the pair history or use it to bridge two patrols.
local function AddLateMembers(cores, late, now, compatible)
  local additions = {}
  for _,state in ipairs(late) do
    local chosen
    for _,pack in ipairs(cores) do
      if SupportsLateMember(pack,state,now,compatible) then
        if chosen then chosen=nil; break end
        chosen=pack
      end
    end
    if chosen then
      local list = additions[chosen] or {}
      local fits = true
      for _,other in ipairs(list) do
        if not compatible(state.kind,other.kind)
            or math.abs(state.speed-other.speed)>SPEED_DIFF
            or math.abs(state.trail.lo-other.trail.lo)>MAX_BRACKETS*5 then fits=false; break end
      end
      if fits then
        list[#list+1]=state
        additions[chosen]=list
      end
    end
  end
  return additions
end

function ns.FindPatrols(ready, now, compatible, confirmed)
  local groups, cores, late = {}, {}, {}
  for _, state in ipairs(ready) do
    state.patrol = nil
    state.partialPatrol = nil
    local eligible = state.social and not state.ownerGUID and state.trail
    if eligible and (#state.trail >= 2 or state.trail.matched) then
      state.trail.current = {}
      local chosen
      for _, group in ipairs(groups) do
        if Fits(group, state, now, compatible) then chosen = group; break end
      end
      if not chosen then
        chosen = {}
        groups[#groups+1] = chosen
      end
      chosen[#chosen+1] = state
    elseif state.trail then
      state.trail.matched = nil
      if eligible and #state.trail==1 then late[#late+1]=state end
    end
  end
  for _, group in ipairs(groups) do
    for _, pack in pairs(Split(group)) do
      if #pack >= 2 then
        cores[#cores+1]=pack
      else
        local state=pack[1]
        state.trail.matched = nil
        if #state.trail==1 then late[#late+1]=state end
      end
    end
  end
  local additions = AddLateMembers(cores,late,now,compatible)
  for _,pack in ipairs(cores) do
    if #pack>=MIN_GROUP or additions[pack] or confirmed(pack[1].kind,pack[2].kind) then
      Remember(pack)
      if additions[pack] then
        for _,state in ipairs(additions[pack]) do
          state.patrol, state.partialPatrol = pack[1].unit, true
          pack[#pack+1]=state
        end
      end
      Sighting(pack)
    else
      for _,member in ipairs(pack) do member.trail.matched=nil end
    end
  end
  for _,group in ipairs(groups) do
    for _, member in ipairs(group) do member.trail.current = nil end
  end
end
