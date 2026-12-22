-- Slash commands (/pr, /pullradar), the entry in Esc > Options > AddOns and the one in the
-- minimap addon menu (addon compartment). The options themselves: OptionsWindow.lua.

local _, ns = ...
local L = ns.L
local issecretvalue = ns.issecretvalue

local LOS_CVAR = "nameplateOccludedAlphaMult"
local LOS_FADE = "0.4"

---------------------------------------------------------------------------
-- Line of sight: WoW's own setting that fades nameplates of hidden mobs
---------------------------------------------------------------------------

local function GetSetting(name)
  local getter = (C_CVar and C_CVar.GetCVar) or GetCVar
  if not getter then
    return nil
  end
  local ok, value = pcall(getter, name)
  if ok and not issecretvalue(value) then
    return value
  end
end

local function SetSetting(name, value)
  local setter = (C_CVar and C_CVar.SetCVar) or SetCVar
  if not setter then
    return false
  end
  local ok, result = pcall(setter, name, value)
  return ok and result ~= false
end

-- "on", "off" or nil when this client has no such setting
function ns.GetLosState()
  local value = tonumber(GetSetting(LOS_CVAR))
  if not value then
    return nil
  end
  return value < 1 and "on" or "off"
end

-- Turns the fade on or off. Prints what happened.
function ns.SetLos(enable)
  local state = ns.GetLosState()
  if not state then
    ns.Print(L.LOS_UNAVAILABLE)
    return
  end
  if (state == "on") == enable then
    return
  end
  if InCombatLockdown() then
    ns.Print(L.LOS_COMBAT)
    return
  end
  local db = ns.db
  if enable then
    db.losPrevious = GetSetting(LOS_CVAR)
    ns.Print(SetSetting(LOS_CVAR, LOS_FADE) and L.LOS_ON or L.LOS_FAILED)
  else
    local restore = db.losPrevious
    if not tonumber(restore) or tonumber(restore) < 1 then
      restore = "1"
    end
    if SetSetting(LOS_CVAR, restore) then
      db.losPrevious = nil
      ns.Print(L.LOS_OFF)
    else
      ns.Print(L.LOS_FAILED)
    end
  end
end

---------------------------------------------------------------------------
-- Status and help
---------------------------------------------------------------------------

