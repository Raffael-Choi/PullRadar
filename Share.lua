-- Export and import of learned pulls through a small dialog with a copy/paste box.
-- Export: select-all is done for you, press Ctrl+C. Import: paste with Ctrl+V, click Import.

local _, ns = ...
local L = ns.L

local dialog, title, editBox, importButton

-- Prints what an import did. Returns true if the text was a valid export.
function ns.ReportImport(pulls, safes, extra)
  if not pulls then
    ns.Print(safes == "full" and L.IMPORT_FULL or L.IMPORT_INVALID)
    return false
  end
  if pulls == 0 and safes == 0 and (extra or 0) == 0 then
    ns.Print(L.IMPORT_NOTHING_NEW)
  else
    ns.Print(string.format(L.IMPORTED, pulls, safes))
    if extra and extra > 0 then ns.Print(string.format(L.IMPORT_EXTRA, extra)) end
  end
  return true
end

local function DoImport()
  if ns.ReportImport(ns.ImportString(editBox:GetText())) then
    dialog:Hide()
  end
end

local function Create()
  dialog = CreateFrame("Frame", "PullRadarShareDialog", UIParent, "BackdropTemplate")
  dialog:SetSize(500, 130)
  dialog:SetPoint("CENTER")
  dialog:SetFrameStrata("DIALOG") -- (above the options window)
  dialog:SetClampedToScreen(true)
  dialog:SetMovable(true)
  dialog:EnableMouse(true)
  dialog:RegisterForDrag("LeftButton")
  dialog:SetScript("OnDragStart", dialog.StartMoving)
  dialog:SetScript("OnDragStop", dialog.StopMovingOrSizing)
  ns.UI.DialogBorder(dialog)
  if UISpecialFrames then
    table.insert(UISpecialFrames, "PullRadarShareDialog") -- Esc closes it
  end

  title = ns.UI.Text(dialog, "GameFontNormal")
  title:SetPoint("TOPLEFT", dialog, "TOPLEFT", 24, -22)

  editBox = CreateFrame("EditBox", nil, dialog, "InputBoxTemplate")
  editBox:SetSize(446, 24)
  editBox:SetPoint("TOPLEFT", dialog, "TOPLEFT", 28, -46)
  editBox:SetAutoFocus(false)
  editBox:SetMaxLetters(0)
  editBox:SetScript("OnEscapePressed", function() dialog:Hide() end)

  local closeButton = ns.UI.Button(dialog, CLOSE or "Close", function() dialog:Hide() end)
  closeButton:SetPoint("BOTTOMRIGHT", dialog, "BOTTOMRIGHT", -20, 20)
  importButton = ns.UI.Button(dialog, L.IMPORT_BUTTON, DoImport)
  importButton:SetPoint("RIGHT", closeButton, "LEFT", -8, 0)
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
