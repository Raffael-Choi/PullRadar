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

local MAX_SAMPLES = ns.MAX_SAMPLES
local PRIOR_WEIGHT_BASE = 2    -- the starting value counts like 2 pulls
local PRIOR_WEIGHT_SLOPE = 20  -- the starting slope counts like 2 pulls about 3 levels apart
local ACTION_GRACE = 2         -- nothing is learned for this many seconds after you attack or cast
local MAX_MEASURE_AGE = 0.35   -- the last measurement before a pull may be at most this old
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
-- is after you waits this long for you to start tanking it. A starting value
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

local model = { a = ns.DEFAULTS.baseRadius, b = ns.DEFAULTS.perLevel, n = 0, safe = 0, passes = 0, builtin = 0,
                classes = {}, spread = 3, loot = 0, lootBonus = 0, stealth = 0, stealthShare = 1, linkRadius = 10 }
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

-- Live attackable NPCs, including a companion that is passive on its own.
-- If a value is secret, the mob counts as "not suitable".
function ns.IsAttackableNPC(unit)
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
  return true
end

-- Only red NPCs get a proximity bar and teach the aggro radius.
function ns.IsHostileNPC(unit)
  if not ns.IsAttackableNPC(unit) then return false end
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

function ns.InGroup()
  return IsInGroup ~= nil and Flag(IsInGroup()) == true
end

-- Is the mob after you (not after your pet)?
-- How we know: "target" (it targets you), "threat" (you are tanking it),
-- "pet" (it targets your pet), "hidden" (the game hides its target, as inside instances,
-- and tanking is not confirmed) or "other" (someone else, or unknown).
function ns.PullTargetKind(unit)
  local target = unit .. "target"
  if Flag(UnitIsUnit(target, "pet")) == true then
    return "pet"
  end
  local targetsYou = Flag(UnitIsUnit(target, "player"))
  if targetsYou == true then
    return "target"
  end
  local threat = UnitThreatSituation("player", unit)
  if not issecretvalue(threat) and type(threat) == "number" and threat >= 2 then
    return "threat"
  end
  return targetsYou == nil and "hidden" or "other"
end

-- A mob that just left a fight (reset, evade) ignores you for a moment ...
local function JustReset(state, now)
  return state.calmSince ~= nil and now - state.calmSince < SPAWN_GRACE
end
ns.JustReset = JustReset

-- ... and so does one that just appeared (fresh spawn).
local function JustAwake(state, now)
  return now - (state.addedAt or now) < SPAWN_GRACE or JustReset(state, now)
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

-- Fit a non-decreasing line. Reweight residuals on each pass (Huber), and
-- limit leverage from extreme levels, where the minimum radius dominates.
-- Numerical bounds and shrinkage below are model settings, not game rules.
local function Signature(s)
  return string.format("%d,%.1f,%.1f,%.1f", s.ld, SampleDistance(s), s.lo, s.hi)
end

local function Special(cls)
  return cls and cls ~= "normal" and cls ~= "trivial" and cls ~= "minus"
end

