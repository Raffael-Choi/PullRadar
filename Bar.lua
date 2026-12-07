-- The bar on the nameplate: soft glow, thin dark frame, shaded fill that shifts from
-- green over yellow to red, a highlight line and a spark at the fill edge.
-- It fades in when you get close, glides between values and pulses when full.

local _, ns = ...
local issecretvalue, Clamp = ns.issecretvalue, ns.Clamp

local BAR_TEXTURE = "Interface\\Buttons\\WHITE8X8"
local SPARK_TEXTURE = "Interface\\CastingBar\\UI-CastingBar-Spark"
local COLOR_FAR = { 0.25, 0.85, 0.3 }
local COLOR_MID = { 1, 0.82, 0.15 }
local COLOR_NEAR = { 1, 0.18, 0.12 }
local FILL_SPEED = 12   -- how quickly the bar glides to a new value
local FADE_SPEED = 8    -- how quickly the bar fades in and out
local PULSE_SPEED = 6   -- glow pulse speed when the bar is full

local overlays = {}     -- [nameplate] = bar

-- Warning when a bar fills up (both off by default)
local WARN_COOLDOWN = 3                                   -- seconds between two warnings
local FLASH_TEXTURE = "Interface\\FullScreenTextures\\LowHealth"
local FLASH_FADE = 1.6                                    -- the flash fades out in about 0.6 s
local lastWarning = -math.huge
local flashFrame
local flashLevel = 0

local function ApplyLayout(overlay)
  local db = ns.db
  overlay:SetScale(db.scale)
  overlay:SetSize(db.barWidth, db.barHeight)
  overlay:ClearAllPoints()
  overlay:SetPoint("BOTTOM", overlay:GetParent(), "TOP", 0, db.offsetY)
  overlay.spark:SetSize(math.max(6, db.barHeight * 1.6), db.barHeight * 3.2)
end

function ns.ApplyLayoutToAll()
  for _, overlay in pairs(overlays) do
    ApplyLayout(overlay)
  end
end

local function Mix(a, b, t)
  return a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t
end

-- green -> yellow -> red over the fill
local function FillColor(value)
  if value < 0.5 then
    return Mix(COLOR_FAR, COLOR_MID, value / 0.5)
  end
  return Mix(COLOR_MID, COLOR_NEAR, (value - 0.5) / 0.5)
end

-- Slight top-to-bottom shading on the fill; plain color if the client lacks gradients.
local function ShadeFill(texture, r, g, b)
  if CreateColor and texture.SetGradient then
    local ok = pcall(texture.SetGradient, texture, "VERTICAL",
      CreateColor(r * 0.7, g * 0.7, b * 0.7, 1), CreateColor(r, g, b, 1))
    if ok then
      return
    end
  end
  texture:SetVertexColor(r, g, b, 1)
end

-- Colors fill and glow for the current value (only when the color actually changes).
local function ColorBar(overlay, value)
  local key = math.floor(value * 50 + 0.5)
  if overlay.colorKey == key then
    return
  end
  overlay.colorKey = key
  local r, g, b = FillColor(key / 50)
  overlay.bar:SetStatusBarColor(r, g, b)
  ShadeFill(overlay.bar:GetStatusBarTexture(), r, g, b)
  overlay.glow:SetVertexColor(r, g, b, 1)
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

