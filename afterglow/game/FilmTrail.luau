-- Local presentation only. The server still owns every job, fee and timer.
local Route = require(script.Parent:WaitForChild('FilmRoute'))
local V, CF, rotate = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromHex
local mint, amber, star, rest = rgb('5af2d4'),rgb('ffb63c'),rgb('ffebaa'),rgb('3c858b')
local Film = {}

local function signs()
    local set = workspace:FindFirstChild('Film Trail')
    local catalog = {}
    if not set then return catalog end
    for _,m in set:GetChildren() do
        local index = tonumber(m.Name)
        local panel = m:FindFirstChild('Slate')
        if not index or not panel then continue end
        local lamps = {}
        for _,part in m:GetChildren() do
            local n = tonumber(part.Name:match('^Chase (%d)$'))
            if n then table.insert(lamps,{part=part, slot=n}) end
        end
        local title = panel.Lettering.Title
        local light = panel:FindFirstChildWhichIsA('PointLight')
        catalog[index] = {lamps=lamps,title=title,label=title.Text,light=light}
        if light then light.Enabled = false end
    end
    return catalog
end

local function sign(board,phase,pulse)
    if not board then return end
    board.title.Text = phase and string.format('STOP %02d',phase) or board.label
    if board.light then board.light.Enabled = phase ~= nil end
    for _,lamp in board.lamps do
        lamp.part.Color = if not phase then rest elseif pulse == lamp.slot then star else mint
        lamp.part.Material = if phase then Enum.Material.Neon else Enum.Material.SmoothPlastic
    end
end

local function marker(where, size)
    local p = Instance.new('Part')
    p.Name = 'Film trail'
    p.Anchored,p.CastShadow = true,false
    p.CanCollide,p.CanQuery,p.CanTouch = false,false,false
    p.Material,p.Size,p.Transparency = Enum.Material.Neon,size,1
    p.Parent = where
    return p
end

function Film.new(coast)
    local lanes, catalog = Route.build(coast.jobs), signs()
    local api, bests, lights = {}, {}, {}
    local split, behind, splitUntil = nil, false, 0
    local stage = Instance.new('Folder')
    stage.Name = 'Local • Walk to dispatch'
    stage.Parent = workspace
    local board, previous, oldPulse, due = nil, nil, 0, 0
    for _,b in catalog do sign(b,nil,0) end

    local function layout(lane)
        if lane==previous then return end
        previous = lane
        for _,pair in lights do
            pair[1].Transparency, pair[2].Transparency = 1,1
        end
        if not lane then return end
        for i,item in lane.frames do
            if not lights[i] then
                local size = V(.285,.073,1.64)
                lights[i] = {marker(stage,size),marker(stage,size)}
            end
            for k,part in lights[i] do
                local side = if k==1 then -1 else 1
                part.CFrame = item.pose * CF(.49*side,0,0) * rotate(0,.754*side,0)
            end
        end
    end

    local function show(lane,progress,now)
        layout(lane)
        if not lane then return end
        local pulse = math.floor(now*6)
        for i,item in lane.frames do
            local on = item.distance > progress+1.3
            local focus = (i-pulse)%5 == 0
            for _,part in lights[i] do
                part.Transparency = if not on then 1 elseif focus then .02 else .22
                part.Color = focus and star or amber
            end
        end
    end

    function api.update(s,p,goal,tip,now,followCar)
        local lane = Route.street(lanes,s,p)
        if followCar and s.phase==2 and not s.free and s.mode=='Walk' and p.Y>=0 and p.Y<9
            and (s.car.Position-coast.carStart.Position).Magnitude<2 and (p-coast.spawn).Magnitude<52 then
            lane = lanes.car
        end
        local nextSign = lane and not lane.returning and catalog[s.phase == 10 and 1 or s.phase]
        local pulse = math.floor(now*5)%3+1
        if nextSign ~= board or pulse ~= oldPulse then
            if board and board ~= nextSign then sign(board,nil,0) end
            board,oldPulse = nextSign,pulse
            if board then sign(board,s.phase,pulse) end
        end
        if s.mode ~= 'Walk' or not lane or not goal or coast.within(p,coast.jobs[s.phase].goal,11.8) then
            layout(nil); api.line = nil
            return goal,tip
        end
        if lane.returning and coast.within(p,s.car.Position,18.6) then
            layout(nil); api.line = nil
            return s.car.Position,'Your car is ready.'
        end
        local distance, corner = Route.locate(lane,p)
        if not distance then
            layout(nil); api.line = nil
            return goal,tip
        end
        if now>=due or previous~=lane then
            due = now+.08
            show(lane,distance,now)
            local line = {p}
            for i=corner,#lane.points do table.insert(line,lane.points[i]) end
            api.line = line
        end
        local dest = lane.points[corner] + V(0,3.5,0)
        if lane.returning then tip = 'Follow gold arrows back to your car.'
        elseif s.phase == 1 then tip = 'Follow the gold arrows to the film bag on the bench.'
        elseif s.phase==10 then tip = 'Follow the gold turn around the bench to ARCHIVE.'
        elseif corner<#lane.points then tip = 'Follow the gold arrows past the movie camera.' end
        return dest,tip
    end

    function api.sync(state, previousPhase, now)
        if state.phase==previousPhase then return end
        split,behind = Route.checkpoint(bests,previousPhase,state)
        splitUntil = now+4
    end

    function api.clock(label,state,now)
        label.TextColor3 = mint
        if split and now<splitUntil and not state.free and state.shift==0 then
            label.Text = split
            label.TextColor3 = behind and amber or mint
        end
    end
    return api
end

return Film
