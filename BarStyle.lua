-- How the bars look: the texture of the fill, the frame around it and the glow of a full bar.

local _, ns = ...
local L, Clamp = ns.L, ns.Clamp

local FRAME_TEXTURE = "Interface\\Tooltips\\UI-Tooltip-Border"
local GLOW_TEXTURE = "Interface\\AddOns\\PullRadar\\Media\\Glow"
local FRAME_COLOR = { 0.85, 0.72, 0.48 }   -- bronze
local MAX_FRAME, MIN_GLOW, MAX_GLOW = 14, 8, 16

-- Textures of the game itself, under the names other addons know them by.
local TEXTURES = {
  { value = "Blizzard", texture = "Interface\\TargetingFrame\\UI-StatusBar" },
  { value = "Blizzard Raid Bar", texture = "Interface\\RaidFrame\\Raid-Bar-Hp-Fill" },
  { value = "Blizzard Character Skills Bar", texture = "Interface\\PaperDollInfoFrame\\UI-Character-Skills-Bar" },
  { value = "Solid", texture = "Interface\\Buttons\\WHITE8X8" },
}

-- Textures that other addons share (Details, Questie and many more bring this library along).
local function SharedMedia()
  return LibStub and LibStub("LibSharedMedia-3.0", true)
end

-- All textures to choose from: a list of { value, text, texture }.
function ns.BarTextures()
  local list, known = {}, {}
  for _, entry in ipairs(TEXTURES) do
    list[#list + 1] = { value = entry.value, text = entry.value, texture = entry.texture }
    known[entry.value] = true
  end
  local media = SharedMedia()
  for _, name in ipairs(media and media:List("statusbar") or {}) do
    if not known[name] then
      list[#list + 1] = { value = name, text = name, texture = media:Fetch("statusbar", name) }
    end
  end
  return list
end

-- The chosen texture, or the first one if the addon that brought it along is gone.
local function ChosenTexture()
  local name = ns.db.barTexture
  for _, entry in ipairs(TEXTURES) do
    if entry.value == name then
      return entry.texture
    end
  end
  local media = SharedMedia()
  return media and media:Fetch("statusbar", name, true) or TEXTURES[1].texture
end

function ns.BarBorders()
  return {
    { value = "wow", text = L.BORDER_WOW },
    { value = "thin", text = L.BORDER_THIN },
    { value = "none", text = L.BORDER_NONE },
  }
end

---------------------------------------------------------------------------
-- A border of eight pieces. (The game's backdrops measure their frame, and in instances the
-- game may hide the measures of anything on a nameplate; this needs no measuring.)
---------------------------------------------------------------------------

-- Where the pieces are in a border texture: eight tiles next to each other, in this order. The
-- top and bottom edge are stored lying on their side.
local PIECES = { "LEFT", "RIGHT", "TOP", "BOTTOM", "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT" }
local CORNERS = { "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT" }
local INSET = 1 / 16   -- of a tile, left out at its edges

local function CreateBorder(parent, file)
  local border = {}
  for i, name in ipairs(PIECES) do
    local piece = parent:CreateTexture(nil, "ARTWORK")
    piece:SetTexture(file)
    local left, right, top, bottom = (i - 1 + INSET) / 8, (i - INSET) / 8, INSET, 1 - INSET
    if name == "TOP" or name == "BOTTOM" then
      piece:SetTexCoord(left, bottom, right, bottom, left, top, right, top)
    else
      piece:SetTexCoord(left, right, top, bottom)
    end
    border[name] = piece
  end
  border.LEFT:SetPoint("TOPLEFT", border.TOPLEFT, "BOTTOMLEFT", 0, 0)
  border.LEFT:SetPoint("BOTTOMRIGHT", border.BOTTOMLEFT, "TOPRIGHT", 0, 0)
  border.RIGHT:SetPoint("TOPLEFT", border.TOPRIGHT, "BOTTOMLEFT", 0, 0)
  border.RIGHT:SetPoint("BOTTOMRIGHT", border.BOTTOMRIGHT, "TOPRIGHT", 0, 0)
  border.TOP:SetPoint("TOPLEFT", border.TOPLEFT, "TOPRIGHT", 0, 0)
  border.TOP:SetPoint("BOTTOMRIGHT", border.TOPRIGHT, "BOTTOMLEFT", 0, 0)
  border.BOTTOM:SetPoint("TOPLEFT", border.BOTTOMLEFT, "TOPRIGHT", 0, 0)
  border.BOTTOM:SetPoint("BOTTOMRIGHT", border.BOTTOMRIGHT, "BOTTOMLEFT", 0, 0)
  return border
end

-- size: of the corners; outset: how far the border reaches beyond the frame.
local function PlaceBorder(border, frame, size, outset)
  for _, name in ipairs(CORNERS) do
    local x = name:find("LEFT") and -outset or outset
    local y = name:find("TOP") and outset or -outset
    border[name]:ClearAllPoints()
    border[name]:SetPoint(name, frame, name, x, y)
    border[name]:SetSize(size, size)
  end
end

local function ForPieces(border, method, ...)
  for _, piece in pairs(border) do
    piece[method](piece, ...)
  end
end

---------------------------------------------------------------------------
-- The bar
---------------------------------------------------------------------------

-- The parts around the fill. overlay.top is a frame above the fill, for the border and texts.
function ns.AddBarParts(overlay)
  local level = overlay:GetFrameLevel()
  local glow = CreateFrame("Frame", nil, overlay)
  glow:SetAllPoints(overlay)
  glow:SetFrameLevel(level)
  glow:Hide()
  glow.border = CreateBorder(glow, GLOW_TEXTURE)
  ForPieces(glow.border, "SetBlendMode", "ADD")
  overlay.glow = glow

  local outline = overlay:CreateTexture(nil, "BACKGROUND")
  outline:SetColorTexture(0, 0, 0, 0.9)
  outline:SetPoint("TOPLEFT", overlay, "TOPLEFT", -1, 1)
  outline:SetPoint("BOTTOMRIGHT", overlay, "BOTTOMRIGHT", 1, -1)
  overlay.outline = outline

  overlay.bar:SetFrameLevel(level + 1)
  local top = CreateFrame("Frame", nil, overlay)
  top:SetAllPoints(overlay)
  top:SetFrameLevel(level + 2)
  top.border = CreateBorder(top, FRAME_TEXTURE)
  ForPieces(top.border, "SetVertexColor", FRAME_COLOR[1], FRAME_COLOR[2], FRAME_COLOR[3], 1)
  overlay.top = top
end

function ns.ColorGlow(overlay, r, g, b)
  ForPieces(overlay.glow.border, "SetVertexColor", r, g, b, 1)
end

-- Gives a bar of this height the chosen look.
function ns.StyleBar(overlay, height)
  local texture, kind = ChosenTexture(), ns.db.barBorder
  local look = tostring(texture) .. kind .. height
  if overlay.look == look then
    return
  end
  overlay.look = look
  overlay.colorKey = nil -- (a new texture needs the color again)
  overlay.bar:SetStatusBarTexture(texture)
  overlay.spark:SetSize(math.max(8, height * 1.4), height * 2.2)

  -- the corners must fit on a thin bar
  local size = math.min(MAX_FRAME, height / 1.4)
  local outset = kind == "wow" and size * 0.3 or 0
  PlaceBorder(overlay.top.border, overlay.top, size, outset)
  ForPieces(overlay.top.border, kind == "wow" and "Show" or "Hide")
  if kind == "thin" then
    overlay.outline:Show()
  else
    overlay.outline:Hide()
  end
  local glow = Clamp(height, MIN_GLOW, MAX_GLOW)
  PlaceBorder(overlay.glow.border, overlay.glow, glow, glow + outset * 0.5)
end
