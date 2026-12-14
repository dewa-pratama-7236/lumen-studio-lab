-- A headless client smoke test. Use the built place and its actual modules and
-- Roblox types. Stub the render loop, GUI objects, sound playback and input.
local r = require('@lune/roblox')
local fs = require('@lune/fs')
local luau = require('@lune/luau')
local args = require('@lune/process').args
local place = r.deserializePlace(fs.readFile(assert(args[1], 'expected a .rbxl path')))
local rs = place:GetService('ReplicatedStorage')
local world = place:GetService('Workspace')
local kit = world['Manta Run']
local K, V = r.Enum.KeyCode, r.Vector3
local camera = {CFrame=r.CFrame.new(-246,10,406), Focus=r.CFrame.new(-237,5,398),
    FieldOfView=68, CameraType=r.Enum.CameraType.Custom, ViewportSize=r.Vector2.new(1280,720)}
local function signal()
    local listeners = {}
    return {
        Connect=function(_,fn) table.insert(listeners,fn) end,
        fire=function(...) for _,fn in listeners do fn(...) end end,
    }
end
local keys = {}
local input = {InputEnded=signal(),WindowFocusReleased=signal(),TouchEnabled=false,
    IsKeyDown=function(_,k) return keys[k] end,GetFocusedTextBox=function()return nil end}
local root, hum = {}, {}
local avatar = {FindFirstChild=function(_,n) if n=='HumanoidRootPart' then return root end end}
root.Parent = avatar
local player = {Character=avatar,CharacterRemoving=signal(),WaitForChild=function()return {} end,
    Move=function(_,move) assert(move==V.zero) end}
local services = {Players={LocalPlayer=player},UserInputService=input,ReplicatedStorage=rs,
    GuiService={MenuIsOpen=false}, SoundService=place:GetService('SoundService')}
local workspace = {CurrentCamera=camera,FindFirstChild=function(_,key)return world:FindFirstChild(key) end}
local controls = {controlsEnabled=true}
function controls:Enable() self.controlsEnabled=true end
function controls:Disable() self.controlsEnabled=false end
r.implementMethod('Instance','WaitForChild',function(obj,n) return assert(obj:FindFirstChild(n),n) end)
r.implementMethod('Model','GetPivot',function(obj) return obj.PrimaryPart.CFrame end)
-- The engine transforms descendants in Studio. Verify the requested pivots here.
r.implementMethod('Model','PivotTo',function(obj,cf) obj.PrimaryPart.CFrame=cf end)
r.implementMethod('Trail','Clear',function()end)
r.implementMethod('Sound','Play',function()end)
r.implementMethod('Sound','Stop',function()end)
local gui = {}
local function element(_,name)
    local obj = {InputBegan=signal(), AbsoluteSize=camera.ViewportSize}
    gui[name] = obj
    return obj
end
local styles = {rect=element,label=element,round=function()end,outline=function()end,
    button=function(parent,n,x,y,w,h,text,bg,fg,fn)
        local e=element(parent,n);e.press=fn
        e.Position,e.Size=r.UDim2.fromOffset(x,y),r.UDim2.fromOffset(w,h)
        return e
    end}
local instances = {new=function(class)
    if class=='ScreenGui' or class=='UIScale' then return {} end
    return r.Instance.new(class)
end}
local cache = {}
local function module(m)
    if cache[m.Name] then return cache[m.Name] end
    local env = table.clone(r)
    env.require, env.script, env.workspace, env.Instance = module, m, workspace, instances
    env.game = {GetService=function(_,k) return assert(services[k],k) end}
    local value=luau.load(m.Source,{environment=env,debugName=m.Name})()
    cache[m.Name]=value
    return value
end
local C, L = module(rs.Coast), module(rs.Life)
local s = C.new()
root.Position = C.spawn
assert(L.prompt(s,C.spawn)==nil)
local street = {Visible=true}
local flight = module(rs.MantaRun).new(street,styles)
local function step(stick,pad)
    return flight.step(1/30,s,camera,root,hum,pad or false,stick or 0,controls)
