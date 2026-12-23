local Q = require("quest")
local monsters = require("monsters")
local physics = require("physics")
local I = require("ink")
local Seats = require("seats")
local S = require("scenery")
local C = require("shared/constants")
local box,dot,poly,line,text = I.box,I.dot,I.poly,I.line,I.text
local cream,gold,ink = "#fff1bd","#ecb464","#090914"
local mint,rose = "#81f5bf","#ff8976"
local origins = {a=212,b=1212}
local top = 84
local mid = 1032
local accents = {mint,"#7fd8ff","#ffa06b"}
local frames = {"#77a953","#3f8f9c","#a8434f"}

local function rail(p,forest,shell,area)
    if shell then
        if forest then
            for _,d in ipairs({1,-1}) do
                local x=d==1 and 10 or 630
                I.path({x,530,x+d*96,670,x+d*96,948},9,"#533a34")
                I.path({x,530,x+d*96,670,x+d*96,948},3,"#90ab65")
                for i=1,8 do
                    poly({0,0,-26,-4,-38,-20,-9,-14},"#518046",x+d*12*i,530+17*i,d,1)
                end
            end
        end
        return
    end
    I.path(p,17,ink,4)
    I.path(p,13,forest and "#683f39" or "#994555")
    I.path(p,5,forest and frames[area] or "#e59a65",-3)
    for i=1,#p,8 do
        if forest then
            poly({-9,0,0,-12,16,-14,10,-4,0,0},"#adca61",p[i],p[i+1])
        else
            dot(p[i],p[i+1],5,gold)
            dot(p[i],p[i+1],2,ink)
        end
    end
end

local function ramp(r,c,forest)
    local g = r.geom
    for i=1,#g.left-2,2 do
        local a,b = g.left,g.right
        poly({a[i],a[i+1],a[i+2],a[i+3],b[i+2],b[i+3],b[i],b[i+1]},"#0c173579")
    end
    for i=1,#g.left-1,2 do
        local a,b=g.left,g.right
        if forest then
            line(a[i],a[i+1],b[i],b[i+1],8,"#a36b4866")
        elseif i%6==1 then
            line(a[i],a[i+1],b[i],b[i+1],5,"#61dee078")
        end
    end
    for _,p in ipairs({g.left,g.right}) do
        I.path(p,9,ink,2)
        I.path(p,6,forest and "#936441" or "#42859a")
        I.path(p,2,c,-2)
    end
    for _,p in ipairs(g.skirt) do I.path(p,3,gold) end
    for j=0,2 do
        local x,y=r.path[1],r.path[2]-14-22*j
        poly({-12,5,0,-6,12,5,0,0},c,x,y)
    end
end

-- The next step stands out on the table itself: rings close in on it, an
-- arrow points at it and, if a button does it, that button beats beside it.
local function beacon(p,t,state)
    local beat = 0.5+0.5*math.sin(t*7)
    local x,y,r = p.x,p.y,p.r
    if p.up then
        box(x-r-22,-34,r*2+44,68,beat>0.5 and "#fff2a866" or "#fff2a833",14)
    elseif p.foe then
        -- Foes already glow and there are many: only an arrow and a rim.
        I.ring(x,y,r+2*beat,3,"#fffbe0",16)
    else
        I.halo(x,y,r*1.9,"#fff2a8")
        I.ring(x,y,r+3+3*beat,5,"#fffbe0",20)
        local close = 1-(t*1.3)%1
        I.ring(x,y,r+6+math.min(34,r*0.7)*close,3,"#ffe27a",20)
    end
    local d = p.up and -1 or 1
    local tip = p.up and 62+10*beat or y-r-10-10*beat
    if p.foe then
        poly({0,3,13,-13,-13,-13},ink,x,tip+4)
        poly({0,0,9,-11,-9,-11},"#fffbe0",x,tip+4)
        return
    end
    poly({0,4,25,-24,11,-24,11,-46,-11,-46,-11,-24,-25,-24},ink,x,tip,1,d)
    poly({0,-3,16,-20,6,-20,6,-41,-6,-41,-6,-20,-16,-20},"#fffbe0",x,tip,1,d)
    local b = p.button
    local id = b and Seats.human(b[1])
    if id then
        dot(b[4],b[5],37+5*beat,Seats.color(b[1],gold))
        dot(b[4],b[5],32+5*beat,ink)
        I.button(id,b[3],b[4],b[5],42+8*beat,true)
    end