local function CreateOverlay(plate)
  local overlay = CreateFrame("Frame", nil, plate)
  overlay:SetAlpha(0)
  overlay:Hide()

  local glow = overlay:CreateTexture(nil, "BACKGROUND", nil, -2)
  glow:SetTexture(BAR_TEXTURE)
  glow:SetBlendMode("ADD")
  glow:SetPoint("TOPLEFT", overlay, "TOPLEFT", -3, 3)
  glow:SetPoint("BOTTOMRIGHT", overlay, "BOTTOMRIGHT", 3, -3)
  glow:Hide()
  overlay.glow = glow

  local outline = overlay:CreateTexture(nil, "BACKGROUND", nil, -1)
  outline:SetColorTexture(0, 0, 0, 0.85)
  outline:SetPoint("TOPLEFT", overlay, "TOPLEFT", -1, 1)
  outline:SetPoint("BOTTOMRIGHT", overlay, "BOTTOMRIGHT", 1, -1)

  local bar = CreateFrame("StatusBar", nil, overlay)
  bar:SetAllPoints(overlay)
  bar:SetStatusBarTexture(BAR_TEXTURE)
  bar:SetMinMaxValues(0, 1)
  bar:SetValue(0)
  overlay.bar = bar

  local background = bar:CreateTexture(nil, "BACKGROUND")
  background:SetAllPoints(bar)
  background:SetColorTexture(0.06, 0.06, 0.06, 0.75)

  local shine = bar:CreateTexture(nil, "OVERLAY")
  shine:SetColorTexture(1, 1, 1, 0.16)
  shine:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, 0)
  shine:SetPoint("TOPRIGHT", bar, "TOPRIGHT", 0, 0)
  shine:SetHeight(1)

  local spark = bar:CreateTexture(nil, "OVERLAY", nil, 1)
  spark:SetTexture(SPARK_TEXTURE)
  spark:SetBlendMode("ADD")
  spark:SetAlpha(0.9)
  spark:Hide()
  overlay.spark = spark

  return overlay
end

-- The bar for a nameplate, ready for a new mob.
function ns.GetOverlay(plate)
  local overlay = overlays[plate]
  if not overlay then
    overlay = CreateOverlay(plate)
    overlays[plate] = overlay
  end
  ApplyLayout(overlay)
  overlay.value, overlay.targetFill, overlay.targetAlpha, overlay.fadeAlpha = nil, nil, nil, 0
  overlay:SetAlpha(0)
  overlay:Hide()
  return overlay
end

-- Empty at "radius + lead", full at the radius.
function ns.GetFill(distance, radius)
  local lead = ns.db.leadDistance
  return Clamp((radius + lead - distance) / lead, 0, 1)
end

-- Sets where the bar should go; Animate gets it there smoothly.
function ns.SetBarTarget(overlay, fill)
  overlay.targetFill = fill
  if overlay.value == nil then
    overlay.value = fill
  end
  overlay.targetAlpha = fill > 0 and 1 or 0
end

function ns.HideBar(overlay)
  overlay.targetAlpha = 0
end

-- A short red glow at the screen edges.
function ns.Flash()
  if not flashFrame then
    flashFrame = CreateFrame("Frame", nil, UIParent)
    flashFrame:SetAllPoints(UIParent)
    flashFrame:SetFrameStrata("FULLSCREEN_DIALOG")
    local texture = flashFrame:CreateTexture(nil, "BACKGROUND")
    texture:SetTexture(FLASH_TEXTURE)
    texture:SetAllPoints(flashFrame)
    texture:SetBlendMode("ADD")
    texture:SetVertexColor(1, 0.25, 0.15, 1)
    flashFrame:SetAlpha(0)
  end
  flashLevel = 1
  flashFrame:Show()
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
  if db.warnSound and PlaySound then
    local kit = SOUNDKIT and (SOUNDKIT.UI_RAID_BOSS_WHISPER_WARNING or SOUNDKIT.RAID_WARNING)
    if kit then
      pcall(PlaySound, kit, "Master")
    end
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

-- Runs every frame: glide the fill, fade in/out, move the spark, pulse the glow when full.
function ns.Animate(elapsed, bars)
  local fillStep = 1 - math.exp(-elapsed * FILL_SPEED)
  local fadeStep = 1 - math.exp(-elapsed * FADE_SPEED)
  local pulse = 0.5 + 0.5 * math.sin(GetTime() * PULSE_SPEED)
  local barWidth = ns.db.barWidth
  AnimateFlash(elapsed)

  for _, overlay in pairs(bars) do
    local targetAlpha = overlay.targetAlpha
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
      if math.abs(overlay.targetFill - value) < 0.002 then
        value = overlay.targetFill
      end
      overlay.value = value
      overlay.bar:SetValue(value)
      ColorBar(overlay, value)

      if value > 0.01 and value < 0.99 then
        overlay.spark:ClearAllPoints()
        overlay.spark:SetPoint("CENTER", overlay.bar, "LEFT", value * barWidth, 0)
        overlay.spark:Show()
      else
        overlay.spark:Hide()
      end

      if value >= 0.99 then
        overlay.glow:SetAlpha(0.15 + 0.35 * pulse)
        overlay.glow:Show()
      else
        overlay.glow:Hide()
      end
    end
  end
end
