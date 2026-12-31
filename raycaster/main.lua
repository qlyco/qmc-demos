--!optimize 2
-- A castle between hills. Every column of the screen follows one ray over the map.
-- Rays: https://lodev.org/cgtutor/raycasting.html
-- Walls with different heights: https://www.permadi.com/1996/05/ray-casting-tutorial-14/
-- Looking up and down: https://lodev.org/cgtutor/raycasting4.html
-- Hills: https://github.com/s-macke/VoxelSpace
local WIDTH, HEIGHT = 320, 240
local COLUMN_WIDTH = 4
local FIELD_OF_VIEW = 0.66
local FARTHEST = 30
local STEP_GROWTH, SMALLEST_STEP = 0.045, 0.1

-- For each second.
local WALK_SPEED = 3.6
local TURN_SPEED = 2.1
local LOOK_SPEED = 240
local EASE_SPEED = 13
local LONGEST_UPDATE = 0.1

local HIGHEST_LOOK, LOWEST_LOOK = 220, 20
local EYE_HEIGHT = 0.6
local STEP_HEIGHT = 0.35
local PLAYER_RADIUS = 0.2

local WORLD_SIZE = 48
local POINTS_PER_CELL = 8
local MAP_SIZE = WORLD_SIZE * POINTS_PER_CELL
local FADE_SIZE = 8
local WATER_HEIGHT = -0.8
local BEACH_HEIGHT = -0.65
local MOUNTAIN_HEIGHT = 1.2

local CASTLE_X, CASTLE_Y = 20, 20
local CASTLE_HILLINESS = 0.4
local GATE = "G"
local GATE_BOTTOM, GATE_TOP = 0.9, 1.5
-- 1 to 4 are stairs, W is a wall, T is a tower and K is the keep.
local HEIGHTS = { ["1"] = 0.3, ["2"] = 0.6, ["3"] = 0.9, ["4"] = 1.2, W = 1.5, T = 2.6, K = 3.4 }
local CASTLE = {
  "TWWWWWT",
  "W1234WW",
  "W.....W",
  "W.KK..W",
  "W.KK..W",
  "W.....W",
  "TWWGWWW",
}

local SKY_COLOR = 27
local WATER_COLOR = 25
local SAND_COLOR = 14
local GRASS_COLOR = 16
local ROCK_COLOR = 0
local STAIR_COLOR = 3
local ROOF_COLOR = 5
local CEILING_COLOR = 0
local FRONT_COLOR, SIDE_COLOR = 1, 2

local castle = {}
local heights, colors = {}, {}
local x, y, angle = 25.5, 31.5, -1.9
local feet, eye = 0, EYE_HEIGHT
local horizon = HEIGHT / 2
local last_time = 0

local function read_castle(cell_x, cell_y)
  local row = castle[cell_y % WORLD_SIZE - CASTLE_Y + 1]

  return row and row[cell_x % WORLD_SIZE - CASTLE_X + 1]
end

local function find_point(ground_x, ground_y)
  local point_x = math.floor(ground_x * POINTS_PER_CELL) % MAP_SIZE
  local point_y = math.floor(ground_y * POINTS_PER_CELL) % MAP_SIZE

  return point_y * MAP_SIZE + point_x
end

local function create_hill(ground_x, ground_y)
  return math.noise(ground_x / 7, ground_y / 7) * 4 + math.noise(ground_x / 2, ground_y / 2, 5) * 0.6
end

-- The end of the world fades into its start, so that it repeats without an edge.
local function create_seamless_hill(ground_x, ground_y)
  local fade_x = math.max(0, ground_x - WORLD_SIZE + FADE_SIZE) / FADE_SIZE
  local fade_y = math.max(0, ground_y - WORLD_SIZE + FADE_SIZE) / FADE_SIZE

  if fade_x == 0 and fade_y == 0 then return create_hill(ground_x, ground_y) end

  local before_x, before_y = ground_x - WORLD_SIZE, ground_y - WORLD_SIZE

  return math.lerp(
    math.lerp(create_hill(ground_x, ground_y), create_hill(before_x, ground_y), fade_x),
    math.lerp(create_hill(ground_x, before_y), create_hill(before_x, before_y), fade_x),
    fade_y
  )
