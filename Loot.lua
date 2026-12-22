-- Looting, opening and gathering.
-- Players report that mobs notice you from further away while you loot a corpse, open a
-- chest or gather a node (forum posts; there is no official number). PullRadar does not guess
-- how much: pulls that happen while you do this are kept apart from normal pulls, and the
-- extra distance they needed is learned from them. While you loot, the bars add that extra.

local _, ns = ...
local Plain, Flag, Clamp = ns.Plain, ns.Flag, ns.Clamp

local LOOT_GRACE = 2          -- seconds after looting that still count (mobs react a moment later)
local MAX_INTERACT_CAST = 15  -- an opening or gathering cast older than this is over (missed its end)
local LOOT_MIN_SAMPLES = 4    -- the extra distance is only used from this many looting pulls on
local LOOT_QUANTILE = 0.75    -- it covers this share of the looting pulls (robust against one odd pull)
local MAX_LOOT_BONUS = 10     -- safety cap, so a few odd pulls cannot blow up every bar

-- Units whose name a cast can carry; a living one there means an ordinary spell, not an object.
local NAMED_UNITS = { "target", "mouseover", "focus", "softenemy", "softfriend", "softinteract" }

local lootOpen = false          -- the loot window is open (corpse, chest, node; also auto loot)
local interactCast              -- cast GUID of a running opening or gathering cast
local interactCastAt = -math.huge
local interactEndedAt, endedCast = -math.huge, nil

-- Is this cast aimed at an object (chest, node, corpse) rather than at a living unit?
-- UNIT_SPELLCAST_SENT names the target; objects are not units, so no living unit has that name.
local function IsObjectTarget(target)
  target = Plain(target)
  if type(target) ~= "string" or target == "" or target == Plain(UnitName("player")) then
    return false
  end
  for _, unit in ipairs(NAMED_UNITS) do
    if Flag(UnitExists(unit)) == true and Plain(UnitName(unit)) == target
        and Flag(UnitIsDeadOrGhost(unit)) == false then
      return false
    end
  end
  -- group members can be named directly
  return Flag(UnitExists(target)) ~= true
end

-- LOOT_READY, LOOT_OPENED, LOOT_CLOSED and the player's UNIT_SPELLCAST_SENT / _STOP /
-- _INTERRUPTED / _FAILED / _FAILED_QUIET / _CHANNEL_STOP.
function ns.OnLootEvent(event, ...)
  local now = GetTime()
  if event == "LOOT_READY" or event == "LOOT_OPENED" then
    lootOpen = true
  elseif event == "LOOT_CLOSED" then
    if lootOpen then
      interactEndedAt, endedCast = now, nil
    end
    lootOpen = false
  elseif event == "UNIT_SPELLCAST_SENT" then
    local _, target, castGUID = ...
    if IsObjectTarget(target) then
      interactCast, interactCastAt = Plain(castGUID) or true, now
    end
  elseif event == "UNIT_SPELLCAST_FAILED" or event == "UNIT_SPELLCAST_FAILED_QUIET"
      or event == "UNIT_SPELLCAST_INTERRUPTED" then
    local _, guid = ...
    guid = Plain(guid)
    if interactCast and (interactCast == true or not guid or guid == interactCast) then
      interactCast = nil
    end
    if endedCast and (endedCast == true or not guid or guid == endedCast) then
      interactEndedAt, endedCast = -math.huge, nil
    end
  elseif interactCast then
    -- a cast ended; only the opening or gathering cast itself ends the interaction
    -- (trying another spell meanwhile fails with a different GUID)
    local _, castGUID = ...
    castGUID = Plain(castGUID)
    if interactCast == true or castGUID == nil or castGUID == interactCast then
      endedCast, interactCast = interactCast, nil
      interactEndedAt = now
    end
  end
end

-- true while you loot, open or gather, and for a moment after.
function ns.IsLooting(now)
  if lootOpen then
    return true
  end
  if interactCast then
    if now - interactCastAt < MAX_INTERACT_CAST then
      return true
    end
    interactCast = nil
  end
  return now - interactEndedAt < LOOT_GRACE
end

-- Extra yards while looting: of the looting pulls, how far beyond the normal radius they were
-- (the distance 3 of 4 of them needed). A looting pull only shows that the radius reached at
-- least that far (you cannot move while looting), so they are not averaged.
function ns.FitLootBonus()
  local model = ns.model
  local loot = ns.data.loot
  model.loot = #loot
  if #loot < LOOT_MIN_SAMPLES then
    model.lootBonus = 0
    return
  end
  local excess = {}
  for i, sample in ipairs(loot) do
    excess[i] = math.max(0, sample.d - ns.PredictRadius(sample.ld, sample.cls))
  end
  table.sort(excess)
  model.lootBonus = Clamp(excess[math.ceil(#excess * LOOT_QUANTILE)], 0, MAX_LOOT_BONUS)
end

ns.LOOT_MIN_SAMPLES = LOOT_MIN_SAMPLES
ns.MAX_LOOT_BONUS = MAX_LOOT_BONUS
