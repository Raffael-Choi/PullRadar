-- Mobs that come along: confirmed owner/companion pairs are independent of distance.
-- For nearby allies PullRadar starts with what is known from Classic (about 10 yards, mostly
-- humanoids and others that live in groups) and learns the rest at every pull: who came along,
-- and who stood nearby and did not.
--
-- Where two mobs stand is only known as candidate positions (Tracker.lua), so how far apart
-- they are is an estimate. Inside instances Dungeon.lua uses range patterns instead.

local _, ns = ...
local L, Plain, Flag = ns.L, ns.Plain, ns.Flag

local START_RADIUS = 10               -- yards between two mobs, until enough is learned
local MIN_RADIUS, MAX_RADIUS = 5, 20
local RADIUS_TRUST = 3                -- how far off the start may be, in yards (smaller: learns slower)
local BLUR = 2                        -- how blurred the edge of the radius is in what is learned

-- What is shown
local INTERVAL = 0.5                  -- seconds between two looks at an outdoor mob
local DUNGEON_INTERVAL = 0.2          -- catch short openings before the tank pulls
local COMPARISONS = 20                -- candidate positions compared per pair of mobs
local SMOOTHING = 0.4                 -- how quickly a new look changes the estimate (1: at once)
local SHOW, KEEP = 0.6, 0.45         -- hysteresis for credible pairs
local REACH = 8                       -- the candidates of a mob are at most this much off (yards)

-- What is learned
local WINDOW = 3                      -- seconds after a pull in which mobs come along
local FRESH = 0.5                     -- a measurement may be this old (seconds)
local MAX_DISTANCE = 25               -- mobs further from the pulled one say nothing
local LOG_DISTANCE = 35               -- (but up to here they are in the pull log, see Look)
local MAX_SPREAD = 4                  -- nor do distances that are less certain than this (yards)
local OWN_RADIUS = 2                  -- this close to its own radius a mob may have noticed you instead
local SURE = 6                        -- a mob closer than this that stays: rather no friend
local MIN_STAYED = 3                  -- this often, and it counts as none
local MIN_CAME = 1 / 3                -- share of pulls a friend comes along at least
local MAX_LINKS = ns.MAX_LINKS

