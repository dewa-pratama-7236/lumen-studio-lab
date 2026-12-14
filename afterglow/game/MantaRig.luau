-- The model in Workspace is the same rig the pilot flies. These transforms are
-- local: a second player can keep admiring the kite at its launch cabinet.
local Track = require(script.Parent:WaitForChild('MantaTrack'))
local V, CF, rotate = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromHex
local mint, gold, cream = rgb('6bffe4'), rgb('ffad3f'), rgb('ffedab')
local Rig = {}

local function segment(model, pose, size, color)
    local p = Instance.new('Part')
    p.Name = 'Sky light'
    p.Size, p.CFrame = size, pose
    p.Anchored, p.CastShadow = true, false
    p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
    p.Material, p.Color = Enum.Material.Neon, color
    p.Parent = model
    return p
end

local function gate(bright)
    local m = Instance.new('Model')
    m.Name = bright and 'Target' or 'Next gate'
    local root = segment(m, CF(), V(.1,.1,.1), mint)
    root.Transparency = 1
    m.PrimaryPart = root
    local r, steps = Track.radius, 32
    for i = 1, steps do
        local angle = i * math.pi*2/steps
        local frame = rotate(0, 0, angle)
        local intense = i%8 == 0
        local tone = if bright then (intense and cream or gold) else rgb('d78960')
        local arc = segment(m, frame*CF(r,0,0), V(intense and 1.45 or .64, 2*r*math.tan(math.pi/steps)+.04, .65), tone)
        arc.Transparency = bright and .04 or .57
        if bright and i%4 == 0 then
            segment(m, frame*CF(r+1.69, 0, 0), V(1.34,.42,.44), cream)
        end
    end
    if bright then
        for i = 1, 4 do
            local frame = rotate(0,0,math.pi*i/2 + math.pi/4)
            segment(m, frame*CF(1.42,0,0), V(.28,2.85,.25), mint)
        end
    end
    return m
end

local function ribbon(wing)
    local tip = wing:FindFirstChild('Wing tip')
    local a, b = Instance.new('Attachment'), Instance.new('Attachment')
    a.Position, b.Position = V(0,.17,0), V(0,-.17,0)
    a.Parent, b.Parent = tip, tip
    local trail = Instance.new('Trail')
    trail.Name = 'Slipstream'
    trail.Enabled, trail.FaceCamera, trail.LightEmission = false, true, 1
    trail.Attachment0, trail.Attachment1 = a, b
    trail.Lifetime, trail.MinLength = .27, .16
    trail.Color = ColorSequence.new(cream, mint)
    trail.Transparency = NumberSequence.new(.09, 1)
    trail.Parent = tip
    return trail
end

local sunset = {
    ['009dba']='ff714b', ['28c6ca']='ffa23a', ['65eada']='ffdf71',
    ['056d92']='c63359', ['154972']='802e62', ['142e54']='48274f',
}

function Rig.new(kit)
    local keel, port, starboard, tail = kit.Keel, kit.Port, kit.Starboard, kit.Streamer
    local rest = keel:GetPivot()
    local left = rest:ToObjectSpace(port:GetPivot())
    local right = rest:ToObjectSpace(starboard:GetPivot())
    local aft = rest:ToObjectSpace(tail:GetPivot())
    local wake = {ribbon(port), ribbon(starboard)}
    local rings, last, age = nil, nil, 0
    local api = {post = kit.Launch:GetPivot().Position + V(0,3,0)}

    local function pose(cf, flap, swing)
        keel:PivotTo(cf)
        port:PivotTo(cf * left * rotate(0,0,-flap))
        starboard:PivotTo(cf * right * rotate(0,0,flap))
        tail:PivotTo(cf * aft * rotate(.067*math.sin(4*age),swing,0))
    end

    function api.idle(t)
        age = t
        local pulse = math.sin(t*math.pi)
        pose(rest * CF(0,.16*pulse,0) * rotate(.035*pulse,0,.025*pulse), .15*pulse, .124*pulse)
    end

    function api.unlock()
        for _,model in {keel, port, starboard, tail} do
            for _,p in model:GetChildren() do
                if p:IsA('BasePart') then
                    local tone = sunset[string.lower(p.Color:ToHex())]
                    if tone then p.Color = rgb(tone) end
                end
            end
        end
        for _,trail in wake do trail.Color = ColorSequence.new(cream, rgb('ff726e')) end
    end

    function api.stop()
        for _,trail in wake do
            trail.Enabled = false
            trail:Clear()
        end
        if rings then
            for _,m in rings do m:Destroy() end
            rings, last = nil, nil
        end
        api.idle(0)
    end

    local function placeGates(first,count)
        if first == last then return end
        last = first
        if not rings then rings = {gate(true), gate(false)} end
        for j, m in rings do
            local i = first + j-1
            if i <= count then
                m:PivotTo(Track.frame(i) * CF(Track.offsets[i],0,0))
                m.Parent = kit
            else
                m.Parent = nil
            end
        end
    end

    function api.fly(camera, run, t, moving, dt)
        age += dt
        placeGates(run.gate,run.count)
        local steer = run.speed/39
        local path = Track.frame(t)
        local pulse = math.sin(age*4.3)
        local cf = path * CF(run.x,.21*pulse,0) * rotate(.094+.052*pulse, -.105*steer, -.48*steer)
        pose(cf, .084 + .244*pulse, .176*math.sin(age*3.7) + .21*steer)
        for _,trail in wake do
            if moving ~= trail.Enabled then
                trail.Enabled = moving
                if not moving then trail:Clear() end
            end
        end
        -- Back away in portrait to leave both wing tips visible.
        local aspect = camera.ViewportSize.X / math.max(1,camera.ViewportSize.Y)
        local pull = math.clamp(18.5/math.max(.35,aspect), 17.5, 40)
        local eye = path * V(run.x*.92, pull*.43, pull)
        local aim = path * V(run.x, .3, -pull*.8)
        camera.CameraType = Enum.CameraType.Scriptable
        camera.CFrame = CFrame.lookAt(eye, aim)
        camera.Focus = CF(cf.Position)
        camera.FieldOfView = 64 + (moving and 2*math.abs(steer) or 0)
    end

    return api
end

return Rig