end
local starting = camera.CFrame
local function outside()
    assert(not flight.active() and street.Visible and controls.controlsEnabled)
    assert(camera.CameraType==r.Enum.CameraType.Custom and camera.CFrame==starting and camera.FieldOfView==68)
    assert(#kit:GetChildren()==5 and math.abs(kit.Keel.PrimaryPart.CFrame.Position.X+241)<.01)
end
-- The slower three-ring circuit is opt-in and never sets a challenge best.
assert(flight.board(s,true) and step())
assert(gui.Title.Text=='Take a practice flight')
assert(flight.key(K.E) and step())
assert(gui.Gate.Text:find('01/3') and not gui['Ring 4'].Visible)
for _=1,340 do assert(step()) end
assert(gui['Skyline circuit'].Visible and gui.Gate.Text:find('03/3'))
for _=1,130 do assert(step()) end
assert(gui['Kite club'].Visible and gui.Title.Text:find('of 3 gates'))
assert(not kit:FindFirstChild('Target') and not kit:FindFirstChild('Next gate'))
gui.Launch.press();assert(step() and gui.Gate.Text:find('01/12'))
assert(flight.key(K.F));outside()
assert(flight.board(s) and step() and gui.Division.Text:find('0000'))
assert(flight.key(K.P) and step() and gui.Gate.Text:find('01/3'))
assert(flight.key(K.F));outside()
print('Warmup, no best inflation, promotion to full course and exit OK')
assert(not step() and flight.board(s) and step())
assert(not controls.controlsEnabled and not street.Visible and gui['Kite club'].Visible)
assert(flight.key(K.E))
assert(step() and gui['Skyline circuit'].Visible)
local function pilot(pad)
    for _=1,1100 do
        if gui['Kite club'].Visible then return end
        local tgt = gui.Perfect.Position.X.Offset+gui.Perfect.Size.X.Offset/2
        local x = gui.Pilot.Position.X.Offset+2.5
        local push = math.abs(tgt-x) < 1.9 and 0 or math.sign(tgt-x)
        keys[K.A], keys[K.D] = not pad and push<0, not pad and push>0
        assert(step(pad and push or 0,pad))
    end
    error('no finish')
end
pilot(false)
print('Keyboard:',gui.Title.Text,gui['Sunset colors'].Text)
assert(gui.Title.Text:find('2775') and gui['Sunset colors'].Text:find('unlocked'))
local changed=false
for _,wing in kit.Port:GetChildren() do if wing.Color:ToHex():lower()=='ff714b' then changed=true end end
assert(changed,'sunset livery missing')
assert(flight.key(K.ButtonA) and step(0,true))
pilot(true)
assert(gui.Title.Text:find('2775'))
assert(flight.key(K.ButtonB))
outside()
print('Controller replay, camera and controls restored')
input.TouchEnabled = true
gui['Safe bounds'].AbsoluteSize = r.Vector2.new(375,720)
assert(flight.board(s) and step())
gui.Launch.press();assert(step())
local touch = {UserInputType=r.Enum.UserInputType.Touch,UserInputState=r.Enum.UserInputState.Begin}
gui['Bank right'].InputBegan.fire(touch)
local initial = gui.Pilot.Position.X.Offset
for _=1,10 do assert(step()) end
assert(gui.Pilot.Position.X.Offset > initial)
input.InputEnded.fire(touch)
gui.Land.press();outside()
assert(flight.board(s) and step())
player.CharacterRemoving.fire(avatar);outside()
root.Position=C.jobs[1].goal
assert(not flight.board(s) and L.prompt(s,root.Position)=='Collect the film bag')
root.Position=C.spawn;s.shift=1
assert(not flight.board(s))
s.shift=0;s.free=true
assert(flight.board(s) and step())
root.Position=C.spawn+V.new(20,0,0)
assert(not step());outside()
assert(s.cash==0 and s.started==0 and s.phase==1)
print('Touch, early exit, respawn, range, story priority and job exclusion OK')

-- Exercise the actual city picker, including reverse projection on touch.
local sent, selected
styles.gesture = function() end
styles.flip = function() end
styles.send = function(cmd,id) sent,selected=cmd,id end
local field = {AbsolutePosition=r.Vector2.new(14,12)}
local picker = module(rs.RoutePicker).new({},field,styles)
local box = 430
local function open(width)
    box = width
    local height = picker.layout(true,s,9,7,width,width,1)
    field.AbsoluteSize = r.Vector2.new(width-10,height)
end
local function draw()
    local cx,cz,zoom = picker.view(C.spawn)
    local function plot(x,z)
        return (x-cx)*zoom+(box-10)*.5, (z-cz)*zoom+(box-115+picker.top)*.5
    end
    picker.draw(C.spawn,plot,false)
    local visible = 1 -- The selected halo replaces one dot.
    for i=1,#L.data.places do if gui['Spot '..i].Visible then visible+=1 end end
    return visible
end
open(430)
assert(draw()==74 and gui['Filter All'].Visible)
assert(picker.key(K.C) and draw()==14)
assert(gui.Preview.Text=='Undertow Motors' and gui.Trip.Text:find('Manta Run'))
assert(picker.key(K.ButtonA) and sent=='Pin' and selected==1)
assert(picker.key(K.ButtonY) and draw()==11)
local seen={}
for _,pair in {{'Play',14},{'Ride',11},{'Arts',12},{'Local',6},{'Stay',13},{'Work',18}} do
    local name, count = pair[1],pair[2]
    gui['Filter '..name].press()
    assert(draw()==count,name)
    for _=1,count do
        picker.key(K.Return)
        assert(sent=='Pin' and not seen[selected] and L.data.places[selected].name==gui.Preview.Text)
        seen[selected]=true
        assert(picker.key(K.E) and draw()==count)
    end
end
for id=1,74 do assert(seen[id]) end
gui['Filter Play'].press();draw()
local pin = gui['Spot 74'].Position
picker.click({UserInputType=r.Enum.UserInputType.Touch,Position=field.AbsolutePosition+r.Vector2.new(pin.X.Offset,pin.Y.Offset)})
draw();gui['Plot route'].press()
assert(selected==74 and gui.Preview.Text=='Sunset Pier')
assert(picker.key(K.Z) and draw()==14)
picker.layout(false,s,0,0,191,143,1)
assert(not gui['Filter Play'].Visible and not picker.key(K.C))
s.pin=3; open(637)
assert(draw()==74 and gui.Preview.Text=='Canopy Café')
assert(picker.key(K.X) and sent=='Clear' and selected==nil)
-- Simulate the 0.63 UIScale used on narrow phones, including offset hit testing.
picker.layout(false,s,0,0,191,143,.63)
s.pin=0
box=434
local chartHeight=picker.layout(true,s,9,7,box,box,.63)
field.AbsoluteSize=r.Vector2.new((box-10)*.63,chartHeight*.63)
local function mobileDraw()
    local cx,cz,zoom=picker.view(C.spawn)
    picker.draw(C.spawn,function(x,z)
        return (x-cx)*zoom+(box-10)*.5,(z-cz)*zoom+(chartHeight+picker.top)*.5
    end,false)
end
mobileDraw()
assert(not gui['Filter Play'].Visible and gui['Active category'].Visible)
for _,name in {'Map zoom','Previous category','Next category','Active category','Plot route','Close map','Previous stop','Next stop'} do
    local b=gui[name]
    assert(b.Size.Y.Offset*.63>=43.9 and b.Size.X.Offset*.63>=43.9,name)
end
gui['Next category'].press();mobileDraw()
assert(gui['Active category'].Text:find('Play'))
local spot=gui['Spot 74'].Position
picker.click({UserInputType=r.Enum.UserInputType.Touch,Position=field.AbsolutePosition+r.Vector2.new(spot.X.Offset,spot.Y.Offset)*.63})
mobileDraw();gui['Plot route'].press();assert(selected==74)
gui['Previous category'].press();mobileDraw();assert(gui['Active category'].Text:find('All stops'))
picker.layout(false,nil,19,106,191,143)
assert(not gui['Active category'].Visible and not gui['Previous category'].Visible)
print('Small phone controls, scaled destination taps and minimap handoff OK')
s.shift=1
assert(not picker.layout(true,s,0,0,500,500,1) and not picker.active)
print('All 74 destinations, category coverage, touch reprojection, zoom, reset, pin and clear OK')
