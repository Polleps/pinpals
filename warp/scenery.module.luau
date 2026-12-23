local I = require("ink")
local box,dot,poly,line = I.box,I.dot,I.poly,I.line
local S = {}
local gold,ink = "#edbb74","#0a0a18"

local function pine(x,y,h,c)
    poly({0,-100,11,-67,6,-69,17,-47,10,-49,23,-25,14,-28,28,-5,2,-11,
        2,0,-2,0,-2,-10,-27,-4,-15,-27,-22,-24,-10,-51,-18,-46,-6,-70,-11,-67},c,x,y,h/100)
end

local function flask(x,y,r,c,t)
    box(x-r*0.32,y-r*2.2,r*0.64,r*1.6,"#956083",3)
    box(x-r*0.42,y-r*2.3,r*0.84,8,gold,2)
    dot(x,y,r,"#b483a8")
    dot(x,y,r-3,"#351e44")
    I.halo(x,y,r*1.6,c)
    dot(x,y+r*0.16,r*0.77,c)
    box(x-r*0.76,y-r*0.35,r*1.52,r*0.61,c,4)
    line(x-r*0.65,y-r*0.23,x+r*0.65,y-r*0.23,3,"#ffe1cd")
    for j=1,3 do
        dot(x+math.cos(j*8)*r*0.3,y+r*(0.6-(t*0.5+j*0.25)%0.91),2,"#ffefd3")
    end
    dot(x-r*0.45,y-r*0.49,r*0.14,"#fff4d0")
end
S.pine = pine
function S.skull(x,y,t,awake)
    local eye = awake and "#ff7040" or "#eaba70"
    I.halo(x,y,140,"#802b42")
    I.ring(x,y,100,2,"#9d5a48")
    I.ring(x,y,90,2,"#79403b",7,3)
    for _,d in ipairs({-1,1}) do
        poly({32,-27,80,-61,89,-108,97,-83,119,-114,109,-66,78,-28,135,-54,140,-95,151,-54,131,-22,54,1},
            "#b3724f",x,y,d,1)
        poly({47,-20,109,-66,78,-28,135,-54,108,-30,61,-9},gold,x,y,d,1)
        poly({0,-62,32,-55,62,-24,52,17,30,43,15,85,0,98},"#d39567",x,y,d,1)
        poly({0,-62,29,-49,51,-25,24,-15,0,57},"#f6d69d",x,y,d,1)
        poly({11,13,51,-16,41,17,24,28},ink,x,y,d,1)
        poly({0,38,10,75,0,88},ink,x,y,d,1)
        I.star(x+d*30,y+9,awake and 10 or 4,eye)
    end
    poly({-26,0,0,-18,26,0,0,17},ink,x,y-24)
    dot(x,y-24,10,eye)
    dot(x+3*math.sin(t),y-24,5,ink)
end

-- Sky, mist, distant needles, ground, reflected light, foliage, moon.
local palettes = {
    {"#132e45","#427a75","#163d49","#102e32","#35614e","#7fb74c","#ffdb83"},
    {"#191941","#4770a9","#212e5b","#10223e","#166180","#4bc9bf","#9afaff"},
    {"#340e31","#bd5352","#481637","#25132c","#582041","#dd664b","#ff8766"},
}

local function bough(x,y,d,p)
    poly({0,0,45,-8,105,-62,65,-12,134,-27,46,16,0,42},"#101720",x,y,d,1)
    for i=1,10 do
        local u,v=x+d*((i*41)%114),y-13-i*7%25
        poly({-18,0,2,-16,28,-6,9,10},"#16323a",u,v,d,1)
        poly({-16,0,2,-16,18,-9,4,-6},p[6].."87",u,v,d,1)
        if i%3==0 then
            local length=40+i*8
            line(u,v,u,v+length,2,p[5])
            for j=1,4 do poly({0,0,9,-7,7,5,0,14},p[6].."88",u,v+j*length/5,(-1)^j,1) end
        end
    end
end

