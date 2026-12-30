-- A chicken rolls over an endless field. The demos 2d and mode7 show the same place.
chdir(appdir())

local CAMERA_HEIGHT = 3.2
local CAMERA_DISTANCE = 5
local CAMERA_TILT = 0.3

local TURN_SPEED = 0.035
local ACCELERATION = 0.004
local FRICTION = 0.97
local GRASS_REPEATS_AFTER = 4
local TREE_DISTANCE = 4
local TREE_SCALE = 1.5
local VISIBLE_TREES = 6
local BALL_RADIUS = 0.75
local PIXELS_PER_UNIT = 16
local WOBBLE = 0.4

local SKY_COLOR = 27
local BALL_COLOR = 23
local SHINE_COLOR = 3

local grass = loadmesh("grass.obj")
local tree = loadmesh("pine.obj")
local chicken = loadspr("chicken.png")

local x, z = TREE_DISTANCE / 2, TREE_DISTANCE / 2
local angle = 0
local speed = 0
local rolled = 0
local direction = 1

function _update()
  if keyp("escape") then exit() end
  if btn(0) then angle -= TURN_SPEED end
  if btn(1) then angle += TURN_SPEED end
  if btn(2) then speed += ACCELERATION end
  if btn(3) then speed -= ACCELERATION end

  speed *= FRICTION
  x += math.sin(angle) * speed
  z += math.cos(angle) * speed
  rolled += speed

  if btn(0) then direction = -1 end
  if btn(1) then direction = 1 end
end

local function snap(position, step)
  return math.round(position / step) * step
end

-- The ball looks the same from everywhere, so it is drawn in 2D. With a depth, the trees can cover it.
local function draw_ball()
  local center_x, center_y, size, distance = project3d(x, BALL_RADIUS, z)
  local radius = BALL_RADIUS * size
  local scale = size / PIXELS_PER_UNIT
  local left, top = center_x - chicken.width * scale / 2, center_y - chicken.height * scale / 2

  depth(distance)
  fillcircle(center_x, center_y, radius, BALL_COLOR)
  drawspr(chicken, 0, left, top, math.sin(rolled / BALL_RADIUS) * WOBBLE, direction * scale, scale)
  circle(center_x, center_y, radius, SHINE_COLOR)
  depth()
end

function _draw()
  local camera_x = x - math.sin(angle) * CAMERA_DISTANCE
  local camera_z = z - math.cos(angle) * CAMERA_DISTANCE

  clear(SKY_COLOR)
  camera3d(camera_x, CAMERA_HEIGHT, camera_z, CAMERA_TILT, angle)
  draw_ball()

  for column = -VISIBLE_TREES, VISIBLE_TREES do
    for row = -VISIBLE_TREES, VISIBLE_TREES do
      local tree_x = snap(x, TREE_DISTANCE) + column * TREE_DISTANCE
      local tree_z = snap(z, TREE_DISTANCE) + row * TREE_DISTANCE

      drawmesh(tree, tree_x, 0, tree_z, 0, 0, 0, TREE_SCALE)
    end
  end

  -- The ground moves with the ball in steps of its pattern, so it never ends.
  -- It comes last, because it is behind everything else.
  drawmesh(grass, snap(x, GRASS_REPEATS_AFTER), 0, snap(z, GRASS_REPEATS_AFTER))
end
