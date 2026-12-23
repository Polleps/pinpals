local quest = require("quest")
local C = require("shared/constants")
local rules = require("shared/state")
local physics = require("physics")
local art = require("art")
local defs = {
    a = physics.prepare(require("shared/board_a")),
    b = physics.prepare(require("shared/board_b")),
}
-- Time to enjoy the dawn before the party returns to the lobby.
local VICTORY_TICKS = 12*120
local actions = {"flip_left","flip_right","operator_gate","operator_paddle"}

local function init()
    state.match = rules.new(defs)
    state.quest = quest.new()
    state.ball,state.flash = nil,nil
    state.previous = {{},{}}
    state.trail = {}
    state.flames = {}
    state.rituals = 0
    state.fire = false
    state.victory = 0
    for id, def in pairs(defs) do physics.animate(state.match.boards[id],def) end
end

local function bot(seat)
    local s, b = state.match, state.ball
    local board = s.boards[s.active]
    local centre = defs[s.active].size.w/2
    if (seat==1) == (s.active=="a") then
        local flip = b and b.vy>0 and b.y>878-math.abs(b.x-centre)*0.46-b.vy*0.022
        local travel = seat==1 and state.quest.area<quest.destination(state.quest)
        return {flip and b.x<centre, flip and b.x>=centre,travel}
    end
    if s.phase=="purgatory" then return {false,false,false,s.timer<1.1} end
    if not b then return {} end
    if state.quest.grab then return {false,false,false,true} end
    local outside = math.abs(b.x-centre)>184 and b.y>510 and b.y<680
    local swap = outside and (board.guard=="left") ~= (b.x<centre)
    local gate = s.active=="a" or (b.y>540 and b.y<630 and b.x>255 and b.vy>0)
    if quest.enemy(state.quest,s.active,s.time) then
        gate = b.y>685 and b.vy>0 and s.time>=state.quest.ready
    end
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
                if down and quest.input(state,i,j) then sound.play("veil",{pitch=1.35}) end
                rules.apply_intent(s,{player=i,action=action,pressed=down})
                if down and j<=2 then sound.play("strike") end
                state.previous[i][j] = down
            end
        end
        -- A button always does the same, wherever the ball is: your bats on
        -- your own table, your devices on your partner's.
        local own, other = s.boards[i==1 and "a" or "b"], s.boards[i==1 and "b" or "a"]
        own.flippers.left, own.flippers.right = held[1]==true, held[2]==true
        for j=3,4 do
            local id = other.device_for[actions[j]]
            if id then other.devices[id].commanded = held[j]==true end
        end
    end
end

local function step()
    local s = state.match
    local before = s.phase
    local commands = rules.update(s)
    -- A lost ball is the other player's turn: the next one starts there.
    if s.phase=="drain" and before~="drain" then
        s.active = rules.OTHER[s.active]
        quest.handover(state)
    end
    for _, cmd in ipairs(commands) do
        local speed = cmd.speed or C.SERVE_SPEED*random.range(0.96,1.04)
        local angle = cmd.aim or random.range(-C.SERVE_ANGLE_VAR,C.SERVE_ANGLE_VAR)
        state.ball = physics.spawn(defs[cmd.board],cmd,angle,speed)
        sound.play("strike",{pitch=0.7})
    end
    local ball = state.ball
    for id, def in pairs(defs) do
        s.boards[id].landing = s.active==id and (s.phase=="transit"
            or s.phase=="play" and ball~=nil and ball.arrived and not ball.played)
        physics.animate(s.boards[id],def)
    end
    if s.phase=="drain" then state.fire=false end
    if s.rescue then sound.play("veil",{pitch=1.5}) end
    local b = state.ball
    if not b or quest.captive(state) then return end
    if state.quest.pending then quest.travel(state,state.quest.pending) end
    state.quest.launch=nil
    local events = physics.step(b,defs[b.id],s.boards[b.id],state.quest.area,state.quest.ward>s.time)
    quest.route(state,events)
    rules.consume(s,events)
    for _, ev in ipairs(events) do
        if ev.kind=="landing" then sound.play("strike",{pitch=0.6}) end
        if quest.event(state,ev) then sound.play("veil") end
    end
    local result = quest.fight(state)
    if result=="hit" then sound.play("veil",{pitch=state.quest.stage==6 and 0.6 or 1.7})
    elseif result=="block" then sound.play("strike",{pitch=0.45}) end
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
    if state.quest.stage==6 then
        state.victory = state.victory+1
        if state.victory==VICTORY_TICKS then game.finish() end
        local seats=players.by_couch()
        local held=controls(seats[1],1,inputs,seats[1])
        if not held[1] and not held[2] then state.quest.restart=true end
        if state.quest.restart and held[1] and held[2] then init() end
        return
    end
    inputStep(inputs)
    -- Each Warp tick advances two 240 Hz physics steps.
    step()
    if state.quest.stage~=6 then step() end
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
        {"A","Ward / device / deeper woods"},
        {"B","Post / rescue / return trail"},
    },
}