local function tree(x,d,p)
    poly({-129,-90,26,-90,-10,106,12,270,0,479,43,576,110,656,117,820,170,912,
        287,1000,-140,1000},"#0a111f",x,0,d,1)
    for i=0,3 do
        poly({-14,-90,9,-90,-30,135,-6,270,-22,474,12,573,93,651,98,780,
            66,669,-22,586,-45,465,-24,260,-47,148},i==0 and p[5] or "#291e30",x-d*i*37,0,d,1)
    end
    for i=1,4 do
        bough(x,20+i*119,d,p)
    end
    for i=1,11 do
        local u,y=x+d*(17+i*11+38*math.sin(i*4)),712+i*22
        local r=11+i%4*4
        line(u,y,u-d*4,y+r*1.6,6,"#95675c")
        poly({-1,0,-0.5,-0.6,0.3,-0.8,0.8,-0.4,1,0,0,0.22},p[6],u,y,r)
        line(u-r,y,u+r,y,3,p[7])
        dot(u-3,y-6,2,gold)
    end
end

local function water(t,p,area)
    poly({-280,364,82,306,330,373,568,304,832,356,832,1000,-280,1000},p[4])
    poly({185,358,446,358,532,479,384,600,526,809,475,1000,104,1000,228,813,136,640,301,473},p[5].."59")
    for i=1,105 do
        local x,y=(i*173)%632,377+(i*83)%610
        local w=10+i%6*7
        if area==2 then
            x=x+6*math.sin(t*2+i)
            line(x,y,x+w,y,2,i%5==0 and "#59d5e18f" or "#4189bc50")
            if i%9==0 then I.ring(x,y,5+(i+t*7)%17,1,"#69cff579",12) end
        else
            poly({0,0,3,-8,8,0,19,-13,15,-1,26,-4,19,3},p[5],x,y)
        end
    end
end

function S.forest(t,area)
    local p=palettes[area]
    box(-320,-90,1040,1100,p[1])
    for i=1,12 do dot(256,210,520-33*i,p[2].."33") end
    I.halo(200,134,173,p[7])
    dot(200,134,78,p[7])
    if area==3 then dot(211,128,71,p[1]) end
    for j=1,3 do
        for i=-4,14 do
            pine(i*67+j*14,266+j*54,78+(i*139+j*73)%148+j*13,p[3])
        end
        box(-260,244+j*54,940,180,p[3])
        if j<3 then box(-260,60,940,401,p[2].."49") end
    end
    water(t,p,area)
    for i=1,7 do
        poly({0,0,25+i*6,0,495,1110,345,1110},p[7].."0c",-94+i*52,-80)
    end
    if area==3 then
        for i=1,7 do
            local x,y=76*i,180+(i*87)%142
            poly({-27,122,-28,20,0,-52,25,11,30,122},p[4],x,y)
            poly({0,-52,25,11,30,122,10,78},p[5],x,y)
            I.star(x,y+21,13,p[6])
        end
    end
    tree(-4,1,p)
    for i=1,8 do
        bough(i*88-93,-28+i%3*13,1,p)
    end
    tree(649,-1,p)
    -- Old trail shrine hollowed into the trunk.
    poly({-215,872,-204,277,-124,123,-46,271,-34,882},"#0a111f")
    I.path({-196,796,-186,289,-124,166,-62,289,-50,797},5,p[5])
    for j=1,3 do
        local y=201+j*159
        I.halo(-125,y,80,p[6])
        I.ring(-125,y,48,3,p[5],8)
        I.ring(-125,y,40,2,j==area and p[7] or p[5],8,3)
        if j==1 then I.flame(-125,y+25,28,t)
        elseif j==2 then
            dot(-125,y,21,p[7])
            dot(-117,y-6,19,p[4])
        else
            for d=-1,1,2 do
                poly({0,22,22,-18,8,-11,0,-29},p[6],-125,y,d,1)
            end
        end
        if j==area then I.star(-62,y,11,gold) end
    end
    for i=1,19 do
        local x=-230+i*12
        poly({0,0,-48,-107,-11,-64,0,-150,15,-74,36,-98,21,-24},i%2==0 and p[5] or p[3],x,960+54*math.sin(i))
    end
    for i=1,51 do
        local x,y=(i*173)%784-100+9*math.sin(t+i),64+(i*139)%772+14*math.cos(t+i)
        if i%3==0 then I.halo(x,y,13,p[7]) end
        dot(x,y,1.8,p[7])
    end
end

