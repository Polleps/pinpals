local clearings=require("clearings")
-- The run persists through drains. Only a lit ball, a ward and a shot are temporary.
local Q = {}
Q.places = {"Emberwood","Moonfen","Thorn Hollow"}
Q.chapters = {"Light the circle","The fen wraith","The thorn widow","Seal the breach","The hollow king","Dawn returns"}
local health = {0,2,3,3,3}
function Q.health(q) return health[q.stage] end
local function chapter(q,n)
    q.stage,q.hp,q.open,q.ward,q.ready = n,health[n],false,0,0
end

function Q.new()
    local q = {area=1,unlocked=1,immune=0,arrived=-10}
    chapter(q,1)
    return q
end

function Q.destination(q)
    return math.min(3,q.stage)
end

function Q.travel(state,area)
    local q = state.quest
    if area==q.area or area<1 or area>q.unlocked then return end
    if not clearings.clear(area,state.ball) then
        q.pending=area
        return
    end
    q.pending=nil
    q.area,q.arrived = area,state.match.time
    q.ward,q.ready = 0,0
    if state.ball then state.ball.struck=false end
    return true
end

-- Draw, combat and the solo operator all use the same patrol and hurt radius.
function Q.enemy(q,id,t)
    if id=="a" then
        if q.area==2 and q.stage==2 then return "ghost",320+124*math.sin(1.7*t),615+35*math.cos(3*t),36 end
        if q.area==3 and q.stage==3 then return "widow",320+144*math.sin(2.4*t),627+53*math.sin(4*t),33 end
        if q.area==3 and q.stage==5 and not q.open then return "claw",320+118*math.cos(2*t),620,42 end
    elseif q.stage==4 then
        return "tendril",215+104*math.sin(t*2.7),618+38*math.sin(t*3),34
    elseif q.stage==5 then
        return "king",224+72*math.sin(1.6*t),622+22*math.cos(2*t),49
    end
end

function Q.vulnerable(q,id)
    return id=="a" or q.stage~=5 or q.open
end

function Q.input(state,seat,action)
    local q,s = state.quest,state.match
    if s.phase~="play" then return end
    if q.grab and seat==1 and action==4 then
        q.grab=nil
        state.ball.vy=-980
        return true
    end
    if seat==1 and s.active=="a" and (action==3 or action==4) then
        return Q.travel(state,q.area+(action==3 and 1 or -1))
    end
    if action==3 and (seat==2)==(s.active=="a") and s.time>=q.ready
        and Q.enemy(q,s.active,s.time) and Q.vulnerable(q,s.active) then
        q.ward,q.ready = s.time+2.2,s.time+3.2
        return true
    end
end

local function complete(state)
    local q = state.quest
    state.rituals = q.stage
    state.match.boards[state.match.active].mission.charge = 8
    q.unlocked = math.min(3,q.stage+1)
    chapter(q,q.stage+1)
end

-- Once the breach opens, a struck thorn pod or a Lab torch can also
-- send a shot to the next objective. Serves cannot take these shortcuts.
function Q.shortcut(q,id)
    if id=="a" then return q.area==3 and (q.stage==4 or q.open) end
    return q.stage==5 and not q.open
end

function Q.route(state,events)
    local q,b=state.quest,state.ball
    if not b.struck or not Q.shortcut(q,b.id) then return end
    for _,ev in ipairs(events) do
        if ev.kind=="bumper" or (ev.kind=="target" and ev.index<=3) then
            table.insert(events,{kind="tube",board=b.id,x=b.x,y=b.y,speed=ev.speed})
            q.launch={x=b.x,y=b.y}
            return
        end
    end
end

-- The ball starts again on the other table, in the clearing that matters.
function Q.handover(state)
    local q = state.quest
    q.ready,q.ward,q.pending = 0,0,nil
    if state.match.active=="a" then Q.travel(state,Q.destination(q)) end
end

function Q.event(state,ev)
    local q = state.quest
    if ev.kind=="tube" then
        q.ready,q.ward = 0,0
        q.pending=nil
        if ev.board=="b" then Q.travel(state,Q.destination(q)) end
    elseif q.stage==1 then
        if ev.kind=="bumper" then state.fire=true end
        if ev.kind=="target" and ev.board=="b" and ev.index<=3 and state.fire then
            state.flames[ev.index]=true
            if state.flames[1] and state.flames[2] and state.flames[3] then
                state.fire=false
                complete(state)
                return true
            end
        end
    end
end

-- Spectral targets don't create solid pockets. A shield swats the ball down,
-- while a warded shot pierces the target and continues toward the pass.
function Q.fight(state)
    local b,q,s = state.ball,state.quest,state.match
    if not b or b.distance or b.caught or s.phase~="play" or q.stage==6 then return end
    if b.id=="a" and q.area==2 and b.y>490 and b.y<720 then
        b.vx = b.vx+math.sin(s.time*1.7)*1.3
    end
    if b.vy>=0 then b.struck=false end
    if not b.struck or s.time<q.immune then return end
    local kind,x,y,r = Q.enemy(q,b.id,s.time)
    if not kind or (x-b.x)^2+(y-b.y)^2>(r+10)^2 then return end
    b.struck=false
    q.immune=s.time+0.38
    local blocked = q.ward<=s.time or not Q.vulnerable(q,b.id)
    q.hit={time=s.time,x=x,y=y,id=b.id,blocked=blocked}
    if blocked then
        b.vy=math.min(870,360-b.vy*0.42)
        if kind=="widow" then b.vx=(b.x<320 and -1 or 1)*400 end
        if kind=="tendril" then
            b.vx,b.vy=0,0
            q.grab=s.time+1.6
        end
        return "block"
    end
    q.ward=0
    s.stats.score=s.stats.score+500
    if kind=="claw" then
        q.open=true
    else
        q.hp=q.hp-1
        q.open=false
        if q.hp==0 then complete(state) end
    end
    return "hit"
end

function Q.captive(state)
    local q=state.quest
    if not q.grab then return false end
    if state.match.time>=q.grab then
        q.grab=nil
        state.ball.vy=870
        return false
    end
    return true
end

return Q
