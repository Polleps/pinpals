-- Keep the east serve lane and shared lower approach clear in every area.
-- The fen opens the middle. The hollow fans shots out from the central pod.
local C = require("shared/constants")
local layouts = {
    require("shared/board_a").bumpers,
    {
        {x=118,y=107,r=22,restitution=0.95},
        {x=261,y=282,r=22,restitution=0.95},
        {x=479,y=187,r=22,restitution=0.95},
    },
    {
        {x=173,y=172,r=22,restitution=1.2},
        {x=348,y=99,r=22,restitution=1.2},
        {x=350,y=253,r=22,restitution=1.2},
        {x=496,y=296,r=22,restitution=1.2},
    },
}

local function clear(area,b)
    if not b or b.id~="a" or b.distance then return true end
    for _,p in ipairs(layouts[area]) do
        if (b.x-p.x)^2+(b.y-p.y)^2<(p.r+C.BALL_RADIUS+2)^2 then return false end
    end
    return true
end
return {layouts=layouts,clear=clear}
