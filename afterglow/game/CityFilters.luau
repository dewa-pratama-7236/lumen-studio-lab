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
    local function selectGroup(i)
        if i == current or #lists[i] == 0 then return end
        tabs[current].BackgroundColor3, tabs[current].TextColor3 = navy, white
        tabs[i].BackgroundColor3, tabs[i].TextColor3 = mint, ink
        current = i
        changed()
    end
    for i,group in groups do
        local tab = H.button(box,'Filter '..group[1],0,7,59,36,group[1],navy,white,function()
            selectGroup(i)
        end,28)
        tab.Visible, tab.Selectable = false, false
        tabs[i] = tab
    end
    function api.layout(enabled,width,hint)
        if not enabled then current = 1 end
        local size = math.max(1,(width-84-4*(#groups-1))/#groups)
        for i,tab in tabs do
            tab.Visible = enabled
            if enabled then
                tab.Position = xy(29+(i-1)*(size+4),7)
                tab.Size = xy(size,36)
                tab.TextSize = size<44 and 11 or size<60 and 12 or 14
                tab.BackgroundColor3 = i==current and mint or navy
                tab.TextColor3 = i==current and ink or white
            end
        end
        hint.Size = xy(math.max(1,width-32),20)
        hint.Position = xy(16,47)
    end
    function api.cycle()
        for step=1,#groups do
            local i = (current-1+step)%#groups+1
            if #lists[i] > 0 then selectGroup(i);return end
        end
    end
    function api.contains(q) return current == 1 or current == membership[q.id] end
    function api.list() return lists[current] end
    function api.hint(pad,touch)
        local suffix = if pad then 'Y   Filter   /   LB RB   Browse   /   A   Set'
            elseif touch then 'Tap a stop to preview' else 'C   Filter   /   Q E   Browse   /   Enter   Set'
        return groups[current][2]..'  ·  '..#lists[current]..'     '..suffix
    end
    return api
end
return Filters
