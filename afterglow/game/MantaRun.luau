-- Client-only remote kite. The avatar stays at the cabinet; flying never
-- sends a ride, reward, position, or score to the server.
local Players = game:GetService('Players')
local Input = game:GetService('UserInputService')
local Gui = game:GetService('GuiService')
local Sounds = game:GetService('SoundService')
local Track = require(script.Parent:WaitForChild('MantaTrack'))
local Rig = require(script.Parent:WaitForChild('MantaRig'))
local Deck = require(script.Parent:WaitForChild('MantaDeck'))
local Life = require(script.Parent:WaitForChild('Life'))
local K = Enum.KeyCode
local Manta = {}

local function sound(asset, gain, looped)
    local s = Instance.new('Sound')
    s.Name = 'Manta Run'
    s.SoundId = 'rbxasset://sounds/'..asset
    s.Volume, s.Looped, s.Parent = gain, looped, Sounds
    return s
end

function Manta.new(instruments, H)
    local kit = workspace:FindFirstChild('Manta Run')
    if not kit then
        -- Removing the optional exhibit in Studio should not disable the city.
        local function off() return false end
        return {near=off, active=off, board=off, step=off, key=off, stop=off}
    end
    local player = Players.LocalPlayer
    local rig = Rig.new(kit)
    local ping = sound('electronicpingshort.wav',.15,false)
    local wind = sound('action_falling.mp3',.05,true)
    local api = {}
    local mode, run, deck = 'street', nil, nil
    local best, unlocked, record = 0, false, false
    local previous, locked, pilot
    local idleClock, idleDue, coast = 0, 0, 0

    function api.active() return mode ~= 'street' end

    function api.near(s, p)
        return Track.canFly(s, (p - rig.post).Magnitude)
    end

    local function start(alternate)
        if mode ~= 'ready' and mode ~= 'results' then return end
        local practice = mode=='ready' and run.practice
        if alternate==true then practice=not practice end
        run, mode, coast, record = Track.new(practice), 'flying', 0, false
        wind:Play()
    end

    function api.stop()
        if mode == 'street' then return end
        mode = 'street'
        deck.hide()
        instruments.Visible = true
        wind:Stop()
        if locked then locked:Enable(); locked = nil end
        if previous and previous.camera == workspace.CurrentCamera then
            local cam = previous.camera
            cam.CFrame, cam.Focus = previous.pose, previous.focus
            cam.FieldOfView, cam.CameraType = previous.fov, previous.kind
        end
        previous, pilot = nil, nil
        rig.stop()
    end

    deck = Deck.new(player:WaitForChild('PlayerGui'), H, start, api.stop)
    player.CharacterRemoving:Connect(api.stop)

    function api.board(s, practice)
        if api.active() then return true end
        local avatar, camera = player.Character, workspace.CurrentCamera
        local root = avatar and avatar:FindFirstChild('HumanoidRootPart')
        if not root or not camera or not api.near(s,root.Position) then return false end
        -- A story, job, or normal street interaction always gets first refusal.
        if Life.prompt(s,root.Position) then return false end
        pilot = avatar
        previous = {camera=camera, pose=camera.CFrame, focus=camera.Focus,
            fov=camera.FieldOfView, kind=camera.CameraType}
        mode, run, record, coast = 'ready', Track.new(practice), false, 0
        instruments.Visible = false
        return true
    end

    function api.key(key)
        if not api.active() then return false end
        if key == K.F or key == K.ButtonB or key == K.ButtonX or key == K.Backspace then
            api.stop()
        elseif key == K.P or key == K.ButtonR1 then
            start(true)
        elseif key == K.E or key == K.Return or key == K.ButtonA or key == K.ButtonY then
            start()
        end
        return true
    end

    local function steering(stick)
        local buttons = deck.steer()
        if buttons ~= 0 then return buttons end
        local left = Input:IsKeyDown(K.A) or Input:IsKeyDown(K.Left)
        local right = Input:IsKeyDown(K.D) or Input:IsKeyDown(K.Right)
        if left or right then return (right and 1 or 0) - (left and 1 or 0) end
        return math.sign(stick) * math.clamp((math.abs(stick)-.15)/.85,0,1)
    end

    local function advance(dt, stick)
        local result = Track.step(run,dt,steering(stick))
        if not result then return end
        deck.feedback(result)
        if result.hit then
            ping.PlaybackSpeed = (result.perfect and 1.41 or 1) + math.min(6,run.streak)*.066
            ping:Play()
        end
        if run.gate > run.count then
            mode = 'results'
            wind:Stop()
            if run.practice then return end
            record = run.score > best
            best = math.max(best,run.score)
            if not unlocked and run.hits >= Track.unlock then
                rig.unlock()
                unlocked = true
            end
        end
    end

    function api.step(dt, s, camera, root, hum, gamepad, stick, controls)
        if not api.active() then
            -- Keep almost 400 parts off the render path except near the stand.
            idleClock += dt
            if idleClock >= idleDue and (camera.CFrame.Position-rig.post).Magnitude < 110 then
                rig.idle(idleClock)
                idleDue = idleClock + 1/20
            end
            return false
        end
        if pilot ~= root.Parent or camera ~= previous.camera or not api.near(s,root.Position) then
            api.stop()
            return false
        end
        if controls and not locked and controls.controlsEnabled ~= false then
            controls:Disable()
            locked = controls
        end
        player:Move(Vector3.zero, false)
        hum.Jump = false
        dt = math.min(dt,.12)
        if Gui.MenuIsOpen or Input:GetFocusedTextBox() then dt = 0 end
        if mode == 'flying' then advance(dt,stick) end
        if mode == 'results' then coast += dt end
        local t = Track.progress(run) + .43*(1-math.exp(-coast))
        rig.fly(camera,run,t,mode == 'flying',dt)
        deck.show(mode,run,gamepad,best,unlocked,record,dt,camera.ViewportSize)
        return true
    end

    return api
end

return Manta
