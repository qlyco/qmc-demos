-- A chicken rolls over an endless field. The demos mode7 and 3d show the same place.
chdir(appdir())

local SCREEN_WIDTH, SCREEN_HEIGHT = 320, 240
local ACCELERATION = 0.08
local FRICTION = 0.97
local TREE_DISTANCE = 64
local BALL_RADIUS = 12
local WOBBLE = 0.4

local BALL_COLOR = 23
local SHINE_COLOR = 3

local grass = loadspr("grass.bmp")
local tree = loadspr("tree.bmp")
local chicken = loadspr("chicken.bmp")

local x, y = TREE_DISTANCE / 2, TREE_DISTANCE / 2
local speed_x, speed_y = 0, 0
local rolled = 0
local direction = 1

function _update()
  if keyp("escape") then exit() end
  if btn(0) then speed_x -= ACCELERATION end
  if btn(1) then speed_x += ACCELERATION end
  if btn(2) then speed_y -= ACCELERATION end
  if btn(3) then speed_y += ACCELERATION end

  speed_x *= FRICTION
  speed_y *= FRICTION
  x += speed_x
  y += speed_y
  rolled += math.sqrt(speed_x ^ 2 + speed_y ^ 2)

  if btn(0) then direction = -1 end
  if btn(1) then direction = 1 end
end

-- x and y are where the tree touches the ground.
local function draw_trees(top, bottom)
  local left = x - SCREEN_WIDTH / 2 - tree.width
  local right = x + SCREEN_WIDTH / 2 + tree.width

  for tree_y = math.ceil(top / TREE_DISTANCE) * TREE_DISTANCE, bottom, TREE_DISTANCE do
    for tree_x = math.ceil(left / TREE_DISTANCE) * TREE_DISTANCE, right, TREE_DISTANCE do
      drawspr(tree, 0, tree_x - tree.width / 2, tree_y - tree.height)
    end
  end
end

local function draw_ball(center_x, center_y)
  local angle = math.sin(rolled / BALL_RADIUS) * WOBBLE

  fillcircle(center_x, center_y, BALL_RADIUS, BALL_COLOR)
  drawspr(chicken, 0, center_x - chicken.width / 2, center_y - chicken.height / 2, angle, direction, 1)
  circle(center_x, center_y, BALL_RADIUS, SHINE_COLOR)
end

function _draw()
  local ground_y = math.floor(y)

  camera2d(x - SCREEN_WIDTH / 2, y - SCREEN_HEIGHT / 2)
  drawspr(grass, 0, 0, 0, 0, 1, 1, 0, 0, true)

  -- What is lower on the screen covers what is behind it.
  draw_trees(y - SCREEN_HEIGHT / 2, ground_y)
  draw_ball(x, y - BALL_RADIUS)
  draw_trees(ground_y + 1, y + SCREEN_HEIGHT / 2 + tree.height)
end
