-- Pull log: a quiet record of every pull PullRadar saw (learned or ignored, and why; pulls
-- while you already fight or by others in your group are left out) and every non-pull, with
-- the context needed to understand odd values later: zone, mob, movement, how the pull was
-- recognized.
-- Stored in PullRadarDB.log (newest last, at most MAX_LOG entries).
-- Nothing is shown in game; it is read from the SavedVariables file for analysis.

local _, ns = ...
local Plain = ns.Plain

local MAX_LOG = 300

local function Round(x)
  if type(x) ~= "number" then
    return nil
  end
  return math.floor(x * 10 + 0.5) / 10
end

-- Calls a game function and returns its first result, or nil if it fails or is secret.
local function Safe(fn, ...)
  if not fn then
    return nil
  end
  local ok, value = pcall(fn, ...)
  if not ok then
    return nil
  end
  return Plain(value)
end

function ns.LogEntry(entry)
  local log = ns.db.log
  log[#log + 1] = entry
  while #log > MAX_LOG do
    table.remove(log, 1)
  end
end

-- One entry for a mob state; result is "learned", "nonpull" or the reason a pull was ignored.
local function Entry(state, now, result)
  local unit = state.unit
  return {
    t = Safe(time),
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

-- The context of a pull, taken the moment the mob entered combat (it is logged later, once
-- it is clear whether it counts).
function ns.PullEntry(state, now)
  return Entry(state, now)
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
