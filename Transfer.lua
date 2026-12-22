-- Transfer only learned records. PR2 uses fixed sections, hex-encoded labels
-- and an Adler checksum for cut-off pastes. PR1 remains readable.
local _, ns = ...
local function Sections()
  local result = {}
  for _, data in ipairs({ns.db, ns.db.dungeon}) do
    for _, key in ipairs(ns.LISTS) do
      result[#result + 1] = { key = key, dest = data[key], limit = ns.MAX_SAMPLES }
    end
  end
  result[#result + 1] = { key = "links", dest = ns.db.links, limit = ns.MAX_LINKS }
  return result
end

local function Checksum(s)
  local a, b = 1, 0
  for i = 1, #s do
    a = (a + s:byte(i)) % 65521
    b = (b + a) % 65521
  end
  return string.format("%04x%04x", b, a)
end

local function Hex(s)
  return ((s or ""):gsub(".", function(c) return string.format("%02x", c:byte()) end))
end

local function Decode(s)
  if s == "" then return nil end
  if #s > 512 or #s % 2 ~= 0 then return false end
  return (s:gsub("..", function(c) return string.char(tonumber(c, 16)) end))
end

local function Encode(key, s)
  if key == "links" then
    return table.concat({Hex(s.a), Hex(s.b), Hex(s.an), Hex(s.bn), s.t or "", s.d, s.came and 1 or 0}, ",")
  elseif key == "passes" or key == "safe" then
    return s.ld .. "," .. s.d
  end
  return table.concat({s.ld, s.d, s.lo, s.hi, Hex(s.cls), s.legacy and 1 or 0}, ",")
end

function ns.ExportString()
  local parts = {}
  for _, section in ipairs(Sections()) do
    local items = {}
    for _, s in ipairs(section.dest) do
      if not s.excluded then items[#items + 1] = Encode(section.key, s) end
    end
    parts[#parts + 1] = table.concat(items, ";")
  end
  local body = table.concat(parts, "|")
  return "PR2:" .. Checksum(body) .. ":" .. body
end

local function ParseItem(key, text, old)
  local row
  if old then
    local num = "(%d+%.%d)"
    local pattern = "^(%-?%d+)," .. num
    if key == "samples" then pattern = pattern .. "," .. num .. "," .. num end
    local ld, d, lo, hi = text:match(pattern .. "$")
    row = { ld = tonumber(ld), d = tonumber(d), lo = tonumber(lo), hi = tonumber(hi) }
  elseif key == "links" then
    local a,b,an,bn,t,d,came = text:match("^(%x+),(%x+),(%x*),(%x*),(%d*),([%d%.]+),([01])$")
    if not a then return end
    row = { a=Decode(a), b=Decode(b), an=Decode(an), bn=Decode(bn),
            t=tonumber(t), d=tonumber(d), came=came=="1" or nil }
  elseif key == "passes" or key == "safe" then
    local ld,d = text:match("^(%-?%d+),([%d%.]+)$")
    row = { ld=tonumber(ld), d=tonumber(d) }
  else
    local ld,d,lo,hi,cls,legacy = text:match("^(%-?%d+),([%d%.]+),([%d%.]+),([%d%.]+),(%x*),([01])$")
    if not ld or not tonumber(d) then return end
    row = {ld=tonumber(ld),d=tonumber(d),lo=tonumber(lo),hi=tonumber(hi),
           cls=Decode(cls),legacy=legacy=="1" or nil}
  end
  if ns.ValidSample(key, row) then return row end
end

local function Read(text, strict)
  if type(text) ~= "string" or #text > 1024*1024 then return end
  text = text:gsub("%s+", "")
  local old = text:sub(1,4) == "PR1:"
  local body = text:sub(5)
  if not old then
    local sum
    sum, body = text:match("^PR2:(%x+):(.*)$")
    if not body or Checksum(body) ~= sum then return end
  end
  local sections, index, total = Sections(), 0, 0
  for chunk in (body .. "|"):gmatch("([^|]*)|") do
    index = index + 1
    local section = sections[index]
    if not section or old and index > 2 then return end
    section.items = {}
    for item in chunk:gmatch("[^;]+") do
      local s = ParseItem(section.key, item, old)
      if s then
        total = total + 1
        if total > 2500 then return end
        table.insert(section.items, s)
      elseif strict or not old then return end
    end
  end
  if not old and index ~= #sections or total == 0 then return end
  return sections
end

function ns.ParseExport(text)
  local sections = Read(text, false)
  if sections then return sections[1].items, sections[2].items or {} end
end

local function Identity(key, row)
  if key == "samples" or key == "loot" or key == "stealth" then
    return string.format("%d,%.1f,%.1f,%.1f", row.ld, row.d, row.lo, row.hi)
  end
  return Encode(key, row)
end

function ns.ImportString(text)
  local sections = Read(text, true)
  if not sections then return nil end
  local pulls, safes, extra = 0, 0, 0
  -- Plan every section first. Overflow rejects the entire import, never
  -- pushing a personal sample out of its ring buffer.
  for _, section in ipairs(sections) do
    local have, additions = {}, {}
    for _, s in ipairs(section.dest) do
      local k = Identity(section.key, s)
      have[k] = (have[k] or 0) + 1
    end
    for _, s in ipairs(section.items or {}) do
      local k = Identity(section.key, s)
      if (have[k] or 0) > 0 then
        have[k] = have[k] - 1
      else
        additions[#additions + 1] = s
      end
    end
    if #section.dest + #additions > section.limit then return nil, "full" end
    section.additions = additions
  end
  for _, section in ipairs(sections) do
    for _, row in ipairs(section.additions) do
      row.imported = true
      table.insert(section.dest, row)
    end
    local n = #section.additions
    if section.key == "samples" then pulls = pulls + n
    elseif section.key == "safe" then safes = safes + n
    else extra = extra + n end
  end
  ns.FitLinks()
  ns.FitModel()
  return pulls, safes, extra
end
