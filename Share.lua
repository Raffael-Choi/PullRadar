-- Export and import of learned pulls through a small dialog with a copy/paste box.
-- Export: select-all is done for you, press Ctrl+C. Import: paste with Ctrl+V, click Import.

local _, ns = ...
local L = ns.L

local dialog, title, editBox, importButton

-- Prints what an import did. Returns true if the text was a valid export.
function ns.ReportImport(pulls, safes)
  if not pulls then
    ns.Print(L.IMPORT_INVALID)
    return false
  end
  if pulls == 0 and safes == 0 then
    ns.Print(L.IMPORT_NOTHING_NEW)
  else
    ns.Print(string.format(L.IMPORTED, pulls, safes))
  end
  return true
end

local function DoImport()
  if ns.ReportImport(ns.ImportString(editBox:GetText())) then
    dialog:Hide()
  end
end

local function Create()
  dialog = CreateFrame("Frame", "PullRadarShareDialog", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  dialog:SetSize(480, 110)
  dialog:SetPoint("CENTER")
  dialog:SetFrameStrata("DIALOG")
  dialog:SetClampedToScreen(true)
  dialog:SetMovable(true)
  dialog:EnableMouse(true)
  dialog:RegisterForDrag("LeftButton")
  dialog:SetScript("OnDragStart", dialog.StartMoving)
  dialog:SetScript("OnDragStop", dialog.StopMovingOrSizing)
  if dialog.SetBackdrop then
    dialog:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    dialog:SetBackdropColor(0.03, 0.04, 0.06, 0.95)
    dialog:SetBackdropBorderColor(0.2, 0.84, 0.63, 0.8)
  end
  if UISpecialFrames then
    table.insert(UISpecialFrames, "PullRadarShareDialog") -- Esc closes it
  end

  title = dialog:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  title:SetPoint("TOPLEFT", dialog, "TOPLEFT", 14, -12)

  editBox = CreateFrame("EditBox", nil, dialog, "InputBoxTemplate")
  editBox:SetSize(446, 24)
  editBox:SetPoint("TOPLEFT", dialog, "TOPLEFT", 18, -36)
  editBox:SetAutoFocus(false)
  editBox:SetMaxLetters(0)
  editBox:SetScript("OnEscapePressed", function() dialog:Hide() end)

  local closeButton = CreateFrame("Button", nil, dialog, "UIPanelButtonTemplate")
  closeButton:SetSize(100, 22)
  closeButton:SetPoint("BOTTOMRIGHT", dialog, "BOTTOMRIGHT", -12, 12)
  closeButton:SetText(CLOSE or "Close")
  closeButton:SetScript("OnClick", function() dialog:Hide() end)

  importButton = CreateFrame("Button", nil, dialog, "UIPanelButtonTemplate")
  importButton:SetSize(100, 22)
  importButton:SetPoint("RIGHT", closeButton, "LEFT", -8, 0)
  importButton:SetText(L.IMPORT_BUTTON)
  importButton:SetScript("OnClick", DoImport)
end

function ns.ShowExport()
  if not dialog then
    Create()
  end
  title:SetText(L.EXPORT_TITLE)
  importButton:Hide()
  editBox:SetText(ns.ExportString())
  dialog:Show()
  editBox:SetFocus()
  editBox:HighlightText()
end

function ns.ShowImport()
  if not dialog then
    Create()
  end
  title:SetText(L.IMPORT_TITLE)
  importButton:Show()
  editBox:SetText("")
  dialog:Show()
  editBox:SetFocus()
end
