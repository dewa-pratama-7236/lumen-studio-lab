-- Only the short, surveyed approaches. Do not invent a straight route from
-- another building, a rooftop, a ship, or a Free Mode address.
local V = Vector3.new
local Route = {}
local function flat(p) return V(p.X,0,p.Z) end

local function path(job, corners, fromSpawn, returning)
    local door = flat(job.door)
    local outside = (flat(job.park)-door).Unit
    local points = if fromSpawn then {V(-237,0,398),V(-236,0,380),door} else {flat(job.park),door}
    for _,p in corners do table.insert(points,p) end
    table.insert(points,flat(job.goal))
    if returning then
        points = {flat(job.goal),door,V(-236,0,380),V(-237,0,398),V(-253,0,398)}
    end
    local lane = {door=door, outside=outside, points=points, legs={}, frames={}, length=0, returning=returning}
    for i=1,#points-1 do
        local a,b = points[i],points[i+1]
        local delta = b-a
        table.insert(lane.legs, {a=a, b=b, unit=delta.Unit, length=delta.Magnitude, start=lane.length})
        lane.length += delta.Magnitude
    end
    -- A floor strip sits just above the asphalt, then the curb, then the shop floor.
    local sidewalk = (flat(job.park)-door).Magnitude - 26
    for distance=3,lane.length-4.2,4.6 do
        for _,leg in lane.legs do
            if distance > leg.start+leg.length then continue end
            local pt = leg.a + leg.unit*(distance-leg.start)
            local z = (pt-door):Dot(outside)
            local y = if z>sidewalk+1 then .17 elseif z > -.95 then .46 else .705
            local pos = pt + V(0,y,0)
            table.insert(lane.frames,{pose=CFrame.lookAt(pos,pos+leg.unit),distance=distance})
            break
        end
    end
    return lane
end

function Route.build(jobs)
    local lanes = {}
    for _,i in {1,2,3,4,5,6,9,10} do
        local corners = {}
        if i==3 then corners = {V(114,0,-49)} end
        if i==10 then
            -- The starting workbench blocks a direct cut to the edit suite.
            corners = {V(-218,0,371),V(-209,0,358),V(-189,0,358)}
        end
        lanes[i] = path(jobs[i],corners,false)
    end
    lanes.spawn = path(jobs[1],{},true)
    lanes.car = path(jobs[1],{},false,true)
    return lanes
end

function Route.street(lanes,s,p)
    if s.free or p.Y < -1 or p.Y > 9 or (s.mode~='Walk' and s.mode~='Drive') then return nil end
    local lane = lanes[s.phase]
    if not lane or (flat(p)-lane.door).Magnitude > 155 then return nil end
    if s.phase == 1 and s.mode == 'Walk' and p.X > -244 and p.Z > 382 then return lanes.spawn end
    return lane
end

function Route.locate(lane,p)
    local here = flat(p)
    local best, progress, nextCorner = math.huge, 0, 1
    for i,leg in lane.legs do
        local t = math.clamp((here-leg.a):Dot(leg.unit),0,leg.length)
        local distance = (leg.a + leg.unit*t - here).Magnitude
        if distance < best then
            best,progress = distance,leg.start+t
            nextCorner = math.min(#lane.points, i + (leg.length-t<4 and 2 or 1))
        end
    end
    local outside = (here-lane.door):Dot(lane.outside)
    if best > (outside < -2 and 15 or 42) or progress >= lane.length-4 then return nil end
    -- Even alongside a window, point to the doorway first, not through the wall.
    if not lane.returning and outside >= -1 and (here-lane.door).Magnitude > 5 then
        for i,q in lane.points do
            if q == lane.door then nextCorner = math.min(nextCorner,i);break end
        end
    end
    return progress, nextCorner
end

function Route.checkpoint(bests, previousPhase, state)
    if previousPhase < 2 or state.phase ~= previousPhase+1 or not state.filmSplit or state.filmSplit<=0 then return end
    local elapsed, old = state.filmSplit, bests[previousPhase]
    if not old or elapsed < old then bests[previousPhase] = elapsed end
    local ticks = math.floor(elapsed*10+.5)
    local time = string.format('%02d:%02d.%d',math.floor(ticks/600),math.floor(ticks/10)%60,ticks%10)
    if not old then return string.format('Split %02d   ·   %s',previousPhase,time),false end
    local delta = elapsed-old
    return string.format('%02d   %s   %+.1fs',previousPhase,time,delta),delta>.049
end

return Route
