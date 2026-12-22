-- Stealth (rogues, druids, Shadowmeld): mobs notice you much later then. Nothing tells how
-- much, so pulls that happen while you are stealthed are kept apart from normal pulls, and
-- from them PullRadar learns which share of the normal radius is left.

local _, ns = ...
local Clamp = ns.Clamp

local MIN_SAMPLES = 4        -- the shorter radius is only used from this many stealth pulls on
local QUANTILE = 0.75        -- it covers this share of them (mobs see further ahead than behind)
local MIN_SHARE = 0.1        -- safety limit, so a few odd pulls cannot hide the bars completely

function ns.FitStealth()
  local model, pulls = ns.model, ns.data.stealth
  model.stealth = #pulls
  model.stealthShare = 1
  if #pulls < MIN_SAMPLES then
    return
  end
  local shares = {}
  for i, pull in ipairs(pulls) do
    shares[i] = pull.d / ns.PredictRadius(pull.ld, pull.cls)
  end
  table.sort(shares)
  model.stealthShare = Clamp(shares[math.ceil(#shares * QUANTILE)], MIN_SHARE, 1)
end

-- How much of the normal radius is left while stealthed, in percent.
function ns.StealthPercent()
  return math.floor(ns.model.stealthShare * 100 + 0.5)
end

ns.STEALTH_MIN_SAMPLES = MIN_SAMPLES
