-- The bar on the nameplate: a fill that shifts from green over yellow to red, with a spark at
-- its edge. It fades in when you get close, glides between values and glows when full. Its
-- texture and frame: BarStyle.lua.

local _, ns = ...
local L, issecretvalue, Clamp = ns.L, ns.issecretvalue, ns.Clamp

local SPARK_TEXTURE = "Interface\\CastingBar\\UI-CastingBar-Spark"
-- empty, half full and full
local COLORS = { { 0.25, 0.85, 0.3 }, { 1, 0.82, 0.15 }, { 1, 0.18, 0.12 } }
-- The same for color-blind players: blue, white and orange stay clearly different with every
-- kind of color blindness (green and red are nearly the same for many).
local COLORS_COLORBLIND = { { 0.15, 0.5, 1 }, { 0.95, 0.95, 0.9 }, { 1, 0.5, 0 } }
local FILL_SPEED = 12   -- how quickly the bar glides to a new value
local FADE_SPEED = 8    -- how quickly the bar fades in and out
local EMPTY_ALPHA = 0.48 -- faint frame next to a distant pack count
local PULSE_SPEED = 6   -- glow pulse speed when the bar is full

local overlays = {}     -- [nameplate] = bar
ns.freeBars = {}        -- [bar] = true: bars that are not on a nameplate

-- Warning when a bar fills up (both off by default)
local WARN_COOLDOWN = 3                                   -- seconds between two warnings
local FLASH_TEXTURE = "Interface\\FullScreenTextures\\LowHealth"
local FLASH_FADE = 1.6                                    -- the flash fades out in about 0.6 s
local lastWarning = -math.huge
local flashFrame
local flashLevel = 0

-- Gives a bar its size and look.
function ns.SetBarSize(overlay, width, height)
  overlay.barWidth, overlay.barHeight = width, height
  overlay:SetSize(width, height)
  ns.StyleBar(overlay, height)
end

-- Size, look and place of a bar above its nameplate.
function ns.ApplyBarLayout(overlay)
  local db = ns.db
  overlay:SetScale(db.scale)
  overlay.friends:SetScale(db.scale)
  ns.SetBarSize(overlay, db.barLength, db.barThickness)
  overlay:ClearAllPoints()
  overlay:SetPoint("BOTTOM", overlay:GetParent(), "TOP", 0, db.offsetY)
end

-- After changing how the bars look.
function ns.ApplyBars()
  for _, overlay in pairs(overlays) do
    ns.ApplyBarLayout(overlay)
  end
  for bar in pairs(ns.freeBars) do
    ns.StyleBar(bar, bar.barHeight)
  end
end

local function Mix(a, b, t)
  return a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t
end

local function Colors()
  return ns.db.colorblind and COLORS_COLORBLIND or COLORS
end

-- green -> yellow -> red over the fill (0 to 1)
function ns.FillColor(value)
  local colors = Colors()
  if value < 0.5 then
    return Mix(colors[1], colors[2], value / 0.5)
  end
  return Mix(colors[2], colors[3], (value - 0.5) / 0.5)
end

-- Colors fill and glow for the current value (only when the color actually changes).
local function ColorBar(overlay, value)
  local key = math.floor(value * 50 + 0.5)
  if overlay.colorKey == key then
    return
  end
  overlay.colorKey = key
  local r, g, b = ns.FillColor(key / 50)
  overlay.bar:SetStatusBarColor(r, g, b)
  ns.ColorGlow(overlay, r, g, b)
end

-- After switching the colors: every bar colors itself again.
function ns.ApplyColors()
  for _, overlay in pairs(overlays) do
    overlay.colorKey = nil
  end
  for bar in pairs(ns.freeBars) do
    bar.colorKey = nil
  end
end

-- Alpha of Blizzard's own nameplate frame (it fades when the mob is hidden behind
-- something and the line-of-sight setting is on). If Blizzard fades the whole
-- nameplate, the bar inherits that anyway and this is 1.
local function PlateAlpha(overlay)
  local unitFrame = overlay:GetParent().UnitFrame
  if not unitFrame or not unitFrame.GetAlpha then
    return 1
  end
  local ok, alpha = pcall(unitFrame.GetAlpha, unitFrame)
  if not ok or issecretvalue(alpha) or type(alpha) ~= "number" then
    return 1
  end
  return Clamp(alpha, 0, 1)
end

