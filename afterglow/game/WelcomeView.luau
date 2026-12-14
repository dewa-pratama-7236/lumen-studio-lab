-- Native first-visit pass. It uses the very same satchel as the dispatch bench,
-- not a thumbnail or an external asset. A phone can rotate while this is open.
local R = game:GetService('ReplicatedStorage')
local xy, scale = UDim2.fromOffset, UDim2.fromScale
local V, V2, rgb = Vector3.new, Vector2.new, Color3.fromHex
local bold, heavy, regular = Enum.Font.GothamBold, Enum.Font.GothamBlack, Enum.Font.GothamMedium
local ink, night, panel, white = rgb('071722'),rgb('0b2231'),rgb('16374a'),rgb('fff9eb')
local mint, amber, text = rgb('68f2d3'),rgb('ffbd65'),rgb('c0d8df')
local Welcome = {}
local function new(kind,parent,properties)
    local o=Instance.new(kind)
    for k,v in properties do o[k]=v end
    o.Parent=parent
    return o
end
local function round(o,r)
    new('UICorner',o,{CornerRadius=UDim.new(0,r)})
end
local function rect(p,name,col,r)
    local o=new('Frame',p,{Name=name,BorderSizePixel=0,BackgroundColor3=col})
    if r then round(o,r) end
    return o
end
local function label(p,name,str,sz,color,font)
    return new('TextLabel',p,{Name=name,BackgroundTransparency=1,Text=str,TextColor3=color,
        TextXAlignment=Enum.TextXAlignment.Left,TextSize=sz,Font=font or bold,TextWrapped=false})
end
local function place(o,x,y,w,h)
    o.Position,o.Size=xy(x,y),xy(w,h)
end
local function button(p,name,col,activate)
    local o=new('TextButton',p,{Name=name,Text='',BackgroundColor3=col,BorderSizePixel=0,Selectable=false})
    round(o,12)
    o.Activated:Connect(activate)
    return o
end
local function icon(parent)
    local frame=new('ViewportFrame',parent,{Name='Dispatch model',BackgroundTransparency=1,
        Ambient=rgb('e1dfde'),LightColor=rgb('fff3cf'),LightDirection=V(-.58,-.75,-.65)})
    local camera=new('Camera',frame,{Name='Product camera',FieldOfView=29})
    frame.CurrentCamera=camera
    local loaded=false
    return function(t)
        if not loaded then
            local fleet=R:FindFirstChild('Fleet')
            local stock=fleet and fleet:FindFirstChild('Satchel')
            if not stock then return end
            local bag=stock:Clone()
            bag:PivotTo(CFrame.new())
            bag.Parent=frame
            loaded=true
        end
        camera.CFrame=CFrame.lookAt(V(2.6+.44*math.sin(t*1.2),2.2,6.15),V(0,.24,0))
    end,frame,camera
end

local options={
    {'Guided delivery','Follow the arrows and learn to drive at a gentler speed.',mint},
    {'Free Mode','Explore the city, meet locals, or try a job.',amber},
    {'Kite practice','Try three slow gates before the full Manta Run.',rgb('ff9585')},
}
local shortcuts={keys={'1','2','3','Q'},pad={'A','X','Y','B'},touch={'›','›','›',''}}

