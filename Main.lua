-- Events and the update loop: measures every enemy nameplate ten times a second,
-- learns from pulls, non-pulls and walk-bys, warns, and animates the bars every frame.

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

function ns.ClearMeasurements()
  ns.ClearApproach()
  for unit, state in pairs(unitState) do
    state.removed = true
    unitState[unit] = {
      unit = unit, guid = state.guid, inCombat = state.inCombat, addedAt = GetTime(),
    }
    ns.HideBar(bars[unit])
    ns.SetBarFriends(bars[unit], 0)
  end
end

local function UpdateAll()
  local db = ns.db
  local profile = ns.InDungeon() and db.dungeon or db
  if profile ~= ns.data then
    ns.CancelLearning()
    ns.data = profile
    ns.FitModel()
  end
  local now = GetTime()
  wipe(pulls)
  local playerDead = Flag(UnitIsDeadOrGhost("player")) ~= false

  -- Dungeon tracking only needs range checks. A usable UI map ID does
  -- not imply that the coordinate APIs are available on that map.
  local px, py, key
  if profile~=db.dungeon then px,py,key=ns.GetPlayerPosition() end
  ns.finePositionActive = px ~= nil
  if key ~= positionKey then
    -- new zone or instance: old candidate positions mean nothing here
    positionKey = key
    for _, state in pairs(unitState) do
      state.particles = nil
      state.trail, state.sighting = nil, nil
    end
  end

  local debugTarget, danger
  local playerSpeed = ns.GetMobSpeed("player")
  local stealthed = ns.GetStealth() == true
  local looting = ns.IsLooting(now)
  for unit, overlay in pairs(bars) do
    local state = unitState[unit]
    state.fill = nil
    local hostile = ns.IsHostileNPC(unit)
    local inCombat = Flag(UnitAffectingCombat(unit))
    if hostile and state.inCombat == false and inCombat == true then
      pulls[#pulls + 1] = state
    end
    if state.inCombat == true and inCombat == false then
      state.calmSince = now -- a mob that just left combat (reset, evade) ignores you for a moment
    end
    if inCombat ~= false then
      state.passed = nil    -- no walk-by: it noticed someone
    end
    state.inCombat = inCombat

    local levelDiff, exactLevel
    state.active = db.enabled and hostile and inCombat == false and not playerDead
    if state.active then
      levelDiff, exactLevel = ns.GetLevelDiff(unit)
    end

    if levelDiff then
      state.cls = ns.Plain(UnitClassification(unit))
      local estimate, lowest, highest = ns.MeasureMob(unit, state, px, py, now, playerSpeed)
      if estimate and state.estimate and estimate < state.estimate - APPROACH_STEP then
        state.approachedAt = now -- you and the mob got closer (a real pull happens while closing in)
      end
      state.estimate, state.lowest, state.highest = estimate, lowest, highest
      state.levelDiff, state.exactLevel, state.time = levelDiff, exactLevel, now
      if estimate then
        local radius = ns.PredictRadius(levelDiff, state.cls)
        local shownRadius = ns.GetShownRadius(radius, looting, stealthed)
        -- An open-ended or incomplete bracket is not a distance. Never
        -- use its lower endpoint to fire a warning or label the HUD.
        local bounded = state.hi and state.lo and state.hi - state.lo <= 5
        state.incomplete = not bounded
        local fill = bounded and ns.GetFill(estimate, shownRadius) or 0
        state.fill, state.shownRadius = fill, shownRadius
        -- the most dangerous mob is the one deepest inside its radius, or closest to it
        if fill > 0 and (not danger or estimate - shownRadius < danger.estimate - danger.shownRadius) then
          danger = state
        end

        -- warning: once when the bar becomes full (any mob, even if its bar is hidden)
        if fill >= 1 and not state.full then
          ns.Warn()
        end
        state.full = fill >= 1

        if not db.focusOnly or IsFocus(unit) then
          ns.SetBarTarget(overlay, fill)
          ns.SetBarYards(overlay, estimate - shownRadius)
        else
          ns.HideBar(overlay)
        end

        ns.CheckNonPull(state, now, radius)
        ns.CheckPass(state, now)
        if db.debug and Flag(UnitIsUnit(unit, "target")) == true then
          debugTarget = { state = state, radius = radius, shownRadius = shownRadius, fill = fill }
        end
      else
        state.full = false
        ns.HideBar(overlay)
      end
    else
      state.full = false
      -- the last measurement stays: LearnFromPulls still needs it
      ns.HideBar(overlay)
    end
  end

  ns.CheckPendingPull(now)
  local watch = ns.ObserveDungeonPacks(pulls, now)
  ns.LearnFromPulls(pulls, now, watch, unitState)
  ns.WatchLinks(pulls, unitState, now)
  ns.RememberPlayerState()
  ns.UpdateLinks(unitState, bars, IsFocus, now)
  ns.UpdateHud(danger)
  ns.CaptureApproach(unitState, now, playerSpeed)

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
  unitState[unit] = {
    unit = unit,
    guid = UnitGUID and ns.Plain(UnitGUID(unit)) or nil,
    inCombat = Flag(UnitAffectingCombat(unit)),
    addedAt = GetTime(),
  }
end

local function RemoveUnit(unit)
  if not unit or issecretvalue(unit) then
    return
  end
  local overlay = bars[unit]
  if overlay then
    overlay:Hide()
    ns.SetBarFriends(overlay, 0)
  end
  local state = unitState[unit]
  if state then
    state.removed = true -- a pull still waiting for confirmation cannot be checked anymore
    ns.FinishPass(state, GetTime())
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
      ns.FitLinks()
      ns.FitModel()
      ns.CreateOptions()
      ns.CreateMinimapButton()
      ns.InitVersionCheck()
      ns.ApplyHud()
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
    ns.ApplyBars() -- (a texture from another addon is there only now)
  elseif event == "NAME_PLATE_UNIT_ADDED" then
    AddUnit(arg1)
  elseif event == "NAME_PLATE_UNIT_REMOVED" then
    RemoveUnit(arg1)
  elseif event == "CHAT_MSG_ADDON" then
    ns.OnAddonMessage(arg1, ...)
  elseif event == "GROUP_ROSTER_UPDATE" or event == "PLAYER_ENTERING_WORLD" then
    if event == "PLAYER_ENTERING_WORLD" and ns.db then ns.CancelLearning() end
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
