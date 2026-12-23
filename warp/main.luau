local C = require("shared/constants")
local rules = require("shared/state")
local physics = require("physics")
local art = require("art")
local defs = {
    a = physics.prepare(require("shared/board_a")),
    b = physics.prepare(require("shared/board_b")),
}
local actions = {"flip_left","flip_right","operator_gate","operator_paddle"}

local function init()
    state.match = rules.new(defs)
    state.previous = {{},{}}
    state.trail = {}
    state.flames = {}
    state.rituals = 0
    state.fire = false
    for id, def in pairs(defs) do physics.animate(state.match.boards[id],def) end
end

local function bot(seat)
    local s, b = state.match, state.ball
    local board = s.boards[s.active]
    local centre = defs[s.active].size.w/2
    if (seat==1) == (s.active=="a") then
        local flip = b and b.vy>0 and b.y>878-math.abs(b.x-centre)*0.46-b.vy*0.022
        return {flip and b.x<centre, flip and b.x>=centre}
    end
    if s.phase=="purgatory" then return {false,false,false,s.timer<1.1} end
    if not b then return {} end
    local outside = math.abs(b.x-centre)>184 and b.y>510 and b.y<680
    local swap = outside and (board.guard=="left") ~= (b.x<centre)
    local gate = s.active=="a" or (b.y>540 and b.y<630 and b.x>255 and b.vy>0)
    return {swap,false,gate,b.y>735 and math.abs(b.x-centre)<38 and b.vy>0}
end

local function controls(p, seat, inputs, first)
    if not p or p.bot then return bot(seat) end
    local pad = inputs[p.id]
    if not pad then return {} end
    local h = pad.held
    local left,right = pad.move_x < -0.4 or h.left_shoulder or h.west,
        pad.move_x > 0.4 or h.right_shoulder or h.north
    local gate,post = pad.move_y > 0.4 or h.south, pad.move_y < -0.4 or h.east
    -- On a whole desktop keyboard the arrows are P1's d-pad. A split
    -- keyboard already routes the right half to the second move stick.
    if seat==2 and first and inputs[first.id] and (first.seat==nil or hud.key(first.id,"A")=="Space") then
        local arrows = inputs[first.id].held
        left,right,gate,post = left or arrows.left,right or arrows.right,gate or arrows.up,post or arrows.down
    end
    return {left,right,gate,post}
end

local function inputStep(inputs)
    local s, seats = state.match, players.by_couch()
    for i=1,2 do
        local held = controls(seats[i],i,inputs,seats[1])
        for j, action in ipairs(actions) do
            local down = held[j] == true
            if down ~= (state.previous[i][j]==true) then
                rules.apply_intent(s,{player=i,action=action,pressed=down})
                if down and j<=2 and s.phase=="play" and (i==1)==(s.active=="a") then sound.play("strike") end
                state.previous[i][j] = down
            end
        end
    end
end

-- Light the circle: steal a flame from a Forest bumper and carry it to
-- the Lab's three drop targets. A missed rescue extinguishes the ball.
local function ritual(ev)
    if ev.kind=="bumper" then state.fire=true end
    if ev.kind=="target" and ev.board=="b" and ev.index<=3 and state.fire then
        state.flames[ev.index]=true
        if state.flames[1] and state.flames[2] and state.flames[3] then
            state.rituals = state.rituals+1
            state.fire, state.flames = false, {}
            local m = state.match.boards.b.mission
            m.charge, m.notice, m.notice_time = 8, "CIRCLE LIT", 3
            sound.play("veil")
        end
    end
end

local function step()
    local s = state.match
    for _, cmd in ipairs(rules.update(s)) do
        local speed = cmd.speed or C.SERVE_SPEED*random.range(0.96,1.04)
        local angle = cmd.aim or random.range(-C.SERVE_ANGLE_VAR,C.SERVE_ANGLE_VAR)
        state.ball = physics.spawn(defs[cmd.board],cmd,angle,speed)
        sound.play("strike",{pitch=0.7})
    end
    for id, def in pairs(defs) do physics.animate(s.boards[id],def) end
    if s.phase=="drain" then state.fire=false end
    if s.rescue then sound.play("veil",{pitch=1.5}) end
    local b = state.ball
    if not b then return end
    local events = physics.step(b,defs[b.id],s.boards[b.id])
    rules.consume(s,events)
    for _, ev in ipairs(events) do ritual(ev) end
    if s.last_award then
        state.flash = {id=b.id,x=b.x,y=b.y,time=s.time,value=s.last_award.value}
        if s.phase=="transit" then sound.play("veil")
        else sound.play("bell",{pitch=0.68+0.12*(s.stats.score%7)}) end
    end
    if s.phase~="play" then
        if s.phase=="purgatory" then sound.play("strike",{pitch=0.36}) end
        state.ball, state.trail = nil, {}
    end
end

local function tick(_,inputs)
    inputStep(inputs)
    -- Each Warp tick advances two 240 Hz physics steps.
    step()
    step()
    local b = state.ball
    if b then
        table.insert(state.trail,{b.x,b.y})
        if #state.trail>10 then table.remove(state.trail,1) end
    end
end

return {
    init=init, tick=tick, draw=function() art.draw(state,defs) end,
    controls={
        {"move","Left/right flip or swap guard, up/down devices"},
        {"X","Left flipper / guard / steer"},
        {"Y","Right flipper / guard / steer"},
        {"A","Forest gate / Lab magnet"},
        {"B","Centre post / rescue"},
    },
}
