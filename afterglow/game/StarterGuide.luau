-- Session-local onboarding. The story, player rig, and car are still managed
-- by the existing server. This controller owns only the welcome pass and hints.
local Input=game:GetService('UserInputService')
local Players=game:GetService('Players')
local Rules=require(script.Parent:WaitForChild('StarterRules'))
local K=Enum.KeyCode
local xy=UDim2.fromOffset
local color=Color3.fromHex
local Guide={}
local choices={
    [K.One]=1,[K.Return]=1,[K.E]=1,[K.ButtonA]=1,
    [K.Two]=2,[K.G]=2,[K.ButtonX]=2,
    [K.Three]=3,[K.ButtonY]=3,
    [K.Q]=4,[K.ButtonB]=4,[K.Backspace]=4,
}

function Guide.new(C, view, ui, send, widgets)
    local player = Players.LocalPlayer
    local s, position, controls
    local opened, visited, enabled, tookCar = false, false, true, false
    local api = {}
    local function release()
        if controls then controls:Enable();controls=nil end
        view.hide()
        opened=false
        widgets.root.Visible=true
    end
    local function choose(i)
        if not opened then return end
        release()
        enabled=i~=4
        if i==2 then send('Free')
        elseif i==3 then
            if not ui.manta.board(s,true) then ui.message('Go to the blue kite beside the garage.') end
        end
    end
    local function open()
        opened,visited=true,true
        widgets.root.Visible=false
        view.open(choose)
    end
    player.CharacterRemoving:Connect(function()
        if opened then release() end
    end)
    function api.open() return opened end
    function api.frame(state,root,hum,controller,pad,viewport,now)
        s,position=state,root.Position
        if not visited then
            if Rules.first(s) and s.mode=='Walk' and (position-C.spawn).Magnitude<18 then open()
            else visited=true;release() end
        end
        if not opened then return false end
        if not Rules.first(s) or s.mode~='Walk' then release();return false end
        if controller and not controls and controller.controlsEnabled~=false then
            controller:Disable()
            controls=controller
        end
        player:Move(Vector3.zero,false)
        hum.Jump=false
        view.draw(viewport,Rules.device(pad,Input.TouchEnabled),now)
        return true
    end
    function api.sync(state,previousPhase,msg)
        s=state
        if opened and (not Rules.first(s) or s.mode~='Walk') then release() end
        if s.phase==1 then tookCar=false end
        if not s.free and s.phase==2 and s.mode=='Drive' then tookCar=true end
        if enabled and previousPhase==2 and s.phase==3 then
            local message='Lesson complete   /   +$'..C.jobs[2].fee
            if s.cash>=C.finishes[2][3] then message..='   /   Try Paint' end
            return message
        end
        return msg
    end
    local function shortcut()
        if not s or s.gameId~=0 or (s.mode~='Drive' and s.mode~='Walk') then return end
        if s.free and s.phase<=10 then
            if s.shift~=0 then ui.message('Finish or cancel your shift in Jobs first.')
            elseif s.building>0 then ui.message('Take the lift to the street to resume.')
            else send('Free') end
        elseif Rules.first(s) and s.mode=='Walk' and position and ui.manta.near(s,position) then
            open()
        elseif Rules.training(s,true) then
            enabled=not enabled
            ui.message(enabled and 'Guidance on   /   First drive speed assist' or 'Tips off   /   Standard controls')
        end
    end
    widgets.tap.Activated:Connect(function()
        if widgets.tap.Visible and not ui.open() then shortcut() end
    end)
    function api.key(code)
        if opened then
            local i=choices[code]
            if i then choose(i) end
            return true
        end
        if (code==K.K or code==K.ButtonR2) and widgets.tap.Visible and not ui.open() then
            shortcut();return true
        end
        return false
    end
    function api.guard(action)
        if opened then return true end
        if not position or not enabled or not Rules.first(s) or ui.open() then return false end
        if action=='Recall' then send('FirstStop');return true end
        if s.mode=='Walk' and (action=='Ride' or (action=='Act' and not C.walkPrompt(s,position))) then
            ui.message('Pick up the orange bag first. Follow the gold arrows.')
            return true
        end
        return false
    end
    function api.pedals(state,x,y,brake)
        return Rules.pedals(state,C,enabled,x,y,brake)
    end
    function api.followCar()
        return s and s.phase==2 and Rules.training(s,enabled) and not tookCar
    end
    function api.prompts(state,p,act,ride)
        if Rules.first(state) and enabled and state.mode=='Walk' then
            return C.walkPrompt(state,p),nil
        end
        if not act and ui.manta.near(state,p) then act='Manta Run   /   Optional' end
        return act,ride
    end
    function api.draw(p,pad,covered,scale)
        local touch=Input.TouchEnabled
        local device=Rules.device(pad,touch)
        local prefix=pad and 'RT  ' or touch and '' or 'K  '
        local free=s.free and s.phase<=10 and (s.mode=='Walk' or s.mode=='Drive') and s.gameId==0
        local coach=Rules.training(s,true)
        local available=not covered and (free or coach)
        local a=widgets
        a.job.Size,a.ride.Size=xy(302,48),xy(182,45)
        a.job.TextSize,a.ride.TextSize=15,15
        a.hint.TextSize=14
        a.hint.TextWrapped=false
        a.prompt.Size=xy(a.prompt.Size.X.Offset,32)
        a.hint.Size=xy(a.hint.Size.X.Offset,32)
        a.tap.Visible,a.badge.Visible=available,available
        local width=a.mission.Size.X.Offset
        a.eyebrow.Size=xy(math.max(1,width-(available and 126 or 28)),17)
        if not available then return end
        a.badge.Position=xy(width-108,6)
        if free then
            a.badge.Text=prefix..((s.shift~=0 or s.building>0) and 'HELP' or 'RESUME')
            a.eyebrow.Text=s.shift>0 and 'ON SHIFT' or 'FREE MODE'
            if s.shift==0 and s.pin==0 and s.building==0 and not s.buddy then
                a.hint.Text=pad and 'D-pad left for the map. RT resumes the story.'
                    or touch and 'Tap the map to explore. Tap Resume for the story.'
                    or 'M opens the map. K resumes your delivery.'
            end
            return
        end
        local byStart=Rules.first(s) and s.mode=='Walk' and ui.manta.near(s,p)
        a.badge.Text=prefix..(byStart and 'START' or enabled and 'TIPS OFF' or 'TIPS ON')
        local step,number=Rules.lesson(s,p,C,enabled)
        if not step then a.eyebrow.Text=string.format('STOP %02d / 10',s.phase);return end
        local title,objective,tip=Rules.copy(step,device)
        a.eyebrow.Text='LEARN   /   '..number..' OF 4'
        a.title.Text,a.task.Text=title,objective
        a.hint.Text=tip
        a.help.Visible=false
        if touch and scale<1 then
            local height=math.max(48,math.ceil(44/scale))
            a.job.Size,a.ride.Size=xy(302,height),xy(182,height)
            a.job.TextSize,a.ride.TextSize=18,18
            if a.ride.Visible then a.job.Position=xy(a.job.Position.X.Offset,a.ride.Position.Y.Offset-height-8) end
            a.hint.TextSize,a.hint.TextWrapped=17,true
            a.prompt.Size=xy(a.prompt.Size.X.Offset,48)
            a.hint.Size=xy(a.hint.Size.X.Offset,48)
        end
        if s.phase==1 then
            a.reset.Visible=step=='lost' or (p-C.spawn).Magnitude>34
            a.reset.Text=(pad and '↑  ' or touch and '' or 'R  ')..'Back to start'
        elseif s.mode=='Drive' then
            a.paint.Visible=false
        end
    end
    return api
end
return Guide
