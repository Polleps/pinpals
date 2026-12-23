local I = require("ink")
local Q = require("quest")
local dot,line,poly = I.dot,I.line,I.poly
local dark,red,bone = "#130d23","#ff5064","#ffde9a"

local function ghost(x,y,t)
    for i=-2,2 do
        poly({-10,0,10,0,6,26,13*math.sin(t*5+i),44-i*i*3,-7,26},"#92ead8",x+12*i,y)
    end
    dot(x,y,34,"#92ead8")
    dot(x,y,25,"#21405e")
    for d=-1,1,2 do
        poly({4,0,22,-10,17,5,8,7},"#8effff",x,y,d,1)
        poly({14,-16,35,-44,31,-12},bone,x,y,d,1)
    end
    dot(x,y+15,4,dark)
end

local function widow(x,y,t)
    for d=-1,1,2 do
        for j=-2,1 do
            local tip=y+j*23+6*math.sin(t*9+j)
            local path={x,y,x+d*(41-4*j),tip-10,x+d*57,tip+17}
            I.path(path,9,dark)
            I.path(path,3,"#c8536b")
        end
    end
    dot(x,y-9,31,dark)
    poly({-12,-28,12,-28,-10,-4,10,-4},red,x,y)
    dot(x,y+13,21,"#482041")
    for i=-1,1 do dot(x+i*12,y+9,4,bone) end
    for d=-1,1,2 do poly({4,20,16,19,7,37},bone,x,y,d,1) end
end

local function tendril(x,y,t)
    dot(x,y+8,35,dark)
    for j=0,12 do
        local u,v=x+math.sin(j*0.52+t*5)*17,y+23-j*6
        dot(u,v,23-j*1.35,"#662954")
        dot(u-3,v-2,18-j*1.2,"#d55275")
        if j%2==0 then dot(u+9-j,v,4,bone) end
    end
    dot(x,y+7,15,dark)
    dot(x,y+7,10,bone)
    dot(x,y+7,5,dark)
end

local function claw(x,y,t)
    for i=-2,2 do
        local v=y-34+i*i*4+5*math.sin(t*6+i)
        local u=x+i*19
        I.path({x,y+20,u,v+22,u,v},15,"#922848")
        poly({-7,1,7,1,-i*6,-21},bone,u,v)
    end
    dot(x,y+7,30,"#cd394b")
    dot(x,y+5,16,dark)
    I.star(x,y+5,14,bone)
end

local function king(x,y,t)
    for d=-1,1,2 do
        poly({6,0,54,-38,88,-35,63,-21,81,18,59,8,48,32,31,16},dark,x,y,d,1)
        poly({24,2,63,-33,55,-14,68,4,50,-4,47,19},"#b73254",x,y,d,1)
        poly({11,-22,54,-69,50,-30,29,-5},bone,x,y,d,1)
        poly({0,-46,40,-14,31,22,0,48},"#962343",x,y,d,1)
        poly({2,3,33,-11,19,11,7,14},dark,x,y,d,1)
        dot(x+d*16,y+4,5,bone)
        poly({5,25,20,17,9,38},bone,x,y,d,1)
    end
    I.star(x,y-21,11+3*math.sin(5*t),bone)
end

-- What to draw for a foe, and how big its picture is.
local draw={ghost={ghost,36},widow={widow,37},spider={widow,37},tendril={tendril,36},claw={claw,36},king={king,49}}
local function monsters(q,id,t)
    for _,f in ipairs(Q.foes(q,id,t)) do
        local foe,x,y,r = f.foe,f.x,f.y,f.r
        local since = t-foe.hit
        -- A wounded foe jolts and glows for a moment.
        local jolt = since<0.25 and 1+0.35*(1-since/0.25) or 1
        I.halo(x,y,r*2,red)
        dot(x,y,r+3,"#160d20b0")
        if foe.kind=="widow" then line(x,y-r,x,20,1,"#eab3bd88") end
        local d = draw[foe.kind]
        I.scaled(x,y,r/d[2]*jolt,d[1],t+foe.n)
        if since<0.12 then dot(x,y,r,"#ffffffb0") end
        I.ring(x,y,r+1,2,red,16)
        -- One heart for every hit it still takes.
        for i=1,foe.max do
            local px = x+(i-(foe.max+1)/2)*13
            dot(px,y+r+10,6,dark)
            dot(px,y+r+10,4,i<=foe.hp and "#ff8976" or "#4d3a44")
        end
    end
    for _,h in ipairs(q.bursts or {}) do
        local age=t-h.time
        if h.id==id and age>=0 and age<0.7 then
            local n = h.dead and 14 or 7
            for i=1,n do
                local a = i*6.2832/n
                I.star(h.x+math.cos(a)*age*(h.dead and 150 or 80),h.y+math.sin(a)*age*(h.dead and 150 or 80),(h.dead and 13 or 8)*(1-age/0.7),h.dead and bone or red)
            end
            I.text("+"..h.value,h.x,h.y-45-age*70,h.dead and 26 or 19,bone)
        end
    end
end
return {draw=monsters}
