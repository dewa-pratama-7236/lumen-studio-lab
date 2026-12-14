-- Load the real HUD, course, prompts, and story from the place. Lune supplies
-- the Roblox types; only engine events, camera projection and unrelated menus
-- are simulated. No live network, player saves, or payments are involved.
local r=require('@lune/roblox')
local fs=require('@lune/fs')
local luau=require('@lune/luau')
local args=require('@lune/process').args
local place=r.deserializePlace(fs.readFile(assert(args[1],'expected a .rbxl path')))
local world=place:GetService('Workspace')
local store=place:GetService('ReplicatedStorage')
local K,V,V2=r.Enum.KeyCode,r.Vector3.new,r.Vector2.new
local function signal()
    local handlers={}
    return {Connect=function(_,fn)table.insert(handlers,fn)end,
        fire=function(...)for _,fn in handlers do fn(...)end end}
end
local viewSize=V2(1280,720)
local events={}
local function event(o,key)
    local id=o:GetFullName()..'/'..key
    if not events[id] then events[id]=signal() end
    return events[id]
end
r.implementProperty('GuiButton','Activated',function(o)return event(o,'click')end)
r.implementProperty('GuiObject','InputBegan',function(o)return event(o,'press')end)
r.implementMethod('Instance','WaitForChild',function(o,n)return assert(o:FindFirstChild(n),n)end)
r.implementMethod('Model','GetPivot',function(m)return m.PrimaryPart.CFrame end)
r.implementMethod('Model','PivotTo',function(m,cf)m.PrimaryPart.CFrame=cf end)
r.implementMethod('Workspace','GetServerTimeNow',function()return 2000 end)
r.implementMethod('Trail','Clear',function()end)
r.implementMethod('Sound','Play',function()end)
r.implementMethod('Sound','Stop',function()end)
local pg=r.Instance.new('PlayerGui')
local input={TouchEnabled=false,InputEnded=signal(),WindowFocusReleased=signal(),
    IsKeyDown=function()return false end,GetFocusedTextBox=function()return nil end}
local player={CharacterRemoving=signal(),WaitForChild=function(_,name) assert(name=='PlayerGui');return pg end,
    Move=function(_,dir)assert(dir==r.Vector3.zero)end}
local services={ReplicatedStorage=store,Players={LocalPlayer=player},UserInputService=input,
    GuiService={MenuIsOpen=false},SoundService=place:GetService('SoundService')}
local function noop()end
local function menu()
    return {layout=noop,open=function()return false end,guard=noop,refresh=noop,sync=noop,
        frame=noop,preview=noop,key=noop,hide=noop}
end
local modules={Guide={new=menu},SunsetHUD={new=menu},HearthHUD={new=menu}}
local function get(m)
    if modules[m.Name] then return modules[m.Name] end
    local env=table.clone(r)
    env.script,env.require,env.workspace=m,get,world
    env.game={GetService=function(_,k)return assert(services[k],k)end}
    local value=luau.load(m.Source,{environment=env,debugName=m.Name})()
    modules[m.Name]=value
    return value
end
local C,L,Rules=get(store.Coast),get(store.Life),get(store.StarterRules)
local s=C.new()
local root={}
local character={FindFirstChild=function(_,name) if name=='HumanoidRootPart' then return root end end}
root.Parent=character
local function move(v)root.Position=v end
move(C.spawn);player.Character=character
local cam={CFrame=r.CFrame.new(-246,10,406),ViewportSize=viewSize,CameraType=r.Enum.CameraType.Custom,
    FieldOfView=68,Focus=r.CFrame.new(C.spawn),WorldToViewportPoint=function()return V(450,320,30),true end}
local flightCamera=r.Instance.new('Camera')
flightCamera.CFrame,flightCamera.Focus,flightCamera.CameraType,flightCamera.FieldOfView=cam.CFrame,cam.Focus,cam.CameraType,cam.FieldOfView
flightCamera.Parent=world
world.CurrentCamera=flightCamera
local hum={Health=100,Jump=false}
local controls={controlsEnabled=true}
function controls:Disable() self.controlsEnabled=false end
function controls:Enable() self.controlsEnabled=true end
local clock,ui,last=1000,nil,nil
local function send(action)
    if ui and ui.guard(action) then return end
    last=action
    local msg,pos=L.press(s,action,root.Position,clock)
    if pos then move(pos) end
    if msg or pos then ui.sync(s,msg) end
end
local welcome=get(store.WelcomeView).new(pg)
welcome.stage('Preparing')
local visuals={attach=noop,gesture=noop,route=noop,inside=function()return false end,time=function()return 16 end}
ui=get(store.Interface).new(send,visuals,welcome)
local function find(name)return assert(pg:FindFirstChild(name,true),name)end
local function click(name)find(name).Activated.fire()end
local function frame(pad)
    clock+=.18
    cam.ViewportSize=viewSize
    -- Lune stores GUI properties, but has no screen layout engine.
    find('Safe area').AbsoluteSize=viewSize
    if ui.starter.frame(s,root,hum,controls,pad,viewSize,clock) then return end
    if ui.manta.active() then
        flightCamera.ViewportSize=viewSize
        find('Safe bounds').AbsoluteSize=viewSize
        assert(ui.manta.step(.016,s,flightCamera,root,hum,pad,0,controls))
        return
    end
    local p=s.mode=='Drive' and s.frame.Position or root.Position
    local goal,area,task,tip=L.target(s,p)
    goal,tip=ui.film.update(s,p,goal,tip,clock,ui.starter.followCar())
    ui.step(.18,cam,p,goal,area,task,tip,visuals,false,pad or false)
