-- Thorn Hollow: tight and mean. The pass stands high between two ribs
-- of thorn, four pods kick hard around it, and a root bridge carries the ball
-- from the west side over everything to the east inlane.
local base = require("shared/board_a")
return {
  id = "a", name = "Thorn Hollow", size = base.size,
  walls = {
    base.walls[1], base.walls[2], base.walls[3],
    { 298,436, 318,400, 318,316 },
    { 402,436, 382,400, 382,316 },
    { 318,316, 350,292, 382,316 },
    -- Ribs: they split the table in three lanes.
    { 210,350, 196,440 },
    { 456,350, 470,440 },
  },
  sections = {},
  bumpers = {
    { x = 150, y = 190, r = 22, restitution = 1.2 },
    { x = 330, y = 206, r = 22, restitution = 1.2 },
    { x = 490, y = 190, r = 22, restitution = 1.2 },
    { x = 566, y = 330, r = 22, restitution = 1.2 },
  },
  targets = {
    { x = 236, y = 300, w = 28, h = 9, bank = "forge", angle = 0.4 },
    { x = 436, y = 296, w = 28, h = 9, bank = "forge", angle = -0.4 },
    { x = 14.5, y = 420, w = 28, h = 9, bank = "forge", angle = 1.57 },
  },
  rollovers = {
    { x = 60, y = 250, w = 36, h = 26, label = "L" },
    { x = 600, y = 230, w = 36, h = 26, label = "R" },
    { x = 320, y = 690, w = 68, h = 26, label = "C" },
  },
  switches = {
    { id = "generator", kind = "generator", x = 470, y = 520, w = 86, h = 24,
      circuit = "workshop", threshold = 180, strong = 850, cooldown = 0.6 },
  },
  circuits = {
    { id = "workshop", label = "ROOT BRIDGE", capacity = 2, route = "workshop",
      wire = { 470,540, 470,600, 200,600, 160,570 } },
  },
  slingshots = base.slingshots, guards = base.guards, flippers = base.flippers,
  devices = {
    base.devices[1],
    { id = "gate", kind = "gate", circuit = "workshop", travel = 0.3,
      pivot = { x = 90, y = 566 }, length = 64, closed = -0.45, open = -1.57 },
  },
  ramps = {
    { id = "workshop", label = "ROOT BRIDGE", device = "gate",
      path = { 120,530, 120,110, { round = 90 },
               500,110, { round = 90 }, 500,440, { round = 60 },
               487,560, { round = 60 }, 487,650 },
      width = 54, height = 24, entry_slope = 0.5, exit_slope = 0.5, enter = "start" },
  },
  links = base.links,
  tube = { mouth = { x = 350, y = 336, r = 14 }, to = "b" },
  entry = { x = 580, y = 104, dir = { x = -0.32, y = 1 } },
  serve = { x = 600, y = 510, dir = { x = 0, y = -1 } },
  drain_y = base.drain_y,
}
