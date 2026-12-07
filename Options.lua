-- Options: the panel in Esc > Options > AddOns, slash commands (/pr, /pullradar)
-- and the entry in the minimap addon menu (addon compartment).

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
    lines[2] = string.format(L.NOTHING_LEARNED, ns.Num(db.baseRadius))
  else
    lines[2] = string.format(L.LEARNED_FROM, model.n, ns.Num(ns.PredictRadius(0)), ns.Num(model.b))
  end
  if model.safe > 0 or model.builtin > 0 then
    lines[#lines + 1] = string.format(L.LEARNED_EXTRA, model.safe, model.builtin)
  end
  if model.loot > 0 then
    lines[#lines + 1] = string.format(L.LOOT_STATUS, ns.Num(model.lootBonus), model.loot, ns.LOOT_MIN_SAMPLES)
  end
  return lines
end

local function PrintStatus()
  for _, line in ipairs(ns.StatusLines()) do
    ns.Print(line)
  end
end

local function PrintHelp()
  for _, line in ipairs(L.HELP) do
    ns.Print(line)
  end
end

---------------------------------------------------------------------------
-- Options panel
---------------------------------------------------------------------------

local settingVariables = {}

-- Tells an open options panel that values changed (e.g. after /pr reset).
local function RefreshPanel()
  if Settings and Settings.NotifyUpdate then
    for _, variable in ipairs(settingVariables) do
      pcall(Settings.NotifyUpdate, variable)
    end
  end
end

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
  RefreshPanel()
  ns.Print(enable and L.BARS_ON or L.BARS_OFF)
end

local function Reset()
  ns.ResetSettings()
  ns.SetMinimapButtonShown(true)
  ns.SetDebugShown(false)
  ns.FitModel()
  ns.ApplyLayoutToAll()
  RefreshPanel()
  ns.Print(L.RESET_DONE)
end

local function BuildPanel()
  local db = ns.db
  local category, layout = Settings.RegisterVerticalLayoutCategory("PullRadar")
  ns.settingsCategory = category

  -- Headers and buttons are extras: if the client's API differs, skip them quietly.
  local function Header(text)
    if layout and CreateSettingsListSectionHeaderInitializer then
      pcall(function() layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(text)) end)
    end
  end

  local function Proxy(key, name, default, getValue, setValue)
    local variable = "PULLRADAR_" .. key
    settingVariables[#settingVariables + 1] = variable
    return Settings.RegisterProxySetting(category, variable, type(default), name, default, getValue, setValue)
  end

  local function Checkbox(key, name, tooltip, getValue, setValue, default)
    if default == nil then
      default = ns.DEFAULTS[key] or false
    end
    local setting = Proxy(key, name, default, getValue, setValue)
    Settings.CreateCheckbox(category, setting, tooltip)
  end

  local function Slider(key, name, tooltip, minValue, maxValue, step, format, onChange)
    local function round(value) return math.floor(value / step + 0.5) * step end
    local setting = Proxy(key, name, ns.DEFAULTS[key],
      function() return db[key] end,
      function(value)
        db[key] = round(value)
        if onChange then
          onChange()
        end
      end)
    local options = Settings.CreateSliderOptions(minValue, maxValue, step)
    if MinimalSliderWithSteppersMixin and MinimalSliderWithSteppersMixin.Label then
      pcall(options.SetLabelFormatter, options, MinimalSliderWithSteppersMixin.Label.Right, function(value)
        return string.format(format, value)
      end)
    end
    Settings.CreateSlider(category, setting, options, tooltip)
  end

  local function Button(name, buttonText, tooltip, onClick)
    if layout and CreateSettingsButtonInitializer then
      pcall(function()
        layout:AddInitializer(CreateSettingsButtonInitializer(name, buttonText, onClick, tooltip, true))
      end)
    end
  end

  local function Toggle(key, name, tooltip)
    Checkbox(key, name, tooltip, function() return db[key] end, function(value) db[key] = value end)
  end

  Header(L.SECTION_DISPLAY)
  Toggle("enabled", L.OPT_ENABLED, L.OPT_ENABLED_TIP)
  Toggle("focusOnly", L.OPT_FOCUS, L.OPT_FOCUS_TIP)
  Slider("leadDistance", L.OPT_LEAD, L.OPT_LEAD_TIP, 5, 40, 1, L.FORMAT_YARDS)
  Slider("scale", L.OPT_SIZE, L.OPT_SIZE_TIP, 0.5, 3, 0.1, L.FORMAT_SCALE, ns.ApplyLayoutToAll)
  Slider("offsetY", L.OPT_HEIGHT, L.OPT_HEIGHT_TIP, -50, 100, 1, "%d", ns.ApplyLayoutToAll) -- (as /pr height)
  if ns.GetLosState() then
    Checkbox("los", L.OPT_LOS, L.OPT_LOS_TIP,
      function() return ns.GetLosState() == "on" end,
      function(value) ns.SetLos(value) end)
  end
  Checkbox("minimap", L.OPT_MINIMAP, L.OPT_MINIMAP_TIP,
    function() return ns.IsMinimapButtonShown() end,
    function(value) ns.SetMinimapButtonShown(value) end, true)

  Header(L.SECTION_WARNINGS)
  Toggle("warnSound", L.OPT_SOUND, L.OPT_SOUND_TIP)
  Toggle("warnFlash", L.OPT_FLASH, L.OPT_FLASH_TIP)

  Header(L.SECTION_LEARNING)
  Toggle("learnMessages", L.OPT_MESSAGES, L.OPT_MESSAGES_TIP)
  Slider("baseRadius", L.OPT_BASE, L.OPT_BASE_TIP, 5, 45, 1, L.FORMAT_YARDS, ns.FitModel)
  Button(L.OPT_EXPORT, L.OPT_EXPORT_BUTTON, L.OPT_EXPORT_TIP, function() ns.ShowExport() end)
  Button(L.OPT_IMPORT, L.OPT_IMPORT_BUTTON, L.OPT_IMPORT_TIP, function() ns.ShowImport() end)
  Button(L.OPT_FORGET, L.OPT_FORGET_BUTTON, L.OPT_FORGET_TIP, function()
    if StaticPopup_Show then
      StaticPopup_Show("PULLRADAR_FORGET")
    else
      Forget()
    end
  end)
  Button(L.OPT_RESET, L.OPT_RESET_BUTTON, L.OPT_RESET_TIP, Reset)

  Header(L.SECTION_TROUBLESHOOTING)
  Checkbox("debug", L.OPT_DEBUG, L.OPT_DEBUG_TIP,
    function() return db.debug end,
    function(value) ns.SetDebugShown(value) end)

  Settings.RegisterAddOnCategory(category)
end

-- Builds the options panel. A changed panel API must never break the bars,
-- so any error here only means "no panel" (slash commands still work).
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
    local ok = pcall(BuildPanel)
    if not ok then
      ns.settingsCategory = nil
    end
  end
end

function ns.OpenOptions()
  local category = ns.settingsCategory
  if category and Settings and Settings.OpenToCategory then
    if pcall(Settings.OpenToCategory, category:GetID()) then
      return
    end
  end
  PrintHelp()
end

---------------------------------------------------------------------------
-- Slash commands
---------------------------------------------------------------------------

-- The chat box cuts lines at 255 characters; "/pr import " plus this much may be cut off.
local CHAT_IMPORT_LIMIT = 240

local function ReadNumber(arg, minValue, maxValue)
  local number = tonumber((arg:gsub(",", ".")))
  if not number or number < minValue or number > maxValue then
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
    PrintHelp()
  elseif cmd == "status" then
    PrintStatus()
  elseif cmd == "on" then
    ns.ToggleBars(true)
  elseif cmd == "off" then
    ns.ToggleBars(false)
  elseif cmd == "minimap" then
    ns.SetMinimapButtonShown(not ns.IsMinimapButtonShown())
    RefreshPanel()
    ns.Print(ns.IsMinimapButtonShown() and L.MINIMAP_SHOWN or L.MINIMAP_HIDDEN)
  elseif cmd == "focus" or cmd == "sound" or cmd == "flash" then
    local key = ({ focus = "focusOnly", sound = "warnSound", flash = "warnFlash" })[cmd]
    db[key] = not db[key]
    RefreshPanel()
    ns.Print(string.format(L["TOGGLED_" .. cmd:upper()], db[key] and L.ON or L.OFF))
  elseif cmd == "debug" then
    ns.SetDebugShown(not db.debug)
    RefreshPanel()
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
      RefreshPanel()
      ns.Print(string.format(L.LEAD_SET, ns.Num(number)))
    else
      ns.Print(L.LEAD_INVALID)
    end
  elseif cmd == "size" then
    local number = ReadNumber(arg, 0.5, 3)
    if number then
      db.scale = number
      ns.ApplyLayoutToAll()
      RefreshPanel()
      ns.Print(string.format(L.SIZE_SET, string.format("%g", number)))
    else
      ns.Print(L.SIZE_INVALID)
    end
  elseif cmd == "height" then
    local number = ReadNumber(arg, -50, 100)
    if number then
      db.offsetY = number
      ns.ApplyLayoutToAll()
      RefreshPanel()
      ns.Print(string.format(L.HEIGHT_SET, string.format("%g", number)))
    else
      ns.Print(L.HEIGHT_INVALID)
    end
  elseif cmd == "los" then
    ns.SetLos(ns.GetLosState() ~= "on")
    RefreshPanel()
  elseif cmd == "messages" then
    db.learnMessages = not db.learnMessages
    RefreshPanel()
    ns.Print(string.format(L.MESSAGES_SET, db.learnMessages and L.ON or L.OFF))
  elseif cmd == "base" then
    local number = ReadNumber(arg, 5, 45)
    if number then
      db.baseRadius = number
      ns.FitModel()
      RefreshPanel()
      ns.Print(string.format(L.BASE_SET, ns.Num(number)))
    else
      ns.Print(L.BASE_INVALID)
    end
  elseif cmd == "forget" then
    Forget()
  elseif cmd == "reset" then
    Reset()
  else
    PrintHelp()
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
