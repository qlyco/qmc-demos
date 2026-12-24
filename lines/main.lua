-- Shows: line, _update and _draw.
local WIDTH = 640
local HEIGHT = 360
local CORNERS = 4
local TRAIL_LENGTH = 12
local TRAIL_STEP = 3
local MIN_SPEED = 1
local MAX_SPEED = 4
-- The first color of each group, from dark to light.
local SHAPE_COLORS = { 20, 28 }
local SHADES = 4

local shapes = {}

local function random_speed()
  local speed = MIN_SPEED + math.random() * (MAX_SPEED - MIN_SPEED)
  return math.random() < 0.5 and speed or -speed
end

for i, color_number in SHAPE_COLORS do
  local shape = { color = color_number, corners = {}, trail = {}, frame = 0 }

  for corner = 1, CORNERS do
    shape.corners[corner] = {
      x = math.random(0, WIDTH),
      y = math.random(0, HEIGHT),
      speed_x = random_speed(),
      speed_y = random_speed(),
    }
  end

  shapes[i] = shape
end

local function move(corner)
  corner.x += corner.speed_x
  corner.y += corner.speed_y

  if corner.x < 0 or corner.x > WIDTH then
    corner.speed_x = -corner.speed_x
  end

  if corner.y < 0 or corner.y > HEIGHT then
    corner.speed_y = -corner.speed_y
  end
end

local function remember(shape)
  local points = {}

  for i, corner in shape.corners do
    points[i] = { x = corner.x, y = corner.y }
  end

  table.insert(shape.trail, points)

  if #shape.trail > TRAIL_LENGTH then
    table.remove(shape.trail, 1)
  end
end

function _update()
  if keyp("escape") then exit() end

  for _, shape in shapes do
    for _, corner in shape.corners do
      move(corner)
    end

    shape.frame += 1

    if shape.frame % TRAIL_STEP == 0 then
      remember(shape)
    end
  end
end

function _draw()
  clear(0)

  for _, shape in shapes do
    for age, points in shape.trail do
      -- The newest lines use the lightest color.
      local shade = math.floor((age - 1) / TRAIL_LENGTH * SHADES)

      for i, point in points do
        local next_point = points[i % CORNERS + 1]
        line(point.x, point.y, next_point.x, next_point.y, shape.color + shade)
      end
    end
  end
end
