-- Version check: tells you once per session that a newer PullRadar exists, but only when at
-- least two different players in your group, raid or guild report the same newer version
-- (one player could fake a version number). Only "V:<version>" is ever sent; nothing from
-- other players is shown except a version number that passed these checks.

local _, ns = ...
local L = ns.L

local PREFIX = "PullRadar"
local MIN_REPORTERS = 2       -- different players needed before telling you
local MAX_MAJOR_JUMP = 1      -- 1.x -> 9.x is not a real update
local SEND_THROTTLE = 60      -- seconds between two sends to the same channel
-- only messages to your group, raid or guild count (and are answered); a whisper does not
local CHANNELS = { PARTY = true, RAID = true, INSTANCE_CHAT = true, GUILD = true }

local own, ownText
local reporters = {}          -- [version] = { n = count, [sender] = true }
local lastSent = {}
local notified = false

-- "1.2.3" or "v1.2.3" -> { 1, 2, 3 }; dev builds ("1.0.0-dev") and anything else -> nil
local function Parse(text)
  if type(text) ~= "string" then
    return nil
  end
  local a, b, c = text:match("^v?(%d+)%.(%d+)%.(%d+)$")
  if not a then
    return nil
  end
  if #a > 6 or #b > 6 or #c > 6 then return end
  return { tonumber(a), tonumber(b), tonumber(c) }
end

local function Newer(theirs, mine)
  for i = 1, 3 do
    if theirs[i] ~= mine[i] then
      return theirs[i] > mine[i]
    end
  end
  return false
end

function ns.InitVersionCheck()
  local getMetadata = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
  ownText = getMetadata and getMetadata(ns.name, "Version")
  own = Parse(ownText)
  if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
    pcall(C_ChatInfo.RegisterAddonMessagePrefix, PREFIX)
  end
end

local function Send(channel)
  if not own or not channel or not (C_ChatInfo and C_ChatInfo.SendAddonMessage) then
    return
  end
  local now = GetTime()
  if lastSent[channel] and now - lastSent[channel] < SEND_THROTTLE then
    return
  end
  lastSent[channel] = now
  pcall(C_ChatInfo.SendAddonMessage, PREFIX, "V:" .. ownText, channel)
end

-- Announces your version to your group or raid and your guild.
function ns.AnnounceVersion()
  if IsInRaid and IsInRaid() then
    Send("RAID")
  elseif IsInGroup and IsInGroup() then
    Send("PARTY")
  end
  if IsInGuild and IsInGuild() then
    Send("GUILD")
  end
end

local function SenderKey(sender)
  local name, realm = sender:match("^([^%-]+)%-?(.*)$")
  if not name or #sender > 128 then return end
  if realm == "" then realm = GetNormalizedRealmName and ns.Plain(GetNormalizedRealmName()) or "" end
  return name:lower() .. "-" .. realm:lower():gsub("[%s%-]", "")
end

local function IsMe(sender)
  local me = ns.Plain(UnitName("player"))
  return me ~= nil and (sender == me or sender:match("^([^%-]+)") == me)
end

function ns.OnAddonMessage(prefix, text, channel, sender)
  if ns.issecretvalue(prefix) or ns.issecretvalue(channel) or ns.issecretvalue(text) or ns.issecretvalue(sender)
      or prefix ~= PREFIX or not CHANNELS[channel] or type(text) ~= "string" or type(sender) ~= "string"
      or IsMe(sender) then
    return
  end
  if not own or #text > 30 then return end
  local version = text:match("^V:(.+)$")
  local theirs = Parse(version)
  sender = SenderKey(sender)
  if not sender or not theirs then return end
  Send(channel)
  version = table.concat(theirs, ".")
  if notified or not Newer(theirs, own) or theirs[1] - own[1] > MAX_MAJOR_JUMP then
    return
  end
  local entry = reporters[version]
  if not entry then
    entry = { n = 0 }
    reporters[version] = entry
  end
  if not entry[sender] then
    entry[sender] = true
    entry.n = entry.n + 1
  end
  if entry.n >= MIN_REPORTERS then
    notified = true
    ns.Print(string.format(L.UPDATE_AVAILABLE, version, ownText))
  end
end
