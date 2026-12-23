local quest = require("quest")
local C = require("shared/constants")
local rules = require("shared/state")
local physics = require("physics")
local art = require("art")
local ending = require("ending")
-- Three Forest tables and the Lab. They share their devices and counts, so
-- one match state fits whichever Forest table is up.
local forests = {
    physics.prepare(require("shared/board_a")),
    physics.prepare(require("table_moonfen")),
    physics.prepare(require("table_hollow")),
}
forests[1].door = {x=490,w=116}
local lab = physics.prepare(require("shared/board_b"))
-- The LÖVE game's Lab has a magnet as well. Here it only has its post.
lab.devices = {lab.devices[1]}
local function def(id)
    return id=="b" and lab or forests[state.quest.area]
end
local VERSION = 2
local flips = {"flip_left","flip_right"}

-- The post on this table: raised for one bounce, then it winds up again.
local function raise(s,id)
    local post = s.boards[id].devices.post
    if s.active~=id or s.phase~="play" and s.phase~="purgatory" then return end
    if s.boards[id].landing or s.time<(post.ready or 0) then return end
    post.upUntil,post.ready = s.time+physics.POST_UP,s.time+physics.POST_WAIT
    sound.play("veil",{pitch=1.8})
end

local function init()
    state.version = VERSION
    state.match = rules.new({a=forests[1],b=lab})
    state.quest = quest.new()
    state.ball,state.flash = nil,nil
    state.previous = {{},{}}
    state.held = {{},{}}
    state.aim = {0,0}
    state.trail = {}
    state.flames = {}
    state.rituals = 0
    state.fire = false
    state.victory,state.runtime = 0,nil
    for _,id in ipairs({"a","b"}) do physics.animate(state.match.boards[id],def(id)) end
end

local function bot(seat)
    local s, b = state.match, state.ball
    local board = s.boards[s.active]
    local centre = def(s.active).size.w/2
    if (seat==1) == (s.active=="a") then
        local flip = b and b.vy>0 and b.y>878-math.abs(b.x-centre)*0.46-b.vy*0.022
        return {flip and b.x<centre, flip and b.x>=centre}
    end
    if s.phase=="purgatory" then return {false,false,false,s.timer<1.1} end
    if not b then return {} end
    local outside = math.abs(b.x-centre)>184 and b.y>510 and b.y<680
    local swap = outside and (board.guard=="left") ~= (b.x<centre)
    local gate = s.active=="a"
    return {false,false,gate,b.y>735 and math.abs(b.x-centre)<38 and b.vy>0,swap}
end

-- One job per button. The bats are on your own table; A, B and X work your
-- devices on the partner's. A keyboard flips with its left and right keys,
-- which aim the pass as well.
local function controls(p, seat, inputs, first)
    if not p or p.bot then return bot(seat),0 end
    local pad = inputs[p.id]
    if not pad then return {},0 end
    local h,aim = pad.held,pad.move_x
    if hud.key(p.id,"A")==nil then
        return {h.left_shoulder, h.right_shoulder,
            h.south, h.east, h.west},aim
    end
    local left,right = aim < -0.4 or h.left_shoulder, aim > 0.4 or h.right_shoulder
    local gate,post,guard = pad.move_y > 0.4 or h.south, pad.move_y < -0.4 or h.east, h.west
    -- On a whole desktop keyboard the arrows are P1's d-pad. A split
    -- keyboard already routes the right half to the second move stick.
    if seat==2 and first and inputs[first.id] and (first.seat==nil or hud.key(first.id,"A")=="Space") then
        local arrows = inputs[first.id].held
        left,right,gate,post = left or arrows.left,right or arrows.right,gate or arrows.up,post or arrows.down
        guard = guard or arrows.north
        if arrows.left or arrows.right then aim = arrows.left and -1 or 1 end
    end
    return {left,right,gate,post,guard},aim
end

local function inputStep(inputs)
    local s, seats = state.match, players.by_couch()
    for i=1,2 do
        local mine,theirs = i==1 and "a" or "b", i==1 and "b" or "a"
        local own,other = s.boards[mine],s.boards[theirs]
        local held,aim = controls(seats[i],i,inputs,seats[1])
        for j=1,5 do
            local down = held[j] == true
            state.held[i][j] = down
            if down ~= (state.previous[i][j]==true) then
                state.previous[i][j] = down
                if down and j==4 then raise(s,theirs) end
                if flips[j] then
                    if s.active==mine then rules.apply_intent(s,{player=i,action=flips[j],pressed=down}) end
                    if down then sound.play("strike") end
                elseif down and j==5 then
                    other.guard = other.guard=="left" and "right" or "left"
                    sound.play("strike",{pitch=1.5})
                end
            end
        end
        -- A button always does the same, wherever the ball is.
        own.flippers.left, own.flippers.right = held[1]==true, held[2]==true
        if other.devices.gate then other.devices.gate.commanded = held[3]==true end
        local post = other.devices.post
        post.pressed = held[4]==true
        post.commanded = s.time<(post.upUntil or 0)
        state.aim[i] = state.aim[i]+(math.max(-1,math.min(1,aim))-state.aim[i])*0.25
        if s.transit and s.transit.from==mine then s.transit.aim = -state.aim[i]*C.TRANSIT_AIM_LIMIT end
    end
