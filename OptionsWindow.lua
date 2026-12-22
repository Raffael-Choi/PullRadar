-- The options window (/pr, or left-click on the minimap button), in the look of the game's own
-- windows: what PullRadar learned and its settings on five tabs. Built when it is first opened.

local _, ns = ...
local L, UI = ns.L, ns.UI

local NAME = "PullRadarOptionsFrame"
local WIDTH, HEIGHT, PAD = 680, 590, 16
local TOP = 66                      -- height above the pages: title bar and page title
local CONTENT = WIDTH - 2 * PAD
local ROW_HEIGHT, HEADING_HEIGHT, GAP = 48, 30, 8
local INDENT = 40                   -- left of the names of settings: room for check boxes
local REFRESH_INTERVAL = 0.5        -- seconds between two updates while the window is open
-- The tabs below the window; the first of these the client knows is used.
local TAB_TEMPLATES = { "PanelTabButtonTemplate", "CharacterFrameTabButtonTemplate", "UIPanelButtonTemplate" }

local CHART_FIRST, CHART_LAST = -6, 4   -- level differences in the chart
local CHART_HEIGHT = 104                -- of its tallest column
local CHART_OWN, CHART_GUESS = { 0.95, 0.68, 0.1 }, { 0.4, 0.4, 0.4 }
local RECENT_PULLS = 5
local RECENT_RESULTS = { learned = true, loot = true, stealth = true }
local PREVIEW_HEIGHT = 90
local PREVIEW_SECONDS = 6               -- one round of the preview

local window, pageTitle, broken
local pages = {}                    -- { name, frame, button }
local refreshers = {}               -- functions that bring something in the window up to date
local previews = {}                 -- functions, called every frame: update(0 to 1)
local sinceRefresh = 0

ns.optionControls = {}              -- [name] = check box, slider or button
ns.optionPages = pages

local function OnRefresh(func)
  refreshers[#refreshers + 1] = func
end

local function Refresh()
  for _, func in ipairs(refreshers) do
    func()
  end
end

---------------------------------------------------------------------------
-- Pages and rows
---------------------------------------------------------------------------

local function SelectPage(index)
  for i, page in ipairs(pages) do
    if i == index then
      page.frame:Show()
    else
      page.frame:Hide()
    end
  end
  pageTitle:SetText(pages[index].name)
  if PanelTemplates_SetTab then
    PanelTemplates_SetTab(window, index)
  end
end

local function CreateTab(index)
  for _, template in ipairs(TAB_TEMPLATES) do
    local ok, tab = pcall(CreateFrame, "Button", NAME .. "Tab" .. index, window, template)
    if ok then
      return tab
    end
  end
end

local function AddPage(name)
  local index = #pages + 1
  local frame = CreateFrame("Frame", nil, window)
  frame:SetPoint("TOPLEFT", window, "TOPLEFT", PAD, -TOP)
  frame:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -PAD, PAD)
  frame.used = 0 -- height taken so far

  local tab = CreateTab(index)
  tab:SetID(index)
  tab:SetText(name)
  if PanelTemplates_TabResize then
    pcall(PanelTemplates_TabResize, tab, 0)
  end
  if index == 1 then
    tab:SetPoint("TOPLEFT", window, "BOTTOMLEFT", 14, 2)
  else
    tab:SetPoint("LEFT", pages[index - 1].button, "RIGHT", 2, 0)
  end
  tab:SetScript("OnClick", function() SelectPage(index) end)
  window.Tabs[index] = tab

  pages[index] = { name = name, frame = frame, button = tab }
  return frame
end

-- A dark box over the full width of a page, below what is already there.
local function AddGroup(page, height)
  local group = UI.Group(page)
  group:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -page.used)
  group:SetPoint("TOPRIGHT", page, "TOPRIGHT", 0, -page.used)
  group:SetHeight(height)
  page.used = page.used + height + GAP
  return group
end

