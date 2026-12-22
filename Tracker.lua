-- Fine distance: your own position plus a small particle filter per mob.
--
-- The game only tells us in which 5-yard step a mob is. But it does tell us exactly
-- where *you* are (outside instances). Every time a mob crosses one of the 5-yard
-- marks, that narrows down where it stands. Each mob keeps a cloud of candidate
-- positions; candidates that disagree with a measurement are dropped. The remaining
-- ones give a distance that is usually good to about a yard.
--
-- Patrols: every candidate also has a velocity. The game tells us how fast a mob moves
-- (not where to), so standing mobs stand still and moving mobs keep exactly their speed;
-- the direction is found the same way as the position.
--
-- Inside instances your position is unknown. There the timing of the 5-yard marks helps:
-- see TrackSteps.

local _, ns = ...
local issecretvalue = ns.issecretvalue
local Clamp, Noise = ns.Clamp, ns.Noise

local PARTICLE_COUNT = 150    -- candidate mob positions per mob
local RESAMPLE_BELOW = 40     -- refill candidates when fewer than this agree with the measurements
local REACH_MAX = 6           -- unknown hitbox size of player plus mob, in yards
local MEASURE_TOLERANCE = 0.3 -- yards of slack per measurement
local JITTER_POSITION = 0.5   -- spread when refilling candidates, in yards
local JITTER_REACH = 0.2
local FAR_SPREAD = 10         -- beyond the largest measurable range, assume up to this many yards more
local TURN_NOISE = 0.2        -- radians a moving mob may turn per update
local VELOCITY_NOISE = 0.3    -- yd/s of velocity change per update when the speed is unknown
local MAX_STEP = 0.5          -- seconds; longer gaps are treated as this long
local MARK_MAX_GAP = 0.5      -- seconds without a measurement that restart the mark timing
local MARK_MIN_TRAVEL = 1     -- yards you and the mob moved between two marks to trust their timing

-- Your position in yards, plus a key that changes with zone or instance.
function ns.GetPlayerPosition()
  local ok, y, x, _, instanceID = pcall(UnitPosition, "player")
  if ok and not issecretvalue(x) and not issecretvalue(y) and x and y then
    return x, y, issecretvalue(instanceID) and "unit" or ("unit:" .. tostring(instanceID))
  end
  if C_Map and C_Map.GetBestMapForUnit then
    local mapID = C_Map.GetBestMapForUnit("player")
    if not issecretvalue(mapID) and mapID then
      local mapPosition = C_Map.GetPlayerMapPosition(mapID, "player")
      if not issecretvalue(mapPosition) and mapPosition then
        local continentID, worldPosition = C_Map.GetWorldPosFromMapPos(mapID, mapPosition)
        if not issecretvalue(worldPosition) and worldPosition and not issecretvalue(continentID) then
          local wx, wy = worldPosition:GetXY()
          if not issecretvalue(wx) and not issecretvalue(wy) and wx and wy then
            return wx, wy, "map:" .. tostring(continentID)
          end
        end
      end
    end
  end
  return nil
end

-- Current movement speed of a mob in yards per second, or nil if unknown.
function ns.GetMobSpeed(unit)
  if not GetUnitSpeed then
    return nil
  end
  local ok, speed = pcall(GetUnitSpeed, unit)
  if not ok or issecretvalue(speed) or type(speed) ~= "number" then
    return nil
  end
  return speed
end

local function RandomVelocity(speed)
  if not speed or speed <= 0 then
    return 0, 0
  end
  local angle = 2 * math.pi * math.random()
  return speed * math.cos(angle), speed * math.sin(angle)
end

-- Candidate positions for a mob, spread over everything that fits one measurement.
-- Each candidate is { x, y, reach, vx, vy }; reach is the unknown hitbox size.
local function Spawn(px, py, lower, upper, speed)
  local top = upper or (lower + FAR_SPREAD)
  local particles = {}
  for i = 1, PARTICLE_COUNT do
    local edge = lower + (top - lower) * math.random()
    local reach = REACH_MAX * math.random()
    local angle = 2 * math.pi * math.random()
    local center = edge + reach
    local vx, vy = RandomVelocity(speed)
    particles[i] = { px + center * math.cos(angle), py + center * math.sin(angle), reach, vx, vy }
  end
  return particles
end

