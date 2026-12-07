-- Every translation (SCENARIO = locale code, set by run.py): loads in its own client language,
-- has every English key and nothing else, keeps the format placeholders in the same order
-- (Lua's string.format cannot reorder them) and lists the same commands in the help.
local passed, failed = 0, 0
RESULTS = {}
local function check(cond, msg)
  if cond then passed = passed + 1 else failed = failed + 1; RESULTS[#RESULTS + 1] = "FAIL: " .. SCENARIO .. ": " .. msg end
end

local function Strings(locale)
  TEST_LOCALE = locale
  local ns = LoadAddon()
  local copy = {}
  for key, value in pairs(ns.L) do copy[key] = value end
  return copy
end

local function Placeholders(text)
  local list = {}
  for spec in text:gmatch("%%[%-+ #0]*%d*%.?%d*[sdfgxq%%]") do list[#list + 1] = spec end
  return list
end

-- "/pr lead <yards>  - start filling ..." -> "/pr lead <>"
local function Command(line)
  local command = line:match("^(.-)  %- ") or line
  return (command:gsub("<[^>]*>", "<>"))
end

local SAMPLE = { s = "x", d = 3, f = 1.5, g = 1.5, x = 255, q = "x" }

local en = Strings("enUS")
local loc = Strings(SCENARIO)
local identical = 0

for key, value in pairs(en) do
  local translated = loc[key]
  if type(value) == "table" then
    check(type(translated) == "table" and #translated == #value, key .. ": same number of lines")
    if type(translated) == "table" then
      for i = 1, #value do
        check(translated[i] and Command(translated[i]) == Command(value[i]),
          key .. "[" .. i .. "]: same command, was " .. tostring(translated[i]))
      end
    end
  else
    check(type(translated) == "string" and translated ~= "", key .. ": translated")
    if type(translated) == "string" then
      local want, got = Placeholders(value), Placeholders(translated)
      check(table.concat(want, " ") == table.concat(got, " "),
        key .. ": placeholders " .. table.concat(want, " ") .. " vs " .. table.concat(got, " "))
      local args = {}
      for _, spec in ipairs(want) do
        local kind = spec:sub(-1)
        if kind ~= "%" then args[#args + 1] = SAMPLE[kind] end
      end
      check(pcall(string.format, translated, unpack(args)), key .. ": formats without error")
      if translated == value then identical = identical + 1 end
    end
  end
end
for key in pairs(loc) do
  check(en[key] ~= nil, "unknown key " .. key)
end

RESULTS[#RESULTS + 1] = string.format("%s: %d passed, %d failed (%d texts identical to English)",
  SCENARIO, passed, failed, identical)