end

local function portal(p,t,c,on,to)
    if on then I.halo(p.x,p.y,58,c) else c="#63727f" end
    dot(p.x,p.y,25,gold)
    dot(p.x,p.y,22,ink)
    dot(p.x,p.y,17,"#334258")
    dot(p.x,p.y,13,ink)
    for i=1,5 do
        local a = i*1.257+2*t
        dot(p.x+18*math.cos(a),p.y+18*math.sin(a),3,cream)
    end
    I.star(p.x,p.y,11,c)
    for j=1,3 do
        poly({-14,6,0,-5,14,6,0,2},c,p.x,p.y+27+17*j)
    end
    -- Say what it does: the ball goes to your partner.
    if on then
        local half = 24+utf8.len(to)*7
        box(p.x-half,p.y+78,half*2,32,"#090914e0",10)
        text("TO "..to,p.x,p.y+82,21,"#fff2a8")
    end
end

local function bumper(p,t,area)
    local x,y = p.x,p.y
    if area~=1 then
        local c=area==2 and "#7cf2ed" or "#ff5975"
        I.halo(x,y,55,c)
        for i=1,8 do
            local a=i*math.pi/4
            local dx,dy=math.cos(a),math.sin(a)
            if area==2 then dot(x+dx*18,y+dy*18,11,"#36868f")
            else poly({x-dy*15,y+dx*15,x+dx*37,y+dy*37,x+dy*15,y-dx*15},c) end
        end
        dot(x,y,19,ink)
        I.star(x,y,14,c)
        return
    end
    I.halo(x,y,45,"#ff8331")
    for i=1,8 do
        local u,v=x+23*math.sin(i*0.785),y+23*math.cos(i*0.785)
        dot(u,v,9,ink)
        dot(u,v-2,7,"#94756a")
    end
    dot(x,y+5,26,ink)
    dot(x,y,24,"#b84d31")
    dot(x,y-2,21,gold)
    dot(x,y-3,17,"#6e2929")
    I.flame(x,y+10,15,t)
end

-- The door in the roof: barred until a ritual opens it, then light falls in.
local function door(d,open,t)
    local x,w = d.x,d.w
    if open then
        for i=1,4 do
            poly({-w/2,12,w/2,12,w/2+22*i,60+62*i,-w/2-22*i,60+62*i},"#fff2b01c",x,0)
        end
        box(x-w/2,-14,w,30,"#fff4c4",6)
        for j=0,2 do
            local y = 104-34*((j+t*1.4)%3)
            poly({-20,12,0,-8,20,12,0,2},"#ffd676",x,y+22)
        end
    else
        box(x-w/2,-14,w,30,"#2c1d1c",6)
        for i=0,5 do box(x-w/2+6+i*(w-12)/6,-10,(w-12)/6-4,24,"#8a5a3a",2) end
        dot(x,2,11,ink)
        dot(x,2,8,gold)
        box(x-2,0,4,9,ink)
    end
    for _,s in ipairs({-1,1}) do
        box(x+s*(w/2+7)-9,-24,18,52,ink,4)
        box(x+s*(w/2+7)-6,-21,12,46,open and gold or "#7d6048",3)
        I.star(x+s*(w/2+7),-28,open and 15 or 9,open and "#fff2b0" or gold)
    end
end

-- Whose thumb is on it: the button next to the thing it moves.
local function button(seat,j,name,x,y,state,spent)
    local id = Seats.human(seat)
    if id then I.button(id,name,x,y,27,state.held[seat][j],spent and 0.25) end
end

