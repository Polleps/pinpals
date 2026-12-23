local physics = require("physics")
local I = require("ink")
local S = require("scenery")
local C = require("shared/constants")
local box,dot,poly,line,text = I.box,I.dot,I.poly,I.line,I.text
local cream,gold,ink = "#fff1bd","#ecb464","#090914"
local mint,rose = "#81f5bf","#ff8976"
local origins = {a=212,b=1212}
local top = 84
local mid = 1032

local function rail(p,c)
    I.path(p,16,ink,4)
    I.path(p,11,"#875345")
    I.path(p,5,c,-2)
    I.path(p,1,cream,-3)
end

local function ramp(r,c)
    local g = r.geom
    for i=1,#g.left-2,2 do
        local a,b = g.left,g.right
        poly({a[i],a[i+1],a[i+2],a[i+3],b[i+2],b[i+3],b[i],b[i+1]},"#0c173579")
    end
    for _,p in ipairs({g.left,g.right}) do
        I.path(p,9,ink,2)
        I.path(p,6,"#9c644a")
        I.path(p,2,c,-2)
    end
    for _,p in ipairs(g.skirt) do I.path(p,3,gold) end
    for j=0,2 do
        local x,y=r.path[1],r.path[2]-14-22*j
        poly({-12,5,0,-6,12,5,0,0},c,x,y)
    end
end

local function portal(p,t,c)
    I.halo(p.x,p.y,58,c)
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
    text("PASS",p.x,p.y+82,17,cream)
end

local function bumper(p,t)
    local x,y = p.x,p.y
    I.halo(x,y,45,"#ff8331")
    dot(x,y+5,26,ink)
    dot(x,y,24,"#b84d31")
    dot(x,y-2,21,gold)
    dot(x,y-3,17,"#6e2929")
    I.flame(x,y+10,15,t)
end

local function mechanisms(def,b,t,c)
    for _, p in ipairs(def.bumpers) do bumper(p,t) end
    for _, sl in ipairs(def.slingshots) do
        local p = sl.p
        poly(p,ink)
        I.path({p[1],p[2],p[3],p[4],p[5],p[6],p[1],p[2]},7,gold)
        I.path({p[1],p[2],p[3],p[4]},4,c)
        I.star((p[1]+p[3]+p[5])/3,780,16,c)
    end
    for _,g in ipairs(def.guards) do
        if b.guard==g.side and b.guard_cooldown<=0 then
            local x,y = g.up.x,g.up.y
            line(x-14,y-g.angle*14,x+14,y+g.angle*14,13,ink)
            line(x-14,y-g.angle*14,x+14,y+g.angle*14,8,mint)
        end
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
    end
    local post = b.devices.post
    if post.p>0 then box(def.size.w/2-26,post.y-6,52,12,mint,5) end
    local d = def.devices[2]
    if b.devices.gate then
        local a = b.devices.gate.angle
        local x,y = d.pivot.x,d.pivot.y
        I.path({x,y,x+d.length*math.cos(a),y+d.length*math.sin(a)},10,gold)
        dot(x,y,10,ink)
        dot(x,y,6,c)
        local n = b.circuits.workshop.charge
        local sw = def.switches[1]
        box(sw.x-43,sw.y-12,86,24,ink,8)
        for i=1,2 do
            box(sw.x-77+i*39,sw.y-7,35,14,i<=n and mint or "#406362",3)
        end
        I.path(def.circuits[1].wire,2,n==2 and mint or "#638678")
    else
        local dev = b.devices.magnet
        local color = dev.cooldown>0 and "#885877" or "#85eaff"
        if dev.commanded then I.halo(d.x,d.y,d.r*1.3,color) end
        I.ring(d.x,d.y,d.r,2,color)
        I.ring(d.x,d.y,32-10*dev.p,2,color,8)
        I.star(d.x,d.y,16,color)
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

