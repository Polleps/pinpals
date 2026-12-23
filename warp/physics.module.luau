-- One moving disc. The ground layer uses capsule contacts, the elevated
-- layer constrains the ball to arc length along the authored centreline.
local C = require("shared/constants")
local curve = require("shared/curve")
local ramp = require("shared/ramp")
local circuit = require("shared/circuit")
local rules = require("shared/state")
-- Rounded tips occupy extra room. Keep a full drain between the resting bats.
local M = { batLength = 57 }
-- The centre post is one strong save: up for a moment, one hard bounce, and
-- then a long wait.
M.POST_UP, M.POST_WAIT, M.POST_KICK = 1.4, 30, 980
M.FOE_KICK = 480
local dt, radius = C.FIXED_DT, C.BALL_RADIUS
local sqrt, min, max = math.sqrt, math.min, math.max

local function paths(def, p, closed, kind, index)
    for i = 1, #p - (closed and 0 or 2), 2 do
        local j = i + 2
        if j > #p then j = 1 end
        table.insert(def.edges, {p[i], p[i+1], p[j], p[j+1], kind, index})
    end
end

function M.prepare(def)
    local ok, errors = curve.expand_board(def)
    assert(ok, table.concat(errors, ", "))
    ramp.prepare(def)
    def.edges = {}
    for _, wall in ipairs(def.walls) do paths(def, wall) end
    -- Only the long face toward the table kicks. The side toward the
    -- inlane and the short bottom are plain wall.
    for i, sling in ipairs(def.slingshots) do
        local p = sling.p
        paths(def, {p[1],p[2],p[3],p[4]}, false, "sling", i)
        paths(def, {p[3],p[4],p[5],p[6],p[1],p[2]})
    end
    for _, skirt in ipairs(def.ramps[1].geom.skirt) do paths(def, skirt) end
    return def
end

local function event(b, kind, i)
    local ev = {board=b.id, kind=kind, index=i, x=b.x, y=b.y, speed=sqrt(b.vx^2+b.vy^2)}
    table.insert(b.events, ev)
    return ev
end

function M.spawn(def, cmd, angle, speed)
    local origin = cmd.kind == "serve" and def.serve or def.entry
    local theta = math.atan2(origin.dir.y, origin.dir.x) + angle
    return {id=def.id, x=origin.x, y=origin.y, vx=speed*math.cos(theta), vy=speed*math.sin(theta),
        inside={}, slow=0, z=0, arrived=cmd.kind=="arrive"}
end

-- The minimum kick can sustain a symmetric orbit across the two faces.
-- Let gravity win on the fourth alternating contact until the ball leaves.
local function poweredSling(b, index)
    if b.slingHits and b.slingHits >= 4 then return false end
    b.slingHits = b.lastSling == index and 1 or (b.slingHits or 0)+1
    b.lastSling = index
    return b.slingHits < 4
end

-- Resolve only inward speed, relative to the moving bat at the closest point.
local function contact(b, x,y, u,v, width, bounce, kind, index, spin, lift)
    local r = radius + width
    if b.x < min(x,u)-r or b.x > max(x,u)+r or b.y < min(y,v)-r or b.y > max(y,v)+r then return end
    local dx, dy = u-x, v-y
    local t = max(0, min(1, ((b.x-x)*dx+(b.y-y)*dy)/max(0.001,dx*dx+dy*dy)))
    local nx, ny = b.x-x-t*dx, b.y-y-t*dy
    local dist = sqrt(nx*nx+ny*ny)
    if dist >= r or dist < 0.00001 then return end
    nx, ny = nx/dist, ny/dist
    b.x, b.y = b.x+nx*(r-dist), b.y+ny*(r-dist)
    local surface = (spin or 0)*t*(dx*ny-dy*nx) + (lift or 0)*ny
    local approach = surface-b.vx*nx-b.vy*ny
    if approach <= 0 then return end
    local kick = approach*(1+bounce)
    if kind and approach > 35 and (kind ~= "sling" or t>0 and t<1 and poweredSling(b,index)) then
        event(b, kind, index)
        if kind == "bumper" then kick = max(kick, approach+610) end
        if kind == "sling" then kick = max(kick, approach+460) end
        if kind == "guard" then kick = max(kick, approach+880) end
        if kind == "post" then kick = max(kick, approach+M.POST_KICK) end
    end
    b.vx, b.vy = b.vx+nx*kick, b.vy+ny*kick
    if spin and spin~=0 and b.vy < -150 then b.struck,b.played=true,true end
