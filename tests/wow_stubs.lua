-- A minimal simulated WoW API, just enough to run PullRadar outside the game.
-- run.py loads this first, then the addon files from PullRadar.toc, then a scenario.

-- Loads the addon files in TOC order with a shared namespace, like the game does.
function LoadAddon()
  local ns = {}
  for _, path in ipairs(ADDON_FILES) do
    assert(loadfile(path))(ADDON_NAME, ns)
  end
  return ns
end
OUTPUT = {}
function print(...)
  local parts = {}
  for i = 1, select("#", ...) do parts[#parts + 1] = tostring(select(i, ...)) end
  OUTPUT[#OUTPUT + 1] = table.concat(parts, " ")
end

function wipe(t) for k in pairs(t) do t[k] = nil end return t end
SlashCmdList = {}
NOW = 1000
function GetTime() return NOW end

SECRET = setmetatable({}, { __tostring = function() return "<secret>" end })
function issecretvalue(v) return v == SECRET end

-- Frames
local allFrames = {}
ALL_FRAMES = allFrames
local function newRegion()
  local r = { points = {}, shown = true }
  function r:SetPoint(...) self.points[#self.points + 1] = { ... } end
  function r:ClearAllPoints() self.points = {} end
  function r:Show() self.shown = true end
  function r:Hide() self.shown = false end
  function r:IsShown() return self.shown end
  function r:IsVisible() return self.shown and (self.parent == nil or self.parent:IsVisible()) end
  r._alpha = 1
  function r:SetAlpha(a) self._alpha = a end
  function r:GetAlpha() return self._alpha end
  function r:SetSize(w, h) self.width, self.height = w, h end
  function r:SetHeight(h) self.height = h end
  function r:SetWidth(w) self.width = w end
  function r:GetScale() return self.scale or 1 end
  function r:SetToplevel() end
  function r:SetMaxLines(n) self.maxLines = n end
  function r:GetStringWidth() return 6 * #(self:GetText() or "") end
  function r:EnableMouseWheel() end
  function r:GetTextWidth() return 6 * #(self:GetText() or "") end
  function r:SetID(id) self.id = id end
  function r:SetChecked(on) self.checked = on end
  function r:GetChecked() return self.checked end
  function r:SetTexture(t) self.texturePath = t end
  function r:SetVertexColor(r_, g, b, a) self.vertexColor = { r_, g, b, a } end
  function r:SetBlendMode(m) self.blend = m end
  function r:SetGradient(orientation, c1, c2) self.gradient = { orientation, c1, c2 } end
  -- used by LibDBIcon
  function r:GetParent() return self.parent end
  function r:SetMovable() end
  function r:EnableMouse(on) self.mouseEnabled = on end
  function r:SetWordWrap() end
  function r:StartMoving() end
  function r:StopMovingOrSizing() end
  function r:SetClampedToScreen() end
  function r:SetBackdrop() end
  function r:SetBackdropColor() end
  function r:SetBackdropBorderColor() end
  function r:SetJustifyH() end
  function r:SetJustifyV() end
  -- EditBox / Button text (FontStrings keep their own SetText/GetText)
  function r:SetText(t) self._text = t end
  function r:GetText() return self._text end
  function r:SetAutoFocus() end
  function r:SetMaxLetters() end
  function r:HighlightText() self.highlighted = true end
  function r:SetFocus() self.focused = true end
  function r:ClearFocus() self.focused = false end
  function r:SetFrameStrata(strata) self.strata = strata end
  function r:SetFixedFrameStrata() end
  function r:SetFrameLevel(level) self.level = level end
  function r:GetFrameLevel() return self.level or 1 end
  function r:SetFixedFrameLevel() end
  function r:RegisterForClicks() end
  function r:RegisterForDrag() end
  function r:SetHighlightTexture() end
  function r:SetNormalTexture() end
  function r:SetPushedTexture() end
  function r:LockHighlight() end
  function r:UnlockHighlight() end
  function r:SetTexCoord(...) self.texCoord = { ... } end
  function r:GetVertexColor() return 1, 1, 1 end
  function r:HookScript(name, fn) self.hooks = self.hooks or {}; self.hooks[name] = fn end
  function r:GetWidth() return self.width or 140 end
  function r:GetHeight() return self.height or 140 end
  function r:GetCenter() return 500, 400 end
  function r:GetEffectiveScale() return 1 end
  function r:AddLine(text) self.lines = self.lines or {}; self.lines[#self.lines + 1] = text end
  function r:SetOwner() self.lines = {} end
  function r:CreateAnimationGroup()
    local anim = {}
    for _, m in ipairs({ "SetOrder", "SetDuration", "SetFromAlpha", "SetToAlpha", "SetStartDelay" }) do anim[m] = function() end end
    local group = { CreateAnimation = function() return anim end }
    for _, m in ipairs({ "SetToFinalAlpha", "Play", "Stop" }) do group[m] = function() end end
    return group
  end
  return r
end
function CreateColor(r, g, b, a) return { r = r, g = g, b = b, a = a } end
function CreateFrame(frameType, name, parent)
  local f = newRegion()
  if name then _G[name] = f end
  f.parent = parent
  f.events = {}
  f.scripts = {}
  f.scale = 1
  function f:RegisterEvent(e) self.events[e] = true end
  function f:RegisterUnitEvent(e, unit) self.events[e] = true end
  function f:UnregisterEvent(e) self.events[e] = nil end
  function f:SetScript(k, fn) self.scripts[k] = fn end
  function f:SetSize(w, h) self.width, self.height = w, h end
  function f:SetScale(s) self.scale = s end
  function f:GetParent() return self.parent end
  function f:SetAllPoints(target) self.allPoints = target end
  function f:CreateTexture()
    local t = newRegion()
    t.parent = self
    function t:SetAllPoints(target) self.allPoints = target end
    function t:SetColorTexture(r, g, b, a) self.color = { r, g, b, a } end
    return t
  end
  -- StatusBar
  function f:SetMinMaxValues(lo, hi) self.min, self.max = lo, hi end
  function f:SetValue(v)
    local changed = self.value ~= v
    self.value = v
    if changed and self.scripts.OnValueChanged then self.scripts.OnValueChanged(self, v) end
  end
  -- Slider
  function f:SetOrientation() end
  function f:SetValueStep(step) self.step = step end
  function f:SetObeyStepOnDrag() end
  function f:SetThumbTexture(tex) self.thumb = self.thumb or self:CreateTexture(); self.thumb:SetTexture(tex) end
  function f:GetThumbTexture() return self.thumb end
  function f:GetValue() return self.value end
  function f:SetStatusBarTexture(tex) self.texture = tex; self.statusTexture = self.statusTexture or self:CreateTexture() end
  function f:GetStatusBarTexture() return self.statusTexture end
  function f:SetStatusBarColor(r, g, b) self.barColor = { r, g, b } end
  function f:CreateFontString()
    local fs = newRegion()
    self.fontStrings = self.fontStrings or {}
    self.fontStrings[#self.fontStrings + 1] = fs
    fs.font, fs.size, fs.flags = "Fonts\\FRIZQT__.TTF", 10, ""
    function fs:GetFont() return self.font, self.size, self.flags end
    function fs:SetFont(font, size, flags) self.font, self.size, self.flags = font, size, flags end
    function fs:SetText(t) self.text = t end
    function fs:GetText() return self.text end
    function fs:SetTextColor(r, g, b) self.color = { r, g, b } end
    return fs
  end
  allFrames[#allFrames + 1] = f
  return f
end
function FireEvent(event, ...)
  for _, f in ipairs(allFrames) do
    if f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event, ...) end
  end
end
function Tick(seconds)
  NOW = NOW + seconds
  for _, f in ipairs(allFrames) do
    if f.scripts.OnUpdate then f.scripts.OnUpdate(f, seconds) end
  end
end

-- Items: which exist, which are loaded, and their range
ITEM_RANGE = {}       -- [itemID] = range
ITEM_EXISTS = {}      -- [itemID] = true
ITEM_CACHED = {}      -- [itemID] = true
ITEM_REQUESTED = {}   -- [itemID] = true
C_Item = {}
function C_Item.DoesItemExistByID(id) return ITEM_EXISTS[id] or false end
function C_Item.IsItemDataCachedByID(id) return ITEM_CACHED[id] or false end
function C_Item.RequestLoadItemDataByID(id) ITEM_REQUESTED[id] = true end
function C_Item.GetItemInfo(id) if ITEM_CACHED[id] then return "Item" .. id end end
-- Edge-to-edge distance: geometric with coordinates (mob x/y/reach, player x/y), else data.distance
function EdgeDistance(u)
  if u.x and PLAYER.x then
    local dx, dy = u.x - PLAYER.x, u.y - PLAYER.y
    return math.sqrt(dx * dx + dy * dy) - (u.reach or 0)
  end
  return u.distance
end
function C_Item.IsItemInRange(id, unit)
  local u = UNITS[unit]
  if not u or not ITEM_RANGE[id] then return nil end
  if u.secretRange then return SECRET end
  return EdgeDistance(u) <= ITEM_RANGE[id]
end
function ServerDeliversItems()
  for id in pairs(ITEM_REQUESTED) do ITEM_CACHED[id] = true end
end

-- Units
PLAYER = { level = 30, dead = false, combat = false }
UNITS = {}   -- [token] = { level, canAttack, isPlayer, controlled, dead, reaction, combat, distance, plate }
local function U(unit) return UNITS[unit] end
function UnitLevel(unit) if unit == "player" then return PLAYER.level end return U(unit).level end
function UnitCanAttack(a, unit) return U(unit).canAttack end
function UnitIsPlayer(unit) return U(unit).isPlayer end
function UnitPlayerControlled(unit) return U(unit).controlled end
function UnitIsDeadOrGhost(unit)
  if unit == "player" then return PLAYER.dead end
  if NAMED_UNITS[unit] then return NAMED_UNITS[unit].dead == true end
  return U(unit).dead
end
function UnitReaction(unit) return U(unit).reaction end
function UnitAffectingCombat(unit) if unit == "player" then return PLAYER.combat end return U(unit).combat end
-- "nameplate3target" -> target of nameplate3 (data.target: "player", "pet" or nil;
-- data.hiddenTarget: the game hides it, as inside instances)
function UnitIsUnit(a, b)
  if b == "target" and UNITS[a] then return UNITS[a].isTarget == true end
  if b == "mouseover" and UNITS[a] then return UNITS[a].isMouseover == true end
  local base = a:match("^(.-)target$")
  if base and UNITS[base] then
    if UNITS[base].hiddenTarget then return SECRET end
    return UNITS[base].target == b
  end
  return a == b
end
function UnitThreatSituation(player, unit)
  local u = UNITS[unit]
  if u and u.threatOnPlayer then return u.threatRank or 3 end
  return nil
end

-- Player position: only when PLAYER.x is set (otherwise unreadable, like in instances).
-- PLAYER.hidden: you stand at PLAYER.x/y (distances use it) but the game does not tell.
function UnitPosition(unit)
  if unit == "player" and PLAYER.x and not PLAYER.hidden then return PLAYER.y, PLAYER.x, 0, PLAYER.instance or 1 end
  return nil
end
C_Map = { GetBestMapForUnit = function() return nil end }

-- Game settings (CVars) and combat lockdown
CVARS = { nameplateOccludedAlphaMult = "1" }
C_CVar = {}
function C_CVar.GetCVar(name) return CVARS[name] end
function C_CVar.SetCVar(name, value)
  if CVARS[name] == nil then return false end
  CVARS[name] = tostring(value)
  return true
end
function InCombatLockdown() return PLAYER.combat end

C_NamePlate = {}
function C_NamePlate.GetNamePlateForUnit(unit) return UNITS[unit] and UNITS[unit].plate end
function C_NamePlate.GetNamePlates()
  local list = {}
  for _, u in pairs(UNITS) do if u.plate then list[#list + 1] = u.plate end end
  return list
end
function AddMob(token, data)
  local plate = CreateFrame("Frame", nil, nil)
  plate.namePlateUnitToken = token
  data.plate = plate
  if data.canAttack == nil then data.canAttack = true end
  if data.isPlayer == nil then data.isPlayer = false end
  if data.controlled == nil then data.controlled = false end
  if data.dead == nil then data.dead = false end
  if data.reaction == nil then data.reaction = 2 end
  if data.combat == nil then data.combat = false end
  UNITS[token] = data
  return plate
end

-- Settings API (options panel), recorded so tests can inspect and drive it
SETTINGS = { categories = {}, settings = {}, initializers = {}, registered = {}, notified = 0 }
Settings = {}
function Settings.RegisterVerticalLayoutCategory(name)
  local category = { name = name, GetID = function() return 42 end }
  local layout = { AddInitializer = function(_, init) SETTINGS.initializers[#SETTINGS.initializers + 1] = init end }
  SETTINGS.categories[#SETTINGS.categories + 1] = category
  return category, layout
end
function Settings.RegisterProxySetting(category, variable, varType, name, default, getValue, setValue)
  local setting = { variable = variable, varType = varType, name = name, default = default }
  function setting:GetValue() return getValue() end
  function setting:SetValue(value) setValue(value) end
  SETTINGS.settings[variable] = setting
  return setting
end
function Settings.CreateCheckbox(category, setting, tooltip) setting.kind = "checkbox"; setting.tooltip = tooltip end
function Settings.CreateSliderOptions(minValue, maxValue, step)
  local options = { min = minValue, max = maxValue, step = step }
  function options:SetLabelFormatter(labelType, formatter) self.formatter = formatter end
  return options
end
function Settings.CreateSlider(category, setting, options, tooltip) setting.kind = "slider"; setting.options = options end
function Settings.RegisterAddOnCategory(category) SETTINGS.registered[#SETTINGS.registered + 1] = category end
function Settings.OpenToCategory(id) SETTINGS.opened = id end
function Settings.NotifyUpdate() SETTINGS.notified = SETTINGS.notified + 1 end
MinimalSliderWithSteppersMixin = { Label = { Right = "Right" } }
function CreateSettingsListSectionHeaderInitializer(text) return { kind = "header", text = text } end
function CreateSettingsButtonInitializer(name, buttonText, onClick, tooltip) return { kind = "button", name = name, onClick = onClick } end
StaticPopupDialogs = {}
function StaticPopup_Show(name) SETTINGS.popup = name end
YES, NO = "Yes", "No"

-- Tooltip
GameTooltip = { lines = {}, shown = false }
function GameTooltip:SetOwner(owner, anchor) self.owner, self.anchor, self.lines = owner, anchor, {} end
function GameTooltip:SetText(text) self.title = text end
function GameTooltip:AddLine(text) self.lines[#self.lines + 1] = text end
function GameTooltip:Show() self.shown = true end
function GameTooltip:Hide() self.shown = false end
UIParent = CreateFrame("Frame")

-- Minimap and helpers used by the embedded libraries
Minimap = CreateFrame("Frame")
function GetCursorPosition() return 560, 460 end
function securecallfunction(fn, ...) return fn(...) end

-- Stealth, mob speed, sounds, clock and other globals used by the newer features
function IsStealthed() return PLAYER.stealthed == true end
function GetUnitSpeed(unit)
  if unit == "player" then return PLAYER.speed or 0, 7, 7, 4.72 end
  local u = UNITS[unit]
  return u and u.speed or 0, 7, 7, 4.72
end
SOUNDS = {}
SOUNDKIT = { UI_RAID_BOSS_WHISPER_WARNING = 37881, RAID_WARNING = 8959 }
function PlaySound(kit, channel) SOUNDS[#SOUNDS + 1] = kit end
date = os.date
UISpecialFrames = {}
CLOSE = "Close"

-- Client language (TEST_LOCALE lets a test pick one)
function GetLocale() return TEST_LOCALE or "enUS" end

-- Context for the pull log
function time() return math.floor(NOW) end
function GetRealZoneText() return "Elwynn Forest" end
function GetSubZoneText() return "Jasperlode Mine" end
function UnitName(unit)
  if unit == "player" then return "Hero" end
  local u = UNITS[unit] or NAMED_UNITS[unit]
  if not u then return nil end
  return u.name or "Mob"
end
-- Your target, mouseover, focus and soft targets by token (e.g. NAMED_UNITS.target =
-- { name = "Kobold", dead = false }), and group members by name (GROUP_MEMBERS["Ally"] = true)
NAMED_UNITS = {}
GROUP_MEMBERS = {}
function UnitExists(unit)
  return unit == "player" or UNITS[unit] ~= nil or NAMED_UNITS[unit] ~= nil or GROUP_MEMBERS[unit] == true
end
function IsInInstance() return PLAYER.instanceType ~= nil, PLAYER.instanceType or "none" end
function GetNormalizedRealmName() return "HomeRealm" end
function UnitOnTaxi() return PLAYER.taxi == true end
function UnitGUID(unit) local u = UNITS[unit]; return u and u.guid end
function UnitOwnerGUID(unit) local u = UNITS[unit]; return u and u.ownerGUID end
function UnitIsOwnerOrControllerOfUnit(owner, unit)
  local u = UNITS[unit]
  if u and u.controller == SECRET then return SECRET end
  return u and u.controller == owner
end
-- data.type: number of the creature type (7, humanoid, unless told otherwise; false: hidden)
function UnitCreatureType(unit)
  local u = UNITS[unit]
  if u and u.type == false then return nil end
  return "Humanoid", u and u.type or 7
end
function UnitCreatureFamily(unit) local u = UNITS[unit]; return u and u.family end
function UnitClassification(unit) local u = UNITS[unit]; return u and u.cls or "normal" end

-- Network latency (bandwidth in, out, home latency, world latency)
function GetNetStats() return 0, 0, 40, 80 end

-- Addon messages and group state for the version check
SENT = {}
GROUP = { raid = false, party = false, guild = false }
C_ChatInfo = {}
function C_ChatInfo.RegisterAddonMessagePrefix(prefix) return true end
function C_ChatInfo.SendAddonMessage(prefix, text, channel) SENT[#SENT + 1] = { prefix, text, channel } end
C_AddOns = { GetAddOnMetadata = function(addon, field) if field == "Version" then return TEST_VERSION or "1.0.0" end end }
function IsInRaid() return GROUP.raid end
function IsInGroup() return GROUP.party or GROUP.raid end
function IsInGuild() return GROUP.guild end
