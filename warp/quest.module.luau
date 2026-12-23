-- The run persists through drains, and so do the wounds on every foe.
local Q = {}
Q.places = {"Emberwood","Moonfen","Thorn Hollow"}
Q.TRAVEL = 1.5
Q.chapters = {"Light the circle","The fen wraiths","The thorn widow","Seal the breach","The hollow king","Dawn returns"}
-- Who comes out for each ritual, how many hits each takes and how big it is.
local waves = {
    {},
    {{"ghost","a",1,24},{"ghost","a",2,24},{"ghost","a",1,24},{"ghost","a",2,24}},
    {{"widow","a",3,33},{"spider","a",1,17},{"spider","a",1,17},{"spider","a",1,17},{"spider","a",1,17}},
    {{"tendril","b",2,21},{"tendril","b",1,21},{"tendril","b",2,21},{"tendril","b",1,21}},
    {{"king","b",3,42},{"tendril","b",1,19},{"tendril","b",1,19},
        {"claw","a",2,30},{"claw","a",2,30},{"claw","a",2,30}},
    {},
}
local function chapter(q,n)
    q.stage,q.foes = n,{}
    local count = {}
    for i,w in ipairs(waves[n]) do
        count[w[1]] = (count[w[1]] or 0)+1
        q.foes[i] = {kind=w[1],id=w[2],hp=w[3],max=w[3],r=w[4],n=count[w[1]],hit=-9,king=n==5}
    end
end

function Q.new()
    local q = {area=1,bursts={}}
    chapter(q,1)
    return q
end

function Q.destination(q)
    return math.min(3,q.stage)
end

-- A finished ritual opens the door in the roof of the table. The ball has to
-- go through it. The next table then scrolls in from above.
function Q.doorOpen(q)
    return q.area<Q.destination(q) and not q.travel
end

function Q.depart(state)
    local q,b = state.quest,state.ball
    q.travel = {t=0,from=q.area,to=q.area+1,x=b.x}
    state.trail = {}
end

-- Advance the scroll. Returns true on the step the ball lands.
function Q.journey(state,dt)
    local q = state.quest
    local tr = q.travel
    tr.t = tr.t+dt
    if tr.t<Q.TRAVEL then return false end
    q.area,q.travel = tr.to,nil
    state.ball = {id="a",x=320,y=846,vx=(tr.x<320 and 1 or -1)*70,vy=-1000,
        inside={},slow=0,z=0,arrived=true}
    return true
end

-- Where a foe is. A group walks a ring, so its members never meet.
local function place(foe,t)
    local n = foe.n
    local a = t*0.7+n*math.pi/2
    if foe.kind=="ghost" then return 320+125*math.cos(a),612+60*math.sin(a) end
    if foe.kind=="claw" then
        a = t*0.6+n*math.pi*2/3
        return 320+118*math.cos(a),612+52*math.sin(a)
    end
    if foe.kind=="widow" or foe.kind=="spider" then
        local x,y = 320+85*math.sin(t*0.6),606+12*math.sin(t*1.3)
        if foe.kind=="widow" then return x,y end
        a = t*1.1+n*math.pi/2
        return x+76*math.cos(a),y+70*math.sin(a)
    end
    local x = 212+34*math.sin(t*0.7)
    if foe.kind=="king" then return x,624+8*math.sin(t*2) end
    if foe.king then return x+(n==1 and -86 or 86),624+34*math.sin(t*1.8+n*2) end
    return 208+108*math.cos(a),628+48*math.sin(a)
end