local function mechanisms(def,b,t,c,q,area,state)
    local own,op = def.id=="a" and 1 or 2,def.id=="a" and 2 or 1
    local theirs = Seats.color(op,def.id=="a" and rose or mint)
    if def.id=="a" then
        for _,p in ipairs(def.bumpers) do bumper(p,t,area) end
    end
    for _, sl in ipairs(def.slingshots) do
        local p = sl.p
        poly(p,def.id=="a" and "#20442d" or "#5c2948")
        I.path({p[1],p[2],p[3],p[4],p[5],p[6],p[1],p[2]},7,def.id=="a" and "#71904b" or gold)
        I.path({p[1],p[2],p[3],p[4]},4,c)
        I.star((p[1]+p[3]+p[5])/3,780,16,c)
    end
    for _,g in ipairs(def.guards) do
        if b.guard==g.side and b.guard_cooldown<=0 then
            local x,y = g.up.x,g.up.y
            line(x-14,y-g.angle*14,x+14,y+g.angle*14,13,ink)
            line(x-14,y-g.angle*14,x+14,y+g.angle*14,8,theirs)
        end
        if b.guard==g.side then button(op,5,"X",g.up.x+(g.side=="left" and -32 or 32),g.up.y,state) end
    end
    for _,f in ipairs(def.flippers) do
        local a = b[f.side]
        local x,y = f.x,f.y
        local dx = (f.side=="left" and 1 or -1)*physics.batLength*math.cos(a)
        local dy = physics.batLength*math.sin(a)
        I.path({x,y,x+dx,y+dy},20,ink,5)
        I.path({x,y,x+dx,y+dy},16,c)
        I.path({x,y,x+dx,y+dy},7,cream,-3)
        dot(x,y,10,gold)
        dot(x,y,6,ink)
        dot(x,y,3,cream)
        local _,keys = Seats.human(own)
        if not keys then
            local l = f.side=="left"
            button(own,l and 1 or 2,l and "LB" or "RB",x+(l and -6 or 6),y+36,state)
        end
    end
    local post = b.devices.post
    local px = def.size.w/2
    if post.p>0 then
        -- A spring under a cap.
        for i=0,3 do line(px-12,post.y+10+i*9,px+12,post.y+15+i*9,4,i%2==0 and cream or gold) end
        box(px-29,post.y-9,58,18,ink,8)
        box(px-26,post.y-6,52,12,theirs,5)
    end
    -- The ring around its button is how far the spring has wound up again.
    local wound = math.max(0,math.min(1,1-((post.ready or 0)-t)/physics.POST_WAIT))
    local by = post.p>0.5 and post.y+24 or 940
    for i=0,23 do
        local u,v = i*math.pi/12,(i+1)*math.pi/12
        local lit = (i+0.5)/24<=wound
        line(px+20*math.sin(u),by-20*math.cos(u),px+20*math.sin(v),by-20*math.cos(v),lit and 4 or 3,
            lit and (wound==1 and theirs or gold) or "#3b3f52")
    end
    if wound==1 then I.halo(px,by,34,"#fff2a8") end
    button(op,4,"B",px,by,state,wound<1)
    local d = def.devices[2]
    if b.devices.gate then
        local a = b.devices.gate.angle
        local x,y = d.pivot.x,d.pivot.y
        I.path({x,y,x+d.length*math.cos(a),y+d.length*math.sin(a)},10,gold)
        dot(x,y,10,ink)
        dot(x,y,6,theirs)
        button(op,3,"A",x-28,y,state)
        local n = b.circuits.workshop.charge
        local sw = def.switches[1]
        box(sw.x-43,sw.y-12,86,24,ink,8)
        for i=1,2 do
            box(sw.x-77+i*39,sw.y-7,35,14,i<=n and mint or "#406362",3)
        end
        I.path(def.circuits[1].wire,2,n==2 and mint or "#638678")
    end
end

