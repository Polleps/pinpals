-- Moonfen: a wide pool. The serve and the falling ball come down the west
-- shore, lily pads float in an open middle, and a boardwalk carries the ball
-- from the east bank over the water to the west inlane. The pass lies west
-- of centre. The lower deck and the devices match every Forest table, so the
-- match state (core/state.lua) fits all of them.
local base = require("shared/board_a")
return {
  id = "a", name = "Moonfen", size = base.size,
  walls = {
    base.walls[1], base.walls[2], base.walls[3],
    { 249,470, 264,444, 264,360 },
    { 331,470, 316,444, 316,360 },
    { 264,360, 290,338, 316,360 },
    -- A sunken log on the east bank turns a falling ball back to the pool.
    { 470,330, 520,300 },
  },
  sections = {},
  bumpers = {
    { x = 180, y = 250, r = 22, restitution = 0.95 },
    { x = 262, y = 190, r = 22, restitution = 0.95 },
    { x = 345, y = 250, r = 22, restitution = 0.95 },
  },
  targets = {
    { x = 625.5, y = 268, w = 28, h = 9, bank = "forge", angle = 1.57 },
    { x = 625.5, y = 330, w = 28, h = 9, bank = "forge", angle = 1.57 },
    { x = 625.5, y = 392, w = 28, h = 9, bank = "forge", angle = 1.57 },
  },
  rollovers = {
    { x = 54, y = 280, w = 36, h = 26, label = "L" },
    { x = 520, y = 150, w = 36, h = 26, label = "R" },
    { x = 320, y = 690, w = 68, h = 26, label = "C" },
  },
  switches = {
    { id = "generator", kind = "generator", x = 200, y = 500, w = 86, h = 24,
      circuit = "workshop", threshold = 180, strong = 850, cooldown = 0.6 },
  },
  circuits = {
    { id = "workshop", label = "BOARDWALK", capacity = 2, route = "workshop",
      wire = { 200,520, 200,590, 350,590, 390,570 } },
  },
  slingshots = base.slingshots, guards = base.guards, flippers = base.flippers,
  devices = {
    base.devices[1],
    { id = "gate", kind = "gate", circuit = "workshop", travel = 0.3,
      pivot = { x = 370, y = 582 }, length = 64, closed = -0.45, open = -1.57 },
  },
  ramps = {
    { id = "workshop", label = "BOARDWALK", device = "gate",
      path = { 400,550, 400,150, { round = 80 },
               120,150, { round = 80 }, 120,460, { round = 60 },
               153,560, { round = 60 }, 153,650 },
      width = 54, height = 24, entry_slope = 0.5, exit_slope = 0.5, enter = "start" },
  },
  links = base.links,
  tube = { mouth = { x = 290, y = 376, r = 14 }, to = "b" },
  entry = { x = 180, y = 60, dir = { x = -0.3, y = 1 } },
  serve = { x = 40, y = 510, dir = { x = 0, y = -1 } },
  door = { x = 150, w = 120 },
  drain_y = base.drain_y,
}
