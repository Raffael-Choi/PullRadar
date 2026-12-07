-- Minimap button through LibDBIcon, the library most big addons use for this.
-- Minimap button collectors (MinimapButtonButton, MBB, ...) pick it up automatically.
--   left-click   open the options
--   right-click  show or hide the bars
--   drag         move the button around the minimap

local _, ns = ...
local L = ns.L

local NAME = "PullRadar"
local ICON = "Interface\\AddOns\\PullRadar\\Media\\PullRadarMinimap"

local function OnClick(_, button)
  if button == "RightButton" then
    ns.ToggleBars()
  else
    ns.OpenOptions()
  end
end

local function OnTooltipShow(tooltip)
  tooltip:AddLine(ns.TITLE)
  for _, line in ipairs(ns.StatusLines()) do
    tooltip:AddLine(line, 1, 1, 1, true)
  end
  tooltip:AddLine(" ")
  tooltip:AddLine(L.MINIMAP_LEFT, 0.6, 0.6, 0.6)
  tooltip:AddLine(L.MINIMAP_RIGHT, 0.6, 0.6, 0.6)
  tooltip:AddLine(L.MINIMAP_DRAG, 0.6, 0.6, 0.6)
end

-- Registers the button. Without the libraries (should not happen) there is simply no button.
function ns.CreateMinimapButton()
  local ldb = LibStub and LibStub("LibDataBroker-1.1", true)
  local icon = LibStub and LibStub("LibDBIcon-1.0", true)
  if not ldb or not icon or icon:IsRegistered(NAME) then
    return
  end
  local launcher = ldb:NewDataObject(NAME, {
    type = "launcher",
    label = NAME,
    icon = ICON,
    OnClick = OnClick,
    OnTooltipShow = OnTooltipShow,
  })
  if not launcher then
    return
  end
  -- A problem with the button must never cost the bars, so errors here are contained.
  if pcall(icon.Register, icon, NAME, launcher, ns.db.minimap) then
    ns.minimapIcon = icon
  end
end

function ns.IsMinimapButtonShown()
  return not ns.db.minimap.hide
end

function ns.SetMinimapButtonShown(show)
  ns.db.minimap.hide = not show
  if ns.minimapIcon then
    if show then
      ns.minimapIcon:Show(NAME)
    else
      ns.minimapIcon:Hide(NAME)
    end
  end
end
