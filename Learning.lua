-- Aggro radius: no game file tells it, and Forever differs from Classic.
-- PullRadar learns it from real play:
--   pulls      a mob attacks you without you attacking it first: the radius is about
--              the distance it had just before
--   non-pulls  you stand inside the expected radius for a while and nothing happens:
--              the radius must be smaller than that distance
--   walk-bys   a mob lets you pass: its radius is smaller than the closest you came
--   built-in   pulls collected from real play that ship with the addon (Defaults.lua),
--              so new users start with a good radius
-- From all of this it fits the radius per level difference.
-- Pulls while you loot, open or gather are kept apart: they teach the extra distance mobs
-- notice you from then (Loot.lua). So are pulls while you are stealthed (Stealth.lua).

local _, ns = ...
local L = ns.L
local issecretvalue, Plain, Flag, Clamp = ns.issecretvalue, ns.Plain, ns.Flag, ns.Clamp

local MAX_SAMPLES = 200        -- at most this many pulls (and non-pulls) are stored
local PRIOR_WEIGHT_BASE = 2    -- the starting value counts like 2 pulls
local PRIOR_WEIGHT_SLOPE = 20  -- the starting slope counts like 2 pulls about 3 levels apart
local BUCKET_MIN_SAMPLES = 2   -- from this many pulls at one exact level difference, those count extra
local ACTION_GRACE = 2         -- nothing is learned for this many seconds after you attack or cast
local MAX_MEASURE_AGE = 0.35   -- the last measurement before a pull may be at most this old
local MAX_OUTLIER = 15         -- pulls this many yards off the expectation are ignored
local OUTLIER_MIN_SAMPLES = 5  -- outliers are only ignored once this many pulls are known
local NONPULL_WEIGHT = 0.5     -- a non-pull counts half as much as a pull (line of sight can fool it)
local NONPULL_MARGIN = 1       -- only when you are at least this far inside the expected radius
local NONPULL_DWELL = 2.5      -- ... for this many seconds without being pulled
local NONPULL_MAX_GAP = 0.5    -- seconds without a measurement that restart that wait
local NONPULL_COOLDOWN = 20    -- at most one non-pull this often (a nameplate can come back)
-- Fresh spawns stand still for "about 5 seconds" (warcraft.wiki.gg/wiki/Respawn, unsourced);
-- Forever's real value is unknown, the pull log records it (seen/calm) to tune this.
local SPAWN_GRACE = 6
local APPROACH_WINDOW = 3      -- a real proximity pull happens while you and the mob close in
-- Plausibility (from real play): the smallest aggro radius is about 5 yd, so a "pull" closer
-- than this means you were already touching the mob; patrols walk at ~2.5 yd/s, a faster mob
-- is fleeing, charging or scripted; a mob that ignores you this close is passive or scripted.
local MIN_PULL_DISTANCE = 3
local MAX_PULL_MOB_SPEED = 4
local MIN_NONPULL_DISTANCE = 6
-- Inside instances the game hides whom a mob targets. A pull without any sign that the mob
-- is after you waits this long for you to show up on its threat list. A starting value
-- (like ACTION_GRACE); the pull log records how long it really took (late) to tune it.
local CONFIRM_WINDOW = 2
local MAX_STEALTH_EXCESS = 3   -- noticed this much beyond the normal radius: not because of you
-- Walk-bys: a mob that lets you pass has a radius below the closest you came. Walls and floors
-- can fool that (the mob never saw you), so they count little and only in plausible cases.
local PASS_SLICE = 0.5         -- a distance counts once you kept it for two of these slices (seconds)
local PASS_ABOVE = 4           -- passing more than this beyond the expected radius says nothing
local PASS_BELOW = 6           -- this far inside it: rather a wall between you or a passive mob
local PASS_AGAIN = 600         -- seconds until the same mob counts again
local PASS_WEIGHT = 0.25       -- a walk-by counts a quarter of a pull, ...
local PASS_MAX_SHARE = 1 / 3   -- ... and all of them together at most this share of the pulls
local PASS_MIN_PULLS = 10      -- only used once the line rests on this many pulls
local PASS_ROUNDS = 5          -- how often the fit is refined with them
local MIN_SPREAD, MAX_SPREAD = 2, 5  -- plausible spread of real pulls around the line, in yards
local EXPORT_PREFIX = "PR1:"

