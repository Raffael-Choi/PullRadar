-- Saved data. The open-world profile stays at the root for 1.x compatibility.
local _, ns = ...
ns.LISTS = { "samples", "safe", "passes", "loot", "stealth" }
ns.MAX_SAMPLES, ns.MAX_LINKS = 200, 300

function ns.InDungeon()
  if not IsInInstance then return false end
  local inside, kind = IsInInstance()
  return ns.Flag(inside) == true and ns.Plain(kind) ~= "pvp" and ns.Plain(kind) ~= "arena"
end

function ns.Number(x, low, high)
  return type(x) == "number" and x >= low and x <= high
end

-- Real observations reclaim imported space first.
function ns.TrimSample(list)
  for i, sample in ipairs(list) do
    if sample.imported or sample.excluded then table.remove(list, i); return end
  end
  table.remove(list, 1)
end

local function Text(x)
  return type(x) == "string" and #x > 0 and #x <= 256 and not x:find("[%c|]")
end

function ns.ValidSample(list, s)
  if type(s) ~= "table" then return false end
  if list == "links" then
    return Text(s.a) and Text(s.b) and ns.Number(s.d, 0, 25)
      and (s.an == nil or Text(s.an)) and (s.bn == nil or Text(s.bn))
      and (s.t == nil or ns.Number(s.t, 0, 255) and s.t % 1 == 0)
      and (s.came == nil or type(s.came) == "boolean")
  end
  if not ns.Number(s.ld, -60, 60) or s.ld % 1 ~= 0 then return false end
  if list == "safe" or list == "passes" then return ns.Number(s.d, 0, 45) end
  if not ns.Number(s.lo, 0, 45) or not ns.Number(s.hi, s.lo, 45.5) then return false end
  if s.d == nil then s.d = (s.lo + s.hi) / 2 end
  return ns.Number(s.d, s.lo, s.hi) and (s.cls == nil or Text(s.cls))
end

local function Clean(rows, list)
  local valid = {}
  if type(rows) == "table" then
    for _, row in ipairs(rows) do
      if ns.ValidSample(list, row) then valid[#valid + 1] = row end
    end
  end
  return valid
end

-- Map the contiguous suffix shared with the pull journal, newest first. Stop at
-- the first mismatch (imports/resets). A missing position alone is not a dungeon.
local function Migrate(db)
  local index = #db.samples
  for i = #db.log, 1, -1 do
    local entry = db.log[i]
    if entry.res == "learned" then
      local s = db.samples[index]
      if not s or s.ld ~= entry.ld or s.d ~= entry.d or s.lo ~= entry.lo or s.hi ~= entry.hi then break end
      if Text(entry.cls) then s.cls = entry.cls end
      if (entry.grp or 1) > 1 or (entry.late or 0) > 2 then
        s.excluded, entry.excluded = true, true
      end
      -- Older clients did not store the instance flag. Require both the lack of
      -- a name and a position. A threat-only observation has no recorded rank.
      if entry.fine == false and not entry.mob and entry.how == "threat" then
        table.remove(db.samples, index)
        table.insert(db.dungeon.samples, 1, s)
        s.legacy, entry.dungeon = true, true
      end
      index = index - 1
    end
  end
end

local limits = {
  leadDistance = {5,40}, barLength = {40,200}, barThickness = {4,24},
  hudScale = {0.5,3}, scale = {0.5,3}, offsetY = {-50,100}, baseRadius = {5,45},
  perLevel = {0,2}, minRadius = {0,45}, maxRadius = {5,45},
}
function ns.PrepareData(db)
  for key, default in pairs(ns.DEFAULTS) do
    local range = limits[key]
    if type(db[key]) ~= type(default) or range and not ns.Number(db[key], range[1], range[2]) then
      db[key] = default
    end
  end
  if db.minRadius > db.maxRadius then db.minRadius, db.maxRadius = 5, 45 end
  db.barWidth, db.barHeight, db.radar, db.radarSize, db.safetyMargin = nil, nil, nil, nil, nil
  for _, name in ipairs({ "dungeon", "windows", "minimap" }) do
    if type(db[name]) ~= "table" then db[name] = {} end
  end
  db.minimap.hide = db.minimap.hide == true
  if not ns.Number(db.minimap.minimapPos, -3600, 3600) then db.minimap.minimapPos = nil end
  for key, point in pairs(db.windows) do
    if type(point) ~= "table" or not ns.Number(point.x, -10000, 10000) or not ns.Number(point.y, -10000, 10000) then
      db.windows[key] = nil
    end
  end
  for _, list in ipairs(ns.LISTS) do
    db[list] = Clean(db[list], list)
    db.dungeon[list] = Clean(db.dungeon[list], list)
  end
  db.links = Clean(db.links, "links")
  local log = {}
  if type(db.log) == "table" then
    for _, row in ipairs(db.log) do
      if type(row) == "table" and Text(row.res)
          and (not row.ld or ns.Number(row.ld, -100, 100)) and (not row.d or ns.Number(row.d, 0, 500))
          and (not row.grp or ns.Number(row.grp, 1, 1000)) and (not row.late or ns.Number(row.late, 0, 10000))
          and (not row.mob or Text(row.mob)) and (not row.zone or type(row.zone) == "string")
          and (not row.sub or type(row.sub) == "string") then
        log[#log + 1] = row
      end
    end
  end
  db.log = log
  if db.dbVersion ~= ns.DB_VERSION then Migrate(db) end
  db.dbVersion = ns.DB_VERSION
end