end
ui.sync(s)
frame(false)
assert(ui.open() and not controls.controlsEnabled and find('Safe area').Visible)
for _,size in {V2(1440,840),V2(375,723),V2(320,512),V2(720,320),V2(568,264)} do
    input.TouchEnabled=size.X<900;viewSize=size;frame(false)
    local sheet=find('Boarding pass')
    local zoom=sheet:FindFirstChildOfClass('UIScale').Scale
    assert(sheet.Size.X.Offset*zoom<=size.X and sheet.Size.Y.Offset*zoom<=size.Y)
    local prev=0
    for _,name in {'Guided delivery','Free Mode','Kite practice','Skip tips'} do
        local o=find(name)
        assert(o.Size.Y.Offset*zoom>=43.9 and o.Position.Y.Offset>=prev,name)
        prev=o.Position.Y.Offset+o.Size.Y.Offset
    end
    assert(prev<=sheet.Size.Y.Offset)
    assert(find('Dispatch model'):FindFirstChild('Satchel'):FindFirstChild('Film spool'))
end
local function phoneControls()
    local k=find('Instruments'):FindFirstChildOfClass('UIScale').Scale
    local back,pedal=find('Valet'),find('Footwork')
    assert(back.Visible and pedal.Visible)
    assert(back.Size.Y.Offset*k>=43.9 and pedal.Size.Y.Offset*k>=43.9)
    assert(back.Position.Y.Offset+back.Size.Y.Offset<pedal.Position.Y.Offset)
end
input.TouchEnabled=true;viewSize=V2(320,512)
click('Guided delivery');frame(false)
assert(not ui.open() and controls.controlsEnabled and find('Area').Text=='Find the film bag')
assert(not find('Ride').Visible and not find('Interact').Visible)
assert(ui.guard('Act') and not ui.manta.active())
move(C.spawn+V(-150,0,0));frame(false)
assert(find('Valet').Visible and find('Valet').Text=='Back to start')
phoneControls()
send('Recall');assert(last=='FirstStop' and root.Position==C.spawn and s.phase==1)
frame(false);click('Starter shortcut');frame(false);assert(ui.open())
click('Skip tips');frame(false);assert(not ui.open() and find('Ride').Visible)
assert(find('Interact').Text:find('Optional'))
assert(ui.key(K.K));frame(true);assert(ui.open())
assert(ui.key(K.ButtonX));frame(true);assert(s.free and not ui.open())
assert(find('Starter hint').Text:find('RESUME'))
s.shift,s.leg=3,1;frame(true);assert(ui.key(K.ButtonR2) and s.free)
s.shift,s.leg=0,0;frame(true);assert(ui.key(K.ButtonR2) and not s.free)
frame(true);assert(ui.key(K.ButtonR2));frame(true);assert(ui.open())
assert(ui.key(K.ButtonY));frame(true)
assert(ui.manta.active() and not controls.controlsEnabled and not ui.starter.open())
assert(ui.key(K.ButtonA));frame(true)
assert(find('Gate').Text:find('01/3'))
assert(ui.key(K.ButtonB));frame(true)
assert(not ui.manta.active() and controls.controlsEnabled and s.phase==1)
assert(find('Area').Text=='Find the film bag')
assert(ui.key(K.ButtonR2));frame(true);assert(ui.open())
assert(ui.key(K.ButtonA));frame(true);assert(not ui.open())
player.CharacterRemoving.fire(character);frame(false);assert(not ui.open())
print('Welcome, skip, first-stop return, control restoration and story resume OK')
move(C.jobs[1].goal);frame(false);assert(find('Interact').Visible)
assert(find('Interact').Size.Y.Offset*.63>=44)
send('Act');frame(false)
assert(s.phase==2 and s.cash==100 and ui.film.line and ui.starter.followCar())
assert(ui.film.line[#ui.film.line].X==C.carStart.Position.X)
local start=s.started
assert(not L.press(s,'FirstStop',root.Position,clock) and s.phase==2)
move(C.spawn);frame(false);send('Ride');frame(false)
assert(s.mode=='Drive' and not ui.starter.followCar())
phoneControls()
local x,y,b=ui.starter.pedals(s,0,1,false);assert(x==0 and y==.52 and not b)
local _,turn=ui.starter.pedals(s,-1,1,false);assert(turn==.34)
assert(ui.key(K.K));frame(false);local _,manual=ui.starter.pedals(s,0,1,false);assert(manual==1)
assert(ui.key(K.K));frame(false)
s.frame=r.CFrame.new(C.jobs[2].park);s.car=s.frame;frame(false)
local _,slow=ui.starter.pedals(s,0,1,false);assert(slow==.15)
local _,_,brake=ui.starter.pedals(s,0,1,true);assert(brake)
s.assist={};local _,cruise=ui.starter.pedals(s,0,.75,false);assert(cruise==.75);s.assist=nil
send('Ride');frame(false);assert(s.mode=='Walk' and ui.film.line)
local d={s=s}; Rules.onLoss(d,clock);Rules.onLoss(d,clock+1);Rules.onReturn(d,clock+5);Rules.onReturn(d,clock+6)
assert(s.started==start+5,'duplicate or missing death pause')
clock+=6
send('Free');Rules.onLoss(d,clock);Rules.onReturn(d,clock+10);clock+=10;send('Free')
assert(s.started==start+15 and not s.free,'Free Mode timer counted twice')
move(C.jobs[2].goal);frame(false);send('Act');frame(false)
assert(s.phase==3 and s.cash==325 and not find('Starter shortcut').Visible)
local _,standard=ui.starter.pedals(s,0,1,false);assert(standard==1)
print('Pickup, route to car, assisted/standard pedals, arrival, death pause and first lesson completion OK')
