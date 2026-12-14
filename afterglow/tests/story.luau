-- Run the actual story/wayfinding modules from the resulting binary. Simulate
-- a player arriving at each curb, walking the marked legs, and interacting.
local r = require('@lune/roblox')
local fs = require('@lune/fs')
local luau = require('@lune/luau')
local args = require('@lune/process').args
local place = r.deserializePlace(fs.readFile(assert(args[1], 'expected a .rbxl path')))
local storage = place:GetService('ReplicatedStorage')
local world = place:GetService('Workspace')
r.implementMethod('Instance','WaitForChild',function(self,name)
    return assert(self:FindFirstChild(name),name)
end)
local cache = {}
local function module(script)
    if cache[script.Name] then return cache[script.Name] end
    local env=table.clone(r)
    env.require,env.workspace,env.script,env.game = module,world,script,place
    local value=luau.load(script.Source,{environment=env,debugName=script.Name})()
    cache[script.Name]=value
    return value
end
local C,L = module(storage.Coast),module(storage.Life)
local Path = module(storage.FilmRoute)
local signs = world['Film Trail']
local view = module(storage.FilmTrail).new(C)
local arrows = world['Local • Walk to dispatch']
local lanes = Path.build(C.jobs)
local V = r.Vector3.new
local state, now, visual = C.new(), 1000, 0
local function visible()
    local n = 0
    for _,part in arrows:GetChildren() do
        if part.Transparency < 1 then n+=1 end
        assert(part.Anchored and not part.CanCollide and not part.CanQuery)
    end
    return n
end
local function step(p)
    visual += .21
    local goal,_,_,tip = L.target(state,p)
    return view.update(state,p,goal,tip,visual)
end
local function lamp(n)
    return signs[tostring(n)].Slate:FindFirstChildWhichIsA('PointLight')
end
local function quiet(p)
    step(p)
    assert(visible()==0 and not view.line)
    for _,board in signs:GetChildren() do assert(not lamp(board.Name).Enabled) end
end
local function walk(phase)
    local lane,job = lanes[phase],C.jobs[phase]
    local index = phase==10 and 1 or phase
    local entrance=signs[tostring(index)]
    local toward=entrance.Slate.CFrame.RightVector
    assert((job.door-entrance.Slate.CFrame.Position):Dot(toward)>4, 'lens must face the door')
    if phase==1 then
        step(C.spawn)
        assert(visible()>0 and view.line and #view.line>=3)
    end
    state.car=r.CFrame.new(job.park)
    C.mount(state,'Drive',state.car)
    local target=step(job.park)
    assert(target==job.park and not view.line and visible()==0)
    assert(lamp(index).Enabled and entrance.Slate.Lettering.Title.Text==string.format('STOP %02d',phase))
    local _,exit=L.press(state,'Ride',job.park,now)
    assert(exit and state.mode=='Walk')
    step(exit)
    assert(view.line and visible()>0)
    for _,leg in lane.legs do
        for i=0,9 do
            local p=leg.a:Lerp(leg.b,i/10)+V(0,3.5,0)
            local dest=step(p)
            if C.within(p,job.goal,11.8) then
                assert(visible()==0 and not view.line)
            else
                assert(view.line and dest and (dest-p):Dot(leg.unit)>=-.001,'trail leads backwards at '..phase)
            end
        end
    end
    step(job.goal)
    assert(visible()==0 and L.prompt(state,job.goal)==job.action)
end
local function transfer()
    if state.mode=='Jet' then
        quiet(state.frame.Position)
        L.press(state,'Act',state.frame.Position,now)
        assert(state.mode=='Glide')
        quiet(state.frame.Position)
        L.tick(state,C.glideTime,now)
    elseif state.mode=='Heli' then
        quiet(state.frame.Position)
        L.tick(state,C.heliTime,now)
    end
    assert(state.mode=='Walk')
end
local function play(run,spacing)
    for phase=1,10 do
        local job=C.jobs[phase]
        assert(state.phase==phase)
        if phase==3 then
            L.press(state,'Free',job.door,now)
            assert(state.free)
            quiet(job.door)
            now+=70
            L.press(state,'Free',job.door,now)
            assert(not state.free)
        end
        if lanes[phase] then walk(phase) else quiet(job.goal) end
        now+=spacing
        assert(L.press(state,'Act',job.goal,now))
        assert(state.phase==phase+1)
        assert(state.filmSplit==(phase-1)*spacing, 'incorrect time at '..phase)
        view.sync(state,phase,now)
        local label={Text='ordinary clock'}
        view.clock(label,state,now+1)
        if phase==1 then assert(label.Text=='ordinary clock')
        elseif run==1 then assert(label.Text:find('Split'))
        else assert(label.Text:find('-',1,true),'missing gain: '..label.Text) end
        label.Text='ordinary clock'
        view.clock(label,state,now+5)
        assert(label.Text=='ordinary clock')
        transfer()
    end
    assert(state.finished==9*spacing and state.best==state.finished and state.bonus==1000)
    quiet(C.spawn)
    print('Run',run,'elapsed',state.finished,'Free Mode excluded, all 10 stops and transfers passed')
end
play(1,30)
local count=#arrows:GetChildren()
C.press(state,'Act',C.jobs[1].goal,now)
assert(state.phase==1 and state.filmSplit==0)
view.sync(state,11,now)
play(2,29)
assert(#arrows:GetChildren()==count,'walk markers did not reuse the pool')
local history={}
local a,b=Path.checkpoint(history,4,{phase=5,filmSplit=40})
assert(a and not b)
local slower,behind=Path.checkpoint(history,4,{phase=5,filmSplit=42})
assert(slower:find('+2.0s',1,true) and behind and history[4]==40)
print('Best splits, slowdown feedback, reset and arrow reuse OK')