local function AddHeading(page, name)
  local text = UI.Text(page, "GameFontNormalLarge")
  text:SetPoint("TOPLEFT", page, "TOPLEFT", 4, -page.used - 4)
  text:SetText(name)
  local line = page:CreateTexture(nil, "ARTWORK")
  line:SetColorTexture(0.6, 0.5, 0.35, 0.6)
  line:SetHeight(1)
  line:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -page.used - HEADING_HEIGHT + 4)
  line:SetPoint("TOPRIGHT", page, "TOPRIGHT", 0, -page.used - HEADING_HEIGHT + 4)
  page.used = page.used + HEADING_HEIGHT
end

-- One setting: its name in gold, the explanation below it. The explanation is cut after two
-- lines; pointing at the row shows all of it. space: room for the control on the right.
local function AddRow(page, key, name, tip, space, control)
  local row = CreateFrame("Frame", nil, page)
  row:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -page.used)
  row:SetPoint("TOPRIGHT", page, "TOPRIGHT", 0, -page.used)
  row:SetHeight(ROW_HEIGHT)
  page.used = page.used + ROW_HEIGHT

  local glow = row:CreateTexture(nil, "BACKGROUND")
  glow:SetColorTexture(1, 0.82, 0, 0.07)
  glow:SetPoint("TOPLEFT", row, "TOPLEFT", 0, -1)
  glow:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 0, 1)
  glow:Hide()
  local title = UI.Text(row, "GameFontNormal")
  title:SetPoint("TOPLEFT", row, "TOPLEFT", INDENT, -3)
  title:SetWidth(CONTENT - INDENT - space)
  title:SetWordWrap(false)
  title:SetText(name)
  local explanation = UI.Text(row, "GameFontHighlightSmall")
  explanation:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -1)
  explanation:SetWidth(CONTENT - INDENT - space)
  explanation:SetWordWrap(true)
  explanation:SetMaxLines(2)
  explanation:SetText(tip)

  row:EnableMouse(true)
  row:SetScript("OnEnter", function()
    glow:Show()
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    GameTooltip:SetText(name)
    GameTooltip:AddLine(tip, 1, 1, 1, true)
    GameTooltip:Show()
  end)
  row:SetScript("OnLeave", function()
    glow:Hide()
    GameTooltip:Hide()
  end)

  control = control(row)
  ns.optionControls[key] = control
  if control.Refresh then
    OnRefresh(control.Refresh)
  end
end

-- get and set are only needed for what is not simply ns.db[key].
local function AddCheck(page, key, name, tip, onChange, get, set)
  AddRow(page, key, name, tip, 16, function(row)
    local check = UI.Check(row, get or function() return ns.db[key] end, function(on)
      if set then
        set(on)
      else
        ns.db[key] = on
      end
      if onChange then
        onChange()
      end
    end)
    check:SetPoint("TOPLEFT", row, "TOPLEFT", 5, -5)
    return check
  end)
end

local function AddSlider(page, key, name, tip, minValue, maxValue, step, format, onChange)
  AddRow(page, key, name, tip, 270, function(row)
    local slider = UI.Slider(row, minValue, maxValue, step, format, function() return ns.db[key] end, function(value)
      ns.db[key] = value
      if onChange then
        onChange()
      end
    end)
    slider:SetPoint("RIGHT", row, "RIGHT", -70, 0)
    return slider
  end)
end

-- options: see UI.Choice.
local function AddChoice(page, key, name, tip, options, onChange)
  AddRow(page, key, name, tip, 270, function(row)
    local choice = UI.Choice(row, options, function() return ns.db[key] end, function(value)
      ns.db[key] = value
      onChange()
    end)
    choice:SetPoint("RIGHT", row, "RIGHT", -8, 0)
    return choice
  end)
end

local function AddButton(page, key, name, label, tip, onClick)
  AddRow(page, key, name, tip, 190, function(row)
    local button = UI.Button(row, label, onClick)
    button:SetPoint("RIGHT", row, "RIGHT", -8, 0)
    return button
  end)
end

---------------------------------------------------------------------------
-- Overview: what PullRadar learned
---------------------------------------------------------------------------