local function cabinet(def,state)
    local s,id = state.match,def.id
    local b,t = s.boards[id],s.time
    local active,forest = s.active==id,id=="a"
    local x,w = origins[id],def.size.w
    local c = forest and mint or rose
    I.origin(x,top)
    box(-6,-3,w+12,968,ink,70)
    if forest then S.woods(w) else S.chamber(w,t) end
    for _,p in ipairs(def.walls) do rail(p,active and gold or "#b37b64") end
    ramp(def.ramps[1],c)
    mechanisms(def,b,t,c)
    inserts(def,b,state)
    portal(def.tube.mouth,t,c)
    local f = state.flash
    if f and f.id==id and t-f.time<0.6 then
        local age = t-f.time
        I.ring(f.x,f.y,13+age*62,2,"#fff4bf88",12)
        text("+"..f.value,f.x,f.y-26-age*84,24,cream)
    end
    if state.ball and state.ball.id==id then
        for i,p in ipairs(state.trail) do
            dot(p[1],p[2],i,state.fire and "#ff6d2bae" or "#9cffff77")
        end
        ball(state.ball.x,state.ball.y,state.fire,t,state.ball.z)
    end
    local title = forest and "FOREST" or "LAB"
    local number = forest and "P1" or "P2"
    box(0,-70,w,64,ink,32)
    text(number.."    "..title,w/2,-68,30,c)
    text(active and "FLIPPERS" or "OPERATOR",w/2,-33,19,cream)
    for _,d in ipairs({-1,1}) do
        I.star(w/2+d*121,-39,active and 16 or 7,c)
        line(w/2+d*143,-39,w/2+d*(w/2-34),-39,2,c)
    end
end

local function divider(y)
    for _,d in ipairs({-1,1}) do line(mid+d*19,y,mid+d*128,y,2,"#ab714b") end
    I.star(mid,y,10,gold)
end

local function shrine(state)
    local s = state.match
    local b = s.boards[s.active]
    box(mid-163,0,326,1080,ink)
    for _,d in ipairs({-1,1}) do
        line(mid+154*d,0,mid+154*d,1080,2,"#764a3d")
        for j=1,8 do I.star(mid+154*d,120*j,7,gold) end
    end
    text("P I N P A L S",mid,43,38,cream)
    divider(118)
    S.skull(mid,271,s.time,state.fire)
    text("TEAM SCORE",mid,397,19,gold)
    text(string.format("%06d",s.stats.score),mid,424,49,cream)
    text("RELAY   x"..math.max(1,math.min(10,s.stats.relay)).."     BEST   "..s.stats.best_relay,mid,495,20,mint)
    divider(555)
    local n=0
    for i=1,3 do
        local x=mid+(i-2)*61
        dot(x,639,22,"#562b38")
        dot(x,639,19,ink)
        if state.flames[i] then n=n+1 I.flame(x,652,22,s.time)
        else I.star(x,639,12,"#93534e") end
    end
    text("RITUAL   "..(state.rituals+1),mid,575,22,gold)
    local goal = not state.fire and "Hit a flame bumper" or s.active=="a" and "Pass the burning ball" or "Light the torches   "..n.."/3"
    if s.active=="b" and not state.fire then goal = "Pass to the Forest" end
    if b.mission.charge==8 then goal="Pass for jackpot" end
    text(goal,mid,684,23,cream)
    divider(747)
    local op = s.active=="a" and "P2" or "P1"
    if s.phase=="purgatory" then
        text(op.."   RESCUE",mid,793,29,rose)
        text("Raise the post now",mid,845,23,cream)
        box(mid-116,901,232*s.timer/C.PURGATORY_TIME,7,rose)
    else
        text(op.."   OPERATOR",mid,778,23,gold)
        local gate = b.devices.gate
        local status = gate and ("Gate   "..b.circuits.workshop.charge.."/2") or
            (b.devices.magnet.cooldown>0 and "Magnet cooling" or "Magnet ready")
        text(status,mid,825,22,mint)
        text("Guard   "..(b.guard_cooldown>0 and math.ceil(b.guard_cooldown).."s" or b.guard),mid,861,22,cream)
        text(b.devices.post.commanded and "Post raised" or "Post down",mid,897,22,cream)
    end
    divider(957)
    local message = s.transit and "STEER THE PASS" or s.phase=="drain" and "DRAIN" or
        s.shot_notice_time>0 and s.shot_notice or b.mission.notice_time>0 and b.mission.notice or
        ("PASSES   "..s.stats.passes.."     SAVES   "..s.stats.rescues)
    text(message,mid,987,18,gold,284)
end

local function draw(state,defs)
    I.fit()
    S.forest(state.match.time)
    S.lab(state.match.time)
    shrine(state)
    cabinet(defs.a,state)
    cabinet(defs.b,state)
    local tr = state.match.transit
    if tr then
        I.origin(0,top)
        local p,q = defs[tr.from].tube.mouth,defs[tr.to].entry
        local x1,x2 = origins[tr.from]+p.x,origins[tr.to]+q.x
        local function point(f)
            return x1+(x2-x1)*f,p.y+(q.y-p.y)*f-100*math.sin(f*math.pi)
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
