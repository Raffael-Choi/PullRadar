-- Building blocks of PullRadar's windows, made from the game's own parts: gold text, red
-- buttons, check boxes, sliders and the borders of Blizzard's windows.

local _, ns = ...
local Clamp = ns.Clamp

local UI = {}
ns.UI = UI

-- The border of a dialog, like the game's own questions. frame: made with "BackdropTemplate".
function UI.DialogBorder(frame)
  frame:SetBackdrop({
    bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
    edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
    tile = true, tileSize = 32, edgeSize = 32,
    insets = { left = 11, right = 12, top = 12, bottom = 11 },
  })
end

-- The border of a tooltip. frame: made with "BackdropTemplate".
function UI.TooltipBorder(frame, darkness)
  frame:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true, tileSize = 16, edgeSize = 14,
    insets = { left = 3, right = 3, top = 3, bottom = 3 },
  })
  frame:SetBackdropColor(0, 0, 0, darkness)
  frame:SetBackdropBorderColor(0.6, 0.5, 0.35, 1)
end

-- A dark box that groups things in a window.
function UI.Group(parent)
  local group = CreateFrame("Frame", nil, parent, "BackdropTemplate")
  UI.TooltipBorder(group, 0.45)
  return group
end

-- font: "GameFontNormal..." is gold, "GameFontHighlight..." white.
function UI.Text(parent, font)
  local text = parent:CreateFontString(nil, "OVERLAY", font)
  text:SetJustifyH("LEFT")
  return text
end

function UI.Button(parent, label, onClick)
  local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
  button:SetText(label)
  button:SetSize(math.max(110, math.ceil(button:GetTextWidth()) + 32), 24)
  button:SetScript("OnClick", function() onClick() end)
  return button
end

-- A check box. get() tells whether it is on, set(on) changes it.
function UI.Check(parent, get, set)
  local check = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
  check:SetSize(28, 28)
  function check.Refresh()
    check:SetChecked(get() and true or false)
  end
  check:SetScript("OnClick", function()
    set(not get())
    check.Refresh()
    local sound = SOUNDKIT and (get() and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF)
    if sound and PlaySound then
      pcall(PlaySound, sound)
    end
  end)
  check.Get = get
  return check
end

local function ArrowButton(parent, direction, onClick)
  local button = CreateFrame("Button", nil, parent)
  button:SetSize(26, 26)
  button:SetNormalTexture("Interface\\Buttons\\UI-SpellbookIcon-" .. direction .. "Page-Up")
  button:SetPushedTexture("Interface\\Buttons\\UI-SpellbookIcon-" .. direction .. "Page-Down")
  button:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
  button:SetScript("OnClick", onClick)
  return button
end

-- A choice between several things: arrows left and right of the chosen one, or the mouse wheel.
-- options() returns a list of { value, text, texture }; the first one stands for unknown values.
function UI.Choice(parent, options, get, set)
  local choice = CreateFrame("Frame", nil, parent)
  choice:SetSize(240, 26)
  choice:EnableMouseWheel(true)

  local function Chosen()
    local list, value = options(), get()
    for i, option in ipairs(list) do
      if option.value == value then
        return i, list
      end
    end
    return 1, list
  end
  function choice.Step(by)
    local at, list = Chosen()
    set(list[(at - 1 + by) % #list + 1].value)
    choice.Refresh()
  end

  local back = ArrowButton(choice, "Prev", function() choice.Step(-1) end)
  back:SetPoint("LEFT", choice, "LEFT", 0, 0)
  local forward = ArrowButton(choice, "Next", function() choice.Step(1) end)
  forward:SetPoint("RIGHT", choice, "RIGHT", 0, 0)
  local box = UI.Group(choice)
  box:SetPoint("TOPLEFT", back, "TOPRIGHT", 2, 0)
  box:SetPoint("BOTTOMRIGHT", forward, "BOTTOMLEFT", -2, 0)
  local sample = box:CreateTexture(nil, "ARTWORK")
  sample:SetPoint("TOPLEFT", box, "TOPLEFT", 4, -4)
  sample:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -4, 4)
  sample:SetVertexColor(0.2, 0.55, 0.2, 1)
  local text = UI.Text(box, "GameFontHighlight")
  text:SetPoint("LEFT", box, "LEFT", 8, 0)
  text:SetPoint("RIGHT", box, "RIGHT", -8, 0)
  text:SetJustifyH("CENTER")
  text:SetWordWrap(false)

  function choice.Refresh()
    local at, list = Chosen()
    text:SetText(list[at].text)
    if list[at].texture then
      sample:SetTexture(list[at].texture)
      sample:Show()
    else
      sample:Hide()
    end
  end
  choice:SetScript("OnMouseWheel", function(_, delta) choice.Step(-delta) end)
  choice.Get = get
  return choice
end

-- A slider with its value next to it. format: how the value is written, e.g. "%d yd".
function UI.Slider(parent, minValue, maxValue, step, format, get, set)
  local slider = CreateFrame("Slider", nil, parent, "BackdropTemplate")
  slider:SetOrientation("HORIZONTAL")
  slider:SetSize(170, 17)
  slider:SetBackdrop({
    bgFile = "Interface\\Buttons\\UI-SliderBar-Background",
    edgeFile = "Interface\\Buttons\\UI-SliderBar-Border",
    tile = true, tileSize = 8, edgeSize = 8,
    insets = { left = 3, right = 3, top = 6, bottom = 6 },
  })
  slider:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
  slider:SetMinMaxValues(minValue, maxValue)
  slider:SetValueStep(step)
  slider:SetObeyStepOnDrag(true)
  slider:EnableMouseWheel(true)
  local text = UI.Text(slider, "GameFontHighlight")
  text:SetPoint("LEFT", slider, "RIGHT", 10, 0)

  local refreshing = false
  slider:SetScript("OnValueChanged", function(_, value)
    value = math.floor(value / step + 0.5) * step
    if not refreshing then
      text:SetText(string.format(format, value))
      if value ~= get() then
        set(value)
      end
    end
  end)
  slider:SetScript("OnMouseWheel", function(_, delta)
    slider:SetValue(Clamp(get() + delta * step, minValue, maxValue))
  end)

  function slider.Refresh()
    refreshing = true
    slider:SetValue(get())
    refreshing = false
    text:SetText(string.format(format, get()))
  end
  slider.Get, slider.min, slider.max = get, minValue, maxValue
  return slider
end