end

local function bar(b, spec, x, y, kind, i, lift)
    local len = (spec.w-spec.h)/2
    local dx, dy = len*math.cos(spec.angle or 0), len*math.sin(spec.angle or 0)
    contact(b,x-dx,y-dy,x+dx,y+dy,spec.h/2,0.64,kind,i,nil,lift)
end

local function approach(value, goal, step)
    return value + min(step,max(-step,goal-value))
end

function M.animate(board, def)
    for _, f in ipairs(def.flippers) do
        local goal = board.flippers[f.side] and C.FLIPPER_UP or C.FLIPPER_REST
        local old = board[f.side] or C.FLIPPER_REST
        board[f.side] = approach(old, goal, dt*23)
        board[f.side.."Spin"] = (board[f.side]-old)/dt
    end
    for _, d in ipairs(def.devices) do
        local dev = board.devices[d.id]
        local live = rules.device_live(dev) and circuit.powered(board,d) or (d.id=="post" and board.landing)
        local old = dev.p or 0
        -- A gate without charge still rattles, so its button always answers.
        -- So does a post that is still winding up.
        local goal = live and 1 or (d.kind=="gate" and dev.commanded or dev.pressed) and 0.2 or 0
        dev.p = approach(old, goal, dt/d.travel)
        if d.kind == "paddle" then
            dev.y = d.down.y+(d.up.y-d.down.y)*dev.p
            dev.lift = (d.up.y-d.down.y)*(dev.p-old)/dt
        elseif d.kind == "gate" then
            dev.angle = d.closed+(d.open-d.closed)*dev.p
        end
    end
end

local function furniture(b, def, board)
    for _, e in ipairs(def.edges) do
        contact(b,e[1],e[2],e[3],e[4],0,0.58,e[5],e[6])
    end
    for i, p in ipairs(def.bumpers) do
        contact(b,p.x,p.y,p.x,p.y,p.r,p.restitution,"bumper",i)
    end
    for i, t in ipairs(def.targets) do
        if not (t.drop and board.targets[i].lit) then bar(b,t,t.x,t.y,"target",i) end
    end
    for _, f in ipairs(def.flippers) do
        local dir = f.side == "left" and 1 or -1
        local a = board[f.side]
        contact(b,f.x,f.y,f.x+dir*M.batLength*math.cos(a),f.y+M.batLength*math.sin(a),
            C.FLIPPER_THICK/2,0.42,nil,nil,dir*board[f.side.."Spin"])
    end
    for _, g in ipairs(def.guards) do
        if board.guard == g.side and board.guard_cooldown <= 0 then
            bar(b,g,g.up.x,g.up.y,"guard")
        end
    end
    local post = board.devices.post
    local spring = post.commanded and b.y<post.y-4
    bar(b,def.devices[1],def.devices[1].up.x,post.y,spring and "post" or nil,nil,post.lift)
    local gate = board.devices.gate
    if gate then
        local g = def.devices[2]
        contact(b,g.pivot.x,g.pivot.y,g.pivot.x+g.length*math.cos(gate.angle),
            g.pivot.y+g.length*math.sin(gate.angle),C.GATE_THICK/2,0.52)
    end
end

-- The light under an open door lifts the ball in. True once it is through.
function M.door(b, door)
    local dx = door.x-b.x
    if b.y > 290 or math.abs(dx) > door.w*1.3 then return false end
    if b.vy < 0 or b.y < 80 then
        b.vx, b.vy = b.vx+dx*dt*30, b.vy-1000*dt
    end
    return b.y < 14+radius+4 and math.abs(dx) < door.w/2
end

