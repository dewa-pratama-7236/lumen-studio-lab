-- A run is local to the pilot. It never edits the delivery clock, money, or ride state.
local Track = {}
local V = Vector3.new

-- One control point per gate, plus a lead-in and a coast past the finish.
-- Cross the pier, follow the west avenue, turn above the towers, return via the ship.
local knots = {
    V(671, 116, 1100), V(414, 94, 950), V(157, 98, 775), V(-96, 124, 580),
    V(-275, 137, 345), V(-307, 172, 52), V(-277, 215, -243), V(-116, 290, -471),
    V(163, 280, -512), V(427, 251, -394), V(657, 179, -158), V(620, 140, 162),
    V(456, 114, 455), V(209, 105, 628),
}
Track.offsets = {0, -16, 12, 22, -9, -23, 8, 21, -17, 0, -22, 16}
Track.count = #Track.offsets
Track.limit = 27
Track.radius = 11.25
Track.center = 3.5
Track.unlock = 9

function Track.frame(t)
    t = math.clamp(t, 0, Track.count + 1)
    local i = math.min(math.floor(t) + 1, #knots - 1)
    local a, b = knots[i], knots[i+1]
    local left = knots[i-1] or (2*a - b)
    local right = knots[i+2] or (2*b - a)
    local u = t - (i-1)
    local v = .5 * (b - left)
    local w = left - 2.5*a + 2*b - .5*right
    local z = .5 * (right - left + 3*(a - b))
    local p = a + u*(v + u*(w + u*z))
    local tangent = v + u*(2*w + 3*u*z)
    return CFrame.lookAt(p, p + tangent)
end

function Track.canFly(s, distance)
    return s ~= nil and s.mode == 'Walk' and s.building == 0 and s.gameId == 0
        and s.shift == 0 and (s.free or s.phase > 10 or (s.phase == 1 and s.started == 0))
        and distance <= 13 -- includes the Undertow map entrance as well as spawn
end

function Track.new(practice)
    return {practice=practice==true, count=practice and 3 or Track.count, gate=1, clock=0, x=0, speed=0, hits=0, perfect=0, streak=0, score=0, results={}}
end

local function leg(gate)
    return 3.4 - .1*(gate-1)
end

function Track.progress(run)
    return run.gate-1 + run.clock/leg(run.gate)
end

local function steer(run, input, dt)
    -- Exact integration of a damped stick, including between two rendered frames.
    local desired = 39 * math.clamp(input, -1, 1)
    local decay = math.exp(-11*dt)
    local delta = run.speed - desired
    run.x += desired*dt + delta*(1-decay)/11
    run.speed = desired + delta*decay
    if math.abs(run.x) >= Track.limit then
        run.x = math.clamp(run.x, -Track.limit, Track.limit)
        run.speed = 0
    end
end

local function judge(run)
    local error = math.abs(run.x - Track.offsets[run.gate])
    local hit, perfect = error <= Track.radius, error <= Track.center
    run.streak = hit and run.streak + 1 or 0
    local bonus = hit and (100 + 15*math.min(5, run.streak-1) + (perfect and 75 or 0)) or 0
    if hit then run.hits += 1 end
    if perfect then run.perfect += 1 end
    run.score += bonus
    local result = {gate=run.gate, hit=hit, perfect=perfect, bonus=bonus}
    run.results[run.gate] = result
    run.gate += 1
    run.clock = 0
    return result
end

function Track.step(run, dt, input)
    -- Split at gate planes. Late frames cannot skip a ring or score it twice.
    local result
    if run.practice then dt *= .66 end
    while dt > 0 and run.gate <= run.count do
        local remaining = leg(run.gate) - run.clock
        local slice = math.min(dt, remaining)
        steer(run, input, slice)
        run.clock += slice
        dt -= slice
        if slice >= remaining then result = judge(run) end
    end
    return result
end

return Track
