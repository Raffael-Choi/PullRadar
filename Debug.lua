-- Debug window (/pr debug): what PullRadar measures and believes about your target, and
-- the last learning events (including why a pull was not learned). Drag to move it.

local _, ns = ...
local L = ns.L

local frame, text

local function Create()
  frame = CreateFrame("Frame", "PullRadarDebugFrame", UIParent, "BackdropTemplate")
  frame:SetSize(360, 340)
  frame:SetPoint("TOP", UIParent, "TOP", 0, -140)
  frame:SetFrameStrata("HIGH")
  frame:SetClampedToScreen(true)
  frame:SetMovable(true)
  frame:EnableMouse(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", frame.StartMoving)
  frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
  ns.UI.TooltipBorder(frame, 0.85)
  text = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  text:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -10)
  text:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -10, 10)
  text:SetJustifyH("LEFT")
  text:SetJustifyV("TOP")
end

function ns.SetDebugShown(show)
  ns.db.debug = show and true or false
  if show then
    if not frame then
      Create()
    end
    frame:Show()
  elseif frame then
    frame:Hide()
  end
end

function ns.IsDebugShown()
  return frame ~= nil and frame:IsShown()
end

local function Yes(value)
  return value and L.YES or L.NO
end

-- target: nil, or { state = mob state, radius = yards, shownRadius = where the bar is full, fill = 0..1 }
-- player: { inCombat, stealthed, looting, position }
function ns.UpdateDebug(target, player)
  if not frame or not frame:IsShown() then
    return
  end
  local model = ns.model
  local lines = {
    ns.TITLE .. " " .. L.DEBUG_TITLE,
    string.format(L.DEBUG_YOU, Yes(player.inCombat), Yes(player.stealthed),
      player.position and L.ACTIVE or L.FINE_INACTIVE),
    string.format(L.DEBUG_MODEL, ns.Num(ns.PredictRadius(0)), ns.Num(model.b), model.n, model.safe, model.passes, model.builtin),
    string.format(L.DEBUG_LOOT, Yes(player.looting), ns.Num(model.lootBonus), model.loot, ns.LOOT_MIN_SAMPLES),
    string.format(L.DEBUG_STEALTH, ns.StealthPercent(), model.stealth, ns.STEALTH_MIN_SAMPLES),
    " ",
  }

  if not target then
    lines[#lines + 1] = L.DEBUG_NO_TARGET
  else
    local s = target.state
    lines[#lines + 1] = string.format(L.DEBUG_TARGET, s.levelDiff or 0, s.exactLevel and "" or " (??)")
    if s.lo then
      lines[#lines + 1] = string.format(L.DEBUG_STEP, s.lo, s.hi and tostring(s.hi) or "?")
    end
    if s.estimate then
      lines[#lines + 1] = string.format(L.DEBUG_DISTANCE, ns.Num(s.estimate), ns.Num(s.lowest),
        s.highest and ns.Num(s.highest) or "?",
        s.particles and L.DEBUG_FINE or s.markRate and L.DEBUG_TIMED or L.DEBUG_STEPS)
    end
    lines[#lines + 1] = string.format(L.DEBUG_TRACKING, s.particles and #s.particles or 0,
      s.speed and ns.Num(s.speed) or "?", s.restarts or 0)
    lines[#lines + 1] = string.format(L.DEBUG_RADIUS, ns.Num(target.radius), ns.Num(target.shownRadius),
      math.floor(target.fill * 100 + 0.5))
    local friends = {}
    local patrol, dungeon = 0, 0
    for _, friend in ipairs(s.friends or {}) do
      if friend.dungeon then
        dungeon = dungeon + 1
      elseif friend.patrol then
        patrol = patrol + 1
      elseif friend.bound then
        friends[#friends + 1] = friend.name and (friend.name .. " (" .. L.DEBUG_BOUND .. ")") or L.DEBUG_BOUND
      else
        friends[#friends + 1] = friend.d and (friend.name .. " " .. ns.Num(friend.d)) or friend.name
      end
    end
    if patrol > 0 then table.insert(friends, 1, string.format(L.DEBUG_PATROL, patrol)) end
    if ns.data == ns.db.dungeon then
      if dungeon > 0 then
        local source = s.dPack and s.dPack.source
        local label = source == "static" and string.format(L.PACK_STATIC,s.dPack.confidence)
          or source == "history" and L.PACK_HISTORY or source == "motion" and L.PACK_MOTION or L.PACK_CLUSTER
        table.insert(friends, 1, label .. " +" .. dungeon)
      end
      lines[#lines+1] = L.OPT_LINKS .. "  " .. (friends[1] and table.concat(friends,", ") or "-")
    else
      lines[#lines + 1] = string.format(L.DEBUG_LINKS, ns.Num(model.linkRadius), friends[1] and table.concat(friends, ", ") or "-")
    end
  end

  lines[#lines + 1] = " "
  lines[#lines + 1] = L.DEBUG_RECENT
  if #ns.debugEvents == 0 then
    lines[#lines + 1] = "  -"
  end
  for _, event in ipairs(ns.debugEvents) do
    lines[#lines + 1] = "  " .. event
  end
  text:SetText(table.concat(lines, "\n"))
end
