-- These helpers have no dependencies on the HUD. The server applies recovery
-- and clock rules independently of any client's chosen presentation.
local Rules = {}

function Rules.first(s)
    return s and s.phase == 1 and not s.free and s.started == 0 and s.shift == 0
        and s.gameId == 0 and s.building == 0 and (s.mode == 'Walk' or s.mode == 'Drive')
end

function Rules.training(s, enabled)
    return enabled and not s.free and s.phase <= 2 and s.shift == 0
        and s.building == 0 and s.gameId == 0 and (s.mode == 'Walk' or s.mode == 'Drive')
end

function Rules.backToStart(s, coast)
    if not Rules.first(s) then return end
    s.car = coast.carStart
    return 'Back at the garage   /   Follow the gold arrows',coast.walk(s,coast.spawn)
end

function Rules.onLoss(d, now)
    local s = d.s
    if s.phase >= 2 and s.phase <= 10 and not s.free and s.started > 0 and not d.lostAt then
        d.lostAt = now
    end
end

function Rules.onReturn(d, now)
    local start = d.lostAt
    d.lostAt = nil
    local s = d.s
    if start and s.phase >= 2 and s.phase <= 10 and not s.free and s.started>0 then
        s.started += math.max(0,now-start)
    end
end

-- Limit just the learner's throttle request. The same inputs still go through
-- Road on both peers, and brakes, cruise and all other modes keep their rules.
function Rules.pedals(s, coast, enabled, x, y, brake)
    if not Rules.training(s,enabled) or s.phase~=2 or s.mode~='Drive' or s.assist or brake then
        return x,y,brake
    end
    local dist = (s.frame.Position - coast.jobs[2].park).Magnitude
    local cap = math.min(.52, .15 + .37*math.clamp((dist-30)/58,0,1))
    if math.abs(x) > .36 then cap = math.min(cap,.34) end
    return x,math.clamp(y,-.55,cap),brake
end

function Rules.device(pad, touch)
    if pad then return 'pad' end
    return touch and 'touch' or 'keys'
end

-- The coach follows the authoritative objective and distance, not a chain of
-- button presses. Walking to stop two is valid even without driving a car.
function Rules.lesson(s,p,coast,enabled)
    if not Rules.training(s,enabled) then return nil end
    local job = coast.jobs[s.phase]
    if s.phase == 1 then
        if s.mode=='Drive' or (p-job.goal).Magnitude>95 or math.abs(p.Y-job.goal.Y)>9 then return 'lost',1 end
        if coast.within(p,job.goal,11.8) then return 'pick',1 end
        return 'bag',1
    end
    if s.mode=='Drive' then
        if (p-job.park).Magnitude<34 then return 'park',3 end
        if (p-job.park).Magnitude<92 then return 'slow',3 end
        if s.assist then return 'cruise',3 end
        return 'drive',3
    end
    if coast.within(p,job.goal,11.8) then return 'master',4 end
    if (p-job.door).Magnitude<=104 and math.abs(p.Y-job.door.Y)<10 then return 'shop',4 end
    if coast.within(p,s.car.Position,18.6) then return 'enter',2 end
    if (p-s.car.Position).Magnitude<92 then return 'car',2 end
    return 'recall',2
end

local hints = {
    bag = {'Find the film bag','Gold arrows to the orange bag.','WASD to move','Use the left stick','Use the thumbstick'},
    pick = {'Take the bag','The timer is for a bonus.','E  Take the bag','Y  Take the bag','Tap Collect the film bag'},
    lost = {'Find the garage','Return to the gold arrows.','R  Back to start','D-pad up  Back to start','Tap Back to start'},
    car = {'Find your car','Follow gold arrows outside.','R  Get car if lost','D-pad up  Get car','Tap Get car if lost'},
    recall = {'Call your car','Call it to the nearest road.','R  Get car','D-pad up  Get car','Tap Get car'},
    enter = {'Get in the striped car','Follow the mint route.','F  Drive','X  Drive','Tap Drive'},
    drive = {'Needle & Grove','Drive along the mint route.','W  Accelerate    A / D  Steer    Space  Brake','Left stick  Drive    B  Brake','Push the stick up to drive. Hold Brake to stop.'},
    cruise = {'Keep steering','Cruise controls speed only.','A / D  Steer    Space  Brake','Left stick  Steer    B  Brake','Steer with the stick. Tap Brake to take over.'},
    slow = {'Look for camera 02','Slow down beside the shop.','Release W and brake with Space','Release the stick and brake with B','Release the stick and hold Brake'},
    park = {'Park beside the shop','Exit. Follow the gold arrows.','F  Exit car','X  Exit car','Tap Exit car'},
    shop = {'Enter the guitar shop','Gold arrows to the counter.','WASD to walk','Use the left stick','Use the thumbstick'},
    master = {'Pick up the master','Finish your first drive.','E  Pick up','Y  Pick up','Tap Pick up the master'},
}

function Rules.copy(step, device)
    local row = hints[step]
    return row[1],row[2],row[device=='keys' and 3 or device=='pad' and 4 or 5]
end

return Rules