local model = { a = ns.DEFAULTS.baseRadius, b = ns.DEFAULTS.perLevel, n = 0, safe = 0, passes = 0, builtin = 0,
                buckets = {}, loot = 0, lootBonus = 0, stealth = 0, stealthShare = 1 }
ns.model = model

local playerWasInCombat = false
local playerWasStealthed = false
local stealthWasSure = false -- the game really told that you were stealthed
local lastPlayerAction = -math.huge
local lastNonPull = -math.huge
local pending -- a pull waiting for a sign that the mob is after you (CheckPendingPull)
local passedAt = {} -- [GUID] = when this mob's last walk-by was learned

---------------------------------------------------------------------------
-- Units and you
---------------------------------------------------------------------------

-- Mob level minus your level. Second value: false for "??" mobs (level guessed).
function ns.GetLevelDiff(unit)
  local playerLevel = Plain(UnitLevel("player"))
  local mobLevel = Plain(UnitLevel(unit))
  if not playerLevel or not mobLevel then
    return nil
  end
  if mobLevel <= 0 then
    -- "??" mob: at least 10 levels above you
    return 10, false
  end
  return mobLevel - playerLevel, true
end

-- Red NPCs that attack on their own: no players, no player pets, nothing dead.
-- If a value is secret, the mob counts as "not suitable".
function ns.IsHostileNPC(unit)
  if Flag(UnitCanAttack("player", unit)) ~= true then
    return false
  end
  if Flag(UnitIsPlayer(unit)) ~= false then
    return false
  end
  if Flag(UnitPlayerControlled(unit)) ~= false then
    return false
  end
  if Flag(UnitIsDeadOrGhost(unit)) ~= false then
    return false
  end
  local reaction = Plain(UnitReaction(unit, "player"))
  if not reaction or reaction > 2 then
    return false
  end
  return true
end

-- true while you are stealthed (rogue, druid, Shadowmeld, ...): mobs notice you much later
-- then, so nothing you see while stealthed says anything about the normal aggro radius.
function ns.IsPlayerStealthed()
  return ns.GetStealth() ~= false
end

-- true or false, or nil when the game hides it.
function ns.GetStealth()
  if not IsStealthed then
    return false
  end
  return Flag(IsStealthed())
end

-- On a flight path mobs never attack, so passing them says nothing.
local function OnTaxi()
  return UnitOnTaxi ~= nil and Flag(UnitOnTaxi("player")) ~= false
end

local function InGroup()
  return IsInGroup ~= nil and Flag(IsInGroup()) == true
end

-- Is the mob after you (not after your pet)?
-- How we know: "target" (it targets you), "threat" (you are on its threat list),
-- "pet" (it targets your pet), "hidden" (the game hides its target, as inside instances,
-- and you are not on its threat list) or "other" (someone else, or unknown).
local function PullTargetKind(unit)
  local target = unit .. "target"
  if Flag(UnitIsUnit(target, "pet")) == true then
    return "pet"
  end
  local targetsYou = Flag(UnitIsUnit(target, "player"))
  if targetsYou == true then
    return "target"
  end
  local threat = UnitThreatSituation("player", unit)
  if not issecretvalue(threat) and threat ~= nil then
    return "threat"
  end
  return targetsYou == nil and "hidden" or "other"
end

-- A mob that just appeared (fresh spawn) or just left a fight (reset) ignores you for a moment.
local function JustAwake(state, now)
  return now - (state.addedAt or now) < SPAWN_GRACE
    or (state.calmSince ~= nil and now - state.calmSince < SPAWN_GRACE)