local function AddNumbers(page)
  local numbers = {
    { L.TILE_RADIUS, function() return ns.Num(ns.PredictRadius(0)) end },
    { L.TILE_PER_LEVEL, function() return ns.Num(ns.model.b) end },
    { L.TILE_PULLS, function() return ns.model.n end },
    { L.TILE_PASSES, function() return ns.model.passes end },
  }
  local group = AddGroup(page, 66)
  local width = CONTENT / #numbers
  for i, entry in ipairs(numbers) do
    local number = UI.Text(group, "GameFontNormalHuge")
    number:SetPoint("TOP", group, "TOPLEFT", (i - 0.5) * width, -10)
    local caption = UI.Text(group, "GameFontHighlightSmall")
    caption:SetPoint("TOP", group, "TOPLEFT", (i - 0.5) * width, -38)
    caption:SetWidth(width - 10)
    caption:SetJustifyH("CENTER")
    caption:SetText(entry[1])
    OnRefresh(function() number:SetText(tostring(entry[2]())) end)
  end
end

local function AddChart(page)
  local group = AddGroup(page, 194)
  local title = UI.Text(group, "GameFontNormal")
  title:SetPoint("TOPLEFT", group, "TOPLEFT", 14, -12)
  title:SetText(L.CHART_TITLE)
  local note = UI.Text(group, "GameFontHighlightSmall")
  note:SetPoint("TOPRIGHT", group, "TOPRIGHT", -14, -13)
  note:SetText(L.CHART_NOTE)

  local columns = {}
  local space = (CONTENT - 28) / (CHART_LAST - CHART_FIRST + 1)
  for diff = CHART_FIRST, CHART_LAST do
    local column = group:CreateTexture(nil, "ARTWORK")
    column:SetTexture("Interface\\TargetingFrame\\UI-StatusBar")
    column:SetPoint("BOTTOM", group, "BOTTOMLEFT", 14 + space * (diff - CHART_FIRST + 0.5), 30)
    local value = UI.Text(group, "GameFontHighlightSmall")
    value:SetPoint("BOTTOM", column, "TOP", 0, 3)
    local level = UI.Text(group, "GameFontNormalSmall")
    level:SetPoint("TOP", column, "BOTTOM", 0, -5)
    level:SetText(diff == 0 and "0" or string.format("%+d", diff))
    columns[diff] = { bar = column, value = value }
  end

  OnRefresh(function()
    local highest, own = 1, {}
    for diff in pairs(columns) do
      highest = math.max(highest, ns.PredictRadius(diff))
    end
    for _, sample in ipairs(ns.data.samples) do
      if not sample.excluded and sample.d >= 3 then own[sample.ld] = true end
    end
    for diff, column in pairs(columns) do
      local radius = ns.PredictRadius(diff)
      local color = own[diff] and CHART_OWN or CHART_GUESS
      column.bar:SetSize(space - 14, math.max(2, CHART_HEIGHT * radius / highest))
      column.bar:SetVertexColor(color[1], color[2], color[3], 1)
      column.value:SetText(ns.Num(radius))
    end
  end)
end