local function tank(x,y,t)
    box(x-66,y,132,340,ink,39)
    box(x-58,y,116,340,"#256269",47)
    box(x-49,y+19,98,287,"#409a96",45)
    I.halo(x,y+133,86,"#61ffde")
    local h=y+150+9*math.sin(t)
    for i=-2,2 do
        I.path({x+i*10,h,x+i*16,h+33,x+i*13+13*math.cos(t+i),h+71,x+i*17,h+103},7,"#232138")
    end
    dot(x,h,33,"#232138")
    dot(x,h,16,"#ffc778")
    dot(x+6*math.sin(t),h,9,ink)
    for j=1,12 do I.ring(x+38*math.sin(j*8),y+276-(j*41+t*25)%222,3+j%3,1,"#c0ffe4a3",8) end
    box(x-46,y+42,13,215,"#bcfff744",6)
    for _,v in ipairs({y,y+297}) do
        box(x-74,v,148,42,"#733849",8)
        box(x-72,v+4,144,8,"#cd7958",4)
        for i=-2,2 do dot(x+i*29,v+25,4,gold) end
    end
end

local function window(x)
    for i,c in ipairs({ink,"#643d53","#241932","#9e405c","#532850"}) do
        local w=98-9*i
        poly({-1,2,-1,0,-0.72,-0.82,0,-1.62,0.72,-0.82,1,0,1,2},c,x,146,w,93)
    end
    line(x,36,x,332,6,ink)
    for i=1,4 do
        line(x-53,76+i*49,x+53,134+i*49,4,"#301c34")
        line(x+53,76+i*49,x-53,134+i*49,4,"#301c34")
    end
    I.ring(x,127,34,5,"#db7c67",8)
    I.star(x,127,25,gold)
end

local function floorTiles()
    box(-84,343,880,690,"#281b34")
    -- The boards fan out, and stop where the room does.
    for i=-7,7 do
        local x = 224+i*52
        local k = i<0 and math.min(1,(x+75)/(-i*96)) or 1
        if k>0 then line(x,344,x+i*96*k,344+666*k,3,"#130f23") end
    end
    for j=0,10 do
        local y=344+16*j+5*j*j
        line(-75,y,750,y,4,"#130f23")
        line(-75,y+3,750,y+3,1,"#754258")
    end
    I.halo(216,505,266,"#cb2041")
    for _,r in ipairs({178,194,225}) do I.ring(216,505,r,3,"#a34a58",45) end
    I.ring(216,505,178,4,"#b14357",5,2)
    for i=1,30 do
        local a=i*math.pi/15
        I.star(216+209*math.cos(a),505+209*math.sin(a),i%3==0 and 12 or 5,"#cf755c")
    end
end

function S.lab(t)
    box(-85,-90,910,1100,"#301c35")
    for i=1,3 do window(224+(i-2)*164) end
    floorTiles()
    for i=0,10 do
        box(i*45-22,-66,44,84,"#47223b",6)
        box(i*45-22,9,44,10,"#79405a",3)
    end
    for i=1,3 do
        local x=449+i*69
        local pipe={x,-90,x,122,x-42,165,x-42,813,x+52,903,x+52,999}
        I.path(pipe,43,ink)
        I.path(pipe,32,"#773749")
        I.path(pipe,9,"#d78359")
        for j=1,5 do box(x-66,52+j*123,48,21,"#bb7254",4) end
    end
    tank(564,153,t)
    for j=1,3 do
        local y=505+148*j
        box(443,y,337,29,ink)
        box(443,y,337,7,"#bd7157")
        for i=1,4 do
            local r=19+(i*13+j*23)%17
            flask(414+i*67,y-r,r,({"#ec6158","#9f6ad4","#41b3af"})[(i+j)%3+1],t)
        end
    end
    for _,x in ipairs({-12,450}) do
        box(x-16,-88,32,1100,"#160f20")
        for i=1,12 do
            box(x-21,80*i,42,76,"#48243a",6)
            box(x-21,80*i,42,6,"#834056",4)
        end
        for j=1,3 do
            local y=249*j
            box(x-19,y,38,12,gold)
            box(x-7,y-42,14,42,"#faaf80")
            I.flame(x,y-42,21,t)
        end
    end
end
return S