end

---------------------------------------------------------------------------
-- Model
---------------------------------------------------------------------------

local function SampleDistance(sample)
  return sample.d or (sample.lo + sample.hi) / 2
end

-- Of a normally distributed value we only know that it is below z (in standard deviations):
-- how far below the middle is it on average?
local function MeanBelow(z)
  local density = math.exp(-z * z / 2) / math.sqrt(2 * math.pi)
  local share = 1 / (1 + math.exp(-1.5976 * z - 0.07056 * z * z * z)) -- of all values (close approximation)
  return density / share
end

-- Fits a line "radius = a + b * level difference" to pulls, built-in pulls, non-pulls and
-- walk-bys (weighted). The starting values count like a few extra pulls, so a handful of pulls
-- cannot throw everything off. Per exact level difference it also remembers the span the pulls
-- fell into, for level differences that behave differently.
function ns.FitModel()
  local db = ns.db
  local n, sx, sy, sxx, sxy = 0, 0, 0, 0, 0
  local buckets = {}

  local function Add(ld, d, weight)
    n = n + weight
    sx = sx + weight * ld
    sy = sy + weight * d
    sxx = sxx + weight * ld * ld
    sxy = sxy + weight * ld * d
  end

  local function AddPull(sample, weight)
    Add(sample.ld, SampleDistance(sample), weight)
    local bucket = buckets[sample.ld]
    if not bucket then
      bucket = { n = 0, sumLo = 0, sumHi = 0 }
      buckets[sample.ld] = bucket
    end
    bucket.n = bucket.n + weight
    bucket.sumLo = bucket.sumLo + weight * sample.lo
    bucket.sumHi = bucket.sumHi + weight * sample.hi
  end

  -- implausible entries already stored (from older versions) are skipped, not deleted
  local used = 0
  for _, sample in ipairs(db.samples) do
    if SampleDistance(sample) >= MIN_PULL_DISTANCE then
      AddPull(sample, 1)
      used = used + 1
    end
  end
  local builtin = ns.BUILTIN_SAMPLES or {}
  for _, sample in ipairs(builtin) do
    AddPull(sample, ns.BUILTIN_WEIGHT or 0.5)
  end
  local pullWeight = n

  local function Solve()
    local ka, kb = PRIOR_WEIGHT_BASE, PRIOR_WEIGHT_SLOPE
    local m11, m12, m22 = n + ka, sx, sxx + kb
    local r1 = sy + ka * db.baseRadius
    local r2 = sxy + kb * db.perLevel
    local det = m11 * m22 - m12 * m12
    model.a = (r1 * m22 - m12 * r2) / det
    model.b = (m11 * r2 - m12 * r1) / det
  end

  -- A non-pull only says "the radius is smaller than d". So it may only pull the line down:
  -- first fit the pulls, then add just the non-pulls the line breaks (prediction above d).
  Solve()
  local broken = false
  for _, sample in ipairs(db.safe) do
    if sample.d >= MIN_NONPULL_DISTANCE and model.a + model.b * sample.ld > sample.d then
      Add(sample.ld, sample.d, NONPULL_WEIGHT)
      broken = true
    end
  end
  if broken then
    Solve()
  end

  -- How far the pulls spread around the line (mobs differ, and so does what you see of them).
  local function Spread()
    local sum = 0
    local function Square(sample, weight)
      local off = SampleDistance(sample) - (model.a + model.b * sample.ld)
      sum = sum + weight * off * off
    end
    for _, sample in ipairs(db.samples) do
      if SampleDistance(sample) >= MIN_PULL_DISTANCE then
        Square(sample, 1)
      end
    end
    for _, sample in ipairs(builtin) do
      Square(sample, ns.BUILTIN_WEIGHT or 0.5)
    end
    return Clamp(math.sqrt(sum / pullWeight), MIN_SPREAD, MAX_SPREAD)
  end

  -- Walk-bys: pulls only show mobs that noticed you, so on their own they make the radius look
  -- too big. A mob you passed has its radius somewhere below that distance: it is added where
  -- the line so far expects it, then the line is fitted again, a few times.
  local passes = db.passes
  if #passes > 0 and pullWeight >= PASS_MIN_PULLS then
    local spread = Spread()
    local weight = math.min(PASS_WEIGHT, PASS_MAX_SHARE * pullWeight / #passes)
    local n0, sx0, sy0, sxx0, sxy0 = n, sx, sy, sxx, sxy
    for _ = 1, PASS_ROUNDS do
      local a, b = model.a, model.b
      n, sx, sy, sxx, sxy = n0, sx0, sy0, sxx0, sxy0
      for _, pass in ipairs(passes) do
        local expected = a + b * pass.ld
        local z = (pass.d - expected) / spread
        if z > -2 then
          Add(pass.ld, math.max(expected - spread * MeanBelow(z), MIN_PULL_DISTANCE), weight)
        end
      end
      Solve()
    end
  end

  model.n = used -- (what the status shows and what the outlier check counts)
  model.safe = #db.safe
  model.passes = #passes
  model.builtin = #builtin
  model.buckets = buckets
  ns.FitLootBonus()
  ns.FitStealth()
end

function ns.PredictRadius(levelDiff)
  local db = ns.db
  local radius = model.a + model.b * levelDiff
  -- If the line disagrees with the pulls at exactly this level difference,
  -- move it into their span (e.g. when higher mobs behave differently).
  local bucket = model.buckets[levelDiff]
  if bucket and bucket.n >= BUCKET_MIN_SAMPLES then
    radius = Clamp(radius, bucket.sumLo / bucket.n, bucket.sumHi / bucket.n)
  end
  return Clamp(radius, db.minRadius, db.maxRadius)
end

function ns.ForgetLearned()
  wipe(ns.db.samples)
  wipe(ns.db.safe)
  wipe(ns.db.passes)
  wipe(passedAt)
  wipe(ns.db.loot)
  wipe(ns.db.stealth)
  ns.FitModel()
end

local function Round(x)
  return math.floor(x * 10 + 0.5) / 10
end

local function Store(list, entry)
  list[#list + 1] = entry
  while #list > MAX_SAMPLES do
    table.remove(list, 1)
  end
end

---------------------------------------------------------------------------
-- Learning from pulls
---------------------------------------------------------------------------

-- Your own attacks and casts: nothing is learned shortly after. An attack also puts you on
-- the threat list, so a pull waiting for that sign can no longer be confirmed (opening and
-- gathering casts while you loot are expected and do not count).
function ns.OnPlayerAction()
  lastPlayerAction = GetTime()
  if pending and not ns.IsLooting(lastPlayerAction) then
    pending.acted = true
  end
end

-- Remembers whether you were in combat or stealthed at the end of this measurement.
function ns.RememberPlayerState()
  playerWasInCombat = Flag(UnitAffectingCombat("player"))
  playerWasStealthed = ns.IsPlayerStealthed()
  stealthWasSure = ns.GetStealth() == true
end

-- Logs a pull, then learns from it or tells (in the debug window) why not.
-- pull: the mob's state and what was measured just before (taken at the pull, so a waiting
-- pull is not changed by later measurements), when it happened and how it was recognized.
-- Pulls while you already fight (adds, chain pulls) and pulls of others in your group are not
-- logged: they say nothing about the radius but are most of all pulls (in a dungeon nearly
-- all), and would push the telling entries out of the log.
local function Finish(pull, now, reason, message)
  local ofOthers = reason and pull.inGroup and pull.how ~= "target" and pull.how ~= "threat" and pull.how ~= "pet"
  if reason ~= "combat" and not ofOthers then
    local result = pull.stealthed and "stealth" or pull.looting and "loot" or "learned"
    ns.LogPull(pull.entry, reason or result, {
      grp = pull.grp,
      how = pull.how,
      loot = pull.looting,
      late = pull.waited and now - pull.at or nil,
      fight = pull.fightAt and pull.fightAt - pull.at or nil,
    })
  end
  if reason then
    ns.DebugEvent(message)
    return
  end

  local ld, d = pull.ld, pull.d
  local sample = { ld = ld, d = Round(d), lo = Round(pull.lo), hi = Round(pull.hi) }
  if pull.stealthed then
    Store(ns.db.stealth, sample)
    ns.FitModel()
    ns.DebugEvent(string.format(L.DEBUG_LEARNED_STEALTH, ld, ns.Num(d), ns.StealthPercent()))
    if ns.db.learnMessages then
      ns.Print(string.format(L.LEARNED_STEALTH, ld, ns.Num(d), ns.StealthPercent(), model.stealth))
    end
    return
  end
  if pull.looting then
    Store(ns.db.loot, sample)
    ns.FitModel()
    ns.DebugEvent(string.format(L.DEBUG_LEARNED_LOOT, ld, ns.Num(d), ns.Num(model.lootBonus)))
    if ns.db.learnMessages then
      ns.Print(string.format(L.LEARNED_LOOT, ld, ns.Num(d), ns.Num(model.lootBonus), model.loot))
    end
    return
  end
  Store(ns.db.samples, sample)
  ns.FitModel()
  ns.DebugEvent(string.format(L.DEBUG_LEARNED_PULL, ld, ns.Num(d)))

  if ns.db.learnMessages then
    ns.Print(string.format(L.LEARNED_PULL, ld, ns.Num(d), ns.Num(ns.PredictRadius(0)), model.n))
  end
end

-- Checks whether a real proximity pull happened during this measurement and learns from it.
-- Only learns when
--   * you were not in combat before,
--   * you did not attack or cast in the last seconds,
--   * the mob was measured just before and is after you.
-- If several mobs enter combat at once, only the closest counts;
-- the others came along through group aggro.
-- A pull while you loot, open or gather is stored apart (looting pulls). You cannot move then,
-- so instead of "you closed in" it only needs a mob that was awake (not just spawned or reset).
-- A pull while you are stealthed is stored apart too (mobs notice you much later then).
-- If nothing yet shows that the mob is after you (inside instances its target is hidden), the
-- pull waits a moment for you to show up on its threat list (CheckPendingPull).
function ns.LearnFromPulls(pulls, now)
  if #pulls == 0 then
    return
  end

  -- the closest freshly measured mob is the one that pulled; any unmeasured one makes it unclear
  local best, unmeasured
  for _, state in ipairs(pulls) do
    if not state.estimate or now - state.time > MAX_MEASURE_AGE then
      unmeasured = true
    elseif not best or state.estimate < best.estimate then
      best = state
    end
  end
  local kind = PullTargetKind((best or pulls[1]).unit)
  local stealthed = playerWasStealthed
  local looting = not stealthed and ns.IsLooting(now) -- (picking pockets opens the loot window too)
  local inGroup = InGroup()

  local reason, message
  if playerWasInCombat ~= false then
    reason, message = "combat", L.DEBUG_IGNORED_COMBAT
  elseif stealthed and not stealthWasSure then
    reason, message = "unsure", L.DEBUG_IGNORED_STEALTH
  elseif not looting and now - lastPlayerAction < ACTION_GRACE then
    -- (opening and gathering are casts too; while looting that cast is expected)
    reason, message = "action", string.format(L.DEBUG_IGNORED_ACTION, now - lastPlayerAction)
  elseif unmeasured or not best then
    reason, message = "unmeasured", L.DEBUG_IGNORED_UNMEASURED
  elseif not best.hi then
    reason, message = "far", L.DEBUG_IGNORED_FAR
  elseif not best.exactLevel then
    reason, message = "level", L.DEBUG_IGNORED_LEVEL
  elseif looting and JustAwake(best, now) then
    reason, message = "spawn", L.DEBUG_IGNORED_SPAWN
  elseif not looting and (not best.approachedAt or now - best.approachedAt > APPROACH_WINDOW) then
    if inGroup and kind ~= "target" and kind ~= "threat" then
      reason, message = "target", L.DEBUG_IGNORED_TARGET -- someone in your group pulled it
    else
      -- nobody closed in: the mob just woke up (fresh spawn, reset), it did not notice you coming
      reason, message = "spawn", L.DEBUG_IGNORED_SPAWN
    end
  elseif (not stealthed and best.estimate < MIN_PULL_DISTANCE) or (best.speed and best.speed > MAX_PULL_MOB_SPEED) then
    reason, message = "odd", L.DEBUG_IGNORED_ODD
  elseif kind == "pet" then
    reason, message = "target", L.DEBUG_IGNORED_TARGET
  elseif stealthed then
    if best.estimate > ns.PredictRadius(best.levelDiff) + MAX_STEALTH_EXCESS then
      reason, message = "outlier", string.format(L.DEBUG_IGNORED_OUTLIER, ns.Num(best.estimate))
    end
  elseif model.n >= OUTLIER_MIN_SAMPLES and math.abs(best.estimate - ns.PredictRadius(best.levelDiff)) > MAX_OUTLIER then
    reason, message = "outlier", string.format(L.DEBUG_IGNORED_OUTLIER, ns.Num(best.estimate))
  end

  local pull = { state = best or pulls[1], at = now, grp = #pulls, how = kind, looting = looting or nil,
                 stealthed = stealthed and stealthWasSure or nil, inGroup = inGroup }
  pull.entry = ns.PullEntry(pull.state, now)
  if Flag(UnitAffectingCombat("player")) == true then
    pull.fightAt = now
  end
  if best then
    pull.ld, pull.d, pull.lo, pull.hi = best.levelDiff, best.estimate, best.lowest, best.highest
  end

  if not reason and kind ~= "target" and kind ~= "threat" then
    if pending then
      -- an older pull still waiting: two unclear pulls at once, neither counts
      Finish(pending, now, "target", L.DEBUG_IGNORED_TARGET)
    end
    pull.waited = true
    pending = pull
    return
  end
  Finish(pull, now, reason, message)
end

-- A pull waiting for a sign that the mob is after you: checked again every measurement.
-- Learned once you are on its threat list (or it targets you). Not learned when you attack or
-- cast first (that puts you on the list too), when it goes for your pet, when its nameplate
-- disappears, or when nothing shows up within CONFIRM_WINDOW seconds.
function ns.CheckPendingPull(now)
  local pull = pending
  if not pull then
    return
  end
  if not pull.fightAt and Flag(UnitAffectingCombat("player")) == true then
    pull.fightAt = now
  end

  local reason, message
  if pull.acted then
    reason, message = "acted", L.DEBUG_IGNORED_ACTED
  elseif pull.state.removed then
    reason, message = "target", L.DEBUG_IGNORED_TARGET
  else
    local kind = PullTargetKind(pull.state.unit)
    if kind == "target" or kind == "threat" then
      pull.how = kind
    elseif kind == "pet" then
      pull.how = kind
      reason, message = "target", L.DEBUG_IGNORED_TARGET
    elseif now - pull.at >= CONFIRM_WINDOW then
      reason, message = "target", L.DEBUG_IGNORED_TARGET
    else
      return
    end
  end
  pending = nil
  Finish(pull, now, reason, message)
end

---------------------------------------------------------------------------
-- Learning from non-pulls
---------------------------------------------------------------------------

-- Called for every measured, calm mob. If you stay well inside its expected radius for a
-- while and it does not attack, the radius must be smaller than your distance to it.
-- Recorded once per mob; mobs behind walls can fool this, so it counts half.
function ns.CheckNonPull(state, now, radius)
  -- a gap in measuring (you died, bars were off, ...) restarts the timer
  if state.lastNonPullCheck and now - state.lastNonPullCheck > NONPULL_MAX_GAP then
    state.insideSince = nil
  end
  state.lastNonPullCheck = now

  -- needs a real upper bound (not "beyond 40 yd"), an exact level and a calm, visible you
  -- that is not looting, and a mob that is awake: not just spawned or reset (those ignore you
  -- for a few seconds)
  if not state.hi or not state.highest or not state.exactLevel or state.nonPullRecorded
      or playerWasInCombat ~= false or playerWasStealthed or OnTaxi() or JustAwake(state, now)
      or ns.IsLooting(now) or state.highest < MIN_NONPULL_DISTANCE then
    state.insideSince = nil
    return
  end
  if state.highest > radius - NONPULL_MARGIN then
    state.insideSince = nil
    return
  end
  state.insideSince = state.insideSince or now
  if now - state.insideSince < NONPULL_DWELL or now - lastNonPull < NONPULL_COOLDOWN then
    return
  end
  lastNonPull = now
  state.nonPullRecorded = true
  ns.LogNonPull(state, now)
  Store(ns.db.safe, { ld = state.levelDiff, d = Round(state.highest) })
  ns.FitModel()
  ns.DebugEvent(string.format(L.DEBUG_LEARNED_NONPULL, state.levelDiff, ns.Num(state.highest),
    ns.Num(ns.PredictRadius(state.levelDiff))))
end

---------------------------------------------------------------------------
-- Learning from walk-bys
---------------------------------------------------------------------------

-- Called for every measured mob: remembers the closest you have been to it without being
-- noticed (state.passed). Mobs do not look all the time, so a distance only counts once you
-- kept it for a moment: it is the larger one of two time slices in a row.
function ns.CheckPass(state, now)
  local gap = state.passTime and now - state.passTime > NONPULL_MAX_GAP
  state.passTime = now
  -- needs a fine distance (no 5-yard steps), and you visible and calm like for a non-pull
  if gap or not state.particles or not state.hi or not state.exactLevel or playerWasInCombat ~= false
      or playerWasStealthed or OnTaxi() or JustAwake(state, now) or ns.IsLooting(now) then
    state.sliceStart, state.sliceBefore = nil, nil
    return
  end
  if not state.sliceStart then
    state.sliceStart, state.sliceMax = now, state.highest
    return
  end
  state.sliceMax = math.max(state.sliceMax, state.highest)
  if now - state.sliceStart < PASS_SLICE then
    return
  end
  if state.sliceBefore then
    local kept = math.max(state.sliceBefore, state.sliceMax)
    state.passed = math.min(state.passed or kept, kept)
  end
  state.sliceBefore, state.sliceStart, state.sliceMax = state.sliceMax, now, state.highest
end

-- The mob's nameplate is gone: learn from the walk-by, if there was a telling one. (A mob that
-- enters combat is no walk-by: Main.lua clears state.passed then.)
function ns.FinishPass(state, now)
  local d = state.passed
  if not d or state.nonPullRecorded or d < MIN_NONPULL_DISTANCE then
    return
  end
  local expected = ns.PredictRadius(state.levelDiff)
  if d > expected + PASS_ABOVE or d < expected - PASS_BELOW then
    return
  end
  if state.guid then
    if passedAt[state.guid] and now - passedAt[state.guid] < PASS_AGAIN then
      return
    end
    passedAt[state.guid] = now
  end
  Store(ns.db.passes, { ld = state.levelDiff, d = Round(d) })
  ns.FitModel()