-- Creature types (the game's numbers) in which nearly all mobs help each other
local SOCIAL = { [2] = true, [3] = true, [5] = true, [6] = true, [7] = true } -- dragonkin, demon, giant, undead, humanoid
-- ... and those in which only every second one does: not shown until it was seen once
local UNSURE = { [4] = true, [9] = true } -- elemental, mechanical

local seen = {}      -- [pair of mobs] = { came, stayed }: what was learned about them
local patrols = {}   -- same outcomes, but no distances, from the recent journal
local camps = {}     -- stationary groups seen entering combat together at least twice
local nextLook = 0
local watched        -- the pull being watched: { state, at, sure, others = { [state] = { d, came } } }

---------------------------------------------------------------------------
-- Which mobs are friends
---------------------------------------------------------------------------

-- Owner APIs may be restricted or return secret values. Never infer ownership
-- from a shared NPC id, creature type, name or proximity.
local function ReadUnit(fn, ...)
  if not fn then return nil end
  local ok, value = pcall(fn, ...)
  if ok then return Plain(value) end
end

local function ReadOwnership(state)
  if not state.guid then state.guid = ReadUnit(UnitGUID, state.unit) end
  state.ownerGUID = ReadUnit(UnitOwnerGUID, state.unit)
  if state.ownerGUID == "" then state.ownerGUID = nil end
end

local function Owns(owner, pet)
  if pet.ownerGUID and owner.guid then
    return pet.ownerGUID == owner.guid
  end
  return ReadUnit(UnitIsOwnerOrControllerOfUnit, owner.unit, pet.unit) == true
end

local function AddBound(state, other)
  if not state.look then return end
  state.linkedNow[other] = "bound"
  state.friends[#state.friends + 1] = { name = Plain(UnitName(other.unit)), bound = true }
end

-- A pet may have a unit token but no nameplate. Require the same explicit
-- ownership check as for a pair of plates. Never count the pet twice.
local function CheckPetToken(state)
  local unit = state.unit .. "pet"
  if ReadUnit(UnitExists, unit) ~= true or ReadUnit(UnitIsUnit, unit, state.unit) ~= false
      or not ns.IsAttackableNPC(unit) or Flag(UnitAffectingCombat(unit)) ~= false then return end
  local pet = { unit = unit }
  ReadOwnership(pet)
  if Owns(state, pet) then AddBound(state, pet) end
end

-- What kind of mob it is: { key, name, type, family }, or nil if the game hides it.
local function Kind(state)
  if not state.kind then
    local name = Plain(UnitName(state.unit))
    if not name then
      return nil
    end
    local _, creatureType = UnitCreatureType(state.unit)
    local family = UnitCreatureFamily and UnitCreatureFamily(state.unit)
    state.kind = {
      key = state.guid and state.guid:match("^%a+%-%d+%-%d+%-%d+%-%d+%-(%d+)%-") or name,
      name = name,
      type = Plain(creatureType),
      family = Plain(family),
    }
  end
  return state.kind
end

local function PairKey(a, b)
  return a < b and a .. "+" .. b or b .. "+" .. a
end

local function Verdict(known)
  if known and known.came > 0 then
    return known.came / (known.came + known.stayed) >= MIN_CAME
  elseif known and known.stayed >= MIN_STAYED then
    return false
  end
end

local function AreFriends(a, b)
  local known = Verdict(seen[PairKey(a.key, b.key)])
  if known ~= nil then return known end
  if a.type ~= b.type or not a.type or UNSURE[a.type] then
    return false
  end
  return SOCIAL[a.type] or a.name == b.name or (a.family ~= nil and a.family == b.family)
end

local function PatrolConfirmed(a, b)
  local key = PairKey(a.key, b.key)
  local assist = Verdict(seen[key])
  local moving = Verdict(patrols[key])
  if assist == false or moving == false then return false end
  return assist or moving
end

local function PatrolCandidate(a, b)
  local known = PatrolConfirmed(a, b)
  if known ~= nil then return known end
  return AreFriends(a, b)
end

-- A stationary player cannot resolve direction from a range bracket.
-- Match the exact set of NPC ids (including duplicates) in the same area.
local function CampKey(group, zone, sub)
  if #group < 3 or not zone or zone == "" or not sub then return end
  local ids = {}
  for i, state in ipairs(group) do
    local id = state.kind and state.kind.key
    if not id or not id:match("^%d+$") or state.ownerGUID then return end
    ids[i] = id
  end
  table.sort(ids)
  return zone .. "|" .. sub .. "|" .. table.concat(ids, ",")
end

function ns.RecordCamp(entry, pulls, now)
  if #pulls < 3 or entry.inGroup or entry.dungeon then return end
  local low, high = math.huge, 0
  for i, state in ipairs(pulls) do
    local how = entry.members[i].how
    if (how ~= "target" and how ~= "threat") or state.speed ~= 0 or state.incomplete
        or not state.staticMarks or not state.time or now-state.time > FRESH
        or ns.JustReset(state, now) then return end
    low, high = math.min(low, state.estimate), math.max(high, state.estimate)
  end
  if high-low <= 5 then entry.camp = CampKey(pulls, entry.zone, entry.sub) end
end

function ns.FitGroups()
  wipe(patrols)
  wipe(camps)
  local first = {}
  for _, entry in ipairs(ns.db.log) do
    if entry.res == "multiple" and not entry.forgotten and not entry.inGroup and not entry.dungeon
        and type(entry.camp) == "string" and type(entry.t) == "number" then
      local previous = first[entry.camp]
      if previous and entry.t-previous > WINDOW then camps[entry.camp] = true end
      first[entry.camp] = previous or entry.t
    end
    if entry.res == "link" and not entry.forgotten and not entry.why and type(entry.patrolOutcomes) == "table" then
      for key, came in pairs(entry.patrolOutcomes) do
        if type(key) == "string" and type(came) == "boolean" then
          local known = patrols[key] or { came = 0, stayed = 0 }
          patrols[key] = known
          if came then known.came = known.came + 1 else known.stayed = known.stayed + 1 end
        end
      end
    end
  end
end

local function FindCamps(ready, now)
  if not next(camps) or ns.data ~= ns.db then return end
  local brackets = {}
  for _, state in ipairs(ready) do
    if state.social and state.speed == 0 and state.axis and not state.axis.dx
        and state.staticMarks and not state.ownerGUID and not ns.JustReset(state, now) then
      local group = brackets[state.lo] or {}
      group[#group+1] = state
      brackets[state.lo] = group
    end
  end
  local zone, sub = ReadUnit(GetRealZoneText), ReadUnit(GetSubZoneText)
  for _, group in pairs(brackets) do
    if camps[CampKey(group, zone, sub)] then
      for _, state in ipairs(group) do state.camp = group[1].unit end
    end
  end
end

local function Aligned(a, b)
  return a.cross and b.cross and math.abs(a.axis.dx*b.axis.dy - a.axis.dy*b.axis.dx) < 0.05
end

local function Separation(a, b, side)
  return math.sqrt((a.x-b.x)^2 + (a.y-b.y)^2 + side*side)
end

-- Compares candidate positions of two mobs: the share of them within the radius, their
-- distance on average and how much it spreads.
local function Compare(a, b, count)
  local from, to = a.particles, b.particles
  local radius = ns.model.linkRadius
  local close, sum, squares, certain = 0, 0, 0, 0
  local ca, cb = a.cross, b.cross
  if Aligned(a, b) then
    local upper = Separation(ca, cb, ca.side+cb.side)
    local lower = Separation(ca, cb, ca.side-cb.side)
    local confidence = upper <= radius and 1 or 0
    return lower <= radius and 1 or 0, (lower+upper)/2, (upper-lower)/2, confidence
  end
  local axis = a.axis or b.axis
  for i = 1, count do
    -- Deterministic, decorrelated indices. Never consume the tracker's RNG.
    local p = from[1 + math.floor((i - 0.5) * #from / count)]
    local q = to[1 + math.floor((i * 0.61803398875 % 1) * #to)]
    local dx, dy = p[1] - q[1], p[2] - q[2]
    local square = dx * dx + dy * dy
    sum, squares = sum + math.sqrt(square), squares + square
    if square <= radius * radius then
      close = close + 1
      -- The alternative mirrored position must be close as well.
      if not axis then
        certain = certain + 1
      elseif axis.dx then
        local u = (p[1] - axis.x)*axis.dy - (p[2] - axis.y)*axis.dx
        local v = (q[1] - axis.x)*axis.dy - (q[2] - axis.y)*axis.dx
        if square + 4*u*v <= radius*radius then certain = certain + 1 end
      end
    end
  end
  local mean = sum / count
  return close / count, mean, math.sqrt(math.max(0, squares / count - mean * mean)), certain / count
end

-- Demand room for a full positional standard deviation before accepting
-- a neighbour after a turn. A straight walk has two possible sides.
local function StrongPair(a, b, radius)
  local fa, fb = a.staticFit, b.staticFit
  if fa and fb then
    return Separation(fa, fb, 0) + math.sqrt(fa.variance + fb.variance) <= radius
  end
  return Aligned(a, b) and Separation(a.cross, b.cross, a.cross.side+b.cross.side) <= radius
end

-- Only independent strong pairs can support an ambiguous link. Bound
-- the extra work per pair even when a whole camp has visible nameplates.
local function Anchors(state, ready, radius)
  if state.anchors then return state.anchors end
  local anchors = {}
  state.anchors = anchors
  for _, other in ipairs(ready) do
    if other ~= state and other.social and other.speed == 0 and not other.ownerGUID
        and AreFriends(state.kind, other.kind) and StrongPair(state, other, radius) then
      anchors[#anchors+1] = other
      if #anchors == 4 then break end
    end
  end
  return anchors
end

local function StandingNeighbors(a, b, ready)
  if a.speed ~= 0 or b.speed ~= 0 or a.ownerGUID or b.ownerGUID then return end
  if a.camp and a.camp == b.camp then return true end
  local radius = ns.model.linkRadius
  local fa, fb = a.staticFit, b.staticFit
  if fa and fb then
    -- Expected squared separation includes the uncertainty in both fits.
    local uncertainty = fa.variance + fb.variance
    local square = (fa.x-fb.x)^2 + (fa.y-fb.y)^2 + uncertainty
    -- A resolved turn also supplies negative evidence. Do not retry a
    -- rejected pair with a particle sample that lost one of its directions.
    if uncertainty > radius^2/2 or square > radius^2 then return false end
    if StrongPair(a, b, radius) then return true end
  elseif Aligned(a, b) then
    local ca, cb = a.cross, b.cross
    local lower = Separation(ca, cb, ca.side-cb.side)
    if lower > math.min(3, radius/3) or Separation(ca, cb, ca.side+cb.side) <= radius then return end
  else
    return
  end
  local shared = 0
  for _, c in ipairs(Anchors(a, ready, radius)) do
    if c ~= b and AreFriends(b.kind, c.kind) and StrongPair(b, c, radius) then
      shared = shared+1
      if shared >= 2 then return true end
    end
  end
  return false
end

-- Evaluate each unordered pair once. Only retain a result if both the
-- current evidence and the smoothed evidence support it.
local function AddGroup(state, other, dungeon)
  if not state.look then return end
  if dungeon then
    state.linkedNow[other] = "dungeon"
    state.friends[#state.friends+1] = { dungeon=true }
  else
    state.linkedNow[other] = "patrol"
    state.friends[#state.friends+1] = { name=other.kind.name, patrol=true }
  end
end

local function Consider(state, other, confidence, distance)
  if not state.look then return end
  local before = state.near and state.near[other] or confidence
  local score = before + (confidence - before) * SMOOTHING
  state.look[other] = score
  local threshold = state.linked and state.linked[other] == true and KEEP or SHOW
  if score >= threshold and confidence >= KEEP then
    state.linkedNow[other] = true
    local friends = state.friends
    friends[#friends + 1] = { name = other.kind.name, d = distance }
  end
end

function ns.UpdateLinks(states, bars, isFocus, now)
  local db = ns.db
  local enabled = db.enabled and db.showLinks
  local dungeon = ns.data == db.dungeon
  local refresh = now + 0.0001 >= nextLook
  local ready = {}
  for unit, state in pairs(states) do
    -- LearnFromPulls already captured the previous tick. The HUD selects
    -- its next mob after this pass, independent of the nameplate filter.
    state.hudCount = nil
    if not state.active or state.fill == nil then state.staticMarks, state.staticFit = nil, nil end
    if db.enabled and ns.data == db then ns.TrackPatrol(state, now) else state.trail = nil end
    if dungeon and db.enabled then
      ns.TrackDungeon(state, now)
      if not enabled then state.dPack = nil end
    else
      state.dTrace, state.dPack = nil, nil
    end
    if not state.trail then state.patrol = nil end
    local idle = enabled and state.inCombat == false
    local focus = idle and state.active and isFocus(unit)
    local near = idle and (state.fill or 0) > 0
    -- A pack count can precede the distance bar. The HUD still needs
    -- a mob within the ordinary warning range.
    local measured = idle and (state.dTrace ~= nil or
      (not refresh and state.active and (state.patrol or state.camp)))
    local show = focus or ((near or measured) and not db.focusOnly)
    local needed = show or (near and db.hud)
    if not show then
      state.plateCount = nil
      ns.SetBarFriends(bars[unit], 0)
    end
    if not needed then
      state.friends, state.near, state.linked = nil, nil, nil
    end
    if refresh and ((idle and (state.active or ns.IsAttackableNPC(unit))) or state.trail) then
      if needed then
        state.look, state.linkedNow, state.friends = {}, {}, {}
      end
      ReadOwnership(state)
      state.anchors, state.camp = nil, nil
      state.hasPet = false
      state.social = state.fill ~= nil and ns.data == db and not state.incomplete and state.particles and Kind(state)
      state.showCount = show
      ready[#ready + 1] = state
    end
  end
  if not refresh then return end
  nextLook = now + (dungeon and DUNGEON_INTERVAL or INTERVAL)
  table.sort(ready, function(a, b) return a.unit < b.unit end)
  if dungeon then
    ns.FindDungeonPacks(ready, now)
  else
    ns.FindPatrols(ready, now, PatrolCandidate, PatrolConfirmed)
    FindCamps(ready, now)
    -- Include distant plates only for a recognized formation. An
    -- ordinary possible neighbour still needs the target or range filter.
    if enabled and not db.focusOnly then
      for _,state in ipairs(ready) do
        if (state.patrol or state.camp) and state.active and state.fill==0 and not state.look then
          state.look, state.linkedNow, state.friends, state.showCount = {}, {}, {}, true
        end
      end
    end
  end
  for i, a in ipairs(ready) do
    for j = i + 1, #ready do
      local b = ready[j]
      if a.look or b.look then
        local owner = Owns(a, b) and a or Owns(b, a) and b
        if owner then
          owner.hasPet = true
          AddBound(a, b)
          AddBound(b, a)
        elseif a.dPack and a.dPack == b.dPack then
          AddGroup(a,b,true)
          AddGroup(b,a,true)
        elseif a.patrol and a.patrol == b.patrol then
          AddGroup(a,b,false)
          AddGroup(b,a,false)
        elseif a.social and b.social and math.abs(a.estimate - b.estimate) <= ns.model.linkRadius + REACH
            and AreFriends(a.kind, b.kind) then
          -- Display only. The pull observer still requires an independent
          -- distance measurement before it learns an assist radius.
          local distance, spread, confidence
          local standing = StandingNeighbors(a, b, ready)
          if standing ~= nil then
            spread, confidence = 0, standing and 1 or 0
          else
            local _
            _, distance, spread, confidence = Compare(a, b, COMPARISONS)
          end
          if spread <= MAX_SPREAD then
            Consider(a, b, confidence, distance)
            Consider(b, a, confidence, distance)
          end
        end
      end
    end
    if a.look and not a.hasPet then CheckPetToken(a) end
    a.near, a.linked = a.look, a.linkedNow
    a.look, a.linkedNow = nil, nil
    a.plateCount = a.showCount and #a.friends or nil
    ns.SetBarFriends(bars[a.unit], a.plateCount or 0, a.dPack and a.dPack.source=="static")
  end
end

---------------------------------------------------------------------------
-- Learning
---------------------------------------------------------------------------

-- Learns from all pulls so far which mobs come along, and from how far.
function ns.FitLinks()
  local links = ns.db.links
  ns.FitGroups()
  wipe(seen)
  for _, link in ipairs(links) do
    local key = PairKey(link.a, link.b)
    local known = seen[key] or { came = 0, stayed = 0 }
    seen[key] = known
    if link.came then
      known.came = known.came + 1
    elseif link.d <= SURE then
      known.stayed = known.stayed + 1
    end
  end

  -- the radius that fits best to mobs that are known to come along
  local best, bestScore = START_RADIUS, -math.huge
  for radius = MIN_RADIUS, MAX_RADIUS, 0.5 do
    local score = -((radius - START_RADIUS) / RADIUS_TRUST) ^ 2 / 2
    for _, link in ipairs(links) do
      if seen[PairKey(link.a, link.b)].came > 0 then
        local chance = 0.05 + 0.9 / (1 + math.exp((link.d - radius) / BLUR)) -- (never quite sure)
        score = score + math.log(link.came and chance or 1 - chance)
      end
    end
    if score > bestScore then
      best, bestScore = radius, score
    end
  end
  ns.model.linkRadius = best
end

local function WasMeasured(state, now)
  return not state.incomplete and state.estimate and state.levelDiff and state.particles and state.time and now - state.time < FRESH
end

-- How far a mob is outside the radius in which it would notice you itself (yards).
-- shift: how much closer than expected the pulled mob noticed you.
local function Outside(state, shift)
  return state.estimate - ns.PredictRadius(state.levelDiff, state.cls) - shift
end

local function Round(x)
  return x and math.floor(x * 10 + 0.5) / 10
end

-- A mob next to the pulled one, as the pull log (Log.lua) keeps it:
-- { n = name, ty = type, ld = level difference, d = yards from the pulled one, sp = how
--   uncertain that is, out = yards outside its own radius, res = what came of it, at = seconds
--   after the pull it came along }
-- res: "came", "stayed", or why it did not count: "bound" (pet or owner), "unmeasured", "fighting" (before the pull),
-- "hidden" (name hidden), "reset" (just left a fight), "close" (may have noticed you itself),
-- "far", "unclear" (distance too uncertain), "gone" (nameplate gone) or "closer" (you came near
-- its own radius before the time was up). Watched while res is nil.
-- Returns nil for a mob that does not matter: far away and not fighting.
local function Look(pulled, other, isNew, shift, now)
  local kind = Kind(other)
  local row = { n = kind and kind.name, ty = kind and kind.type, ld = other.levelDiff }
  ReadOwnership(other)
  -- Combat can hide ownership. Keep the last pre-pull confirmation for exclusion.
  if (pulled.linked and pulled.linked[other] == "bound")
      or (other.linked and other.linked[pulled] == "bound")
      or Owns(pulled, other) or Owns(other, pulled) then
    row.res = "bound"
    return row
  end
  if not WasMeasured(other, now) then
    if isNew then
      row.res = "unmeasured"
      return row
    end
    return nil
  end
  local link = pulled.linked and pulled.linked[other]
  row.patrol = link == "patrol" or (pulled.patrol and pulled.patrol == other.patrol) or nil
  row.predicted = link == true or link == "patrol"
  local share, distance, spread, confidence
  if not row.patrol then
    share, distance, spread, confidence = Compare(pulled, other, 3 * COMPARISONS)
    if distance > LOG_DISTANCE and not isNew then return nil end
    row.confidence = Round(confidence)
    row.d, row.sp = Round(distance), Round(spread)
  end
  local outside = Outside(other, shift)
  row.out = Round(outside)
  if other.inCombat ~= false and not isNew then
    row.res = "fighting"
  elseif not kind then
    row.res = "hidden"
  elseif ns.JustReset(other, now) then
    row.res = "reset"
  elseif outside <= OWN_RADIUS then
    row.res = "close"
  elseif row.patrol then
    -- Check whether it joins. Synchronized movement says nothing about
    -- absolute separation, even if a particle cloud looks very precise.
    return row
  elseif distance > MAX_DISTANCE then
    row.res = "far"
  elseif spread > MAX_SPREAD or share - confidence > 0.25 then
    row.res = "unclear"
  end
  return row, distance
end

-- The pull in the pull log: entry.why is nil if it was learned from, otherwise "unmeasured"
-- (the pulled mob), "nobody" (no mob next to it counted), "notYours" or "died".
local function LogWatch(entry, why)
  if #entry.near > 0 then
    entry.why = why
    ns.LogEntry(entry)
  end
end

-- Starts watching a pull: every mob near the pulled one that cannot have noticed you itself.
-- (Not "just appeared" as in Learning.lua: you mostly pull a few seconds after a camp shows up.)
local function Watch(pulls, states, now)
  local pulled -- your target, or the closest one
  for _, state in ipairs(pulls) do
    if WasMeasured(state, now) then
      if Flag(UnitIsUnit(state.unit, "target")) == true then
        pulled = state
        break
      elseif not pulled or state.estimate < pulled.estimate then
        pulled = state
      end
    end
  end
  local new = {} -- the mobs that started fighting just now
  for _, state in ipairs(pulls) do
    new[state] = true
  end
  local entry = ns.PullEntry(pulled or pulls[1], now)
  entry.res, entry.grp, entry.near = "link", #pulls, {}
  if not pulled or not Kind(pulled) then
    if ns.finePositionActive and #pulls > 1 then -- (inside instances it never works)
      for _, state in ipairs(pulls) do
        local kind = Kind(state)
        entry.near[#entry.near + 1] = { n = kind and kind.name, ty = kind and kind.type, res = "unmeasured" }
      end
      LogWatch(entry, "unmeasured")
    end
    return
  end

  -- A mob that noticed you closer than expected says that mobs like it do so too. (Never
  -- further: you may have attacked it from afar.)
  local shift = math.min(0, pulled.estimate - ns.PredictRadius(pulled.levelDiff, pulled.cls))
  entry.shift = Round(shift)
  ReadOwnership(pulled)
  local others = {}
  for _, other in pairs(states) do
    if other ~= pulled then
      local row, distance = Look(pulled, other, new[other], shift, now)
      if row then
        entry.near[#entry.near + 1] = row
        if not row.res then
          others[other] = { d = distance, row = row }
        end
      end
    end
  end
  -- Keep the patrol forecast visible for later comparison. The normal
  -- measurement filters above still apply to every learned distance.
  if pulled.friends then
    entry.predictedCount = 0
    for _, friend in ipairs(pulled.friends) do
      if not friend.bound then entry.predictedCount = entry.predictedCount + 1 end
    end
  end
  if next(others) then
    watched = { state = pulled, at = now, shift = shift, others = others, entry = entry }
  else
    LogWatch(entry, "nobody")
  end
end

-- The time is up: keeps who came along and who did not.
local function Finish()
  local hits, misses, falseAlarms = 0, 0, 0
  local links, kind = ns.db.links, Kind(watched.state)
  for other, entry in pairs(watched.others) do
    local otherKind = Kind(other)
    if entry.row.patrol then
      -- One vote per NPC pair per pull, even for seven identical guards.
      local outcomes = watched.entry.patrolOutcomes or {}
      local key = PairKey(kind.key, otherKind.key)
      outcomes[key] = outcomes[key] or entry.came or false
      watched.entry.patrolOutcomes = outcomes
    else
      links[#links + 1] = {
        a = kind.key, b = otherKind.key, an = kind.name, bn = otherKind.name, t = otherKind.type,
        d = Round(entry.d),
        came = entry.came,
      }
    end
    if entry.came then
      if entry.row.predicted then hits = hits + 1 else misses = misses + 1 end
      if entry.d then ns.DebugEvent(string.format(L.DEBUG_CAME, otherKind.name, ns.Num(entry.d))) end
    else
      if entry.row.predicted then falseAlarms = falseAlarms + 1 end
      entry.row.res = "stayed"
    end
  end
  if watched.entry.predictedCount then
    watched.entry.hits, watched.entry.misses, watched.entry.falseAlarms = hits, misses, falseAlarms
  end
  while #links > MAX_LINKS do
    ns.TrimSample(links)
  end
  ns.FitLinks()
end

local function Stop(why)
  LogWatch(watched.entry, why)
  watched = nil
end

function ns.CancelLinks()
  watched, nextLook = nil, 0
end

-- Called after every measurement. pulls: the mobs that entered combat just now.
function ns.WatchLinks(pulls, states, now)
  -- A pull during a fight is not watched: mobs that came along may not call others themselves.
  -- In a group others may pull at the same time.
  if not ns.db.enabled or ns.data ~= ns.db or ns.InGroup() then
    if watched then ns.CancelLinks() end
    return
  end
  if not watched and #pulls > 0 and not ns.WasInCombat() then
    Watch(pulls, states, now)
  end
  if not watched then
    return
  end

  local pulled = watched.state
  if pulled.removed then
    Stop("died") -- dead or gone before its friends could come
    return
  end
  local target = ns.PullTargetKind(pulled.unit)
  if now - watched.at <= WINDOW and (target == "target" or target == "threat" or target == "pet") then
    watched.sure = true -- it is really after you
  end
  for other, entry in pairs(watched.others) do
    if not entry.came then
      if other.removed or other.inCombat == nil or not other.estimate then
        entry.row.res = "gone"
        watched.others[other] = nil
      elseif Outside(other, watched.shift) <= OWN_RADIUS then
        entry.row.res = "closer"
        watched.others[other] = nil
      elseif other.inCombat or entry.started then
        entry.started = entry.started or now
        local who = ns.PullTargetKind(other.unit)
        if entry.started - watched.at <= WINDOW and now - watched.at <= WINDOW
            and (who == "target" or who == "pet" or who == "threat") then
          entry.came = true
          entry.row.res, entry.row.at = "came", Round(entry.started - watched.at)
        elseif now - watched.at >= WINDOW or not other.inCombat
            or who == "other" and Flag(UnitExists(other.unit .. "target")) == true then
          entry.row.res = "notYours"
          watched.others[other] = nil
        end
      end
    end
  end
  if now - watched.at >= WINDOW then
    if not watched.sure then
      Stop("notYours")
    elseif not next(watched.others) then
      Stop("nobody")
    else
      Finish()
      Stop(nil)
    end
  end
end
