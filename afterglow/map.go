package main

import rbx "github.com/robloxapi/rbxfile"

// Retain the existing picker and routing code. Its overview, tap inverse, and
// address labels must all reserve the same space above the map for the tabs.
func filterMap(picker, ui *rbx.Instance) {
	patch(picker, `local R={}`, `local Filters=require(RS:WaitForChild('CityFilters'))
local R={}`)
	patch(picker, `local total=#L.data.places`, `local filter;api.top=Filters.top`)
	patch(picker, `local function orderBy(x,z,chosen)
  for i,q in L.data.places do`, `local function orderBy(x,z,chosen)
  table.clear(order)
  for i,q in filter.list() do`)
	patch(picker, `(index-1+change)%total+1`, `(index-1+change)%#order+1`)
	patch(picker, `local function cycle(change)`, `filter=Filters.new(box,H,L.data.places,function()
  if not api.active then return end
  detail=false;choice=nil
  if loc then orderBy(loc.X,loc.Z,picked) end
  H.gesture('switchPage')
 end)
 local function cycle(change)`)
	patch(picker, `if not active then choice=nil;detail=false;table.clear(order);return end`, `api.top=filter.layout(active,W,hint,scale,U.TouchEnabled,mag)
  if not active then choice=nil;detail=false;table.clear(order);return end`)
	patch(picker, `hint.Size=xy(math.min(357,W-110),25);hint.Position=xy((W-hint.Size.X.Offset)*.5,10)`, `hint.TextSize=U.TouchEnabled and math.max(12,math.ceil(11/scale)) or W<453 and 10 or 12`)
	patch(picker, `x0,y0,w,h,zoom=X+5,Y+5,W-10,Height-115,scale`, `local extra=U.TouchEnabled and math.max(0,math.ceil(44/scale)-43) or 0
  x0,y0,w,h,zoom=X+5,Y+5,W-10,Height-115-2*extra,scale`)
	patch(picker, `  return h
 end
 function api.view`, `  foot.Size=xy(W,106+2*extra)
  prev.Size=xy(47+extra,45+extra);nextStop.Size=prev.Size;nextStop.Position=xy(W-55-extra,3)
  title.Position=xy(61+extra,4+extra*.5);title.Size=xy(W-122-2*extra,24)
  info.Position=xy(60+extra,28+extra*.5);info.Size=xy(W-120-2*extra,19)
  for _,o in {close,unpin,route} do o.Size=xy(o.Size.X.Offset,43+extra);o.Position=xy(o.Position.X.Offset,55+extra) end
  return h
 end
 function api.view`)
	patch(picker, `w/2124,(h-25)/1680`, `w/2124,math.max(1,h-api.top)/1680`)
	patch(picker, `m.Visible=i~=choice.id`, `m.Visible=i~=choice.id and filter.contains(q)`)
	patch(picker, `if y<36 or y+23>h`, `if y<api.top or y+23>h`)
	patch(picker, `hint.Text=U.TouchEnabled and (detail and 'Tap a stop   /   − for overview' or 'Tap a stop   /   + for detail') or gamepad and 'LB / RB   Browse     A   Route     B   Close' or 'Click a stop    /    Q, E   Browse    /    Enter   Set'`, `hint.Text=filter.hint(gamepad,U.TouchEnabled)`)
	patch(picker, `local tag=labels[choice.kind] or 'Place'`, `local tag=choice.key=='motor' and 'Manta Run at curb' or labels[choice.kind] or 'Place'`)
	patch(picker, `info.Text='#'..choice.id..' / '..total`, `info.Text=index..' / '..#order`)
	patch(picker, `if x>=0 and x<=w and y>=0 and y<=h and loc then`, `if x>=0 and x<=w and y>=api.top and y<=h and loc then`)
	patch(picker, `cz+(y-h*.5-12.5)/f`, `cz+(y-h*.5-api.top*.5)/f`)
	patch(picker, `if k==K.Z or k==K.ButtonR3 then enlarge()`, `if k==K.C or k==K.ButtonY then filter.cycle()
  elseif k==K.Z or k==K.ButtonR3 then enlarge()`)
	patch(ui, `local raise=picker.active and 12.5 or 0`, `local raise=picker.active and picker.top*.5 or 0`)
}
