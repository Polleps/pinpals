-- Run the Warp hooks with synthetic seats, no GPU or LÖVE. The .luau
-- modules deliberately stay in the subset LuaJIT can exercise as well.
package.path = "warp/?.module.luau;" .. package.path
local seats = { {id=1}, {id=2} }
local env = setmetatable({
  players = { by_couch = function() return seats end },
  sound = { play = function() end },
  hud = { key = function() return "Space" end },
  random = { range = function(a,b) return a+(b-a)*math.random() end },
}, {__index=_G})
local game = setfenv(assert(loadfile("warp/main.luau")),env)()
local function start(seed)
  math.randomseed(seed)
  env.state = {}
  game.init()
  return env.state.match
end
local keys = {{move_x=0,move_y=0,held={}}, {move_x=0,move_y=0,held={}}}
local function run(n)
  for _=1,n do game.tick(1/120,keys) end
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
assert(s.stats.rescues==1 and s.phase=="serve")
keys[1].held.east = false

seats[1].bot, seats[2].bot = true,true
local passes = 0
for seed=1,6 do
  s = start(seed)
  run(120*90)
  passes = passes+s.stats.passes
end
assert(passes>0,"bot rally never crossed the tube")
print("Warp hooks passed, "..passes.." bot passes across six 90s runs")