function Welcome.new(pg)
    local gui=new('ScreenGui',pg,{Name='Port Azure arrivals',DisplayOrder=9,ResetOnSpawn=false,
        ZIndexBehavior=Enum.ZIndexBehavior.Sibling,Enabled=true})
    local loading=rect(gui,'Loading',ink,12)
    loading.AnchorPoint,loading.Position,loading.Size=V2(.5,1),scale(.5,.93),xy(262,48)
    local status=label(loading,'Status','Preparing Port Azure…',15,mint)
    place(status,10,0,242,48)
    status.TextXAlignment=Enum.TextXAlignment.Center
    local shade=rect(gui,'Safe area',ink)
    shade.Size,shade.BackgroundTransparency,shade.Visible=scale(1,1),.28,false
    shade.Active=true
    local pass=rect(shade,'Boarding pass',night,19)
    pass.AnchorPoint,pass.Position=V2(.5,.5),scale(.5,.5)
    local zoom=new('UIScale',pass,{Scale=1})
    new('UIStroke',pass,{Color=mint,Thickness=1.3,Transparency=.56})
    local brand=label(pass,'Overline','AFTERGLOW    /    FIRST VISIT',13,mint)
    local title=label(pass,'Place','Port Azure',38,white,heavy)
    local lead=label(pass,'Question','How would you like to start?',16,text,regular)
    local disc=rect(pass,'Sunset',amber,100)
    new('UIGradient',disc,{Rotation=90,Color=ColorSequence.new(rgb('ffd677'),rgb('f45a52'))})
    local lines={}
    for i=1,3 do lines[i]=rect(pass,'Horizon '..i,night) end
    local spin,model,productCamera=icon(pass)
    local rows={}
    local callback
    local function dispatch(i) if callback then callback(i) end end
    for i,option in options do
        local primary=i==1
        local tile=button(pass,option[1],primary and mint or panel,function() dispatch(i) end)
        local cap=rect(tile,'Key cap',primary and ink or night,9)
        local key=label(cap,'Shortcut','',18,option[3],heavy)
        key.TextXAlignment=Enum.TextXAlignment.Center
        key.Size=scale(1,1)
        local name=label(tile,'Title',option[1],19,primary and ink or white)
        local sub=label(tile,'Detail',option[2],14,primary and rgb('143e3f') or text,regular)
        sub.TextWrapped=true
        rows[i]={tile=tile,key=key,cap=cap,name=name,sub=sub}
    end
    local skip=button(pass,'Skip tips',night,function()dispatch(4)end)
    local skipTitle=label(skip,'Shortcut','Skip tips',15,text)
    skipTitle.Size,skipTitle.TextXAlignment=scale(1,1),Enum.TextXAlignment.Center
    local previous,kind,lastSpin
    local api={}
    function api.stage(s) status.Text=s end
    function api.open(fn)
        callback=fn
        gui.Enabled,loading.Visible,shade.Visible=true,false,true
        previous,kind,lastSpin=nil,nil,nil
    end
    function api.hide()
        callback=nil
        gui.Enabled,loading.Visible,shade.Visible=false,false,false
    end
    function api.draw(viewport,device,t)
        local size=shade.AbsoluteSize
        if size.X<2 or size.Y<2 then size=viewport end
        if previous~=size then
            previous=size
            local short=size.Y<388
            local narrow=size.X<520
            local w=narrow and 364 or 568
            local header=short and 82 or 132
            local tile=short and 59 or narrow and 82 or 72
            local gap=short and 6 or 9
            local base=header+3*(tile+gap)
            local tight=size.X<w+16 or size.Y<base+59
            -- Budget a full fourth tap target when the pass must shrink.
            local height=base+(tight and 57 or 47)
            zoom.Scale=math.min(1.18,(size.X-16)/w,(size.Y-12)/height)
            pass.Size=xy(w,height)
            local inset=narrow and 15 or 22
            local hero=short and 82 or narrow and 93 or 152
            local sun=hero*.68
            local cx=w-inset-hero*.5
            place(disc,cx-sun/2,header*.5-sun/2,sun,sun)
            for i,line in lines do place(line,cx-sun*.53,header*.5+sun*(i*.114-.027),sun*1.06,2+i) end
            place(model,w-hero-inset,2,hero,header-4)
            productCamera.FieldOfView=hero/header<.85 and 40 or 30
            local space=w-2*inset-hero
            brand.TextSize=narrow and 11 or 13
            title.TextSize=short and 27 or narrow and 31 or 39
            lead.TextSize=narrow and 13 or 15
            place(brand,inset,short and 7 or 19,space,17)
            place(title,inset,short and 24 or 36,space,short and 30 or 47)
            place(lead,inset,short and 52 or 82,space,23)
            for i,row in rows do
                local tw=w-2*inset
                place(row.tile,inset,header+(tile+gap)*(i-1),tw,tile)
                place(row.cap,12,(tile-38)/2,38,38)
                row.name.TextSize=narrow and 17 or 19
                row.sub.TextSize=narrow and 13 or 14
                place(row.name,63,short and 5 or 9,tw-73,24)
                place(row.sub,63,short and 27 or 31,tw-76,tile-(short and 30 or 36))
            end
            place(skip,inset,height-(tight and 61 or 49),w-2*inset,tight and 59 or 45)
        end
        if kind~=device then
            kind=device
            local legends=shortcuts[kind]
            for i,row in rows do row.key.Text=legends[i] end
            skipTitle.Text=kind=='touch' and 'Skip tips' or legends[4]..'    Skip tips'
        end
        if not lastSpin or t-lastSpin>=1/24 then spin(t);lastSpin=t end
    end
    return api
end

return Welcome
