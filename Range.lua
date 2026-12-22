-- Coarse distance: addons cannot read where a mob stands. The game only answers
-- "is this mob within X yards?" for fixed distances, using items with that range.
--
-- The list of range items comes from LibRangeCheck-3.0 (Era/Forever list),
-- MIT License, Copyright (c) 2023 The WoWUIDev Community,
-- https://github.com/WeakAuras/LibRangeCheck-3.0

local _, ns = ...
local issecretvalue = ns.issecretvalue

local ITEM_POLL_INTERVAL = 1  -- seconds between checks whether the range items are loaded
local ITEM_POLL_TIMEOUT = 60  -- after this, carry on with whatever items are loaded

-- Range in yards -> items with exactly that range.
-- For each range the first item the client knows is used.
local RANGE_ITEMS = {
  [5] = { 8149, 15826, 16308, 17117, 22259, 22432, 206466, 208760, 208855, 209027, 209057, 213036, 221199, 225943 },
  [10] = { 9606, 9618, 9619, 9620, 9621, 10699, 17626, 17689, 226472 },
  [15] = { 4559 },
  [20] = { 1191, 2012, 4388, 10645, 13892, 17757, 18209, 22048, 202251, 227936, 232344 },
  [25] = { 13289 },
  [30] = {
    835, 1404, 1434, 1444, 1472, 1704, 1854, 1914, 1995, 2091, 3434, 3441, 4479, 4480, 4481, 4941,
    5079, 5457, 6436, 7344, 7734, 9328, 9394, 10588, 10716, 10720, 11170, 11522, 11565, 12288,
    12646, 12647, 13213, 13509, 13514, 17202, 17310, 20084, 20908, 21038, 21713, 22200, 22206,
    22218, 220649, 228576, 233226,
  },
  [35] = { 1258, 1399, 1402, 8688, 18904, 220568, 233216 },
  [40] = { 4945, 8348, 191414, 208773, 208843, 209047 },
  [45] = { 221316 },
}

local checkers = {}  -- sorted by range: { range = 5, item = 8149 }, ...
local resolved = false
local pollElapsed, pollTotal = 0, 0

-- Asks the server for the item data we need (once, at login).
function ns.RequestRangeItems()
  for _, items in pairs(RANGE_ITEMS) do
    for _, itemID in ipairs(items) do
      if C_Item.DoesItemExistByID(itemID) and not C_Item.IsItemDataCachedByID(itemID) then
        C_Item.RequestLoadItemDataByID(itemID)
      end
    end
  end
end

-- Rebuilds the list of usable ranges. Returns true once every range has an item.
local function Rebuild()
  wipe(checkers)
  local complete = true
  for range, items in pairs(RANGE_ITEMS) do
    local found
    for _, itemID in ipairs(items) do
      if C_Item.IsItemDataCachedByID(itemID) and C_Item.GetItemInfo(itemID) then
        found = itemID
        break
      end
    end
    if found then
      checkers[#checkers + 1] = { range = range, item = found }
    else
      complete = false
    end
  end
  table.sort(checkers, function(a, b) return a.range < b.range end)
  return complete
end

function ns.RebuildRangeCheckers()
  resolved = Rebuild()
end

-- Called every frame until all range items are loaded (or the timeout is reached).
function ns.PollRangeItems(elapsed)
  if resolved then
    return
  end
  pollElapsed = pollElapsed + elapsed
  pollTotal = pollTotal + elapsed
  if pollElapsed >= ITEM_POLL_INTERVAL then
    pollElapsed = 0
    resolved = Rebuild() or pollTotal >= ITEM_POLL_TIMEOUT
  end
end

function ns.RangeCount()
  return #checkers
end

-- Distance to the mob as a span: lower < distance <= upper (yards).
-- upper is nil when the mob is beyond the largest measurable range.
-- Returns nil when nothing can be measured.
function ns.GetDistanceRange(unit)
  if #checkers == 0 then
    return nil
  end
  local lower, answered = 0, false
  for i = 1, #checkers do
    local checker = checkers[i]
    local inRange = C_Item.IsItemInRange(checker.item, unit)
    if issecretvalue(inRange) then
      return nil
    end
    if inRange == true then
      return lower, checker.range
    elseif inRange == false then
      lower, answered = checker.range, true
    end
  end
  return answered and lower or nil, nil
end
