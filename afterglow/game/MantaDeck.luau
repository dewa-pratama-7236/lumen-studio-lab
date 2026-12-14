-- Reuse the city's native text, button and panel styles inside the device safe area.
local Input = game:GetService('UserInputService')
local Track = require(script.Parent:WaitForChild('MantaTrack'))
local xy, rgb = UDim2.fromOffset, Color3.fromHex
local ink, slate, navy = rgb('091823'), rgb('325166'), rgb('162f46')
local white, dim = rgb('fffcf3'), rgb('bcd2d8')
local mint, gold, rose = rgb('62f5d5'), rgb('ffbe63'), rgb('ff8393')
local middle = Enum.TextXAlignment.Center
local Deck = {}

function Deck.new(parent, H, start, stop)
    local gui = Instance.new('ScreenGui')
    gui.Name, gui.DisplayOrder, gui.ResetOnSpawn = 'Manta Run', 7, false
    gui.Enabled, gui.Parent = false, parent
    local safe = H.rect(gui,'Safe bounds',0,0,1,1,ink,1)
    safe.Size = UDim2.fromScale(1,1)
    local layer = H.rect(safe,'Flight deck',0,0,1,1,ink,1)
    local scale = Instance.new('UIScale')
    scale.Parent = layer
    local function card(name, w, h)
        local frame = H.rect(layer,name,0,0,w,h,ink,.055,2)
        H.round(frame,12)
        H.outline(frame,dim,.69)
        return frame
    end
    local function label(host,name,x,y,w,h,text,size,tint)
        return H.label(host,name,x,y,w,h,text,size,tint,Enum.Font.GothamBold,middle,4)
    end
    local function button(host,name,x,y,w,h,text,bg,fg,fn)
        local b = H.button(host,name,x,y,w,h,text,bg,fg,fn,6)
        b.Selectable = false
        return b
    end

    local desk = card('Kite club',372,236)
    local kicker = label(desk,'Division',10,8,352,18,'',12,mint)
    local headline = label(desk,'Title',9,27,354,37,'Manta Run',29,white)
    local rule = label(desk,'How to fly',9,67,354,21,'',14,white)
    local prize = label(desk,'Sunset colors',9,90,354,23,'',13,gold)
    local launch = button(desk,'Launch',12,120,214,53,'Fly',mint,ink,start)
    local back = button(desk,'Back to street',234,120,126,53,'Back',navy,white,stop)

    local alternate = button(desk,'Practice switch',12,181,348,44,'Practice',navy,gold,function() start(true) end)
    local hud = card('Skyline circuit',274,61)
    local gate = label(hud,'Gate',9,8,93,23,'',14,white)
    local score = label(hud,'Score',104,8,92,23,'',18,gold)
    local combo = label(hud,'Chain',197,8,66,23,'',14,mint)
    local segments = {}
    for i = 1,Track.count do
        local piece = H.rect(hud,'Ring '..i,12+(i-1)*21,41,18,6,slate,0,3)
        H.round(piece,3)
        segments[i] = piece
    end
    local leave = button(layer,'Land',0,0,91,51,'Exit',navy,white,stop)
    local flash = card('Result',210,34)
    local result = label(flash,'Judgement',0,0,210,34,'',15,mint)
    local gauge = card('Flight line',240,53)
    local status = label(gauge,'Heading',4,3,232,21,'',12,dim)
    local lane = H.rect(gauge,'Lane',10,30,220,9,slate,0,3)
    H.round(lane,5)
    local band = H.rect(lane,'Gate width',0,0,10,9,gold,0,4)
    H.round(band,4)
    local center = H.rect(lane,'Perfect',0,0,10,9,mint,0,5)
    local cursor = H.rect(lane,'Pilot',0,-6,5,21,white,0,6)
    H.round(cursor,3)
    H.outline(cursor,ink,.08)
    local left = button(layer,'Bank left',0,0,77,65,'←',navy,mint,function() end)
    local right = button(layer,'Bank right',0,0,77,65,'→',navy,mint,function() end)
    left.TextSize, right.TextSize = 29, 29
    local holds = {}
    local function press(button, direction)
        button.InputBegan:Connect(function(obj)
            if obj.UserInputType == Enum.UserInputType.Touch or obj.UserInputType == Enum.UserInputType.MouseButton1 then
                holds[obj] = direction
            end
        end)
    end
    press(left,-1)
    press(right,1)
    Input.InputEnded:Connect(function(obj)
        holds[obj] = nil
        if obj.UserInputType == Enum.UserInputType.MouseButton1 then
            for key in holds do
                if key.UserInputType == obj.UserInputType then holds[key] = nil end
            end
        end
    end)
    Input.WindowFocusReleased:Connect(function() table.clear(holds) end)

    local api = {}
    local flashTime, units = 0, 1
    local oldWidth, oldHeight, lastMode, lastControl = 0, 0, '', ''
    local function layout(size)
        if size.X < 2 or size.Y < 2 then return end
        if size.X == oldWidth and size.Y == oldHeight then return end
        oldWidth, oldHeight = size.X, size.Y
        local k = math.clamp(math.min(size.X/420, size.Y/344), .68, 1.22)
        local w, h = size.X/k, size.Y/k
        scale.Scale, layer.Size = k, xy(w,h)
        desk.Position = xy(w/2-186, math.clamp(.095*h,8,74))
        hud.Position = xy(math.max(8,math.min((w-274)/2,w-390)),11)
        leave.Position = xy(w-101,13)
        flash.Position = xy(w/2-105,80)
        left.Position, right.Position = xy(12,h-84), xy(w-89,h-84)
        local width = math.min(282,w-202)
        gauge.Position, gauge.Size = xy((w-width)/2,h-78), xy(width,53)
        status.Size, lane.Size = xy(width-8,21), xy(width-20,9)
        units = (width-20)/72
        band.Size, center.Size = xy(2*Track.radius*units,9), xy(2*Track.center*units,9)
    end

    function api.steer()
        local n = 0
        for obj, value in holds do
            if obj.UserInputState == Enum.UserInputState.Cancel or obj.UserInputState == Enum.UserInputState.End then
                holds[obj] = nil
            else n += value end
        end
        return math.clamp(n,-1,1)
    end

    function api.hide()
        gui.Enabled = false
        lastMode, flashTime = '', 0
        table.clear(holds)
    end

    function api.feedback(judgement)
        flashTime = .88
        result.TextColor3 = judgement.perfect and mint or judgement.hit and gold or rose
        result.Text = if not judgement.hit then 'Wide   /   Keep going'
            else (judgement.perfect and 'Perfect' or 'Gate clear')..'    +'..judgement.bonus
    end

    function api.show(mode, run, pad, best, unlocked, newRecord, dt, viewport)
        gui.Enabled = true
        layout(safe.AbsoluteSize.X > 1 and safe.AbsoluteSize or viewport)
        local live = mode == 'flying'
        local control = pad and 'pad' or Input.TouchEnabled and 'touch' or 'keys'
        local touch = control == 'touch'
        if mode ~= lastMode or control ~= lastControl then
            lastMode, lastControl = mode, control
            table.clear(holds)
            desk.Visible = not live
            hud.Visible, gauge.Visible, leave.Visible = live, live, live
            left.Visible, right.Visible = live and not pad, live and not pad
            local done = mode == 'results'
            local push = pad and 'A   ' or touch and '' or 'E   '
            local exit = pad and 'B   ' or touch and '' or 'F   '
            launch.Text = push..(done and 'Fly again' or 'Launch')
            back.Text, leave.Text = exit..'Back', exit..'Exit'
            kicker.Text = (newRecord and 'NEW BEST' or 'KITE CLUB   /   BEST')..string.format('    %04d',best)
            headline.Text = done and string.format('%d / %d    ·    %d pts',run.hits,Track.count,run.score) or 'Manta Run'
            local steer = pad and 'Left stick' or touch and 'Hold the arrows' or 'A / D'
            rule.Text = done and string.format('%d perfect centers    /    %d missed',run.perfect,Track.count-run.hits)
                or steer..' to steer through 12 gold rings.'
            prize.Text = unlocked and 'Sunset colors unlocked for this session' or 'Clear 9 rings to unlock sunset colors.'
            local altKey = pad and 'RB   ' or touch and '' or 'P   '
            alternate.Text = altKey..'Practice three gates'
            if run.practice then
                kicker.Text = 'KITE CLUB   /   PRACTICE'
                headline.Text = done and string.format('%d of 3 gates',run.hits) or 'Take a practice flight'
                rule.Text = done and 'Ready for all 12? You can practice again.' or steer..' to steer. Line up with the mint diamond.'
                prize.Text = 'Slower pace. Your best score stays unchanged.'
                launch.Text = push..(done and 'Fly all 12' or 'Try 3 gates')
                alternate.Text = altKey..(done and 'Practice again' or 'Full flight instead')
            end
            for i, piece in segments do
                local width=252/run.count
                piece.Visible=i<=run.count
                piece.Size=xy(width-3,6)
                piece.Position=xy(12+(i-1)*width,41)
            end
            if not live then flashTime = 0 end
        end
        flashTime = math.max(0,flashTime-dt)
        flash.Visible = live and flashTime > 0
        if not live then return end
        gate.Text = string.format('GATE  %02d/%d',run.gate,run.count)
        score.Text = run.practice and 'TRAINING' or string.format('%04d',run.score)
        combo.Text = '× '..run.streak
        for i, piece in segments do
            local r = run.results[i]
            piece.BackgroundColor3 = if r then (r.perfect and mint or r.hit and gold or rose)
                else (i == run.gate and white or slate)
        end
        local target = Track.offsets[run.gate]
        local distance = math.abs(run.x-target)
        local difference = target - run.x
        band.Position = xy((36 + target - Track.radius)*units,0)
        center.Position = xy((36 + target - Track.center)*units,0)
        cursor.Position = xy((36 + run.x)*units - 2.5,-6)
        status.TextColor3 = distance <= Track.center and mint or distance <= Track.radius and gold or white
        status.Text = if distance <= Track.center then 'ON CENTER'
            elseif distance <= Track.radius then 'IN THE RING'
            elseif difference < 0 then '←   STEER LEFT' else 'STEER RIGHT   →'
    end
    return api
end

return Deck
