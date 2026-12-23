-- The end of the story. The last blow cracks open with light, the forest wakes
-- up to its first morning, and both players' lights meet in front of the sun.
local I = require("ink")
local S = require("scenery")
local Seats = require("seats")
local box,dot,poly,line,text = I.box,I.dot,I.poly,I.line,I.text
local E = {}
-- Seconds: the light takes the screen, the captions, the title, a new run.
E.DAWN, E.TITLE, E.OVER = 3, 10, 34
local cream,gold,ink = "#fff1bd","#ecb464","#090914"
local mid = 960

-- A slow melody that climbs with the sun: {second, sound, pitch}.
E.score = {
    {0,"veil",0.5},{0.9,"strike",0.4},{1.8,"strike",0.33},{2.6,"veil",1.5},
    {3.8,"bell",0.5},{4.6,"bell",0.63},{5.4,"bell",0.75},{6.2,"bell",1},
    {7,"bell",0.84},{7.8,"bell",1},{8.6,"bell",1.26},{9.3,"veil",1.8},
    {10,"bell",1},{10.15,"bell",1.26},{10.3,"bell",1.5},{10.6,"bell",2},
}

local function smooth(f)
    f = math.max(0,math.min(1,f))
    return f*f*(3-2*f)
end
local function part(c,i) return tonumber(string.sub(c,i,i+1),16) end
local function mix(a,b,f)
    local r,g,u = part(a,2),part(a,4),part(a,6)
    return string.format("#%02x%02x%02x",math.floor(r+(part(b,2)-r)*f+0.5),
        math.floor(g+(part(b,4)-g)*f+0.5),math.floor(u+(part(b,6)-u)*f+0.5))
end
local function alpha(c,f) return c..string.format("%02x",math.floor(255*math.max(0,math.min(1,f))+0.5)) end

-- How far the tables shake after the last blow.
function E.shake(t)
    local a = 16*(1-smooth(t/2.8))
    return a*math.sin(t*61),a*math.sin(t*47+1)
end

-- Over the tables: beams break out at (x,y) until the light covers everything.
function E.burst(t,x,y)
    I.origin(0,0)
    local open = smooth(t/2.4)
    for i=1,16 do
        local a = i*0.3927+t*0.25
        local wide = 0.03+0.07*open*(0.6+0.4*math.sin(i*5))
        local far = 2300*smooth((t-i%4*0.22)/1.3)
        poly({0,0,far*math.cos(a-wide),far*math.sin(a-wide),far*math.cos(a+wide),far*math.sin(a+wide)},
            i%2==0 and "#fff4c45c" or "#ffc76a4a",x,y)
    end
    for j=0,2 do
        local age = t-j*0.8
        if age>0 and age<1.4 then I.ring(x,y,30+age*620,12*(1-age/1.4)+1,"#fff6d2",40) end
    end
    dot(x,y,34+60*open+6*math.sin(t*20),"#fffdf0")
    dot(x,y,2300*smooth((t-2.1)/0.9)^2,"#fff8e0")
    if t<0.18 then box(-700,-200,3400,1500,"#ffffffcc") end
end

local function bird(x,y,size,flap,c)
    local h = size*0.6*math.sin(flap)
    poly({0,0,-size*0.5,-h-size*0.15,-size,-h*0.5,-size*0.45,-h*0.5+size*0.12},c,x,y)
    poly({0,0,size*0.5,-h-size*0.15,size,-h*0.5,size*0.45,-h*0.5+size*0.12},c,x,y)
end

local function hill(x) return 846-120*math.exp(-((x-mid)/430)^2)+14*math.sin(x*0.006) end

local function flower(x,y,grow,c,t)
    local lean = 5*math.sin(t*1.3+x)
    local h = 46*grow
    line(x,y+6,x+lean,y-h,4,"#4d8a4a")
    poly({0,0,14,-12,20,-4},"#6fae55",x,y-h*0.35,grow)
    for i=0,4 do
        local a = i*1.2566+0.3
        dot(x+lean+9*grow*math.cos(a),y-h+9*grow*math.sin(a),7*grow,c)
    end
    dot(x+lean,y-h,5*grow,"#fff3b0")
end

-- A player's light at second t: in from its own side, then round the other.
local function light(side,t)
    local u = smooth((t-4.6)/4.4)
    local a = (side<0 and math.pi or 0)+u*6.2832+math.max(0,t-9)*1.1
    local r = 1050*(1-u)+62
    return mid+r*math.cos(a),392+r*0.45*math.sin(a)
end