-- Everyone still standing on table `id`, with their place at time t. Physics
-- and drawing both use this list, so what you see is what the ball hits.
function Q.foes(q,id,t)
    if not q.foes then
        -- A run from before the foes came in groups.
        chapter(q,q.stage)
        q.bursts = {}
    end
    local list = {}
    if id=="a" and q.area~=Q.destination(q) then return list end
    for _,foe in ipairs(q.foes) do
        if foe.id==id and foe.hp>0 then
            local x,y = place(foe,t)
            list[#list+1] = {x=x,y=y,r=foe.r,foe=foe}
        end
    end
    return list
end

function Q.left(q)
    local left = 0
    for _,foe in ipairs(q.foes or {}) do left = left+(foe.hp>0 and 1 or 0) end
    return left
end

local function complete(state)
    local q = state.quest
    state.rituals = q.stage
    state.match.boards[state.match.active].mission.charge = 8
    chapter(q,q.stage+1)
end

-- In the last two rituals, once a table is clear, a struck thorn pod or a Lab
-- torch also sends the ball to the other one. Serves can't take these.
function Q.shortcut(q,id)
    if q.stage~=4 and q.stage~=5 or id=="a" and q.area~=3 then return false end
    return #Q.foes(q,id,0)==0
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

function Q.event(state,ev)
    local q = state.quest
    if q.stage==1 then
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

-- The fen has a current, and a shot only counts as one while it rises.
function Q.drift(state)
    local b,q = state.ball,state.quest
    if b.id=="a" and q.area==2 and b.y>490 and b.y<720 and not b.distance then
        b.vx = b.vx+math.sin(state.match.time*1.7)*1.3
    end
    if b.vy>=0 then b.struck=false end
end

-- Every hit hurts, from any side. The ball has bounced off already.
function Q.strike(state,foe)
    local q,s = state.quest,state.match
    if foe.hp<=0 or s.time-foe.hit<0.15 then return end
    foe.hp,foe.hit = foe.hp-1,s.time
    local dead = foe.hp==0
    local value = dead and 500 or 150
    s.stats.score = s.stats.score+value
    local x,y = place(foe,s.time)
    if #q.bursts>7 then table.remove(q.bursts,1) end
    table.insert(q.bursts,{time=s.time,x=x,y=y,id=foe.id,value=value,dead=dead})
    if not dead then return "hit" end
    if Q.left(q)==0 then complete(state) end
    return "dead"
end

-- The next step: what to call it, and the spots on the table it is about.
-- A spot may carry the button that does it: {seat, index, name, x, y}.
function Q.goal(state,defs)
    local q,s = state.quest,state.match
    local id = s.active
    local a,def = id=="a",defs[id]
    local spots = {}
    local function add(x,y,r,button,up)
        spots[#spots+1] = {id=id,x=x,y=y,r=r,button=button,up=up}
    end
    if q.stage==6 then return "Both flips to replay",spots end
    if q.travel or s.transit or s.phase=="drain" then return "",spots end
    if s.phase=="purgatory" then
        local p = def.devices[1].up
        add(p.x,p.y,38,{a and 2 or 1,4,"B",p.x,p.y+28})
        return "Raise the post",spots
    end
    local function pass(goal)
        local p = def.tube.mouth
        add(p.x,p.y,34)
        if Q.shortcut(q,id) then
            if a then for _,p in ipairs(def.bumpers) do add(p.x,p.y,36) end
            else for i=1,3 do add(def.targets[i].x,def.targets[i].y-6,17) end end
        end
        return goal,spots
    end
    if q.stage==1 then
        if a then
            if state.fire then return pass("Pass the burning ball") end
            for _,p in ipairs(def.bumpers) do add(p.x,p.y,34) end
            return "Hit a campfire",spots
        elseif not state.fire then return pass("Pass to the Forest") end
        for i=1,3 do
            if not state.flames[i] then add(def.targets[i].x,def.targets[i].y-6,17) end
        end
        return "Strike the wicks",spots
    end
    local foes = Q.foes(q,id,s.time)
    if #foes>0 then
        for _,f in ipairs(foes) do
            add(f.x,f.y,f.r+5)
            spots[#spots].foe = true
        end
        return #foes==1 and "One left" or "Hit all "..#foes,spots
    end
    if a and Q.doorOpen(q) then
        add(def.door.x,0,def.door.w/2,nil,true)
        return "Shoot through the gate",spots
    end
    return pass(a and "Pass to the Lab" or "Pass to the Forest")
end

return Q
