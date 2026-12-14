-- lune run tests/course <built place>
local fs = require('@lune/fs')
local roblox = require('@lune/roblox')
local luau = require('@lune/luau')
local args = require('@lune/process').args
local place = roblox.deserializePlace(fs.readFile(assert(args[1], 'expected a .rbxl path')))
local rs = place:GetService('ReplicatedStorage')
local function load(module)
    return luau.load(module.Source, {debugName=module.Name,environment={Vector3=roblox.Vector3,CFrame=roblox.CFrame}})()
end
local count = 0
for _,obj in place:GetDescendants() do
    if obj:IsA('LuaSourceContainer') then
        luau.compile(obj.Source)
        count += 1
    end
end
local T = load(rs.MantaTrack)
local C = load(rs.Coast)
local cabinet = place:GetService('Workspace')['Manta Run'].Launch.PrimaryPart.CFrame.Position
local distance = (C.spawn - cabinet - roblox.Vector3.new(0,3,0)).Magnitude
local s = C.new()
assert(T.canFly(s,distance) and C.walkPrompt(s,C.spawn) == nil)
assert(not T.canFly(s,13.01))
local garage = load(rs.Atlas).places[1]
assert(T.canFly(s, (garage.entry - cabinet - roblox.Vector3.new(0,3,0)).Magnitude))
assert(C.walkPrompt(s,C.jobs[1].goal) == 'Collect the film bag')
s.phase = 2
assert(not T.canFly(s,0))
s.free = true
assert(T.canFly(s,0))
for key, value in {mode='Drive', building=1, shift=1, gameId=1} do
    local altered = table.clone(s)
    altered[key] = value
    assert(not T.canFly(altered,0))
end
print('Compiled',count,'scripts; story and Free Mode eligibility OK')
for i=0,T.count do
    local a, b, c = T.frame(i-.0001), T.frame(i), T.frame(i+.0001)
    assert((a.Position-b.Position).Magnitude < .1 and (c.Position-b.Position).Magnitude < .1)
    assert(a.LookVector:Dot(c.LookVector) > .999)
end
local maxScore = 0
for i=1,T.count do maxScore += 175 + math.min(i-1,5)*15 end
local function simulate(fps, steer)
    local run = T.new()
    local time, judgements = 0, 0
    while run.gate <= T.count do
        local dt = 1/fps
        local result = T.step(run,dt,steer(run))
        if result then
            judgements += 1
            assert(result.gate == judgements and result.bonus >= 0)
        end
        assert(math.abs(run.x) <= T.limit and time < 35)
        time += dt
    end
    assert(judgements == T.count and #run.results == T.count)
    assert(time >= 34.2 - .00001 and time <= 34.2 + 1/fps + .0001)
    assert(not T.step(run,1,1) and run.gate == T.count+1)
    return run
end
for _,fps in {15,30,60,120} do
    local pilot = simulate(fps,function(run)
        local dx = T.offsets[run.gate] - run.x
        return math.abs(dx) < .42 and 0 or math.sign(dx)
    end)
    assert(pilot.perfect == T.count and pilot.score == maxScore)
    local missed = simulate(fps,function() return 0 end)
    assert(missed.hits == 4 and missed.perfect == 2 and missed.score < pilot.score)
    local edge = simulate(fps,function() return 1 end)
    assert(edge.x == T.limit and edge.hits < T.unlock)
    print(fps,'fps: all centers',pilot.score,'idle',missed.score,'held right',edge.score)
end
local dropped = T.new()
T.step(dropped,40,0)
assert(#dropped.results == T.count and dropped.hits == 4)
local frozen = T.new()
T.step(frozen,0,1)
assert(frozen.x==0 and frozen.clock==0)
print('Course timing, limits, combo, pause and late frames OK')
