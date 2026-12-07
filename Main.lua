-- Events and the update loop: measures every enemy nameplate ten times a second,
-- learns from pulls and non-pulls, warns, and animates the bars every frame.

local addonName, ns = ...
local issecretvalue, Flag = ns.issecretvalue, ns.Flag

local MEASURE_INTERVAL = 0.1  -- seconds between two distance measurements
local APPROACH_STEP = 0.2     -- yards closer than the last measurement that count as closing in

local bars = {}       -- [unit token, e.g. "nameplate3"] = bar
local unitState = {}  -- [unit token] = last measurement, candidates and combat state of the mob
local pulls = {}      -- mobs that entered combat during this measurement
local positionKey     -- changes when you change zone or instance
local measureElapsed = 0

-- Your target or the mob under the mouse (for "only target and mouseover").
local function IsFocus(unit)
  return Flag(UnitIsUnit(unit, "target")) == true or Flag(UnitIsUnit(unit, "mouseover")) == true
end

local function UpdateAll()
  local db = ns.db
  local now = GetTime()
  wipe(pulls)
  local playerDead = Flag(UnitIsDeadOrGhost("player")) ~= false

  local px, py, key = ns.GetPlayerPosition()
  ns.finePositionActive = px ~= nil
  if key ~= positionKey then
    -- new zone or instance: old candidate positions mean nothing here
    positionKey = key
    for _, state in pairs(unitState) do
      state.particles = nil
    end
  end

  local debugTarget
  local looting = ns.IsLooting(now)
  for unit, overlay in pairs(bars) do
    local state = unitState[unit]
    local hostile = ns.IsHostileNPC(unit)
    local inCombat = Flag(UnitAffectingCombat(unit))
    if hostile and state.inCombat == false and inCombat == true then
      pulls[#pulls + 1] = state
    end
    if state.inCombat == true and inCombat == false then
      state.calmSince = now -- a mob that just left combat (reset, evade) ignores you for a moment
    end
    state.inCombat = inCombat

    local levelDiff, exactLevel
    if db.enabled and hostile and inCombat == false and not playerDead then
      levelDiff, exactLevel = ns.GetLevelDiff(unit)
    end

    if levelDiff then
      local estimate, lowest, highest = ns.MeasureMob(unit, state, px, py, now)
      if estimate and state.estimate and estimate < state.estimate - APPROACH_STEP then
        state.approachedAt = now -- you and the mob got closer (a real pull happens while closing in)
      end
      state.estimate, state.lowest, state.highest = estimate, lowest, highest
      state.levelDiff, state.exactLevel, state.time = levelDiff, exactLevel, now
      if estimate then
        local radius = ns.PredictRadius(levelDiff)
        -- while you loot, open or gather, mobs notice you from a bit further (learned)
        local shownRadius = looting and math.min(radius + ns.model.lootBonus, db.maxRadius) or radius
        local fill = ns.GetFill(estimate, shownRadius)

        -- warning: once when the bar becomes full (any mob, even if its bar is hidden)
        if fill >= 1 and not state.full then
          ns.Warn()
        end
        state.full = fill >= 1

        if not db.focusOnly or IsFocus(unit) then
          ns.SetBarTarget(overlay, fill)
        else
          ns.HideBar(overlay)
        end

        ns.CheckNonPull(state, now, radius)
        if db.debug and Flag(UnitIsUnit(unit, "target")) == true then
          debugTarget = { state = state, radius = shownRadius, fill = fill }
        end
      else
        ns.HideBar(overlay)
      end
    else
      -- the last measurement stays: LearnFromPulls still needs it
      ns.HideBar(overlay)
    end
  end

  ns.CheckPendingPull(now)
  ns.LearnFromPulls(pulls, now)
  ns.RememberPlayerState()

  if db.debug then
    ns.UpdateDebug(debugTarget, {
      inCombat = Flag(UnitAffectingCombat("player")) ~= false,
      stealthed = ns.IsPlayerStealthed(),
      looting = looting,
      position = px ~= nil,
    })
  end
end

local function AddUnit(unit)
  if not ns.db or not unit or issecretvalue(unit) then
    return
  end
  local plate = C_NamePlate.GetNamePlateForUnit(unit)
  if not plate then
    return
  end
  bars[unit] = ns.GetOverlay(plate)
  -- addedAt: when the mob appeared (a fresh spawn ignores you for a few seconds)
  unitState[unit] = { unit = unit, inCombat = Flag(UnitAffectingCombat(unit)), addedAt = GetTime() }
end

local function RemoveUnit(unit)
  if not unit or issecretvalue(unit) then
    return
  end
  local overlay = bars[unit]
  if overlay then
    overlay:Hide()
  end
  if unitState[unit] then
    unitState[unit].removed = true -- a pull still waiting for confirmation cannot be checked anymore
  end
  bars[unit] = nil
  unitState[unit] = nil
end

local PLAYER_ACTION_EVENTS = {
  PLAYER_ENTER_COMBAT = true,
  START_AUTOREPEAT_SPELL = true,
  UNIT_SPELLCAST_START = true,
  UNIT_SPELLCAST_CHANNEL_START = true,
  UNIT_SPELLCAST_SUCCEEDED = true,
}

-- looting, opening and gathering (Loot.lua)
local LOOT_EVENTS = {
  LOOT_READY = true,
  LOOT_OPENED = true,
  LOOT_CLOSED = true,
  UNIT_SPELLCAST_SENT = true,
  UNIT_SPELLCAST_STOP = true,
  UNIT_SPELLCAST_INTERRUPTED = true,
  UNIT_SPELLCAST_FAILED = true,
  UNIT_SPELLCAST_FAILED_QUIET = true,
  UNIT_SPELLCAST_CHANNEL_STOP = true,
}

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("NAME_PLATE_UNIT_ADDED")
frame:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
frame:RegisterEvent("CHAT_MSG_ADDON")          -- version check (Version.lua)
frame:RegisterEvent("GROUP_ROSTER_UPDATE")
frame:RegisterEvent("PLAYER_ENTERING_WORLD")
frame:RegisterEvent("PLAYER_ENTER_COMBAT")
frame:RegisterEvent("START_AUTOREPEAT_SPELL")
frame:RegisterUnitEvent("UNIT_SPELLCAST_START", "player")
frame:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_START", "player")
frame:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
for event in pairs(LOOT_EVENTS) do
  if event:find("^UNIT_") then
    frame:RegisterUnitEvent(event, "player")
  else
    frame:RegisterEvent(event)
  end
end

frame:SetScript("OnEvent", function(self, event, arg1, ...)
  if PLAYER_ACTION_EVENTS[event] then
    ns.OnPlayerAction()
  elseif LOOT_EVENTS[event] then
    ns.OnLootEvent(event, arg1, ...)
  elseif event == "ADDON_LOADED" then
    if arg1 == addonName then
      ns.LoadSettings()
      ns.FitModel()
      ns.CreateOptions()
      ns.CreateMinimapButton()
      ns.InitVersionCheck()
      if ns.db.debug then
        ns.SetDebugShown(true)
      end
      self:UnregisterEvent("ADDON_LOADED")
    end
  elseif event == "PLAYER_LOGIN" then
    ns.RequestRangeItems()
    ns.RebuildRangeCheckers()
    -- nameplates that were already there before loading (e.g. after /reload)
    for _, plate in ipairs(C_NamePlate.GetNamePlates() or {}) do
      AddUnit(plate.namePlateUnitToken)
    end
  elseif event == "NAME_PLATE_UNIT_ADDED" then
    AddUnit(arg1)
  elseif event == "NAME_PLATE_UNIT_REMOVED" then
    RemoveUnit(arg1)
  elseif event == "CHAT_MSG_ADDON" then
    ns.OnAddonMessage(arg1, ...)
  elseif event == "GROUP_ROSTER_UPDATE" or event == "PLAYER_ENTERING_WORLD" then
    ns.AnnounceVersion()
  end
end)

frame:SetScript("OnUpdate", function(_, elapsed)
  if not ns.db then
    return
  end
  ns.PollRangeItems(elapsed)
  measureElapsed = measureElapsed + elapsed
  if measureElapsed >= MEASURE_INTERVAL then
    measureElapsed = 0
    UpdateAll()
  end
  ns.Animate(elapsed, bars)
end)