end

---------------------------------------------------------------------------
-- Export and import (for sharing and for the built-in starting data)
---------------------------------------------------------------------------

-- One line: "PR1:" pulls "|" non-pulls; a pull is "ld,d,lo,hi", a non-pull "ld,d".
function ns.ExportString()
  local pulls, safes = {}, {}
  for _, s in ipairs(ns.db.samples) do
    pulls[#pulls + 1] = string.format("%d,%.1f,%.1f,%.1f", s.ld, SampleDistance(s), s.lo, s.hi)
  end
  for _, s in ipairs(ns.db.safe) do
    safes[#safes + 1] = string.format("%d,%.1f", s.ld, s.d)
  end
  return EXPORT_PREFIX .. table.concat(pulls, ";") .. "|" .. table.concat(safes, ";")
end

local function Sane(ld, ...)
  if not ld or ld < -60 or ld > 60 or ld ~= math.floor(ld) then
    return false
  end
  for i = 1, select("#", ...) do
    local v = select(i, ...)
    if not v or v < 0 or v > 100 then
      return false
    end
  end
  return true
end

-- Parses an export string. Returns pulls, non-pulls (lists), or nil if nothing usable.
function ns.ParseExport(text)
  text = (text or ""):gsub("%s+", "")
  if text:sub(1, #EXPORT_PREFIX) ~= EXPORT_PREFIX then
    return nil
  end
  local body = text:sub(#EXPORT_PREFIX + 1)
  local pullPart, safePart = body:match("^([^|]*)|?(.*)$")
  local pulls, safes = {}, {}
  -- numbers always have exactly one decimal in an export, so a cut-off entry ("15.") fails
  local NUM = "(%d+%.%d)"
  for entry in (pullPart or ""):gmatch("[^;]+") do
    local ld, d, lo, hi = entry:match("^(%-?%d+)," .. NUM .. "," .. NUM .. "," .. NUM .. "$")
    ld, d, lo, hi = tonumber(ld), tonumber(d), tonumber(lo), tonumber(hi)
    if Sane(ld, d, lo, hi) and lo <= d and d <= hi then
      pulls[#pulls + 1] = { ld = ld, d = d, lo = lo, hi = hi }
    end
  end
  for entry in (safePart or ""):gmatch("[^;]+") do
    local ld, d = entry:match("^(%-?%d+)," .. NUM .. "$")
    ld, d = tonumber(ld), tonumber(d)
    if Sane(ld, d) then
      safes[#safes + 1] = { ld = ld, d = d }
    end
  end
  if #pulls == 0 and #safes == 0 then
    return nil
  end
  return pulls, safes
end

local function PullKey(s)
  return string.format("%d,%.1f,%.1f,%.1f", s.ld, SampleDistance(s), s.lo, s.hi)
end

local function SafeKey(s)
  return string.format("%d,%.1f", s.ld, s.d)
end

-- Adds the entries you do not have yet. Equal entries can be real (with 5-yard steps several
-- pulls measure exactly the same), so they are counted: importing the same export twice
-- changes nothing, but an export with the same pull twice adds both. Returns how many were new.
local function Merge(list, entries, Key)
  local have = {}
  for _, s in ipairs(list) do
    local key = Key(s)
    have[key] = (have[key] or 0) + 1
  end
  local seen, added = {}, 0
  for _, s in ipairs(entries) do
    local key = Key(s)
    seen[key] = (seen[key] or 0) + 1
    if seen[key] > (have[key] or 0) then
      Store(list, s)
      added = added + 1
    end
  end
  return added
end

-- Adds the pulls and non-pulls from an export string, skipping ones you already have
-- (importing the same export twice changes nothing). Returns the new counts, or nil.
function ns.ImportString(text)
  local pulls, safes = ns.ParseExport(text)
  if not pulls then
    return nil
  end
  local newPulls = Merge(ns.db.samples, pulls, PullKey)
  local newSafes = Merge(ns.db.safe, safes, SafeKey)
  ns.FitModel()
  return newPulls, newSafes
end