end

local function create_height(ground_x, ground_y)
  local center_x, center_y = CASTLE_X + #CASTLE[1] / 2, CASTLE_Y + #CASTLE / 2
  local distance = math.sqrt((ground_x - center_x) ^ 2 + (ground_y - center_y) ^ 2)
  local hilliness = math.clamp((distance - 5) / 8, CASTLE_HILLINESS, 1)

  return math.max(create_seamless_hill(ground_x, ground_y) * hilliness, WATER_HEIGHT)
end

local function create_color(height, slope)
  local shade = math.clamp(math.floor(1.5 + slope + math.random()), 0, 3)

  if height == WATER_HEIGHT then return WATER_COLOR end
  if height < BEACH_HEIGHT then return SAND_COLOR end
  if height < MOUNTAIN_HEIGHT then return GRASS_COLOR + shade end

  return ROCK_COLOR + shade
end

function _init()
  for i, row in CASTLE do
    castle[i] = string.split(row, "")
  end

  for ground_x = 0, WORLD_SIZE - 1 / POINTS_PER_CELL, 1 / POINTS_PER_CELL do
    for ground_y = 0, WORLD_SIZE - 1 / POINTS_PER_CELL, 1 / POINTS_PER_CELL do
      local height = create_height(ground_x, ground_y)
      local slope = (height - create_height(ground_x - 0.2, ground_y)) * 8
      local point = find_point(ground_x, ground_y)

      heights[point], colors[point] = height, create_color(height, slope)
    end
  end
end

local function find_ground(ground_x, ground_y)
  local cell = read_castle(math.floor(ground_x), math.floor(ground_y))

  if cell == GATE and feet + STEP_HEIGHT > GATE_TOP then return GATE_TOP end

  return HEIGHTS[cell] or heights[find_point(ground_x, ground_y)]
end

-- The player falls only when no corner is on the edge anymore.
local function find_highest_ground(new_x, new_y)
  local left, right = new_x - PLAYER_RADIUS, new_x + PLAYER_RADIUS
  local top, bottom = new_y - PLAYER_RADIUS, new_y + PLAYER_RADIUS

  return math.max(
    find_ground(left, top), find_ground(right, top),
    find_ground(left, bottom), find_ground(right, bottom)
  )
end

local function can_stand(new_x, new_y)
  return find_highest_ground(new_x, new_y) <= feet + STEP_HEIGHT
end

local function walk(distance)
  local new_x, new_y = x + math.cos(angle) * distance, y + math.sin(angle) * distance

  if can_stand(new_x, y) then x = new_x end
  if can_stand(x, new_y) then y = new_y end
end

function _update()
  if keyp("escape") then exit() end

  -- The same speed on slow computers and phones.
  local now = time()
  local seconds = math.min(now - last_time, LONGEST_UPDATE)

  last_time = now

  if btn(0) then angle -= TURN_SPEED * seconds end
  if btn(1) then angle += TURN_SPEED * seconds end
  if btn(2) then walk(WALK_SPEED * seconds) end
  if btn(3) then walk(-WALK_SPEED * seconds) end
  if btn(4) then horizon = math.min(horizon + LOOK_SPEED * seconds, HIGHEST_LOOK) end
  if btn(5) then horizon = math.max(horizon - LOOK_SPEED * seconds, LOWEST_LOOK) end

  feet = find_highest_ground(x, y)
  eye += (feet + EYE_HEIGHT - eye) * (1 - math.exp(-EASE_SPEED * seconds))
end

local function project(height, distance)
  return math.clamp(math.floor(horizon - (height - eye) * HEIGHT / distance), 0, HEIGHT)
end