local function inserts(def,b,state)
    for i,p in ipairs(def.rollovers) do
        local lit = b.mission.lanes[i]
        local skill = b.mission.skill_time>0 and b.mission.skill_lane==i
        dot(p.x,p.y,12,lit and mint or skill and gold or ink)
        text(p.label,p.x,p.y-11,17,(lit or skill) and ink or cream)
    end
    for i,p in ipairs(def.targets) do
        local dx,dy = math.cos(p.angle)*11,math.sin(p.angle)*11
        local lit = b.targets[i].lit
        local color = lit and (p.drop and "#986070" or mint) or gold
        line(p.x-dx,p.y-dy,p.x+dx,p.y+dy,17,ink)
        line(p.x-dx,p.y-dy,p.x+dx,p.y+dy,10,color)
        if p.drop then
            box(p.x-4,p.y-23,8,17,"#e7b071")
            if state.flames[i] then I.flame(p.x,p.y-22,16,state.match.time)
            else dot(p.x,p.y-23,5,ink) end
        end
    end
    local x = def.size.w/2
    for j=1,8 do
        local dx = (j-4.5)*16
        dot(x+dx,756+dx*dx/160,6,j<=b.mission.charge and gold or "#56606a")
    end
    for _,d in ipairs({-1,1}) do
        local c = def.id=="a" and "#2a6055" or "#733654"
        for j=0,3 do
            poly({0,0,4,-14,22,-23,18,-9},c,x+d*(41+j*8),818-j*22,d,1)
        end
        line(x+d*21,834,x+d*75,789,2,c)
    end
    I.star(x,839,8,gold)
    text(b.mission.charge>=8 and "JACKPOT" or b.mission.combo>0 and "COMBO" or "RELAY",x,790,18,gold)
end

local function ball(x,y,fire,t,z)
    dot(x+5,y+7+(z or 0)*0.6,12,"#000008aa")
    if fire then I.flame(x,y,19,t) end
    I.halo(x,y,34,fire and "#ff8329" or "#99efff")
    dot(x,y,13,ink)
    dot(x,y,11,"#88bdd9")
    dot(x-2,y-2,9,"#ffffff")
    dot(x-4,y-5,3,"#ffffff")
end

-- The needle on your own portal is your left stick.
local function needle(p,aim,c)
    local a = aim*0.9
    local x,y = p.x+66*math.sin(a),p.y-66*math.cos(a)
    line(p.x+30*math.sin(a),p.y-30*math.cos(a),x,y,6,ink)
    line(p.x+30*math.sin(a),p.y-30*math.cos(a),x,y,3,c)
    dot(x,y,7,ink)
    dot(x,y,5,c)
end

local function world(def,state,area,shift,spots)
    local s,id = state.match,def.id
    local b,t = s.boards[id],s.time
    local active,forest = s.active==id,id=="a"
    local q=state.quest
    local x,w = origins[id],def.size.w
    local c = forest and accents[area] or rose
    I.origin(x,top+(shift or 0))
    for i,p in ipairs(def.walls) do rail(p,forest,i==1,area) end
    ramp(def.ramps[1],c,forest)
    mechanisms(def,b,t,c,q,area,state)
    inserts(def,b,state)
    local mouth = def.tube.mouth
    local on = false
    for _,p in ipairs(spots) do on = on or p.id==id and p.x==mouth.x and p.y==mouth.y end
    portal(mouth,t,c,on,Seats.label(forest and 2 or 1))
    needle(def.tube.mouth,state.aim[forest and 1 or 2],Seats.color(forest and 1 or 2,c))
    if not (forest and q.travel) then monsters.draw(q,id,t) end
    for _,p in ipairs(spots) do
        if p.id==id and not p.up then beacon(p,t,state) end
    end
    local f = state.flash
    if f and f.id==id and t-f.time<0.6 then
        local age = t-f.time
        I.ring(f.x,f.y,13+age*62,2,"#fff4bf88",12)
        text("+"..f.value,f.x,f.y-26-age*84,24,cream)
    end
    if state.ball and state.ball.id==id and not q.travel then
        for i,p in ipairs(state.trail) do
            dot(p[1],p[2],i,state.fire and "#ff6d2bae" or "#9cffff77")
        end
        ball(state.ball.x,state.ball.y,state.fire,t,state.ball.z)
    end
    local title = forest and string.upper(Q.places[area]) or "THE LAB"
    local seat = forest and 1 or 2
    -- The Forest's plate is narrow: the door needs its place in the roof.
    local half = forest and 118 or 162
    box(w/2-half,-76,half*2,76,"#090914ce",14)
    text(title,w/2,-67,forest and 27 or 30,c)
    text(Seats.label(seat).."    "..(active and "FLIPPERS" or "OPERATOR"),w/2,-33,19,Seats.color(seat,cream))
    if not forest then
        for _,d in ipairs({-1,1}) do
            I.star(w/2+d*141,-39,active and 16 or 7,c)
            line(w/2+d*158,-39,w/2+d*(w/2-34),-39,2,c)
        end
    end
    if def.door then door(def.door,Q.doorOpen(q) and area==q.area or q.travel and area==q.travel.from,t) end
    for _,p in ipairs(spots) do
        if p.id==id and p.up then beacon(p,t,state) end
    end