function ns.FitModel()
  local data, db = ns.data, ns.db
  local records, own, used, builtin = {}, {}, 0, 0
  local function Include(s, weight)
    if s.excluded or SampleDistance(s) < MIN_PULL_DISTANCE then return end
    if math.abs(s.ld) > 10 then weight = weight * (10 / math.abs(s.ld)) ^ 2 end
    if s.legacy then weight = weight * 0.25 end
    if Special(s.cls) then weight = weight * 0.25 end
    records[#records + 1] = { s = s, w = weight }
  end

  for _, s in ipairs(data.samples) do
    local k = Signature(s)
    own[k] = (own[k] or 0) + 1
    if not s.excluded and SampleDistance(s) >= MIN_PULL_DISTANCE then used = used + 1 end
    Include(s, 1)
  end
  -- Same PR1 measurement, including its whole interval, consumes one copy.
  -- World defaults are not observations of instance pulls.
  if data == db then
    local weight = (ns.BUILTIN_WEIGHT or 0.5) / (1 + used / 34)
    for _, s in ipairs(ns.BUILTIN_SAMPLES or {}) do
      local k = Signature(s)
      if (own[k] or 0) > 0 then
        own[k] = own[k] - 1
      else
        Include(s, weight)
        builtin = builtin + 1
      end
    end
  end

  local a, b = db.baseRadius, db.perLevel
  local spread = 3
  for round = 1, PASS_ROUNDS do
    local n, sx, sy, sxx, sxy = 0, 0, 0, 0, 0
    local function Add(x, y, w)
      n, sx, sy = n + w, sx + w*x, sy + w*y
      sxx, sxy = sxx + w*x*x, sxy + w*x*y
    end
    local errors = {}
    for _, row in ipairs(records) do
      local s = row.s
      local d, expected = SampleDistance(s), a + b * s.ld
      local residual = math.abs(d - Clamp(expected, db.minRadius, db.maxRadius))
      if not Special(s.cls) then errors[#errors + 1] = residual end
      -- A grey mob on the floor cannot tell how steep the middle of the line is.
      if expected > db.minRadius or d > db.minRadius + MIN_SPREAD then
        local w = row.w * math.min(1, 1.5 * spread / math.max(0.01, residual))
        Add(s.ld, d, w)
      end
    end
    if #errors >= OUTLIER_MIN_SAMPLES then
      table.sort(errors)
      spread = Clamp(1.4826 * errors[math.ceil(#errors / 2)], MIN_SPREAD, MAX_SPREAD)
    end
    local pullWeight = n
    if round > 1 then
      for _, s in ipairs(data.safe) do
        if s.d >= MIN_NONPULL_DISTANCE and a + b * s.ld > s.d then
          Add(s.ld, s.d, NONPULL_WEIGHT)
        end
      end
      if #data.passes > 0 and pullWeight >= PASS_MIN_PULLS then
        local w = math.min(PASS_WEIGHT, PASS_MAX_SHARE * pullWeight / #data.passes)
        for _, s in ipairs(data.passes) do
          local expected = a + b * s.ld
          local z = (s.d - expected) / spread
          if z > -2 then Add(s.ld, math.max(expected - spread * MeanBelow(z), MIN_PULL_DISTANCE), w) end
        end
      end
    end
    local m11, m22 = n + PRIOR_WEIGHT_BASE, sxx + PRIOR_WEIGHT_SLOPE
    local r1, r2 = sy + PRIOR_WEIGHT_BASE * db.baseRadius, sxy + PRIOR_WEIGHT_SLOPE * db.perLevel
    b = Clamp((m11 * r2 - sx * r1) / (m11*m22 - sx*sx), 0, 2)
    a = (r1 - sx*b) / m11
  end
  model.a, model.b, model.spread = a, b, spread
  model.n, model.builtin = used, builtin
  model.safe, model.passes = #data.safe, #data.passes
  -- One shrunken residual per classification, never a jump at one level.
  model.classes = {}
  for _, row in ipairs(records) do
    local s = row.s
    if Special(s.cls) then
      local c = model.classes[s.cls] or { n = 0, sum = 0 }
      local w = s.legacy and 0.25 or 1
      c.n = c.n + w
      c.sum = c.sum + w * Clamp(SampleDistance(s) - a - b*s.ld, -2*spread, 2*spread)
      model.classes[s.cls] = c
    end
  end
  ns.FitLootBonus()
  ns.FitStealth()
end

function ns.PredictRadius(levelDiff, cls)
  local c = model.classes[cls]
  local correction = c and c.sum / (c.n + 4) or 0
  return Clamp(model.a + model.b * levelDiff + correction, ns.db.minRadius, ns.db.maxRadius)
end

function ns.CancelLearning()
  pending, playerWasInCombat, lastNonPull = nil, false, -math.huge
  ns.CancelLinks()
  ns.CancelDungeonPacks()
  ns.ClearMeasurements()
end

function ns.ForgetLearned()
  ns.CancelLearning()
  for _, profile in ipairs({ns.db, ns.db.dungeon}) do
    for _, key in ipairs(ns.LISTS) do wipe(profile[key]) end
  end
  wipe(passedAt)
  wipe(ns.db.links)
  ns.CancelDungeonPacks(true)
  for _, entry in ipairs(ns.db.log) do entry.forgotten = true end
  ns.FitLinks()
  ns.FitModel()
end

local function Round(x)
  return math.floor(x * 10 + 0.5) / 10
end

local function Store(list, entry)
  list[#list + 1] = entry
  while #list > MAX_SAMPLES do
    ns.TrimSample(list)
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

-- Were you in combat at the last measurement? (Also true when the game hides it.)
function ns.WasInCombat()
  return playerWasInCombat ~= false
end

-- Logs a pull, then learns from it or tells (in the debug window) why not.
-- pull: the mob's state and what was measured just before (taken at the pull, so a waiting
-- pull is not changed by later measurements), when it happened and how it was recognized.
-- Skip individual adds and other players' single pulls. Keep simultaneous
-- groups for checking the displayed count, even when learning is blocked.
local function Finish(pull, now, reason, message)
  local ofOthers = reason and pull.inGroup and pull.how ~= "target" and pull.how ~= "threat" and pull.how ~= "pet"
  if pull.grp > 1 or (reason ~= "combat" and not ofOthers) then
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
  local sample = { cls = pull.entry.cls, ld = ld, d = Round(d), lo = Round(pull.lo), hi = Round(pull.hi) }
  if pull.stealthed then
    Store(ns.data.stealth, sample)
    ns.FitModel()
    ns.DebugEvent(string.format(L.DEBUG_LEARNED_STEALTH, ld, ns.Num(d), ns.StealthPercent()))
    if ns.db.learnMessages then
      ns.Print(string.format(L.LEARNED_STEALTH, ld, ns.Num(d), ns.StealthPercent(), model.stealth))
    end
    return
  end
  if pull.looting then
    Store(ns.data.loot, sample)
    ns.FitModel()
    ns.DebugEvent(string.format(L.DEBUG_LEARNED_LOOT, ld, ns.Num(d), ns.Num(model.lootBonus)))
    if ns.db.learnMessages then
      ns.Print(string.format(L.LEARNED_LOOT, ld, ns.Num(d), ns.Num(model.lootBonus), model.loot))
    end
    return
  end
  Store(ns.data.samples, sample)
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
-- Simultaneous pulls stay in the journal and can still teach Links.lua.
-- A pull while you loot, open or gather is stored apart (looting pulls). You cannot move then,
-- so instead of "you closed in" it only needs a mob that was awake (not just spawned or reset).
-- A pull while you are stealthed is stored apart too (mobs notice you much later then).
-- If nothing yet shows that the mob is after you (inside instances its target is hidden), the
-- pull waits a moment for you to start tanking it (CheckPendingPull).
function ns.LearnFromPulls(pulls, now, watch, states)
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
  local kind = ns.PullTargetKind((best or pulls[1]).unit)
  local stealthed = playerWasStealthed
  local looting = not stealthed and ns.IsLooting(now) -- (picking pockets opens the loot window too)
  local inGroup = ns.InGroup()

  local reason, message
  if playerWasInCombat ~= false then
    reason, message = "combat", L.DEBUG_IGNORED_COMBAT
  elseif #pulls > 1 then
    reason, message = "multiple", L.DEBUG_MULTIPLE
  elseif stealthed and not stealthWasSure then
    reason, message = "unsure", L.DEBUG_IGNORED_STEALTH
  elseif not looting and now - lastPlayerAction < ACTION_GRACE then
    -- (opening and gathering are casts too; while looting that cast is expected)
    reason, message = "action", string.format(L.DEBUG_IGNORED_ACTION, now - lastPlayerAction)
  elseif unmeasured or not best then
    reason, message = "unmeasured", L.DEBUG_IGNORED_UNMEASURED
  elseif not best.hi or best.hi - best.lo > 5 then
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
  elseif kind == "pet" or (inGroup and kind ~= "target") then
    reason, message = "target", L.DEBUG_IGNORED_TARGET
  elseif stealthed then
    if best.estimate > ns.PredictRadius(best.levelDiff) + MAX_STEALTH_EXCESS then
      reason, message = "outlier", string.format(L.DEBUG_IGNORED_OUTLIER, ns.Num(best.estimate))
    end
  elseif model.n >= OUTLIER_MIN_SAMPLES then
    local delta = best.estimate - ns.PredictRadius(best.levelDiff, best.cls)
    local limit = 3 * model.spread + (best.highest - best.lowest) / 2
    -- A tight normal fit can reject the very excess the loot model needs to learn.
    -- Extend only the upper bound for a stationary, directly targeted player.
    if looting and delta > 0 and kind == "target" and best.playerSpeed == 0
        and now - lastPlayerAction >= ACTION_GRACE then
      limit = math.max(limit, ns.MAX_LOOT_BONUS)
    end
    if math.abs(delta) > limit then
      reason, message = "outlier", string.format(L.DEBUG_IGNORED_OUTLIER, ns.Num(best.estimate))
    end
  end

  local pull = { state = best or pulls[1], at = now, grp = #pulls, how = kind, looting = looting or nil,
                 stealthed = stealthed and stealthWasSure or nil, inGroup = inGroup }
  pull.entry = ns.PullEntry(pull.state, now, pulls)
  -- Only combine immediately classified dungeon events. A distance
  -- sample or a pending solo pull must keep its own result.
  if watch and reason and ns.JoinDungeonLog(watch, pull.entry, pulls, states, now) then
    ns.DebugEvent(message)
    return
  end
  if reason == "multiple" and not inGroup and not stealthed and not looting
      and now - lastPlayerAction >= ACTION_GRACE then
    ns.RecordCamp(pull.entry, pulls, now)
  end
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
-- Learned once you are tanking it (or it targets you). Not learned when you attack or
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
  elseif pull.state.removed or now - pull.at >= CONFIRM_WINDOW or ns.InGroup() then
    reason, message = "target", L.DEBUG_IGNORED_TARGET
  else
    local kind = ns.PullTargetKind(pull.state.unit)
    if kind == "target" or kind == "threat" then
      pull.how = kind
    elseif kind == "pet" then
      pull.how = kind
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
  -- Walking near a stationary mob is a pass, not a second, stronger
  -- stationary non-pull. Compare positions too if speed is unavailable.
  local moved = state.lastX and state.standX and
    (state.lastX - state.standX)^2 + (state.lastY - state.standY)^2 > 1
  if moved or (state.playerSpeed and state.playerSpeed > 0) then
    state.insideSince, state.standX, state.standY = nil, nil, nil
    return
  end
  if not state.standX then state.standX, state.standY = state.lastX, state.lastY end

  -- needs a real upper bound (not "beyond 40 yd"), an exact level and a calm, visible you
  -- that is not looting, and a mob that is awake: not just spawned or reset (those ignore you
  -- for a few seconds)
  if not state.hi or state.hi - state.lo > 5 or Special(state.cls) or not state.highest or not state.exactLevel or state.nonPullRecorded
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
  Store(ns.data.safe, { ld = state.levelDiff, d = Round(state.highest) })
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
  if gap or not state.particles or not state.hi or state.hi - state.lo > 5 or Special(state.cls) or not state.exactLevel or playerWasInCombat ~= false
      or playerWasStealthed or OnTaxi() or JustAwake(state, now) or ns.IsLooting(now) then
    state.sliceStart, state.sliceBefore = nil, nil
    return
  end
  -- Take the larger of two adjacent minima, allowing for uncertainty.
  -- A single distant particle shouldn't define the entire passage.
  local bound = state.estimate + (state.highest - state.estimate) * 0.25
  if not state.sliceStart then
    state.sliceStart, state.sliceMin = now, bound
    return
  end
  state.sliceMin = math.min(state.sliceMin, bound)
  if now - state.sliceStart < PASS_SLICE then return end
  if state.sliceBefore then
    local kept = math.max(state.sliceBefore, state.sliceMin)
    state.passed = math.min(state.passed or kept, kept)
  end
  state.sliceBefore, state.sliceStart, state.sliceMin = state.sliceMin, now, bound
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
  Store(ns.data.passes, { ld = state.levelDiff, d = Round(d) })
  ns.FitModel()
end