-- Near things come first. Everything below the bottom is already drawn.
local function draw_up_to(screen_x, top, bottom, color)
  if top >= bottom then return bottom end

  fillrect(screen_x, top, COLUMN_WIDTH, bottom - top, color)

  return top
end

-- Neighbors with the same color are drawn together.
local function draw_ground(screen_x, ray_x, ray_y, distance, far, bottom)
  local start_x, start_y = x, y
  local eye_height, middle = eye, horizon
  local top, color = bottom, nil

  while distance < far do
    local point_x = (start_x + ray_x * distance) * POINTS_PER_CELL // 1 % MAP_SIZE
    local point_y = (start_y + ray_y * distance) * POINTS_PER_CELL // 1 % MAP_SIZE
    local point = point_y * MAP_SIZE + point_x
    local new_top = middle - (heights[point] - eye_height) * HEIGHT / distance

    if new_top < top then
      local new_color = colors[point]

      if new_color ~= color then
        bottom = draw_up_to(screen_x, top, bottom, color)
        color = new_color
      end

      top = math.max(new_top // 1, 0)
    end

    distance += math.max(distance * STEP_GROWTH, SMALLEST_STEP)
  end

  return distance, draw_up_to(screen_x, top, bottom, color)
end

local function draw_column(screen_x, ray_x, ray_y)
  local cell_x, cell_y = math.floor(x), math.floor(y)
  local step_x, step_y = math.sign(ray_x), math.sign(ray_y)
  local delta_x, delta_y = math.abs(1 / ray_x), math.abs(1 / ray_y)
  local next_x = (ray_x < 0 and x - cell_x or cell_x + 1 - x) * delta_x
  local next_y = (ray_y < 0 and y - cell_y or cell_y + 1 - y) * delta_y
  local near, wall_color = 0.01, SIDE_COLOR
  local ground_distance = 0.1
  local bottom = HEIGHT
  local hanging = {}

  local function hang(top, low, color)
    if top < math.min(low, bottom) then
      table.insert(hanging, { top = top, height = math.min(low, bottom) - top, color = color })
    end
  end

  while bottom > 0 and near < FARTHEST do
    local cell = read_castle(cell_x, cell_y)
    local height = HEIGHTS[cell]
    local far = math.min(next_x, next_y)

    if height or cell == GATE then
      ground_distance, bottom = draw_ground(screen_x, ray_x, ray_y, ground_distance, near, bottom)
    end

    if cell == GATE then
      hang(project(GATE_TOP, near), project(GATE_BOTTOM, near), wall_color)
      hang(project(GATE_BOTTOM, near), project(GATE_BOTTOM, far), CEILING_COLOR)
      hang(project(GATE_TOP, far), project(GATE_TOP, near), ROOF_COLOR)
    end

    if height then
      bottom = draw_up_to(screen_x, project(height, near), bottom, wall_color)

      if height < eye then
        local top_color = height < HEIGHTS.W and STAIR_COLOR or ROOF_COLOR

        bottom = draw_up_to(screen_x, project(height, far), bottom, top_color)
      end

      ground_distance = far
    end

    near = far

    if next_x < next_y then
      next_x += delta_x
      cell_x += step_x
      wall_color = SIDE_COLOR
    else
      next_y += delta_y
      cell_y += step_y
      wall_color = FRONT_COLOR
    end
  end

  draw_ground(screen_x, ray_x, ray_y, ground_distance, near, bottom)

  -- What hangs over a hole comes last, the far parts first.
  for i = #hanging, 1, -1 do
    fillrect(screen_x, hanging[i].top, COLUMN_WIDTH, hanging[i].height, hanging[i].color)
  end
end

function _draw()
  local forward_x, forward_y = math.cos(angle), math.sin(angle)

  clear(SKY_COLOR)

  for screen_x = 0, WIDTH - 1, COLUMN_WIDTH do
    local side = (screen_x / WIDTH * 2 - 1) * FIELD_OF_VIEW

    draw_column(screen_x, forward_x - forward_y * side, forward_y + forward_x * side)
  end
end
