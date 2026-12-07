-- Debug window (/pr debug): what PullRadar measures and believes about your target, and
-- the last learning events (including why a pull was not learned). Drag to move it.

local _, ns = ...
local L = ns.L

local frame, text

local function Create()
  frame = CreateFrame("Frame", "PullRadarDebugFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  frame:SetSize(330, 265)
  frame:SetPoint("TOP", UIParent, "TOP", 0, -140)
  frame:SetFrameStrata("HIGH")
  frame:SetClampedToScreen(true)
  frame:SetMovable(true)
  frame:EnableMouse(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", frame.StartMoving)
  frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
  if frame.SetBackdrop then
    frame:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    frame:SetBackdropColor(0.03, 0.04, 0.06, 0.85)
    frame:SetBackdropBorderColor(0.2, 0.84, 0.63, 0.8)
  end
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

-- target: nil, or { state = mob state, radius = yards, fill = 0..1 }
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
    string.format(L.DEBUG_MODEL, ns.Num(ns.PredictRadius(0)), ns.Num(model.b), model.n, model.safe, model.builtin),
    string.format(L.DEBUG_LOOT, Yes(player.looting), ns.Num(model.lootBonus), model.loot, ns.LOOT_MIN_SAMPLES),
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
    lines[#lines + 1] = string.format(L.DEBUG_RADIUS, ns.Num(target.radius), math.floor(target.fill * 100 + 0.5))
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
