-- The station, gallery and shop entrance may share a street. Keep the original
-- address object so previews, island crossings and the server's Pin all agree.
local Filters = {top = 68}
local groups = {
    {'All', 'All stops'},
    {'Play', 'Things to do', 'festival','wheel','arcade','kite','night','gym','beach','beacon','lookout'},
    {'Ride', 'Transport', 'platform','boat','heli','flight','gate','cruise','parking','garage'},
    {'Arts', 'Arts & music', 'gallery','music','studio'},
    {'Local', 'Cafés & shops', 'coffee','market'},
    {'Stay', 'Homes & hotels', 'home','hotel'},
    {'Work', 'Work & services', 'office','bank','cargo','hangar','yard'},
}
local color = Color3.fromHex
local ink, navy, mint, white = color('091723'),color('162e41'),color('62f4d9'),color('f5faf8')
local xy = UDim2.fromOffset

function Filters.new(box,H,places,changed)
    local api = {}
    local current = 1
    local compact,cycleTitle = false,nil
    local tabs, lists, kindToGroup, membership = {}, {places}, {}, {}
    for i=2,#groups do
        lists[i] = {}
        for j=3,#groups[i] do kindToGroup[groups[i][j]] = i end
    end
    for _,q in places do
        local group = if q.key == 'motor' then 2 else kindToGroup[q.kind]
        membership[q.id] = group
        if group then table.insert(lists[group],q) end
    end
    local function category(i)
        return (i==1 and groups[i][2] or groups[i][1])..'  ·  '..#lists[i]
    end
    local function selectGroup(i)
        if i == current or #lists[i] == 0 then return end
        tabs[current].BackgroundColor3, tabs[current].TextColor3 = navy, white
        tabs[i].BackgroundColor3, tabs[i].TextColor3 = mint, ink
        current = i
        if compact then cycleTitle.Text=category(i) end
        changed()
    end
    for i,group in groups do
        local tab = H.button(box,'Filter '..group[1],0,7,59,36,group[1],navy,white,function()
            selectGroup(i)
        end,28)
        tab.Visible, tab.Selectable = false, false
        tabs[i] = tab
    end
    -- On phones, show one readable category with two large arrows instead of
    -- seven narrow targets. Both forms share the same browsing and pin state.
    local function switcher(name,text,delta)
        local b=H.button(box,name,0,7,44,44,text,navy,mint,function() api.cycle(delta) end,28)
        b.Visible,b.Selectable=false,false
        return b
    end
    local prev=switcher('Previous category','‹',-1)
    local nextGroup=switcher('Next category','›',1)
    cycleTitle=switcher('Active category','All stops',1)
    function api.layout(enabled,width,hint,zoom,touch,mag)
        -- The minimap has no picker or scale argument. It still has to hide
        -- any category controls left visible by the expanded map.
        if not enabled then
            current,compact=1,false
            for _,tab in tabs do tab.Visible=false end
            prev.Visible,nextGroup.Visible,cycleTitle.Visible=false,false,false
            return Filters.top
        end
        local target=touch and math.max(36,math.ceil(44/zoom)) or 36
        local magWidth=math.max(38,target)
        local size=math.max(1,(width-46-magWidth-4*(#groups-1))/#groups)
        compact=touch and size*zoom<44
        for i,tab in tabs do
            tab.Visible=enabled and not compact
            if tab.Visible then
                tab.Position=xy(29+(i-1)*(size+4),7)
                tab.Size=xy(size,target)
                tab.TextSize=size<44 and 11 or size<60 and 12 or 14
                tab.BackgroundColor3=i==current and mint or navy
                tab.TextColor3=i==current and ink or white
            end
        end
        for _,b in {prev,nextGroup,cycleTitle} do b.Visible=enabled and compact end
        if compact and enabled then
            local last=width-2*target-14
            for _,b in {prev,nextGroup} do b.Size=xy(target,target);b.TextSize=29 end
            prev.Position,nextGroup.Position=xy(26,7),xy(last,7)
            cycleTitle.Position,cycleTitle.Size=xy(32+target,7),xy(math.max(1,last-38-target),target)
            cycleTitle.TextSize=math.clamp(math.floor((last-38-target)/10),12,19)
            cycleTitle.Text=category(current)
        end
        mag.Size,mag.Position=xy(magWidth,target),xy(width-magWidth-7,7)
        hint.Size,hint.Position=xy(math.max(1,width-32),20),xy(16,target+11)
        return Filters.top+target-36
    end
    function api.cycle(direction)
        for step=1,#groups do
            local i = (current-1+step*(direction or 1))%#groups+1
            if #lists[i] > 0 then selectGroup(i);return end
        end
    end
    function api.contains(q) return current == 1 or current == membership[q.id] end
    function api.list() return lists[current] end
    function api.hint(pad,touch)
        if compact and not pad then return groups[current][2]..'   /   Tap a stop' end
        local suffix = if pad then 'Y   Filter   /   LB RB   Browse   /   A   Set'
            elseif touch then 'Tap a stop to preview' else 'C   Filter   /   Q E   Browse   /   Enter   Set'
        return groups[current][2]..'  ·  '..#lists[current]..'     '..suffix
    end
    return api
end
return Filters