end

local function step()
    local s = state.match
    local before = s.phase
    local commands = rules.update(s)
    -- A lost ball is the other player's turn: the next one starts there.
    if s.phase=="drain" and before~="drain" then
        s.active = rules.OTHER[s.active]
    end
    for _, cmd in ipairs(commands) do
        local speed = cmd.speed or C.SERVE_SPEED*random.range(0.96,1.04)
        local angle = cmd.aim or random.range(-C.SERVE_ANGLE_VAR,C.SERVE_ANGLE_VAR)
        state.ball = physics.spawn(def(cmd.board),cmd,angle,speed)
        sound.play("strike",{pitch=0.7})
    end
    local ball = state.ball
    for _,id in ipairs({"a","b"}) do
        s.boards[id].landing = s.active==id and (s.phase=="transit"
            or s.phase=="play" and ball~=nil and ball.arrived and not ball.played)
        physics.animate(s.boards[id],def(id))
    end
    if s.phase=="drain" then state.fire=false end
    if s.rescue then
        -- The post throws the falling ball straight back into play.
        local up = def(s.active).devices[1].up
        s.phase = "play"
        state.ball = {id=s.active,x=up.x,y=up.y-20,vx=random.range(-160,160),vy=-physics.POST_KICK,
            inside={},slow=0,z=0}
        s.boards[s.active].devices.post.upUntil = 0
        sound.play("bell",{pitch=1.5})
    end
    if state.quest.travel then
        if quest.journey(state,C.FIXED_DT) then sound.play("bell",{pitch=1.4}) end
        return
    end
    local b = state.ball
    if not b then return end
    quest.drift(state)
    local enemies = quest.foes(state.quest,b.id,s.time)
    local events = physics.step(b,def(b.id),s.boards[b.id],b.id=="a" and quest.doorOpen(state.quest),enemies)
    rules.consume(s,events)
    for _, ev in ipairs(events) do
        if ev.kind=="door" then
            quest.depart(state)
            sound.play("veil",{pitch=0.8})
            return
        end
        if ev.kind=="foe" then
            local result = quest.strike(state,enemies[ev.index].foe)
            if result=="dead" then sound.play("veil",{pitch=state.quest.stage==6 and 0.6 or 1.7})
            elseif result then sound.play("strike",{pitch=0.8}) end
        end
        if ev.kind=="post" then
            s.boards[b.id].devices.post.upUntil = s.time+0.12
            sound.play("bell",{pitch=1.5})
        end
        if ev.kind=="landing" then sound.play("strike",{pitch=0.6}) end
        if quest.event(state,ev) then sound.play("veil") end
    end
    if s.last_award then
        state.flash = {id=b.id,x=b.x,y=b.y,time=s.time,value=s.last_award.value}
        if s.phase=="transit" then sound.play("veil")
        else sound.play("bell",{pitch=0.68+0.12*(s.stats.score%7)}) end
    end
    if s.phase~="play" then
        if s.phase=="purgatory" then
            sound.play("strike",{pitch=0.36})
            -- No wait for a save that can't come.
            if s.time<(s.boards[s.active].devices.post.ready or 0) then s.timer = 0 end
        end
        state.ball, state.trail = nil, {}
    end
end

local function tick(_,inputs)
    -- A hot reload can leave a run from before the tables were split.
    if state.version~=VERSION then init() end
    if state.quest.stage==6 then
        -- game.finish only tells the host. The game itself has to go on.
        if not state.runtime then state.victory,state.runtime = 0,state.match.time end
        for _,note in ipairs(ending.score) do
            if state.victory==math.floor(note[1]*120) then sound.play(note[2],{pitch=note[3]}) end
        end
        state.victory = state.victory+1
        state.match.time = state.match.time+1/120
        if state.victory==ending.TITLE*120 then game.finish() end
        local seats,pressed = players.by_couch(),false
        for i=1,2 do
            if seats[i] and not seats[i].bot then
                local held = controls(seats[i],i,inputs,seats[1])
                pressed = pressed or held[3] or held[1] and held[2]
            end
        end
        -- Buttons still down from the fight don't count.
        if not pressed then state.quest.restart = true end
        if state.victory>=ending.OVER*120 or
            pressed and state.quest.restart and state.victory>ending.TITLE*120 then init() end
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
    init=init, tick=tick, draw=function() if state.version==VERSION then art.draw(state,forests,lab) end end,
    controls={
        {"LB","Your left flipper"},
        {"RB","Your right flipper"},
        {"move","Aim your pass"},
        {"A","The Forest's gate, for your partner"},
        {"B","Partner's centre post: one bounce, then 30 seconds to wind up"},
        {"X","Partner's side guard"},
    },
}