function ns.StatusLines()
  local db, model = ns.db, ns.model
  local lines = {}
  lines[1] = string.format(L.STATUS,
    db.enabled and ("|cff33ff33" .. L.ON .. "|r") or ("|cffff3333" .. L.OFF .. "|r"),
    ns.RangeCount(),
    ns.finePositionActive and L.ACTIVE or L.FINE_INACTIVE,
    ns.GetLosState() and L[ns.GetLosState() == "on" and "ON" or "OFF"] or L.NOT_AVAILABLE,
    db.learnMessages and L.ON or L.OFF)
  if model.n == 0 then
    lines[2] = string.format(L.NOTHING_LEARNED, ns.Num(ns.PredictRadius(0)))
  else
    lines[2] = string.format(L.LEARNED_FROM, model.n, ns.Num(ns.PredictRadius(0)), ns.Num(model.b))
  end
  if model.safe > 0 or model.passes > 0 or model.builtin > 0 then
    lines[#lines + 1] = string.format(L.LEARNED_EXTRA, model.safe, model.passes, model.builtin)
  end
  if model.loot > 0 then
    lines[#lines + 1] = string.format(L.LOOT_STATUS, ns.Num(model.lootBonus), model.loot, ns.LOOT_MIN_SAMPLES)
  end
  if model.stealth > 0 then
    lines[#lines + 1] = string.format(L.STEALTH_STATUS, ns.StealthPercent(), model.stealth, ns.STEALTH_MIN_SAMPLES)
  end
  if ns.data == db and #ns.db.links > 0 then
    lines[#lines + 1] = string.format(L.LINK_STATUS, ns.Num(model.linkRadius), #ns.db.links)
  end
  if ns.data ~= db then table.insert(lines, 1, L.DUNGEON_PROFILE) end
  return lines
end

local function PrintStatus()
  for _, line in ipairs(ns.StatusLines()) do
    ns.Print(line)
  end
end

function ns.PrintHelp()
  for _, line in ipairs(L.HELP) do
    ns.Print(line)
  end
end

---------------------------------------------------------------------------
-- Entry in the game's options
---------------------------------------------------------------------------

local function Forget()
  ns.ForgetLearned()
  ns.Print(L.FORGOT)
end

-- Right-click on the minimap button, /pr on, /pr off.
function ns.ToggleBars(enable)
  local db = ns.db
  if enable == nil then
    enable = not db.enabled
  end
  db.enabled = enable
  ns.Print(enable and L.BARS_ON or L.BARS_OFF)
end

-- Settings that show at once: colors and the extra bar.
local function ApplyDisplay()
  ns.ApplyColors()
  ns.ApplyHud()
end

function ns.Reset()
  ns.ResetSettings()
  ns.ResetWindows()
  ns.SetMinimapButtonShown(true)
  ns.SetDebugShown(false)
  ns.FitModel()
  ns.ApplyBars()
  ApplyDisplay()
  ns.Print(L.RESET_DONE)
end

-- Forgetting everything learned: asks first.
function ns.AskForget()
  if StaticPopup_Show then
    StaticPopup_Show("PULLRADAR_FORGET")
  else
    Forget()
  end
end

-- Esc > Options > AddOns > PullRadar: just a button that opens the window (OptionsWindow.lua).
local function BuildPanel()
  local category, layout = Settings.RegisterVerticalLayoutCategory("PullRadar")
  layout:AddInitializer(CreateSettingsButtonInitializer(L.OPT_OPEN, L.OPT_OPEN_BUTTON, function() ns.OpenOptions(true) end,
    L.OPT_OPEN, true))
  Settings.RegisterAddOnCategory(category)
end

-- Adds that entry. If the client's options work differently, there is none; /pr and the
-- minimap button still open the window.
function ns.CreateOptions()
  if StaticPopupDialogs then
    StaticPopupDialogs["PULLRADAR_FORGET"] = {
      text = L.OPT_FORGET_CONFIRM,
      button1 = YES or "Yes",
      button2 = NO or "No",
      OnAccept = Forget,
      timeout = 0,
      whileDead = true,
      hideOnEscape = true,
      preferredIndex = 3,
    }
  end
  if Settings and Settings.RegisterVerticalLayoutCategory then
    pcall(BuildPanel)
  end
end

---------------------------------------------------------------------------
-- Slash commands
---------------------------------------------------------------------------

-- The chat box cuts lines at 255 characters; "/pr import " plus this much may be cut off.
local CHAT_IMPORT_LIMIT = 240

-- Commands that just turn a setting on or off
local TOGGLES = { focus = "focusOnly", sound = "warnSound", flash = "warnFlash", colors = "colorblind",
                  hud = "hud", chain = "showLinks" }

local function ReadNumber(arg, minValue, maxValue)
  local number = tonumber((arg:gsub(",", ".")))
  if not ns.Number(number, minValue, maxValue) then
    return nil
  end
  return number
end

SLASH_PULLRADAR1 = "/pullradar"
SLASH_PULLRADAR2 = "/pr"
SlashCmdList.PULLRADAR = function(msg)
  local db = ns.db
  if not db then
    return
  end
  local cmd, arg = msg:match("^%s*(%S*)%s*(.-)%s*$")
  cmd = (cmd or ""):lower()
  arg = arg or ""

  if cmd == "" or cmd == "options" or cmd == "config" then
    ns.OpenOptions()
  elseif cmd == "help" then
    ns.PrintHelp()
  elseif cmd == "status" then
    PrintStatus()
  elseif cmd == "on" then
    ns.ToggleBars(true)
  elseif cmd == "off" then
    ns.ToggleBars(false)
  elseif cmd == "minimap" then
    ns.SetMinimapButtonShown(not ns.IsMinimapButtonShown())
    ns.Print(ns.IsMinimapButtonShown() and L.MINIMAP_SHOWN or L.MINIMAP_HIDDEN)
  elseif cmd == "move" then
    ns.ToggleMoving()
  elseif TOGGLES[cmd] then
    local key = TOGGLES[cmd]
    db[key] = not db[key]
    ApplyDisplay()
    ns.Print(string.format(L["TOGGLED_" .. cmd:upper()], db[key] and L.ON or L.OFF))
  elseif cmd == "debug" then
    ns.SetDebugShown(not db.debug)
    ns.Print(string.format(L.TOGGLED_DEBUG, db.debug and L.ON or L.OFF))
  elseif cmd == "export" then
    ns.ShowExport()
  elseif cmd == "import" then
    if arg == "" then
      ns.ShowImport()
    elseif #arg >= CHAT_IMPORT_LIMIT then
      -- the chat box cuts lines at 255 characters: this export may be incomplete
      ns.Print(L.IMPORT_TOO_LONG)
      ns.ShowImport()
    else
      ns.ReportImport(ns.ImportString(arg))
    end
  elseif cmd == "lead" then
    local number = ReadNumber(arg, 5, 40)
    if number then
      db.leadDistance = number
      ns.Print(string.format(L.LEAD_SET, ns.Num(number)))
    else
      ns.Print(L.LEAD_INVALID)
    end
  elseif cmd == "size" then
    local number = ReadNumber(arg, 0.5, 3)
    if number then
      db.scale = number
      ns.ApplyBars()
      ns.Print(string.format(L.SIZE_SET, string.format("%g", number)))
    else
      ns.Print(L.SIZE_INVALID)
    end
  elseif cmd == "height" then
    local number = ReadNumber(arg, -50, 100)
    if number then
      db.offsetY = number
      ns.ApplyBars()
      ns.Print(string.format(L.HEIGHT_SET, string.format("%g", number)))
    else
      ns.Print(L.HEIGHT_INVALID)
    end
  elseif cmd == "los" then
    ns.SetLos(ns.GetLosState() ~= "on")
  elseif cmd == "messages" then
    db.learnMessages = not db.learnMessages
    ns.Print(string.format(L.MESSAGES_SET, db.learnMessages and L.ON or L.OFF))
  elseif cmd == "base" then
    local number = ReadNumber(arg, 5, 45)
    if number then
      db.baseRadius = number
      ns.FitModel()
      ns.Print(string.format(L.BASE_SET, ns.Num(number)))
    else
      ns.Print(L.BASE_INVALID)
    end
  elseif cmd == "forget" then
    Forget()
  elseif cmd == "reset" then
    ns.Reset()
  else
    ns.PrintHelp()
  end
end

---------------------------------------------------------------------------
-- Addon compartment (the addon menu at the minimap); names are set in the TOC
---------------------------------------------------------------------------

function PullRadar_OnAddonCompartmentClick()
  ns.OpenOptions()
end

function PullRadar_OnAddonCompartmentEnter(_, menuButtonFrame)
  if not GameTooltip or not ns.db then
    return
  end
  GameTooltip:SetOwner(menuButtonFrame or UIParent, menuButtonFrame and "ANCHOR_LEFT" or "ANCHOR_CURSOR")
  GameTooltip:SetText(ns.TITLE)
  for _, line in ipairs(ns.StatusLines()) do
    GameTooltip:AddLine(line, 1, 1, 1, true)
  end
  GameTooltip:AddLine(L.COMPARTMENT_CLICK, 0.6, 0.6, 0.6)
  GameTooltip:Show()
end

function PullRadar_OnAddonCompartmentLeave()
  if GameTooltip then
    GameTooltip:Hide()
  end
end
