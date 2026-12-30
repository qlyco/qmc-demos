-- A lamp flies between turning boxes and lights each one from its own side.
local CAMERA_HEIGHT = 5
local CAMERA_DISTANCE = 7
local CAMERA_TILT = 0.7

local BOX_COUNT = 8
local CIRCLE_RADIUS = 3.4
local BOX_SCALE = 0.7
local TURN_SPEED = 0.02

local LAMP_RADIUS = 0.15
local LAMP_SPEED = 0.025
local LAMP_COLOR = 15
local SHADES_PER_COLOR = 4

-- The corners of each side are in counterclockwise order.
local SIDES = {
  { -1, -1, -1, 1, -1, -1, 1, 1, -1, -1, 1, -1 },
  { 1, -1, 1, -1, -1, 1, -1, 1, 1, 1, 1, 1 },
  { -1, 1, -1, 1, 1, -1, 1, 1, 1, -1, 1, 1 },
  { -1, -1, 1, 1, -1, 1, 1, -1, -1, -1, -1, -1 },
  { 1, -1, -1, 1, -1, 1, 1, 1, 1, 1, 1, -1 },
  { -1, -1, 1, -1, -1, -1, -1, 1, -1, -1, 1, 1 },
}

local function create_box(color)
  local triangles = {}

  for _, side in SIDES do
    local x1, y1, z1, x2, y2, z2, x3, y3, z3, x4, y4, z4 = table.unpack(side)

    table.insert(triangles, { x1, y1, z1, x2, y2, z2, x3, y3, z3, color })
    table.insert(triangles, { x1, y1, z1, x3, y3, z3, x4, y4, z4, color })
  end

  return createmesh(triangles)
end

local boxes = {}
local lamp_x, lamp_y, lamp_z = 0, 0, 0
local time_passed = 0

for i = 0, BOX_COUNT - 1 do
  local angle = i / BOX_COUNT * math.pi * 2

  boxes[i + 1] = {
    mesh = create_box(i * SHADES_PER_COLOR + 2),
    x = math.cos(angle) * CIRCLE_RADIUS,
    z = math.sin(angle) * CIRCLE_RADIUS,
  }
end

function _update()
  if keyp("escape") then exit() end

  time_passed += 1

  local angle = time_passed * LAMP_SPEED

  lamp_x, lamp_y, lamp_z = math.cos(angle) * 2, math.sin(angle * 3) * 0.8, math.sin(angle * 2) * 1.4
end

-- There is one light at a time, but every mesh can have its own angle.
local function light_box(box)
  local x, y, z = box.x - lamp_x, -lamp_y, box.z - lamp_z

  scenelight(true, math.atan2(-y, math.sqrt(x ^ 2 + z ^ 2)), math.atan2(x, z))
end

-- With a depth, the boxes can cover the lamp.
local function draw_lamp()
  local x, y, size, distance = project3d(lamp_x, lamp_y, lamp_z)

  depth(distance)
  fillcircle(x, y, LAMP_RADIUS * size, LAMP_COLOR)
  depth()
end

function _draw()
  clear()
  camera3d(0, CAMERA_HEIGHT, -CAMERA_DISTANCE, CAMERA_TILT)

  for i, box in boxes do
    local angle = time_passed * TURN_SPEED + i

    light_box(box)
    drawmesh(box.mesh, box.x, 0, box.z, angle, angle, 0, BOX_SCALE)
  end

  draw_lamp()
end