end

local function divider(y)
    for _,d in ipairs({-1,1}) do line(mid+d*19,y,mid+d*128,y,2,"#ab714b") end
    I.star(mid,y,10,gold)
end

local function shrine(state,goal)
    local s = state.match
    local b = s.boards[s.active]
    box(mid-163,0,326,1080,ink)
    for _,d in ipairs({-1,1}) do
        line(mid+154*d,0,mid+154*d,1080,2,"#764a3d")
        for j=1,8 do I.star(mid+154*d,120*j,7,gold) end
    end
    text("P I N P A L S",mid,43,38,cream)
    divider(118)
    S.skull(mid,271,s.time,state.fire or state.quest.stage==5)
    for i=1,5 do
        local x=mid+44*(i-3)
        dot(x,385,8,"#5a3440")
        I.star(x,385,7,i<=state.rituals and mint or "#885042")
    end
    text("TEAM SCORE",mid,397,19,gold)
    text(string.format("%06d",s.stats.score),mid,424,49,cream)
    text("RELAY   x"..math.max(1,math.min(10,s.stats.relay)).."     BEST   "..s.stats.best_relay,mid,495,20,mint)
    divider(555)
    local q=state.quest
    local a=s.active=="a"
    text(q.stage==6 and "VICTORY" or "RITUAL   "..q.stage.." / 5",mid,568,19,gold)
    text(Q.chapters[q.stage],mid,595,28,cream)
    if q.stage==1 then
        for i=1,3 do
            local x=mid+(i-2)*47
            dot(x,658,16,"#562b38")
            if state.flames[i] then I.flame(x,670,17,s.time)
            else I.star(x,658,10,"#93534e") end
        end
    elseif q.stage==6 then
        text("The king has fallen",mid,642,22,mint)
        goal=Seats.label(1).."   "..goal
    else
        Q.foes(q,"b",s.time)
        for i,foe in ipairs(q.foes) do
            dot(mid+30*(i-(#q.foes+1)/2),655,4+2*foe.max,foe.hp>0 and rose or "#573344")
        end
    end
    text(goal,mid,687,23,cream)
    divider(747)
    local opSeat = a and 2 or 1
    local op = Seats.label(opSeat)
    if q.stage==6 then
        text("RUN COMPLETE",mid,783,27,gold)
        text(math.floor(s.time/60).." min   "..math.floor(s.time%60).." sec",mid,835,25,cream)
        text(s.stats.passes.." passes",mid,883,23,mint)
    elseif s.phase=="purgatory" then
        text(op.."   RESCUE",mid,793,29,rose)
        text("Raise the post now",mid,845,23,cream)
        box(mid-116,901,232*s.timer/C.PURGATORY_TIME,7,rose)
    else
        -- The trail so far: three tables and the doors between them.
        for i=1,3 do
            local x = mid+(i-2)*88
            local here = i==q.area
            if i<3 then
                local open = q.area>i or q.area==i and (Q.doorOpen(q) or q.travel)
                line(x+30,846,x+58,846,4,open and gold or "#4d3a44")
                if q.area==i and not open then box(x+38,834,12,24,"#8a5a3a",2) end
            end
            dot(x,846,29,here and gold or "#4d3a44")
            dot(x,846,25,ink)
            local lit = i<=q.area and accents[i] or "#4d3a44"
            if i==1 then I.star(x,846,17,lit)
            elseif i==2 then dot(x,846,14,lit) dot(x+7,841,12,ink)
            else for _,d in ipairs({-1,1}) do poly({0,16,16,-14,6,-8,0,-20},lit,x,846,d,1) end end
        end
        text(Q.places[q.area],mid,888,22,cream)
    end
    divider(957)
    local message = s.transit and "STEER THE PASS" or s.phase=="drain" and Seats.label(a and 1 or 2).."   YOUR TURN" or
        (s.shot_notice_time or 0)>0 and s.shot_notice or b.mission.notice_time>0 and b.mission.notice or
        ("PASSES   "..s.stats.passes.."     SAVES   "..s.stats.rescues)
    text(message,mid,987,18,gold,284)
end

local function draw(state,forests,lab)
    local q = state.quest
    local tr = q.travel
    local defs = {a=forests[q.area],b=lab}
    local goal,spots = Q.goal(state,defs)
    goal = string.gsub(goal,"%%s",function() return Seats.label(state.match.active=="a" and 2 or 1) end)
    I.fit()
    if tr then
        -- The camera climbs through the door. One ease for both tables.
        local f = math.max(0,math.min(1,(tr.t-0.15)/(Q.TRAVEL-0.3)))
        local down = 1096*f*f*(3-2*f)
        for _,v in ipairs({{tr.from,down},{tr.to,down-1096}}) do
            I.origin(origins.a,top+v[2])
            S.forest(state.match.time,v[1])
        end
        for _,v in ipairs({{tr.from,down},{tr.to,down-1096}}) do world(forests[v[1]],state,v[1],v[2],spots) end
        I.origin(origins.a,top)
        local g = tr.t/Q.TRAVEL
        ball(tr.x+(320-tr.x)*g,18+(846-18)*g*g*(3-2*g),state.fire,state.match.time)
    else
        I.origin(origins.a,top)
        S.forest(state.match.time,q.area)
        world(defs.a,state,q.area,0,spots)
    end
    I.origin(origins.b,top)
    S.lab(state.match.time)
    I.origin(0,0)
    shrine(state,goal)
    world(defs.b,state,nil,0,spots)
    if state.quest.stage==6 then
        I.origin(0,0)
        for _,x in ipairs({532,1436}) do
            I.halo(x,480,306,"#ffc54d")
            for i=1,42 do
                local angle,r=i*2.4,64+4*i
                I.star(x+r*math.cos(angle),480+r*math.sin(angle),4+i%11,gold)
            end
        end
    end
    -- The way across: the ball flies it, and it shows when a pass is next.
    local tr = state.match.transit
    local from = tr and tr.from or spots[1] and spots[1].pass and state.match.active
    if from then
        I.origin(0,top)
        local to = from=="a" and "b" or "a"
        local p,q = defs[from].tube.mouth,defs[to].entry
        local x1,x2 = origins[from]+p.x,origins[to]+q.x
        local function point(f)
            return x1+(x2-x1)*f,p.y+(q.y-p.y)*f-100*math.sin(f*math.pi)
        end
        if not tr then
            for j=0,8 do
                local f = (j/9+state.match.time*0.3)%1
                local x,y = point(f)
                dot(x,y,9*math.sin(f*math.pi)+2,ink)
                dot(x,y,7*math.sin(f*math.pi)+1,"#fff2a8")
            end
            return
        end
        for j=1,38 do
            local x,y=point(j/39)
            dot(x,y,3,gold)
        end
        local x,y=point(tr.t/tr.duration)
        ball(x,y,state.fire,state.match.time)
        local angle = math.atan2(q.dir.y,q.dir.x)+tr.aim
        line(x2,q.y,x2+125*math.cos(angle),q.y+125*math.sin(angle),4,mint)
    end
end
return {draw=draw}