-- A new bar, hidden and without a size or place yet.
function ns.CreateBar(parent)
  local overlay = CreateFrame("Frame", nil, parent)
  overlay:SetAlpha(0)
  overlay:Hide()

  local bar = CreateFrame("StatusBar", nil, overlay)
  bar:SetAllPoints(overlay)
  bar:SetMinMaxValues(0, 1)
  bar:SetValue(0)
  overlay.bar = bar

  local background = bar:CreateTexture(nil, "BACKGROUND")
  background:SetAllPoints(bar)
  background:SetColorTexture(0.05, 0.05, 0.05, 0.8)

  local spark = bar:CreateTexture(nil, "OVERLAY", nil, 1)
  spark:SetTexture(SPARK_TEXTURE)
  spark:SetBlendMode("ADD")
  spark:SetAlpha(0.9)
  spark:Hide()
  overlay.spark = spark

  ns.AddBarParts(overlay)
  overlay.fadeAlpha = 0
  return overlay
end

-- Outlined text is readable on any color.
function ns.SetOutline(text)
  local font, size = text:GetFont()
  if font then
    text:SetFont(font, size, "OUTLINE")
  end
end

-- A bar for above a nameplate, with the yards left and the mobs that come along next to it.
function ns.CreatePlateBar(plate)
  local overlay = ns.CreateBar(plate)
  local yardsText = overlay.top:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  yardsText:SetPoint("LEFT", overlay, "RIGHT", 6, 0)
  overlay.yardsText = yardsText

  -- on the nameplate itself: your target shows it even while its bar is still hidden
  local friends = CreateFrame("Frame", nil, plate)
  friends:SetSize(1, 1)
  friends:SetPoint("RIGHT", overlay, "LEFT", -6, 0)
  friends.text = friends:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  friends.text:SetPoint("RIGHT", friends, "RIGHT", 0, 0)
  ns.SetOutline(friends.text)
  friends:Hide()
  overlay.friends = friends
  return overlay
end

-- Inline so the link follows the count, including with larger UI scales.
ns.CHAIN_ICON = "|TInterface\\AddOns\\PullRadar\\Media\\Chain:16:16|t"

function ns.SetBarFriends(overlay, count, static)
  overlay.hasCount = count > 0
  if count > 0 then
    overlay.friends.text:SetText((static and ns.CHAIN_ICON or "") .. "+" .. count)
    overlay.friends:SetAlpha(PlateAlpha(overlay))
    overlay.friends:Show()
  else
    overlay.friends:Hide()
  end
end

-- The bar for a nameplate, ready for a new mob.
function ns.GetOverlay(plate)
  local overlay = overlays[plate]
  if not overlay then
    overlay = ns.CreatePlateBar(plate)
    overlays[plate] = overlay
  end
  ns.ApplyBarLayout(overlay)
  overlay.value, overlay.targetFill, overlay.targetAlpha, overlay.fadeAlpha = nil, nil, nil, 0
  overlay.empty = false
  overlay:SetAlpha(0)
  overlay:Hide()
  ns.SetBarFriends(overlay, 0)
  return overlay
end

-- The distance at which the bar is full: the learned radius, a bit further while you loot, open
-- or gather, and shorter while you are stealthed.
function ns.GetShownRadius(radius, looting, stealthed)
  local db, model = ns.db, ns.model
  if looting then
    radius = radius + model.lootBonus
  end
  if stealthed then
    radius = radius * model.stealthShare
  end
  return math.min(radius, db.maxRadius)
end

-- Empty at "radius + lead", full at the radius.
function ns.GetFill(distance, radius)
  if distance <= radius then return 1 end
  local lead = ns.db.leadDistance
  return Clamp(1 - (distance - radius) / lead, 0, 1)
end

-- How far it still is until the bar is full, in words.
function ns.YardsText(yards)
  return string.format(L.FORMAT_YARDS, math.max(0, math.ceil(yards)))
end

-- For a bar above a nameplate: shows the yards left, if you want to see them.
function ns.SetBarYards(overlay, yards)
  overlay.yardsText:SetText(ns.db.showYards and ns.YardsText(yards) or "")
end

-- Sets where the bar should go; Animate gets it there smoothly.
function ns.SetBarTarget(overlay, fill)
  overlay.targetFill = fill
  overlay.empty = fill == 0
  if not overlay.value or fill >= 1 or overlay.value >= 1 then
    overlay.value = fill
  end
  overlay.targetAlpha = fill > 0 and 1 or 0
end

