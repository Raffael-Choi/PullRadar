-- Warning bar at a fixed place on the screen (/pr hud, off by default): shows the most
-- dangerous mob nearby, its name, how many yards are left until the bar is full and how many
-- other mobs come along.

local _, ns = ...
local L = ns.L

local WIDTH, HEIGHT = 220, 20
local START_X, START_Y = 0, 180   -- above your character
local MOVING_FILL = 0.7           -- how full the bar is while you move it

local bar

local function CreateText(hudBar)
  local text = hudBar.top:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  ns.SetOutline(text)
  return text
end

-- A bar with a name and the yards left on it (also for the preview in the options).
function ns.CreateHudBar(parent)
  local hudBar = ns.CreateBar(parent)
  ns.SetBarSize(hudBar, WIDTH, HEIGHT)
  ns.freeBars[hudBar] = true

  local yardsText = CreateText(hudBar)
  yardsText:SetPoint("RIGHT", hudBar, "RIGHT", -8, 0)
  local nameText = CreateText(hudBar)
  nameText:SetPoint("LEFT", hudBar, "LEFT", 8, 0)
  nameText:SetPoint("RIGHT", yardsText, "LEFT", -6, 0)
  nameText:SetJustifyH("LEFT")
  nameText:SetWordWrap(false)
  hudBar.nameText, hudBar.yardsText = nameText, yardsText
  return hudBar
end

local function Create()
  local frame = CreateFrame("Frame", nil, UIParent)
  frame:SetSize(WIDTH, HEIGHT)
  frame:SetFrameStrata("MEDIUM")
  bar = ns.CreateHudBar(frame)
  bar:SetPoint("CENTER", frame, "CENTER", 0, 0)
  ns.hudFrame, ns.hudBar = frame, bar
  ns.AddWindow("hud", frame, START_X, START_Y)
end

-- After turning it on or off, or changing its size.
function ns.ApplyHud()
  if ns.db.hud and not bar then
    Create()
  end
  if not ns.db.hud then
    ns.StopMoving() -- (an invisible bar must not catch clicks)
  end
  if bar then
    ns.hudFrame:SetScale(ns.db.hudScale)
    ns.PlaceWindows()
  end
end

-- danger: the state of the most dangerous mob, or nil. Called after every measurement.
function ns.UpdateHud(danger)
  if not bar then
    return
  end
  if not ns.db.hud then
    ns.HideBar(bar)
  elseif ns.IsMoving() then
    ns.SetBarTarget(bar, MOVING_FILL)
    bar.nameText:SetText(L.MOVE_HERE)
    bar.yardsText:SetText("")
  elseif danger then
    if not bar:IsShown() then
      bar.value = nil   -- appear at the right length instead of gliding there from the last mob
    end
    ns.SetBarTarget(bar, danger.fill)
    bar.nameText:SetText(ns.Plain(UnitName(danger.unit)) or "")   -- (hidden in instances)
    local yards, friends = ns.YardsText(danger.estimate - danger.shownRadius), danger.friends and #danger.friends or 0
    danger.hudCount = friends
    local icon = danger.dPack and danger.dPack.source=="static" and ns.CHAIN_ICON or ""
    bar.yardsText:SetText(friends > 0 and icon .. string.format("|cffffd100+%d|r  %s", friends, yards) or yards)
  else
    ns.HideBar(bar)
  end
end
