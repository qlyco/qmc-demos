-- A chicken rolls over an endless field. The demos 2d and 3d show the same place.
-- https://en.wikipedia.org/wiki/Mode_7
chdir(appdir())

local SCREEN_WIDTH, SCREEN_HEIGHT = 320, 240
local HORIZON = 72
local FOCAL_LENGTH = 200
local CAMERA_HEIGHT = 2.6
local CAMERA_DISTANCE = 5
local NEAREST = 0.5
local FARTHEST = 40

local TURN_SPEED = 0.035
local ACCELERATION = 0.004
local FRICTION = 0.97
local PIXELS_PER_UNIT = 16
local TREE_DISTANCE = 4
local BALL_RADIUS = 0.75
local WOBBLE = 0.4

local SKY_COLOR = 27
local GRASS_COLOR = 18
local BALL_COLOR = 23
local SHINE_COLOR = 3

local grass = loadspr("grass.bmp")
local tree = loadspr("tree.bmp")
local chicken = loadspr("chicken.bmp")

local x, z = TREE_DISTANCE / 2, TREE_DISTANCE / 2
local angle = 0
local speed = 0
local rolled = 0
local direction = 1
local sin, cos = 0, 1

function _update()
  if keyp("escape") then exit() end
  if btn(0) then angle -= TURN_SPEED end
  if btn(1) then angle += TURN_SPEED end
  if btn(2) then speed += ACCELERATION end
  if btn(3) then speed -= ACCELERATION end

  sin, cos = math.sin(angle), math.cos(angle)
  speed *= FRICTION
  x += sin * speed
  z += cos * speed
  rolled += speed

  if btn(0) then direction = -1 end
  if btn(1) then direction = 1 end
end

-- Each row of the ground has one distance from the camera, so it is a straight line in the texture.
local function draw_ground(camera_x, camera_z)
  for row = HORIZON + 1, SCREEN_HEIGHT - 1 do
    local distance = CAMERA_HEIGHT * FOCAL_LENGTH / (row - HORIZON)

    if distance < FARTHEST then
      local step = distance / FOCAL_LENGTH
      local left_x = camera_x + sin * distance - cos * step * SCREEN_WIDTH / 2
      local left_z = camera_z + cos * distance + sin * step * SCREEN_WIDTH / 2
      local from_x, from_y = left_x * PIXELS_PER_UNIT, left_z * PIXELS_PER_UNIT
      local step_x, step_y = cos * step * PIXELS_PER_UNIT, -sin * step * PIXELS_PER_UNIT

      drawsprline(grass, 0, 0, row, SCREEN_WIDTH - 1, row, from_x, from_y, step_x, step_y)
    end
  end
end

-- The size is in pixels per unit.
local function draw_tree(screen_x, bottom, size)
  local scale = size / PIXELS_PER_UNIT

  drawspr(tree, 0, screen_x - tree.width * scale / 2, bottom - tree.height * scale, 0, scale)
end

local function draw_ball(screen_x, bottom, size)
  local radius = BALL_RADIUS * size
  local scale = size / PIXELS_PER_UNIT
  local center_y = bottom - radius
  local left, top = screen_x - chicken.width * scale / 2, center_y - chicken.height * scale / 2

  fillcircle(screen_x, center_y, radius, BALL_COLOR)
  drawspr(chicken, 0, left, top, math.sin(rolled / BALL_RADIUS) * WOBBLE, direction * scale, scale)
  circle(screen_x, center_y, radius, SHINE_COLOR)
end

local function find_things(camera_x, camera_z)
  local things = {}

  local function add(draw, thing_x, thing_z)
    local right, away = thing_x - camera_x, thing_z - camera_z
    local distance = right * sin + away * cos

    if distance > NEAREST and distance < FARTHEST then
      local size = FOCAL_LENGTH / distance
      local screen_x = SCREEN_WIDTH / 2 + (right * cos - away * sin) * size
      local bottom = HORIZON + CAMERA_HEIGHT * size

      table.insert(things, { draw = draw, x = screen_x, bottom = bottom, size = size })
    end
  end

  local first_x = math.round(camera_x / TREE_DISTANCE) * TREE_DISTANCE
  local first_z = math.round(camera_z / TREE_DISTANCE) * TREE_DISTANCE

  for tree_x = first_x - FARTHEST, first_x + FARTHEST, TREE_DISTANCE do
    for tree_z = first_z - FARTHEST, first_z + FARTHEST, TREE_DISTANCE do
      add(draw_tree, tree_x, tree_z)
    end
  end

  add(draw_ball, x, z)

  return things
end

function _draw()
  local camera_x, camera_z = x - sin * CAMERA_DISTANCE, z - cos * CAMERA_DISTANCE
  local things = find_things(camera_x, camera_z)

  clear(SKY_COLOR)
  fillrect(0, HORIZON, SCREEN_WIDTH, SCREEN_HEIGHT - HORIZON, GRASS_COLOR)
  draw_ground(camera_x, camera_z)

  -- Far things first, so that near ones cover them.
  table.sort(things, function(first, second) return first.size < second.size end)

  for _, thing in things do
    thing.draw(thing.x, thing.bottom, thing.size)
  end
end