-- Moves every candidate along its velocity. With a known speed, standing mobs stop and
-- moving mobs keep exactly that speed in a slightly wobbling direction.
local function Predict(particles, dt, speed)
  for _, p in ipairs(particles) do
    if speed then
      if speed < 0.05 then
        p[4], p[5] = 0, 0
      else
        local angle
        if p[4] == 0 and p[5] == 0 then
          angle = 2 * math.pi * math.random()
        else
          angle = math.atan2(p[5], p[4]) + Noise(TURN_NOISE)
        end
        p[4], p[5] = speed * math.cos(angle), speed * math.sin(angle)
      end
    elseif p[4] ~= 0 or p[5] ~= 0 then
      p[4], p[5] = p[4] + Noise(VELOCITY_NOISE), p[5] + Noise(VELOCITY_NOISE)
    end
    p[1], p[2] = p[1] + p[4] * dt, p[2] + p[5] * dt
  end
end

-- Keeps the candidates that agree with this measurement.
-- Returns them with their mean distance and lowest/highest distance.
local function Filter(particles, px, py, lower, upper)
  local floor = lower - MEASURE_TOLERANCE
  local ceiling = upper and (upper + MEASURE_TOLERANCE) or math.huge
  local kept, sum, lowest, highest = {}, 0, math.huge, -math.huge
  for _, p in ipairs(particles) do
    local dx, dy = p[1] - px, p[2] - py
    local edge = math.sqrt(dx * dx + dy * dy) - p[3]
    if edge > floor and edge <= ceiling then
      kept[#kept + 1] = p
      sum = sum + edge
      if edge < lowest then
        lowest = edge
      end
      if edge > highest then
        highest = edge
      end
    end
  end
  if #kept == 0 then
    return kept
  end
  return kept, sum / #kept, lowest, highest
end

-- Updates the mob's candidates with a new measurement.
-- Returns the estimated distance and its span (lowest, highest).
-- With a straight approach the range history is unchanged if a mob is
-- reflected across the path. Keep that ambiguity until a lateral move.
local function UpdateAxis(state, x, y, restart)
  if restart then
    state.marks = nil
    state.axis = { x = x, y = y }
    return
  end
  local axis = state.axis
  if not axis then return end
  local dx, dy = x - axis.x, y - axis.y
  if not axis.dx then
    local length = math.sqrt(dx*dx + dy*dy)
    if length >= 2 then axis.dx, axis.dy = dx / length, dy / length end
  elseif math.abs(dx * axis.dy - dy * axis.dx) > 1.5 then
    state.axis = nil
  end
end

-- For stationary mobs, each inward range crossing is a much stronger
-- observation than a whole annulus of candidate positions. On a straight
-- leg fit (x - center)^2 + side^2 = (mark + reach)^2 at crossing midpoints.
-- Side is unsigned. Links.lua must allow for either side of the path.
local function Crossings(state, x, y, lower, upper, speed, now)
  local axis = state.axis
  state.cross = nil
  if not axis or speed ~= 0 then
    state.marks = nil
    return
  end
  local m = state.marks
  if not m or m.axis ~= axis or now - m.at > MAX_STEP or lower > m.lower then
    m = {axis=axis, n=0, sx=0, sy=0, sxx=0, sxy=0}
    state.marks = m
  end
  if axis.dx and m.lower and m.lower == upper and upper then
    local midX, midY = (x + m.x)/2, (y + m.y)/2
    local t = (midX-axis.x)*axis.dx + (midY-axis.y)*axis.dy
    if m.lastT and t > m.lastT then m.rate = math.min(1, (m.lastMark-upper)/(t-m.lastT)) end
    m.lastT, m.lastMark = t, upper
    local r = upper + REACH_MAX/2
    -- A mid-tick crossing can be off by half a step. If every crossing
    -- allows the very same on-axis center, don't turn that rounding
    -- error into several yards of apparent lateral separation.
    local halfStep = math.sqrt((x-m.x)^2 + (y-m.y)^2)/2
    m.minCenter = math.max(m.minCenter or -math.huge, t+r-halfStep)
    m.maxCenter = math.min(m.maxCenter or math.huge, t+r+halfStep)
    local z = r*r - t*t
    m.n, m.sx, m.sy = m.n+1, m.sx+t, m.sy+z
    m.sxx, m.sxy = m.sxx+t*t, m.sxy+t*z
    local det = m.n*m.sxx - m.sx*m.sx
    if m.n >= 3 and det > 0 then
      local center = (m.sx*m.sy - m.n*m.sxy)/(2*det)
      local side2 = (m.sy + 2*center*m.sx)/m.n - center*center
      if m.minCenter <= m.maxCenter then
        center, side2 = (m.minCenter + m.maxCenter)/2, 0
      end
      if center > t and side2 >= -r*2 and side2 < r*r then
        local side = math.sqrt(math.max(0, side2))
        if side2 < 0 then center = (m.sx + m.sumR + r) / m.n end
        m.fit = {x=axis.x+center*axis.dx, y=axis.y+center*axis.dy, side=side}
      else
        m.fit = nil
      end
    end
    m.sumR = (m.sumR or 0) + r
  end
  m.lower, m.x, m.y, m.at = lower, x, y, now
  if not m.fit and axis.dx and m.n >= 2 and speed == 0 then
    -- Before a three-point fit, use the average closing rate over
    -- the most recent two marks, only within the observed bracket.
    local t = (x-axis.x)*axis.dx + (y-axis.y)*axis.dy
    if m.rate and m.rate > 0 and upper and t >= m.lastT then
      return Clamp(m.lastMark - (t - m.lastT)*m.rate, lower, upper)
    end
  end
  if m.fit then
    local dx, dy = m.fit.x - x, m.fit.y - y
    local along = dx*axis.dx + dy*axis.dy
    local d = math.sqrt(along*along + m.fit.side^2) - REACH_MAX/2
    if upper and d >= lower - 1 and d <= upper + 1 and along > 0 then
      state.cross = m.fit
      return Clamp(d, lower, upper)
    end
  end
end

-- When the player turns, keep the crossings from both legs for the
-- neighbour display. A stationary mob lies on a circle around the player
-- at each crossing. Sample the most recent circle against the earlier
-- ones, retaining the spread so a second plausible direction counts too.
local directions = {}
for i = 0, 119 do
  local angle = math.pi * i / 60
  directions[i+1] = { math.cos(angle), math.sin(angle) }
end

local function FitStationary(marks)
  local last = marks[#marks]
  local sum, sx, sy = 0, 0, 0
  for _, dir in ipairs(directions) do
    local x, y = last.x + last.r*dir[1], last.y + last.r*dir[2]
    local loss = 0
    for j = 1, #marks-1 do
      local m = marks[j]
      local dx, dy = x-m.x, y-m.y
      local error = math.sqrt(dx*dx+dy*dy) - m.r
      loss = loss + error*error / m.variance
      if loss > 18 then break end
    end
    if loss <= 18 then
      local w = math.exp(-0.5*loss)
      sum, sx, sy = sum+w, sx+w*dir[1], sy+w*dir[2]
    end
  end
  if sum == 0 then return end
  sx, sy = sx/sum, sy/sum
  local variance = math.max(0, last.r^2 * (1-sx*sx-sy*sy))
  return { x=last.x+last.r*sx, y=last.y+last.r*sy, variance=variance }
end

local function StationaryMarks(state, x, y, lower, upper, speed, restart)
  if speed ~= 0 or restart then state.staticMarks, state.staticFit = nil, nil end
  if speed ~= 0 then return end
  local m = state.staticMarks
  if not m then
    m = {}
    state.staticMarks = m
  elseif m.lo ~= lower then
    local mark = m.lo == upper and upper or m.hi == lower and lower
    local travel2 = (x-m.x)^2 + (y-m.y)^2
    if not mark or travel2 > 25 then
      wipe(m)
    elseif travel2 > 0 then
      if #m == 8 then table.remove(m,1) end
      -- Midpoint uncertainty includes the length of the sampling interval.
      m[#m+1] = { x=(x+m.x)/2, y=(y+m.y)/2, r=mark+REACH_MAX/2,
                   variance=MEASURE_TOLERANCE^2 + travel2/12 }
    end
    state.staticFit = nil
    if not state.axis and #m >= 4 then state.staticFit = FitStationary(m) end
  end
  m.x, m.y, m.lo, m.hi = x, y, lower, upper
end

local function Track(state, px, py, lower, upper, now, speed)
  local dt = state.trackTime and math.min(now - state.trackTime, MAX_STEP) or 0
  state.trackTime = now

  local kept, mean, lowest, highest
  if state.particles then
    if dt > 0 then
      Predict(state.particles, dt, speed)
    end
    kept, mean, lowest, highest = Filter(state.particles, px, py, lower, upper)
  end
  if not mean then
    -- first measurement, or the mob did something unexpected: start over from this measurement
    kept, mean, lowest, highest = Filter(Spawn(px, py, lower, upper, speed), px, py, lower, upper)
    state.restarts = (state.restarts or 0) + 1
    if not mean then
      state.particles = nil
      return nil
    end
  end

  local restart = not state.particles or dt >= MAX_STEP
  UpdateAxis(state, px, py, restart)
  StationaryMarks(state, px, py, lower, upper, speed, restart)
  local crossing = Crossings(state, px, py, lower, upper, speed, now)
  -- Immediately after a crossing, travel since that mark also bounds
  -- a walking mob. Blend that observation out as its direction can change.
  if speed and speed > 0 and state.lastX and dt < MAX_STEP and upper then
    local travel = speed * dt + math.sqrt((px-state.lastX)^2 + (py-state.lastY)^2)
    if lower ~= state.prevLo then
      state.edgeMark = upper == state.prevLo and upper or lower == state.prevHi and lower or nil
      state.edgeTravel = travel / 2
    elseif state.edgeMark then
      state.edgeTravel = state.edgeTravel + travel
    end
    local width = upper - lower
    if state.edgeMark and state.edgeTravel < width then
      local sign = state.edgeMark == lower and 1 or -1
      local projected = state.edgeMark + sign * state.edgeTravel * 0.75
      local weight = 1 - state.edgeTravel / width
      crossing = mean + weight * (projected - mean)
    end
  else
    state.edgeMark = nil
  end
  state.lastX, state.lastY, state.prevLo, state.prevHi = px, py, lower, upper
  if crossing then
    mean = crossing
    lowest, highest = math.min(lowest, mean), math.max(highest, mean)
  end
  local survivors = #kept
  if survivors < RESAMPLE_BELOW then
    for i = survivors + 1, PARTICLE_COUNT do
      local source = kept[math.random(survivors)]
      kept[i] = {
        source[1] + Noise(JITTER_POSITION),
        source[2] + Noise(JITTER_POSITION),
        Clamp(source[3] + Noise(JITTER_REACH), 0, REACH_MAX),
        source[4],
        source[5],
      }
    end
  end
  state.particles = kept
  return math.max(mean, 0), math.max(lowest, 0), highest
end

-- Distance between the 5-yard marks without your position (inside instances).
-- When a mob crosses a mark it stands exactly there. How far you and the mob moved between
-- two marks (from your speeds) tells how much of that movement brings you closer: walking
-- straight at it, 5 yd of walking make 5 yd closer; walking past it, fewer. With that, the
-- distance is followed from the last mark on; standing still keeps it. It never leaves the
-- current step. Returns nil until two different marks were crossed one after the other.
-- Needs both speeds: the game often hides yours (the pull log shows it, mostly once you are
-- in combat), and an unknown speed is no standstill, so the timing then starts over.
local function TrackSteps(state, lower, upper, now)
  if not state.playerSpeed or not state.speed then
    state.markTime, state.markRate = nil, nil
    return nil
  end
  local speed = state.playerSpeed + state.speed
  local last = state.markTime
  state.markTime = now
  if not last or now - last > MARK_MAX_GAP then
    state.travel, state.travelSpeed = 0, speed
    state.stepLower, state.stepUpper = lower, upper
    state.mark, state.markTravel, state.markRate = nil, nil, nil
    return nil
  end
  local before = state.travel
  state.travel = before + (state.travelSpeed + speed) / 2 * (now - last)
  state.travelSpeed = speed

  if lower ~= state.stepLower then
    -- the new step touches the old one at the mark that was crossed; anything else was a jump
    local mark
    if lower == state.stepUpper then
      mark = lower   -- moved apart
    elseif upper == state.stepLower then
      mark = upper   -- came closer
    end
    state.stepLower, state.stepUpper = lower, upper
    local at = (before + state.travel) / 2   -- it was crossed between the two measurements
    if mark and state.mark and mark ~= state.mark and at - state.markTravel >= MARK_MIN_TRAVEL then
      state.markRate = Clamp((mark - state.mark) / (at - state.markTravel), -1, 1)
    else
      state.markRate = nil
    end
    state.mark, state.markTravel = mark, mark and at or nil
  end
  if not state.markRate then
    return nil
  end
  return Clamp(state.mark + state.markRate * (state.travel - state.markTravel), lower, upper or math.huge)
end

-- Measures a mob: coarse range from items, refined when your position is known,
-- otherwise by the timing of the 5-yard marks.
-- Returns distance estimate, lowest, highest (or nil when nothing can be measured).
function ns.MeasureMob(unit, state, px, py, now, ...)
  local lower, upper = ns.GetDistanceRange(unit)
  state.lo, state.hi = lower, upper
  state.speed = ns.GetMobSpeed(unit)
  if select("#", ...) > 0 then state.playerSpeed = ... else state.playerSpeed = ns.GetMobSpeed("player") end
  if not lower then
    state.markRate, state.markTime, state.particles = nil, nil, nil
    return nil
  end
  now = now or GetTime()
  if px then
    local estimate, lowest, highest = Track(state, px, py, lower, upper, now, state.speed)
    if estimate then
      state.markTime, state.markRate = nil, nil   -- the mark timing starts over when needed again
      return estimate, lowest, highest
    end
  end
  state.particles, state.axis, state.cross, state.marks = nil, nil, nil, nil
  state.lastX, state.lastY = nil, nil
  local timed = TrackSteps(state, lower, upper, now)
  if timed then
    return timed, lower, upper
  end
  -- beyond the largest measurable range there is no upper bound: highest stays nil
  return upper and (lower + upper) / 2 or lower, lower, upper
end