-- A foe is solid from every side and always throws the ball off.
local function foes(b, list)
    for i, f in ipairs(list) do
        local nx, ny = b.x-f.x, b.y-f.y
        local dist = sqrt(nx*nx+ny*ny)
        if dist < f.r+radius then
            if dist < 0.001 then nx, ny, dist = 0, -1, 1 end
            nx, ny = nx/dist, ny/dist
            b.x, b.y = f.x+nx*(f.r+radius), f.y+ny*(f.r+radius)
            local along = b.vx*nx+b.vy*ny
            local away = max(M.FOE_KICK,-along*0.8)
            if along < away then
                b.vx, b.vy = b.vx+nx*(away-along), b.vy+ny*(away-along)
            end
            event(b,"foe",i)
        end
    end
end

local function sensors(b, specs, kind)
    for i, p in ipairs(specs) do
        local key = kind..i
        local inside = math.abs(b.x-p.x)<p.w/2+radius and math.abs(b.y-p.y)<p.h/2+radius
        if inside and not b.inside[key] then event(b,kind,i) end
        b.inside[key] = inside
    end
end

-- A passed ball can't be lost down the middle before a bat has hit it. The
-- post stands up for it; whatever still slips past is lifted back over it.
local function landing(b, def, board)
    local post, mid = board.devices.post, def.devices[1].up.x
    if not board.landing or b.y < post.y+8 or math.abs(b.x-mid) > 110 then return end
    b.vx, b.vy = b.x<mid and -90 or 90, -720
    b.x, b.y = mid, def.devices[1].up.y-18
    event(b,"landing")
end

local function route(b,r,at)
    local ev = event(b,"ramp")
    ev.id, ev.label, ev.at, ev.complete = r.id, b.id=="a" and "BRIAR" or "ELIXIR", at, at=="exit"
end

local function ride(b, r)
    local g = r.geom
    local x,y,tx,ty = ramp.point_at(g,b.distance)
    b.x,b.y,b.z = x,y,ramp.height_at(g,b.distance)
    b.vx,b.vy = tx*b.travel, ty*b.travel
    if b.distance >= g.length then
        route(b,r,"exit")
        b.distance = nil
    else
        b.distance = b.distance + dt*b.travel
    end
end

function M.step(b, def, board, doorOpen, enemies)
    b.events = {}
    local r = def.ramps[1]
    if b.distance then ride(b,r) return b.events end
    local speed = sqrt(b.vx^2+b.vy^2)
    local scale = min(1-C.BALL_DAMPING*dt,C.BALL_MAX_SPEED/max(1,speed))
    b.vx, b.vy = b.vx*scale, b.vy*scale+C.GRAVITY_PX*dt
    local prevY = b.y
    b.x,b.y = b.x+b.vx*dt,b.y+b.vy*dt
    if prevY >= r.path[2] and b.y < r.path[2] and math.abs(b.x-r.path[1]) < r.width/2-radius
        and -b.vy >= r.geom.enter_speed.start and (not board.devices.gate or board.devices.gate.p > 0.7) then
        b.distance, b.travel = 0, max(470,speed*0.78)
        route(b,r,"enter")
        return b.events
    end
    if b.lastSling and (b.y < 580 or b.y > 835) then
        b.lastSling, b.slingHits = nil, nil
    end
    if doorOpen and b.played and M.door(b,def.door) then
        event(b,"door")
        return b.events
    end
    if enemies then foes(b,enemies) end
    furniture(b,def,board)
    landing(b,def,board)
    sensors(b,def.rollovers,"rollover")
    if def.switches then sensors(b,def.switches,"switch") end
    local m = def.tube.mouth
    if (b.x-m.x)^2+(b.y-m.y)^2 < (m.r+radius)^2 then event(b,"tube")
    elseif b.y > def.drain_y then event(b,"drain") end
    -- Nudge a stalled ball off a seam. A deliberate flipper cradle is legal.
    b.slow = speed < 35 and b.slow+dt or 0
    if b.slow > 1.6 and not (b.y>810 and (board.flippers.left or board.flippers.right)) then
        b.vx,b.vy,b.slow = b.x<def.size.w/2 and 165 or -165,-260,0
    end
    return b.events
end

return M