local function AddRecent(page)
  local group = AddGroup(page, 40 + RECENT_PULLS * 22)
  local title = UI.Text(group, "GameFontNormal")
  title:SetPoint("TOPLEFT", group, "TOPLEFT", 14, -12)
  title:SetText(L.RECENT_TITLE)
  local none = UI.Text(group, "GameFontHighlightSmall")
  none:SetPoint("TOPLEFT", group, "TOPLEFT", 14, -38)

  local lines = {}
  for i = 1, RECENT_PULLS do
    local y = -36 - (i - 1) * 22
    local line = {}
    for name, column in pairs({ mob = { 14, 230 }, level = { 260, 50 }, distance = { 320, 80 }, zone = { 410, 220 } }) do
      local text = UI.Text(group, name == "distance" and "GameFontNormalSmall" or "GameFontHighlightSmall")
      text:SetPoint("TOPLEFT", group, "TOPLEFT", column[1], y)
      text:SetWidth(column[2])
      text:SetWordWrap(false)
      line[name] = text
    end
    lines[i] = line
  end

  OnRefresh(function()
    local shown, log = 0, ns.db.log
    for i = #log, 1, -1 do
      local entry = log[i]
      if shown == RECENT_PULLS then break end
      local sameProfile = (entry.dungeon == true) == (ns.data == ns.db.dungeon)
      if sameProfile and not entry.forgotten and not entry.excluded
          and RECENT_RESULTS[entry.res] and entry.d and entry.ld then
        shown = shown + 1
        local line = lines[shown]
        line.mob:SetText(entry.mob or "?") -- (the game hides names inside instances)
        line.level:SetText(string.format("%+d", entry.ld))
        line.distance:SetText((L.FORMAT_YARDS:gsub("%%d", ns.Num(entry.d))))
        line.zone:SetText((entry.sub and entry.sub ~= "" and entry.sub) or entry.zone or "")
      end
    end
    for i = shown + 1, RECENT_PULLS do
      for _, text in pairs(lines[i]) do
        text:SetText("")
      end
    end
    none:SetText(shown == 0 and L.RECENT_NONE or "")
  end)
end

---------------------------------------------------------------------------
-- Previews of the bars
---------------------------------------------------------------------------

local function AddPreviewGroup(page)
  local group = AddGroup(page, PREVIEW_HEIGHT)
  if group.SetClipsChildren then
    group:SetClipsChildren(true) -- (a big bar set high up would reach over the edge)
  end
  local title = UI.Text(group, "GameFontNormalSmall")
  title:SetPoint("TOPLEFT", group, "TOPLEFT", 12, -10)
  title:SetText(L.PREVIEW)
  return group
end

