-- Run the Warp hooks with synthetic seats, no GPU or LÖVE. The .luau
-- modules deliberately stay in the subset LuaJIT can exercise as well.
package.path = "warp/?.module.luau;" .. package.path
local seats, finished = { {id=1}, {id=2} }, 0
local env = setmetatable({
  players = { by_couch = function() return seats end },
  sound = { play = function() end },
  hud = { key = function() return "Space" end },
  game = { finish = function() finished = finished+1 end },
  random = { range = function(a,b) return a+(b-a)*math.random() end },
}, {__index=_G})
local game = setfenv(assert(loadfile("warp/main.luau")),env)()
local areas = {require("shared/board_a"),require("table_moonfen"),require("table_hollow")}
local function start(seed)
  math.randomseed(seed)
  env.state = {}
  game.init()
  return env.state.match
end
-- A party host draws the game once while it loads, before the first tick.
do
  local none = function() end
  _G.players = env.players
  _G.utf8 = _G.utf8 or require("utf8")
  _G.hud = {size=function() return 1920,1080 end, key=env.hud.key,
    box=none, circle=none, text=none, polygon=none, button=function() return 20 end}
  start(1)
  game.draw()
end

local keys = {{move_x=0,move_y=0,held={}}, {move_x=0,move_y=0,held={}}}
-- Every stretch is drawn for local play and for a party on pads, where
-- hud.key has no key to name and a colour is a vector, not text.
local party = { {id=1,name="Alexandria the Great",color={1,0,0}}, {id=2,name="Bo",color={0,1,0}} }
local function draw_all()
  game.draw()
  local seated, key = seats, _G.hud.key
  seats, _G.hud.key = party, function() return nil end
  game.draw()
  seats, _G.hud.key = seated, key
end
local function run(n)
  for i=1,n do
    game.tick(1/120,keys)
    if i==n or i%60==0 then draw_all() end
  end
end
local function launch(id,x,y,vx,vy)
  env.state.ball = {id=id,x=x,y=y,vx=vx,vy=vy,z=0,inside={},slow=0}
end

-- These equivalent launches settled into an endless powered orbit on both
-- tables. The first three hits should still score, then feed the bats.
local function check_slings(id, x)
  local match = start(32)
  local physics = require("physics")
  local def = require("shared/board_"..id)
  launch(id,x,683,-648,344)
  local ball, hits = env.state.ball, 0
  for _=1,240*4 do
    for _,ev in ipairs(physics.step(ball,def,match.boards[id])) do
      if ev.kind=="sling" then hits = hits+1 end
    end
    if ball.y>835 then
      assert(hits==3, "expected three powered slings")
      assert(not ball.lastSling, "slings must rearm when the ball leaves")
      return
    end
  end
  error("ball trapped between slings on "..id)
end
check_slings("a",286)
check_slings("b",190)

for seed=1,6 do
  local s = start(seed)
  run(120*30)
  assert(s.stats.drains>0, "parked bats must allow a drain")
end

local s = start(1)
run(80)
keys[1].held.down = true
run(1)
assert(s.boards.a.devices.post.commanded, "P2 arrow controls P1 post")
keys[1].held.down = false
launch("a",340,148,0,-500)
run(1)
assert(env.state.fire)
launch("a",350,422,0,-900)
run(1)
assert(s.phase=="transit" and s.active=="b" and s.stats.passes==1)
keys[1].move_x = 1
run(15)
assert(s.transit.aim<0)
keys[1].move_x = 0
run(84)
assert(s.phase=="play" and env.state.ball.id=="b")
keys[1].held.left = true
run(1)
assert(s.boards.b.flippers.left)
keys[1].held.left = false
for _,target in ipairs(require("shared/board_b").targets) do
  if target.drop then
    launch("b",target.x,target.y+14,0,-600)
    run(1)
  end
end
assert(env.state.rituals==1 and not env.state.fire and s.boards.b.mission.charge==8)
launch("b",94,461,0,-1050)
run(1)
assert(env.state.ball.distance)
run(130)
assert(s.boards.b.mission.rides==1)
launch("b",224,939,0,500)
run(1)
assert(s.phase=="purgatory")
keys[1].held.east = true
run(1)
assert(s.stats.rescues==1 and s.phase=="play" and env.state.ball.vy<-900)
keys[1].held.east = false

