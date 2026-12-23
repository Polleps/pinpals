local I = require("ink")
local box,dot,poly,line = I.box,I.dot,I.poly,I.line
local S = {}
local gold,ink = "#edbb74","#0a0a18"

local function pine(x,y,h,c)
    poly({0,-100,11,-67,6,-69,17,-47,10,-49,23,-25,14,-28,28,-5,2,-11,
        2,0,-2,0,-2,-10,-27,-4,-15,-27,-22,-24,-10,-51,-18,-46,-6,-70,-11,-67},c,x,y,h/100)
end

function S.forest(t)
    box(-100,0,1010,1080,"#133545")
    dot(145,285,282,"#194855")
    dot(145,285,200,"#205963")
    I.halo(129,254,182,"#72e9c7")
    dot(129,254,91,"#ffe7aa")
    dot(152,235,81,"#36736c")
    for i=1,65 do
        I.star((i*197)%854,(i*i*73)%413,2+i%4,"#9ce0cc")
    end
    for j,c in ipairs({"#19505a","#123b49","#102735",ink}) do
        for i=-1,13 do
            pine(i*75+j*11,425+170*j,130+(i*137+j*97)%232+47*j,c)
        end
        box(-60,382+170*j,940,140,c)
    end
    poly({0,0,74,0,29,116,43,196,93,150,157,126,101,167,34,267,0,265},ink)
    poly({0,1080,0,180,51,330,68,518,165,453,99,534,61,608,122,930,216,1039,223,1080},ink)
    for i=1,20 do
        local x,y = 32+i*9,930+math.sin(i*18)*56
        box(x-3,y,6,40,"#9c735d")
        poly({-18,4,-10,-9,4,-15,14,-7,19,4},"#b34c47",x,y)
        dot(x-4,y-6,3,"#ffe89c")
    end
    for i=1,25 do
        local x,y = 20+i*89%188,352+i*139%605+9*math.sin(t+i)
        I.halo(x,y,10,"#85ff8c")
        dot(x,y,2,"#f1ff94")
    end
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

function S.lab(t)
    box(1110,0,950,1080,"#25162d")
    for i=0,15 do line(1560,i*72,1960,i*72,4,"#110f21") end
    for i=1,3 do
        local x = 1640+86*i
        poly({-39,490,-39,165,-28,112,0,60,28,112,39,165,39,490},"#593458",x,0)
        poly({-30,480,-30,168,0,95,30,168,30,480},"#a44b69",x,0)
        line(x,125,x,480,5,"#482038")
        for j=1,4 do
            line(x-33,116+j*69,x+33,183+j*69,4,"#482038")
            line(x+33,116+j*69,x-33,183+j*69,4,"#482038")
        end
    end
    for i=1,3 do
        local x=1682+127*i
        local pipe = {x,0,x,320,x-90,410,x-90,965}
        I.path(pipe,33,"#140e1d")
        I.path(pipe,24,"#773749")
        I.path(pipe,7,"#da8556")
        for j=1,5 do box(x-20,58*j,40,15,"#bb7254",4) end
    end
    for j=1,3 do
        local y=264+216*j
        box(1600,y,380,34,ink)
        box(1600,y,380,6,"#9e5751")
        for i=1,3 do
            local r = 24+(i*13+j*23)%22
            flask(1640+i*85,y-r,r,({"#ec6158","#9f6ad4","#41b3af"})[(i+j)%3+1],t)
        end
    end
end

-- Cut-paper stag skull with a third eye, drawn in mirrored facets.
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

function S.woods(w)
    box(10,17,w-20,929,"#113538",78)
    dot(295,281,246,"#164445")
    dot(295,281,174,"#1e5150")
    dot(244,228,116,"#387263")
    dot(244,228,101,"#56836a")
    for j,c in ipairs({"#245854","#174444","#103438","#0c272e"}) do
        for i=1,10 do
            pine(50*i+8*j,366+94*j,110+(i*93+j*43)%174,c)
        end
    end
    box(107,697,426,243,"#0b232a")
    for _,d in ipairs({1,-1}) do
        local x = d==1 and 16 or w-16
        poly({0,87,28,158,58,286,52,376,129,293,82,387,53,467,114,630,0,501},"#091e26",x,0,d,1)
        poly({17,127,82,195,137,202,79,212,37,190},"#091e26",x,0,d,1)
        for i=1,13 do
            poly({0,0,15,-26,45,-36,29,-10},"#226052",x+d*(12+i*37%78),165+i*28,d,1)
        end
    end
    -- Roots wrap the narrow lower deck.
    for _,d in ipairs({1,-1}) do
        local x = d==1 and 10 or w-10
        poly({0,524,96,665,96,935,0,935},ink,x,0,d,1)
        poly({0,559,71,692,59,751,84,836,44,765,34,711,0,673},"#412934",x,0,d,1)
        poly({0,626,46,690,59,758,35,702,0,681},"#845047",x,0,d,1)
        for i=1,8 do
            local u,y = x+d*(32+24*math.sin(i*1.7)),747+i*21
            poly({0,0,-12,-30,3,-23,10,-10},"#1c5a51",u,y,d,1)
            poly({0,0,9,-25,30,-32,23,-12},"#32906b",u,y,d,1)
            dot(u,y,4,gold)
        end
    end
    for i=1,42 do dot(45+i*97%551,83+i*171%532,1+i%3,"#8ecd7d") end
end

function S.chamber(w,t)
    box(10,15,w-20,932,"#301c35",78)
    for i=1,11 do
        local y=75*i
        line(20,y,w-18,y,2,"#44243d")
        for j=1,3 do box(112*j-50*(i%2),y,2,75,"#44243d") end
    end
    for i=1,3 do
        local x = 104+120*(i-1)
        poly({-51,337,-51,146,0,48,51,146,51,337},"#532945",x,0)
        poly({-41,329,-41,145,0,73,41,145,41,329},"#83405c",x,0)
        line(x,108,x,329,5,"#41233d")
        line(x-47,225,x+47,225,6,"#41233d")
    end
    I.halo(224,373,202,"#aa233e")
    I.ring(224,373,159,3,"#ad5056")
    I.ring(224,373,149,2,"#ad5056")
    I.ring(224,373,136,4,"#aa3b51",5,2)
    for i=1,5 do
        local a = i*math.pi*0.4
        local x,y = 224+116*math.sin(a),352-116*math.cos(a)
        dot(x,y,16,"#60253c")
        box(x-5,y-12,10,20,"#ffbe77")
        I.flame(x,y-12,13,t)
    end
end
return S
