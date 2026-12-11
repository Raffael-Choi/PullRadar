-- Where windows are on the screen, and moving the extra bar (/pr move). Normally clicks go
-- through the extra bar; while moving, it can be dragged.

local _, ns = ...
local L = ns.L

local windows = {}   -- list of { name, frame, x, y }; x, y: offset from the middle of the screen
local moving = false

-- Puts a frame where you left it, or at x, y (offset from the middle of the screen).
function ns.RestorePlace(name, frame, x, y)
  local saved = ns.db.windows[name]
  if saved then
    x, y = saved.x, saved.y
  end
  local scale = frame:GetScale() -- (offsets are measured in the frame's own scale)
  frame:ClearAllPoints()
  frame:SetPoint("CENTER", UIParent, "CENTER", x / scale, y / scale)
end

function ns.SavePlace(name, frame)
  local frameX, frameY = frame:GetCenter()
  local middleX, middleY = UIParent:GetCenter()
  if frameX and middleX then
    local scale = frame:GetScale()
    ns.db.windows[name] = {
      x = math.floor(frameX * scale - middleX + 0.5),
      y = math.floor(frameY * scale - middleY + 0.5),
    }
  end
end

-- Adds a window that /pr move can move; x, y: where it is until then.
function ns.AddWindow(name, frame, x, y)
  windows[#windows + 1] = { name = name, frame = frame, x = x, y = y }
  frame:SetMovable(true)
  frame:SetClampedToScreen(true)
  frame:EnableMouse(moving)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", frame.StartMoving)
  frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    ns.SavePlace(name, self)
    ns.RestorePlace(name, self, x, y)
  end)
  ns.RestorePlace(name, frame, x, y)
end

function ns.PlaceWindows()
  for _, window in ipairs(windows) do
    ns.RestorePlace(window.name, window.frame, window.x, window.y)
  end
end

function ns.IsMoving()
  return moving
end

local function SetMoving(on)
  moving = on
  for _, window in ipairs(windows) do
    window.frame:EnableMouse(on)
    window.frame:SetFrameStrata(on and "DIALOG" or "MEDIUM") -- (above the options window while moving)
  end
end

function ns.StopMoving()
  if moving then
    SetMoving(false)
  end
end

-- /pr move: turns moving on or off.
function ns.ToggleMoving()
  if not moving and not ns.db.hud then
    ns.Print(L.MOVE_NOTHING)
    return
  end
  SetMoving(not moving)
  ns.Print(moving and L.MOVE_ON or L.MOVE_OFF)
end

-- Everything back to where it was at first.
function ns.ResetWindows()
  wipe(ns.db.windows)
  SetMoving(false)
  ns.PlaceWindows()
end