-- Continue from the actual torch clear above, including the rescue.
local quest = require("quest")
local function check_quest()
  local state = env.state
  local q = state.quest
  local function pass(id)
    local p = (id=="a" and areas[q.area] or require("shared/board_b")).tube.mouth
    launch(id,p.x,p.y+18,0,-900)
    run(1)
    assert(s.phase=="transit")
    run(99)
    assert(s.phase=="play" and s.active~=id)
  end

  -- Beat everyone on this table. Each hit has to throw the ball off.
  local function clear(id,hits)
    local stage,count = q.stage,0
    while q.stage==stage and #quest.foes(q,id,s.time)>0 do
      s.time = s.time+1
      local f = quest.foes(q,id,s.time)[1]
      launch(id,f.x+4,f.y+f.r+4,0,-600)
      local hp = f.foe.hp
      run(1)
      assert(f.foe.hp==hp-1, "one touch, one hit")
      assert(q.stage~=stage or state.ball.vy>300, "a foe throws the ball off")
      count = count+1
      assert(count<30)
    end
    assert(count==hits, id.." took "..count.." hits")
  end

  run(140)
  -- A finished ritual opens the door. Only a ball a bat has hit goes through.
  local function climb(area)
    local d = areas[q.area].door
    assert(q.area==area-1 and quest.doorOpen(q))
    launch("a",d.x,60,0,-600)
    run(20)
    assert(not q.travel, "a serve can't take the door")
    launch("a",d.x+20,60,0,-600)
    state.ball.played = true
    run(20)
    assert(q.travel and q.area==area-1)
    run(180)
    assert(not q.travel and q.area==area and state.ball and s.phase=="play")
  end
  assert(not quest.doorOpen(q) or q.area<q.stage)
  pass("b")
  assert(q.area==1, "a pass goes back to the table you left")
  climb(2)
  assert(not quest.doorOpen(q))
  assert(#quest.foes(q,"a",s.time)==4)
  clear("a",6)
  assert(q.stage==3 and q.area==2 and #quest.foes(q,"a",s.time)==0)
  climb(3)
  assert(#quest.foes(q,"a",s.time)==5)
  clear("a",7)
  assert(q.stage==4)
  pass("a")
  clear("b",6)
  assert(q.stage==5)
  clear("b",5)
  assert(q.stage==5, "the claws are still there")
  pass("b")
  clear("a",6)
  assert(q.stage==6 and state.rituals==5)
  -- The ending never stands still, and a new run always follows.
  local time = s.time
  run(10)
  assert(s.time>time and state.runtime)
  assert(finished==0)
  keys[1].held.south = true
  run(120*5)
  assert(state.quest.stage==6, "the story is not skipped by a button from the fight")
  keys[1].held.south = false
  run(120*6)
  assert(finished==1 and state.quest.stage==6)
  keys[1].held.south = true
  run(2)
  keys[1].held.south = false
  assert(env.state.quest.stage==1 and env.state.match.stats.score==0 and not state.ball)
  env.state.quest.stage = 6
  run(120*35)
  assert(finished==2 and env.state.quest.stage==1, "without a button the next run starts by itself")
end
check_quest()

-- Passes land safely: until a bat hits it, no arrival is lost in the middle.
local function check_landings(id,area)
  local cx, lost, sides, saved = id=="a" and 320 or 224, 0, 0, 0
  for n=1,300 do
    local match = start(n)
    env.state.quest.area = area or 1
    match.phase, match.active = "transit", id
    match.transit = {from=id=="a" and "b" or "a", to=id, t=0.6, duration=0.8,
      speed=768+math.random()*1408, aim=(math.random()-0.5)*0.69}
    local seat = keys[id=="a" and 1 or 2]
    -- Bats at rest, held up, and one of each.
    seat.held.left_shoulder, seat.held.right_shoulder = n%3==1, n%3==1 or n%3==2
    local x
    for _=1,120*12 do
      game.tick(1/120,keys)
      local b = env.state.ball
      if b then x = b.x end
      if match.phase~="play" and match.phase~="transit" then break end
      if b and b.played then break end
    end
    seat.held.left_shoulder, seat.held.right_shoulder = false, false
    if match.phase=="purgatory" then
      if math.abs(x-cx)<110 then lost = lost+1 else sides = sides+1 end
    else saved = saved+1 end
  end
  print("arrivals on "..id..(area or "")..": middle "..lost.." side "..sides.." still in play "..saved)
  return lost
end
assert(check_landings("a",1)+check_landings("a",2)+check_landings("a",3)+check_landings("b")==0, "a pass fell straight through the middle")

-- A lost ball is the other player's turn. A rescued one stays.
for id,other in pairs({a="b",b="a"}) do
  for _,x in ipairs({id=="a" and 320 or 224, id=="a" and 120 or 24}) do
    local match = start(1)
    match.phase, match.active = "play", id
    env.state.quest.stage, env.state.quest.area = 3, 2
    launch(id,x,936,0,300)
    run(3)
    assert(match.phase=="purgatory" and match.active==id)
    run(120*2)
    assert(match.phase=="drain" and match.active==other)
    run(120*2)
    assert(match.phase=="play" and match.active==other and env.state.ball.id==other)
    assert(other=="b" or env.state.quest.area==2, "back to the table you left")
  end
  local match = start(1)
  match.phase, match.active = "play", id
  launch(id,id=="a" and 320 or 224,936,0,300)
  run(3)
  keys[id=="a" and 2 or 1].held.east = true
  run(1)
  keys[id=="a" and 2 or 1].held.east = false
  assert(match.phase=="play" and match.active==id and env.state.ball.vy<-900, "a rescue keeps the turn")
  -- That was the one save: the next ball goes at once.
  launch(id,id=="a" and 320 or 224,936,0,300)
  run(5)
  assert(match.phase=="drain", "a spent post can't save")
end

-- The post bounces one ball hard, then stays down for half a minute.
for id,cx in pairs({a=320,b=224}) do
  local match = start(1)
  local key = keys[id=="a" and 2 or 1].held
  match.phase, match.active = "play", id
  launch(id,cx+4,700,0,300)
  key.east = true
  local top = 999
  for _=1,120 do
    run(1)
    if not env.state.ball then break end
    top = math.min(top,env.state.ball.y)
  end
  key.east = false
  print("post on "..id.." throws the ball up to y "..math.floor(top))
  assert(match.phase=="play" and top<560, "the post must bounce")
  local post = match.boards[id].devices.post
  match.phase = "play"
  launch(id,cx,300,0,0)
  run(1)
  key.east = true
  run(1)
  assert(not post.commanded, "holding or tapping again does not raise it")
  key.east = false
  post.ready = match.time
  run(1)
  key.east = true
  run(1)
  assert(post.commanded)
  key.east = false
  -- On the table without the ball the button only rattles it.
  match = start(1)
  match.phase, match.active = "play", id=="a" and "b" or "a"
  launch(match.active,300,300,0,0)
  key.east = true
  run(20)
  key.east = false
  post = match.boards[id].devices.post
  assert(not post.commanded and post.p>0.1 and not post.ready)
end

-- No ball gets through a foe, however fast, and no foe walks through a ball.
do
  local physics = require("physics")
  for stage=2,5 do
    for _,id in ipairs({"a","b"}) do
      local m = start(stage)
      local q = env.state.quest
      q.stage,q.foes,q.area = stage,nil,math.min(3,stage)
      local def = id=="a" and areas[q.area] or require("shared/board_b")
      for n=1,40 do
        m.time = m.time+0.7
        local list = quest.foes(q,id,m.time)
        for i,f in ipairs(list) do
          for j=i+1,#list do
            local g = list[j]
            assert((f.x-g.x)^2+(f.y-g.y)^2>(f.r+g.r)^2, f.foe.kind.." walks into "..g.foe.kind)
          end
          assert(f.x-f.r>20 and f.x+f.r<def.size.w-20)
          local angle = n*0.9
          launch(id,f.x+(f.r+30)*math.cos(angle),f.y+(f.r+30)*math.sin(angle),
            -2100*math.cos(angle),-2100*math.sin(angle))
          local b = env.state.ball
          for step=1,40 do
            local now = quest.foes(q,id,m.time+step*0.004)
            physics.step(b,def,m.boards[id],false,now)
            for _,g in ipairs(now) do
              assert((b.x-g.x)^2+(b.y-g.y)^2>(g.r-2)^2, "the ball is inside a "..g.foe.kind)
            end
          end
        end
      end
    end
  end
end

-- A run that still has a magnet in it from before a hot reload plays on.
do
  local m = start(1)
  m.boards.b.devices.magnet = {commanded=true,cooldown=0,p=0}
  m.boards.b.device_for.operator_gate = "magnet"
  m.phase, m.active = "play", "b"
  launch("b",292,600,0,60)
  run(40)
  assert(env.state.ball.y>650, "nothing catches the ball")
end

-- A hot reload over a run from before the tables were split starts afresh.
do
  start(1)
  local old = env.state
  old.version,old.held,old.aim = nil,nil,nil
  old.quest.unlocked,old.quest.area,old.quest.pending = 3,3,2
  game.draw()
  game.tick(1/120,keys)
  game.draw()
  assert(env.state.version and env.state.quest.area==1 and env.state.aim)
end

-- Every goal points at something on the table the ball is on.
do
  local m = start(1)
  local st,q = env.state,env.state.quest
  local function goal(stage,area,id)
    q.stage,q.area,q.foes,m.active,m.phase = stage,area,nil,id,"play"
    local text,spots = quest.goal(st,{a=areas[area],b=require("shared/board_b")})
    for _,p in ipairs(spots) do assert(p.id==id and p.x and p.y and p.r) end
    draw_all()
    return text,spots
  end
  local text,spots = goal(1,1,"a")
  assert(text=="Hit a campfire" and #spots==3)
  st.fire = true
  text,spots = goal(1,1,"a")
  assert(#spots==1 and spots[1].pass and spots[1].x==areas[1].tube.mouth.x)
  st.flames[2] = true
  text,spots = goal(1,1,"b")
  assert(text=="Strike the wicks" and #spots==2, "lit wicks are done")
  st.fire = false
  text,spots = goal(2,1,"a")
  assert(spots[1].up and spots[1].x==areas[1].door.x)
  text,spots = goal(2,2,"a")
  assert(text=="Hit all 4" and #spots==4)
  for stage=1,5 do
    for area=1,3 do
      for _,id in ipairs({"a","b"}) do
        text,spots = goal(stage,area,id)
        assert(#spots>0 and #text>0, "a goal without a place")
        for i,p in ipairs(spots) do assert(not p.pass or #spots==1, "one way to pass") end
      end
    end
  end
end

-- On a pad every button has one job and the stick only aims.
do
  local key = env.hud.key
  env.hud.key = function() return nil end
  local match = start(1)
  keys[1].move_x = 1
  run(60)
  assert(not match.boards.a.flippers.right and env.state.aim[1]>0.99)
  match.phase, match.active = "transit", "b"
  match.transit = {from="a",to="b",t=0,duration=0.8,speed=900,aim=0}
  run(2)
  assert(match.transit.aim < -0.34 and match.transit.aim > -0.35)
  keys[1].move_x = 0
  run(40)
  assert(math.abs(match.transit.aim)<0.01, "the stick is the aim, not a turn")
  local guard = match.boards.b.guard
  keys[1].held.west = true
  run(3)
  keys[1].held.west = false
  assert(match.boards.b.guard~=guard and match.boards.a.guard=="left")
  assert(not match.boards.a.flippers.left)
  env.hud.key = key
end

-- The back of a slingshot is a wall. Only the face toward the table kicks.
do
  local physics = require("physics")
  for id,x in pairs({a=180,b=84}) do
    local match = start(1)
    local def = require("shared/board_"..id)
    for side=-1,1,2 do
      launch(id, side<0 and x-14 or x+45, 765, side<0 and 300 or -300, 0)
      local fired
      for _=1,40 do
        for _,ev in ipairs(physics.step(env.state.ball,def,match.boards[id])) do
          fired = fired or ev.kind=="sling"
        end
      end
      assert((fired or false)==(side>0), "slingshot "..id.." side "..side)
    end
  end
end

-- Bats answer their own player wherever the ball is, and so do devices.
for _,phase in ipairs({"serve","play","transit","drain","purgatory"}) do
  for _,active in ipairs({"a","b"}) do
    local match = start(1)
    match.phase, match.active, match.timer = phase, active, 1
    if phase=="transit" then match.transit={from="a",to=active,t=0,duration=0.8,speed=900,aim=0} end
    for i=1,2 do keys[i].held.left_shoulder, keys[i].held.south = true, true end
    game.tick(1/120,keys)
    assert(match.boards.a.flippers.left and match.boards.b.flippers.left, phase..active)
    assert(match.boards.a.devices.gate.commanded and not match.boards.b.devices.magnet)
    for i=1,2 do keys[i].held.left_shoulder, keys[i].held.south = false, false end
    game.tick(1/120,keys)
    assert(not match.boards.a.flippers.left and not match.boards.b.flippers.left)
  end
end

seats[1].bot, seats[2].bot = true,true
local passes = 0
for seed=1,6 do
  s = start(seed)
  run(120*90)
  passes = passes+s.stats.passes
end
assert(passes>0,"bot rally never crossed the tube")
print("Warp hooks passed, "..passes.." bot passes across six 90s runs")

-- Optional long probe, running the same controls as the single-player partner.
if os.getenv("PINPALS_RUNS") then
  for seed=1,tonumber(os.getenv("PINPALS_RUNS")) do
    s=start(seed)
    for second=1,1800 do
      run(120)
      if env.state.quest.stage==6 then
        print("Victory",seed,second,s.stats.passes)
        break
      end
    end
    assert(env.state.quest.stage==6,"unfinished run for seed "..seed)
  end
end