-- update(fill) is called every frame while the page is open. The bar fills up as if you walked
-- towards a mob, stays full for a moment and starts over.
local function AddPreview(page, bar, update)
  previews[#previews + 1] = function(at)
    if page:IsShown() then
      local fill = math.min(at / 0.7, 1)
      update(fill)
      ns.SetBarTarget(bar, fill)
      if at < 0.05 then
        bar.value = 0
      end
    end
  end
end

-- A bar above a nameplate.
local function AddBarPreview(page)
  local group = AddPreviewGroup(page)
  local plate = CreateFrame("Frame", nil, group)
  plate:SetSize(110, 10)
  plate:SetPoint("BOTTOM", group, "BOTTOM", 0, 22)
  local border = plate:CreateTexture(nil, "BACKGROUND")
  border:SetColorTexture(0, 0, 0, 1)
  border:SetPoint("TOPLEFT", plate, "TOPLEFT", -1, 1)
  border:SetPoint("BOTTOMRIGHT", plate, "BOTTOMRIGHT", 1, -1)
  local health = plate:CreateTexture(nil, "ARTWORK")
  health:SetTexture("Interface\\TargetingFrame\\UI-StatusBar")
  health:SetVertexColor(0.85, 0.1, 0.1, 1)
  health:SetPoint("TOPLEFT", plate, "TOPLEFT", 0, 0)
  health:SetPoint("BOTTOMRIGHT", plate, "BOTTOMRIGHT", 0, 0)

  local bar = ns.CreatePlateBar(plate)
  ns.ApplyBarLayout(bar)
  ns.freeBars[bar] = true
  AddPreview(page, bar, function(fill)
    ns.ApplyBarLayout(bar)
    ns.SetBarYards(bar, (1 - fill) * ns.db.leadDistance)
    ns.SetBarFriends(bar, ns.db.showLinks and 2 or 0, true)
  end)
end

-- The extra bar.
local function AddHudPreview(page)
  local group = AddPreviewGroup(page)
  local bar = ns.CreateHudBar(group)
  bar:SetPoint("CENTER", group, "CENTER", 0, -4)
  bar.nameText:SetText("PullRadar")
  AddPreview(page, bar, function(fill)
    bar:SetScale(ns.db.hudScale)
    bar.yardsText:SetText(ns.YardsText((1 - fill) * ns.db.leadDistance))
  end)
end

---------------------------------------------------------------------------
-- The window
---------------------------------------------------------------------------

local function BuildPages()
  local page = AddPage(L.TAB_OVERVIEW)
  AddNumbers(page)
  AddChart(page)
  AddRecent(page)

  page = AddPage(L.TAB_BARS)
  AddBarPreview(page)
  AddChoice(page, "barTexture", L.OPT_TEXTURE, L.OPT_TEXTURE_TIP, ns.BarTextures, ns.ApplyBars)
  AddChoice(page, "barBorder", L.OPT_BORDER, L.OPT_BORDER_TIP, ns.BarBorders, ns.ApplyBars)
  AddSlider(page, "barLength", L.OPT_LENGTH, L.OPT_LENGTH_TIP, 40, 200, 5, "%d", ns.ApplyBars)
  AddSlider(page, "barThickness", L.OPT_THICKNESS, L.OPT_THICKNESS_TIP, 4, 24, 1, "%d", ns.ApplyBars)
  AddSlider(page, "scale", L.OPT_SIZE, L.OPT_SIZE_TIP, 0.5, 3, 0.1, L.FORMAT_SCALE, ns.ApplyBars)
  AddSlider(page, "offsetY", L.OPT_HEIGHT, L.OPT_HEIGHT_TIP, -50, 100, 1, "%d", ns.ApplyBars)
  AddCheck(page, "showYards", L.OPT_YARDS, L.OPT_YARDS_TIP)
  AddCheck(page, "colorblind", L.OPT_COLORS, L.OPT_COLORS_TIP, ns.ApplyColors)

  page = AddPage(L.SECTION_DISPLAY)
  AddCheck(page, "enabled", L.OPT_ENABLED, L.OPT_ENABLED_TIP)
  AddCheck(page, "focusOnly", L.OPT_FOCUS, L.OPT_FOCUS_TIP)
  AddCheck(page, "showLinks", L.OPT_LINKS, L.OPT_LINKS_TIP)
  if ns.GetLosState() then
    AddCheck(page, "los", L.OPT_LOS, L.OPT_LOS_TIP, nil, function() return ns.GetLosState() == "on" end, ns.SetLos)
  end
  AddSlider(page, "leadDistance", L.OPT_LEAD, L.OPT_LEAD_TIP, 5, 40, 1, L.FORMAT_YARDS)
  AddCheck(page, "minimap", L.OPT_MINIMAP, L.OPT_MINIMAP_TIP, nil, ns.IsMinimapButtonShown, ns.SetMinimapButtonShown)

  page = AddPage(L.SECTION_WARNINGS)
  AddHeading(page, L.SECTION_WINDOWS)
  AddHudPreview(page)
  AddCheck(page, "hud", L.OPT_HUD, L.OPT_HUD_TIP, ns.ApplyHud)
  AddSlider(page, "hudScale", L.OPT_SIZE, L.OPT_SIZE_TIP, 0.5, 3, 0.1, L.FORMAT_SCALE, ns.ApplyHud)
  AddButton(page, "move", L.OPT_MOVE, L.OPT_MOVE_BUTTON, L.OPT_MOVE_TIP, ns.ToggleMoving)
  AddHeading(page, L.SECTION_WARNINGS)
  AddCheck(page, "warnSound", L.OPT_SOUND, L.OPT_SOUND_TIP)
  AddCheck(page, "warnFlash", L.OPT_FLASH, L.OPT_FLASH_TIP)
  AddButton(page, "test", L.OPT_TEST, L.OPT_TEST_BUTTON, L.OPT_TEST_TIP, ns.TestWarning)

  page = AddPage(L.SECTION_GENERAL)
  AddHeading(page, L.SECTION_LEARNING)
  AddCheck(page, "learnMessages", L.OPT_MESSAGES, L.OPT_MESSAGES_TIP)
  AddSlider(page, "baseRadius", L.OPT_BASE, L.OPT_BASE_TIP, 5, 45, 1, L.FORMAT_YARDS, ns.FitModel)
  AddButton(page, "export", L.OPT_EXPORT, L.OPT_EXPORT_BUTTON, L.OPT_EXPORT_TIP, ns.ShowExport)
  AddButton(page, "import", L.OPT_IMPORT, L.OPT_IMPORT_BUTTON, L.OPT_IMPORT_TIP, ns.ShowImport)
  AddButton(page, "forget", L.OPT_FORGET, L.OPT_FORGET_BUTTON, L.OPT_FORGET_TIP, ns.AskForget)
  AddHeading(page, L.SECTION_GENERAL)
  AddCheck(page, "debug", L.OPT_DEBUG, L.OPT_DEBUG_TIP, nil, nil, ns.SetDebugShown)
  AddButton(page, "commands", L.OPT_COMMANDS, L.OPT_COMMANDS_BUTTON, L.OPT_COMMANDS_TIP, ns.PrintHelp)
  AddButton(page, "reset", L.OPT_RESET, L.OPT_RESET_BUTTON, L.OPT_RESET_TIP, ns.Reset)
end

local function Create()
  window = CreateFrame("Frame", NAME, UIParent, "PortraitFrameTemplate")
  ns.optionsWindow = window
  window:SetSize(WIDTH, HEIGHT)
  window:SetFrameStrata("HIGH") -- (below the "Forget?" question and the export window)
  window:SetToplevel(true)
  window:SetMovable(true)
  window:SetClampedToScreen(true)
  window:EnableMouse(true)
  window:RegisterForDrag("LeftButton")
  window:SetScript("OnDragStart", window.StartMoving)
  window:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    ns.SavePlace("options", self)
  end)
  if UISpecialFrames then
    table.insert(UISpecialFrames, NAME) -- Esc closes it
  end
  -- what the game's window template brings along
  if window.SetTitle then
    window:SetTitle("PullRadar")
  end
  if window.SetPortraitToAsset then
    window:SetPortraitToAsset("Interface\\AddOns\\PullRadar\\Media\\PullRadarMinimap")
  end
  if window.CloseButton then
    window.CloseButton:SetScript("OnClick", function() window:Hide() end)
  end

  pageTitle = UI.Text(window, "GameFontNormalLarge")
  pageTitle:SetPoint("TOPLEFT", window, "TOPLEFT", 70, -36) -- (right of the portrait)
  local version = UI.Text(window, "GameFontDisableSmall")
  version:SetPoint("TOPRIGHT", window, "TOPRIGHT", -PAD, -40)
  local getMetadata = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
  version:SetText(getMetadata and getMetadata(ns.name, "Version") or "")

  window.Tabs = {}
  BuildPages()
  if PanelTemplates_SetNumTabs then
    PanelTemplates_SetNumTabs(window, #pages)
  end
  SelectPage(1)

  window:SetScript("OnUpdate", function(_, elapsed)
    local at = GetTime() % PREVIEW_SECONDS / PREVIEW_SECONDS
    for _, update in ipairs(previews) do
      update(at)
    end
    sinceRefresh = sinceRefresh + elapsed
    if sinceRefresh >= REFRESH_INTERVAL then
      sinceRefresh = 0
      Refresh()
    end
  end)
  window:Hide()
end

-- /pr, the minimap button and the addon menu: opens the window, or closes it again (unless
-- keepOpen).
function ns.OpenOptions(keepOpen)
  if not window and not broken then
    local ok, problem = pcall(Create)
    broken = not ok
    if broken and geterrorhandler then
      geterrorhandler()(problem)
    end
  end
  if broken then
    if window then
      window:Hide()
    end
    ns.PrintHelp() -- this client builds windows differently; the commands still work
    return
  end
  if window:IsShown() and not keepOpen then
    window:Hide()
    return
  end
  if SettingsPanel and SettingsPanel:IsShown() and HideUIPanel and not InCombatLockdown() then
    pcall(HideUIPanel, SettingsPanel) -- (the game's own options would cover it)
  end
  ns.RestorePlace("options", window, 0, 0)
  Refresh()
  window:Show()
end