function ns.HideBar(overlay)
  overlay.empty = false
  overlay.targetAlpha = 0
  overlay.glow:Hide()
end

-- A short glow at the screen edges in the color of a full bar.
function ns.Flash()
  if not flashFrame then
    flashFrame = CreateFrame("Frame", nil, UIParent)
    flashFrame:SetAllPoints(UIParent)
    flashFrame:SetFrameStrata("FULLSCREEN_DIALOG")
    local texture = flashFrame:CreateTexture(nil, "BACKGROUND")
    texture:SetTexture(FLASH_TEXTURE)
    texture:SetAllPoints(flashFrame)
    texture:SetBlendMode("ADD")
    flashFrame.texture = texture
    flashFrame:SetAlpha(0)
  end
  local r, g, b = ns.FillColor(1)
  flashFrame.texture:SetVertexColor(r, g, b, 1)
  flashLevel = 1
  flashFrame:Show()
end

local function PlayWarning()
  local kit = SOUNDKIT and (SOUNDKIT.UI_RAID_BOSS_WHISPER_WARNING or SOUNDKIT.RAID_WARNING)
  if kit and PlaySound then
    pcall(PlaySound, kit, "Master")
  end
end

-- The test button in the options: both warnings once, whether they are on or not.
function ns.TestWarning()
  PlayWarning()
  ns.Flash()
end

-- Called when a bar becomes full: optional sound and screen flash, at most every few seconds.
function ns.Warn()
  local db = ns.db
  if not db.warnSound and not db.warnFlash then
    return
  end
  local now = GetTime()
  if now - lastWarning < WARN_COOLDOWN then
    return
  end
  lastWarning = now
  if db.warnSound then
    PlayWarning()
  end
  if db.warnFlash then
    ns.Flash()
  end
end

local function AnimateFlash(elapsed)
  if flashLevel <= 0 then
    return
  end
  flashLevel = flashLevel - elapsed * FLASH_FADE
  if flashLevel <= 0 then
    flashLevel = 0
    flashFrame:Hide()
  else
    flashFrame:SetAlpha(0.8 * flashLevel)
  end
end

local function AnimateBar(overlay, fillStep, fadeStep, pulse)
  local targetAlpha = overlay.targetAlpha
  if overlay.empty and overlay.hasCount then
    targetAlpha = EMPTY_ALPHA
    overlay.value = 0
  end
  if targetAlpha then
    local alpha = overlay.fadeAlpha + (targetAlpha - overlay.fadeAlpha) * fadeStep
    if targetAlpha == 0 and alpha < 0.02 then
      overlay.fadeAlpha = 0
      overlay.targetAlpha = nil
      overlay:Hide()
    else
      overlay.fadeAlpha = alpha
      overlay:SetAlpha(alpha * PlateAlpha(overlay))
      overlay:Show()
    end
  end

  if overlay:IsShown() and overlay.targetFill then
    local value = overlay.value or overlay.targetFill
    value = value + (overlay.targetFill - value) * fillStep
    if overlay.targetFill < 1 and math.abs(overlay.targetFill - value) < 0.002 then
      value = overlay.targetFill
    end
    overlay.value = value
    overlay.bar:SetValue(value)
    ColorBar(overlay, value)

    if value > 0.01 and value < 1 then
      overlay.spark:ClearAllPoints()
      overlay.spark:SetPoint("CENTER", overlay.bar, "LEFT", value * overlay.barWidth, 0)
      overlay.spark:Show()
    else
      overlay.spark:Hide()
    end

    if overlay.targetAlpha == 1 and overlay.targetFill >= 1 then
      overlay.glow:SetAlpha(0.35 + 0.65 * pulse)
      overlay.glow:Show()
    else
      overlay.glow:Hide()
    end
  end
end

-- Runs every frame: glide the fill, fade in/out, move the spark, pulse the glow when full.
function ns.Animate(elapsed, bars)
  local fillStep = 1 - math.exp(-elapsed * FILL_SPEED)
  local fadeStep = 1 - math.exp(-elapsed * FADE_SPEED)
  local pulse = 0.5 + 0.5 * math.sin(GetTime() * PULSE_SPEED)
  AnimateFlash(elapsed)

  for _, overlay in pairs(bars) do
    AnimateBar(overlay, fillStep, fadeStep, pulse)
  end
  for bar in pairs(ns.freeBars) do
    if bar:GetParent():IsVisible() then
      AnimateBar(bar, fillStep, fadeStep, pulse)
    end
  end
end