function E.dawn(state)
    local t = state.victory/120
    local f = smooth((t-3.4)/6)
    I.origin(0,0)
    for i=0,17 do
        local d = i/17
        box(-700,-10+i*42,3400,44,mix(mix("#170f33","#5a2348",d),mix("#4a8fc4","#ffd593",d),f))
    end
    -- Last stars.
    if f<1 then
        for i=1,40 do
            I.star((i*397)%1920,(i*173)%430,3+i%4+math.sin(t*3+i),alpha("#fff1d0",(1-f)*0.8))
        end
    end
    local sunY = 800-408*f
    for i=1,12 do
        local a = i*0.5236+t*0.06
        poly({0,0,1700*math.cos(a-0.07),1700*math.sin(a-0.07),1700*math.cos(a+0.07),1700*math.sin(a+0.07)},
            alpha("#fff0b0",0.17*f),mid,sunY)
    end
    I.halo(mid,sunY,330,"#ffd878")
    dot(mid,sunY,122,"#ffd27a")
    dot(mid,sunY,106,"#fff0bd")
    for i=1,5 do
        local x = (i*470+t*9)%2500-300
        for j=-2,2 do dot(x+j*44,150+i*47-(2-math.abs(j))*9,30-math.abs(j)*6,alpha("#fff2da",0.10+0.35*f)) end
    end
    -- Four rows of trees, nearest last. The camera comes down with the light.
    local night = {"#33204a","#271a3e","#1b1430","#120e22"}
    local day = {"#9fc7a0","#6fa77b","#478560","#2c6347"}
    for j=1,4 do
        local c = mix(night[j],day[j],f)
        local y = 560+j*62+(1-f)*j*34
        for i=0,25 do
            S.pine(i*80-40+j*31,y+30+9*math.sin(i*2+j),120+(i*139+j*73)%110+j*16,c)
        end
        box(-700,y+20,3400,900,c)
        if j<4 then box(-700,y-40,3400,120,alpha("#ffe6b8",0.10*f)) end
    end
    -- The King's skull stays behind on the hill, and its fire goes out.
    I.scaled(mid,672,0.95,function() S.skull(0,0,t,t<5.2) end)
    local ground,grass = mix("#0e0b1b","#24553a",f),mix("#1a1730","#5fa053",f)
    for i=0,31 do
        local x = i*60
        local a,b = hill(x),hill(x+60)
        poly({x,a,x+61,b,x+61,1500,x,1500},ground)
        line(x,a,x+61,b,9,grass)
    end
    for i=1,64 do
        local x = (i*181)%1920
        local y = hill(x)
        poly({-5,4,math.sin(t*1.5+i)*4,-15-i%5*4,5,4},grass,x,y)
    end
    local colors = {"#ff8f7a","#81f5bf","#ffd66b","#8fd3ff","#e59cff"}
    for i=1,26 do
        local grow = smooth((t-5.4-(i*7%26)*0.13)/1.1)
        if grow>0 then
            local x = mid+(i-13.5)*62+20*math.sin(i*9)
            flower(x,hill(x)+8+(i*37)%40,grow*(0.8+i%3*0.2),colors[i%5+1],t)
        end
    end
    -- Birds leave the antlers.
    for i=1,11 do
        local age = t-5.2-i*0.17
        if age>0 then
            local d = i%2==0 and 1 or -1
            local x = mid+d*(70+i*7)+d*age*(56+i*9)
            local y = 640-age*(62+i*5)+18*math.sin(age*2+i)
            if y>-60 then bird(x,y,17+i%3*5,age*11+i,mix("#22172f","#3b3346",f)) end
        end
    end
    for i=1,44 do
        local x = (i*173+t*14)%1960-20
        local y = 900-(i*139+t*(16+i%5*6))%800
        dot(x+9*math.sin(t+i),y,2+i%3,alpha("#fff3b8",0.3+0.5*f))
    end
    -- The two balls, in their players' colours.
    if t>4.6 then
        for s=1,2 do
            local side = s==1 and -1 or 1
            local c = Seats.color(s,s==1 and "#81f5bf" or "#ff8976")
            for j=16,1,-1 do
                local x,y = light(side,math.max(4.6,t-j*0.035))
                dot(x,y,13*(1-j/17),c)
            end
            local x,y = light(side,t)
            I.halo(x,y,54,"#fff6d0")
            dot(x,y,21,ink)
            dot(x,y,18,c)
            dot(x-5,y-6,6,"#ffffff")
        end
    end
    -- White from the burst fades out over the first second.
    local white = 1-smooth((t-E.DAWN)/1)
    if white>0 then box(-700,-200,3400,1500,alpha("#fff8e0",white)) end

    local function caption(s,from,to)
        local a = math.min(smooth((t-from)/0.6),1-smooth((t-to+0.6)/0.6))
        if a>0 then text(s,mid,948,44,alpha(cream,a),1700) end
    end
    caption("The Hollow King has fallen.",3.9,6.8)
    caption("Two lights brought the morning back.",6.9,9.9)
    if t<E.TITLE then return end

    local a = smooth((t-E.TITLE)/0.8)
    local q = state.quest
    text("DAWN RETURNS",mid,64-26*(1-a),104,alpha("#3a2036",a*0.55),1700)
    text("DAWN RETURNS",mid,58-26*(1-a),104,alpha("#fff8dc",a),1700)
    if t>10.6 then
        for s=1,2 do
            local x = mid+(s==1 and -230 or 230)
            box(x-170,196,340,62,"#1b1430d8",31)
            text(Seats.label(s),x,205,38,Seats.color(s,s==1 and "#81f5bf" or "#ff8976"),330)
        end
        text("&",mid,205,40,"#3a2036")
    end
    if t>11.2 then
        local time = state.runtime or 0
        local stats = state.match.stats
        text(string.format("%d min %02d sec      %d passes      %d points",math.floor(time/60),
            math.floor(time%60),stats.passes,stats.score),mid,906,34,cream,1700)
        text("PLAY AGAIN",mid,968,30,gold,600)
        local n = 0
        for s=1,2 do
            local id = Seats.human(s)
            if id then
                I.button(id,"A",mid+(s==1 and -150 or 150),987,46+4*math.sin(t*5),true)
                n = n+1
            end
        end
        -- Nobody has to press anything: the next run comes by itself.
        local left = math.max(0,1-(t-11.2)/(E.OVER-11.2))
        box(mid-150,1026,300,8,"#ffffff2e",4)
        box(mid-150*left,1026,300*left,8,gold,4)
    end
end

return E
