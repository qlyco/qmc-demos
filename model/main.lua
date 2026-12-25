-- Shows: real 3D. Loads an OBJ file and draws its triangles with filltriangle.
-- Try: model /usr/bin/model/car.obj
local obj = include("obj")

local WIDTH = 640
local HEIGHT = 360
local ZOOM = 420

local LIGHT = { x = -0.4, y = 0.7, z = -0.6 }
local BACKGROUND_COLOR = 24
local TEXT_COLOR = 3

local CLOSEST = 1.6
local FARTHEST = 8
local TURN_SPEED = 0.01
local WHEEL_SPEED = 0.2

local path = args[1] or appdir() .. "/craft.obj"

local points, triangles = obj.load(path)
local turn_x, turn_y = -0.5, 0.6
local distance = 2.6
local is_turning_itself = true
local is_dragging = false
local mouse_x, mouse_y = 0, 0

-- Moves the model to the middle and makes it fit on the screen.
local function center_model()
  for _, axis in { "x", "y", "z" } do
    local low, high = math.huge, -math.huge

    for _, point in points do
      low, high = math.min(low, point[axis]), math.max(high, point[axis])
    end

    for _, point in points do
      point[axis] -= (low + high) / 2
    end
  end

  local radius = 0

  for _, point in points do
    radius = math.max(radius, math.sqrt(point.x ^ 2 + point.y ^ 2 + point.z ^ 2))
  end

  for _, point in points do
    point.x /= radius
    point.y /= radius
    point.z /= radius
  end
end

-- https://en.wikipedia.org/wiki/Rotation_matrix
local function turn_points()
  local cos_x, sin_x = math.cos(turn_x), math.sin(turn_x)
  local cos_y, sin_y = math.cos(turn_y), math.sin(turn_y)

  for _, point in points do
    local x = point.x * cos_y + point.z * sin_y
    local depth = point.z * cos_y - point.x * sin_y

    point.turned_x = x
    point.turned_y = point.y * cos_x + depth * sin_x
    point.turned_z = point.y * sin_x - depth * cos_x

    -- Things look smaller the farther away they are.
    local scale = ZOOM / (point.turned_z + distance)
    point.screen_x = WIDTH / 2 + point.turned_x * scale
    point.screen_y = HEIGHT / 2 - point.turned_y * scale
  end
end

local function light_level(a, b, c)
  local x1, y1, z1 = b.turned_x - a.turned_x, b.turned_y - a.turned_y, b.turned_z - a.turned_z
  local x2, y2, z2 = c.turned_x - a.turned_x, c.turned_y - a.turned_y, c.turned_z - a.turned_z

  -- This arrow points straight away from the triangle. The light is strongest when it points to the light.
  local x = z1 * y2 - y1 * z2
  local y = x1 * z2 - z1 * x2
  local z = y1 * x2 - x1 * y2
  local length = math.sqrt(x * x + y * y + z * z)
  local light = (x * LIGHT.x + y * LIGHT.y + z * LIGHT.z) / math.max(length, 1e-9)

  return math.round(math.clamp(light, 0, 1) * obj.LIGHT_LEVELS)
end

local function draw_triangle(triangle)
  local a, b, c = triangle.a, triangle.b, triangle.c
  local x1, y1 = b.screen_x - a.screen_x, b.screen_y - a.screen_y
  local x2, y2 = c.screen_x - a.screen_x, c.screen_y - a.screen_y
  local is_front = x1 * y2 < x2 * y1

  -- The back of a triangle is inside of the model.
  if is_front then
    local color_number = triangle.material[light_level(a, b, c)]
    filltriangle(a.screen_x, a.screen_y, b.screen_x, b.screen_y, c.screen_x, c.screen_y, color_number)
  end
end

local function draw_model()
  for _, triangle in triangles do
    triangle.depth = triangle.a.turned_z + triangle.b.turned_z + triangle.c.turned_z
  end

  -- The far ones first, so that the near ones cover them.
  table.sort(triangles, function(first, second) return first.depth > second.depth end)

  for _, triangle in triangles do
    draw_triangle(triangle)
  end
end

if #triangles == 0 then
  print(path .. ": no model found")
  exit(1)
end

center_model()

function _update()
  if keyp("escape") then exit() end

  local x, y, buttons, wheel = mouse()

  if is_dragging then
    turn_y += (x - mouse_x) * TURN_SPEED
    turn_x = math.clamp(turn_x - (y - mouse_y) * TURN_SPEED, -math.pi / 2, math.pi / 2)
    is_turning_itself = false
  elseif is_turning_itself then
    turn_y += TURN_SPEED
  end

  distance = math.clamp(distance - wheel * WHEEL_SPEED, CLOSEST, FARTHEST)
  is_dragging = buttons > 0
  mouse_x, mouse_y = x, y
end

function _draw()
  clear(BACKGROUND_COLOR)
  turn_points()
  draw_model()
  text(path .. "  " .. #triangles .. " triangles", 8, 8, TEXT_COLOR)
  text("Drag: turn   Wheel: zoom", 8, 340, TEXT_COLOR)
end
