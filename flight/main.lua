-- Shows: many 3D models at once, made of triangles with filltriangle. The floor is made with sprline.
chdir(appdir())

local obj = include("obj")

local WIDTH = 640
local HEIGHT = 360
local HORIZON = 150
local LENS = 300
local CLOSEST = 0.5
local FARTHEST = 60
local VIEW_MIDDLE = FARTHEST / 2

local TILE_SIZE = 16
local MAP_TILES = 64
local MAP_PIXELS = MAP_TILES * TILE_SIZE
local TILES_PER_UNIT = 0.4
local PIXELS_PER_UNIT = TILE_SIZE * TILES_PER_UNIT
local MAP_SIZE = MAP_TILES / TILES_PER_UNIT

local SPEED = 0.3
local FAST_SPEED = 0.6
local TURN_SPEED = 0.03
local CLIMB_SPEED = 0.12
local LOWEST = 1
local HIGHEST = 9
local LARGEST_ROLL = 0.7
local LARGEST_PITCH = 0.4
local SHIP_DISTANCE = 7
local CAMERA_ABOVE_SHIP = 1.5

local THINGS_AT_START = 400
local THINGS_PER_KEY = 200
local TALLEST = 9

local LIGHT = { x = -0.5, y = 0.75, z = 0.45 }
local SKY_COLOR = 27
local SHADOW_COLOR = 16
local TEXT_COLOR = 3
local PANEL_COLOR = 0
local TRANSPARENT = 32

local GRASS = { 0, 0, 0, 0, 0, 1, 1, 2 }
local ROAD = 25
local ROAD_EVERY = 16

local FOG_START = 20
local FOG_STEPS = 16
local FOG_PATTERN = {
  { 0, 8, 2, 10 },
  { 12, 4, 14, 6 },
  { 3, 11, 1, 9 },
  { 15, 7, 13, 5 },
}

local tiles = loadsprites("town.bmp", 16, 16)
local map = { width = MAP_PIXELS, height = MAP_PIXELS, pixels = "" }
local fog = {}
local models = {}
local ship_model
local things = {}
local ship = { x = MAP_SIZE / 2, z = MAP_SIZE / 2, height = 3, angle = 0, roll = 0, pitch = 0 }
local camera_height = 0
local triangle_count = 0
local draw_time = 0

local function is_road(column, row)
  return column % ROAD_EVERY < 2 or row % ROAD_EVERY < 2
end

local function make_map()
  local pixels = buffer.create(MAP_PIXELS * MAP_PIXELS)
  local tile_pixels = buffer.fromstring(tiles.pixels)

  for row = 0, MAP_TILES - 1 do
    for column = 0, MAP_TILES - 1 do
      local tile = is_road(column, row) and ROAD or GRASS[math.random(#GRASS)]
      local tile_start = tile * TILE_SIZE * TILE_SIZE
      local map_start = (row * MAP_PIXELS + column) * TILE_SIZE

      for line_number = 0, TILE_SIZE - 1 do
        local from = tile_start + line_number * TILE_SIZE
        buffer.copy(pixels, map_start + line_number * MAP_PIXELS, tile_pixels, from, TILE_SIZE)
      end
    end
  end

  map.pixels = buffer.tostring(pixels)
end

-- The fog has the color of the sky. Every step covers more pixels than the one before it.
local function make_fog()
  for step = 1, FOG_STEPS - 1 do
    local distance = FOG_START + (FARTHEST - FOG_START) * step / FOG_STEPS
    local top = math.max(0, HORIZON - TALLEST * LENS // distance) // 4 * 4
    local bottom = math.min(HEIGHT, HORIZON + (HIGHEST + CAMERA_ABOVE_SHIP) * LENS // distance)
    local height = bottom - top
    local pixels = buffer.create(WIDTH * height)

    for row = 0, height - 1 do
      for column = 0, WIDTH - 1 do
        local is_fog = FOG_PATTERN[row % 4 + 1][column % 4 + 1] < step
        buffer.writeu8(pixels, row * WIDTH + column, is_fog and SKY_COLOR or TRANSPARENT)
      end
    end

    fog[step] = { distance = distance, top = top, width = WIDTH, height = height, pixels = buffer.tostring(pixels) }
  end
end

-- A triangle that looks at the light is bright, one that looks away is dark. The light never moves, so this is only done once.
local function light_level(a, b, c)
  local x1, y1, z1 = b.x - a.x, b.y - a.y, b.z - a.z
  local x2, y2, z2 = c.x - a.x, c.y - a.y, c.z - a.z
  local x = y1 * z2 - z1 * y2
  local y = z1 * x2 - x1 * z2
  local z = x1 * y2 - y1 * x2
  local length = math.sqrt(x * x + y * y + z * z)
  local light = (x * LIGHT.x + y * LIGHT.y + z * LIGHT.z) / math.max(length, 1e-9)

  return math.round((light + 1) / 2 * obj.LIGHT_LEVELS)
end

local function load_model(path, size, middle)
  local points, triangles = obj.load(path)

  for _, point in points do
    point.x = (point.x - middle.x) * size
    point.y = (point.y - middle.y) * size
    point.z = (point.z - middle.z) * size
  end

  for _, triangle in triangles do
    triangle.color = triangle.material[light_level(triangle.a, triangle.b, triangle.c)]
  end

  return { points = points, triangles = triangles }
end

local function add_things(count)
  for _ = 1, count do
    local x, z = math.random() * MAP_SIZE, math.random() * MAP_SIZE

    if not is_road(x * TILES_PER_UNIT // 1, z * TILES_PER_UNIT // 1) then
      table.insert(things, { x = x, z = z, size = 0.7 + math.random() * 0.6, model = models[math.random(#models)] })
    end
  end
end

-- The map repeats, so this finds the closest copy of something.
local function shortest_way(from, to)
  return (to - from + MAP_SIZE / 2) % MAP_SIZE - MAP_SIZE / 2
end

local function sort_triangles(model)
  for _, triangle in model.triangles do
    triangle.depth = triangle.a.depth + triangle.b.depth + triangle.c.depth
  end

  table.sort(model.triangles, function(first, second) return first.depth > second.depth end)
end

-- All trees stand in the same direction, so every model is turned and sorted once per frame,
-- and not again for every tree.
local function turn_models(forward_x, forward_z)
  for _, model in models do
    for _, point in model.points do
      point.side = point.z * forward_x - point.x * forward_z
      point.up = point.y
      point.depth = point.x * forward_x + point.z * forward_z
    end

    sort_triangles(model)
  end
end

local function turn_ship()
  local cos_roll, sin_roll = math.cos(ship.roll), math.sin(ship.roll)
  local cos_pitch, sin_pitch = math.cos(ship.pitch), math.sin(ship.pitch)

  for _, point in ship_model.points do
    local up = point.y * cos_pitch - point.z * sin_pitch

    point.depth = -point.z * cos_pitch - point.y * sin_pitch
    point.side = point.x * cos_roll + up * sin_roll
    point.up = up * cos_roll - point.x * sin_roll
  end

  sort_triangles(ship_model)
end

local function draw_model(model, side, up, distance, size, only_color)
  for _, point in model.points do
    local depth = distance + point.depth * size
    local scale = LENS / depth

    point.is_visible = depth > CLOSEST
    point.screen_x = WIDTH / 2 + (side + point.side * size) * scale
    point.screen_y = HORIZON - (up + point.up * size) * scale
  end

  for _, triangle in model.triangles do
    local a, b, c = triangle.a, triangle.b, triangle.c

    if a.is_visible and b.is_visible and c.is_visible then
      local ax, ay, bx, by, cx, cy = a.screen_x, a.screen_y, b.screen_x, b.screen_y, c.screen_x, c.screen_y
      local is_front = (bx - ax) * (cy - ay) < (cx - ax) * (by - ay)

      if is_front then
        filltriangle(ax, ay, bx, by, cx, cy, only_color or triangle.color)
        triangle_count += 1
      end
    end
  end
end

local function draw_floor(camera_x, camera_z, forward_x, forward_z)
  local first_row = HORIZON + camera_height * LENS // FARTHEST

  for row = first_row, HEIGHT - 1 do
    local distance = camera_height * LENS / (row - HORIZON + 0.5)
    local step_x = -forward_z * distance / LENS * PIXELS_PER_UNIT
    local step_y = forward_x * distance / LENS * PIXELS_PER_UNIT
    local left_x = (camera_x + forward_x * distance) * PIXELS_PER_UNIT - step_x * WIDTH / 2
    local left_y = (camera_z + forward_z * distance) * PIXELS_PER_UNIT - step_y * WIDTH / 2

    sprline(map, 0, 0, row, WIDTH - 1, row, left_x, left_y, step_x, step_y)
  end
end

local function draw_thing(item)
  draw_model(item.thing.model, item.side, -camera_height, item.distance, item.thing.size)
end

local function draw_fog(item)
  sprite(item.thing, 0, 0, item.thing.top)
end

local function draw_shadow()
  for _, point in ship_model.points do
    point.up, point.real_up = 0, point.up
  end

  draw_model(ship_model, 0, -camera_height, SHIP_DISTANCE, 1, SHADOW_COLOR)

  for _, point in ship_model.points do
    point.up = point.real_up
  end
end

local function draw_ship()
  draw_shadow()
  draw_model(ship_model, 0, ship.height - camera_height, SHIP_DISTANCE, 1)
end

local function draw_things(camera_x, camera_z, forward_x, forward_z)
  local visible = { { distance = SHIP_DISTANCE, draw = draw_ship } }
  local middle_x, middle_z = camera_x + forward_x * VIEW_MIDDLE, camera_z + forward_z * VIEW_MIDDLE

  for _, layer in fog do
    table.insert(visible, { distance = layer.distance, draw = draw_fog, thing = layer })
  end

  for _, thing in things do
    local to_x, to_z = shortest_way(middle_x, thing.x), shortest_way(middle_z, thing.z)
    local distance = to_x * forward_x + to_z * forward_z + VIEW_MIDDLE
    local side = to_z * forward_x - to_x * forward_z

    if distance > 0 and distance < FARTHEST and math.abs(side) < distance * 1.07 + 3 then
      table.insert(visible, { distance = distance, side = side, draw = draw_thing, thing = thing })
    end
  end

  table.sort(visible, function(first, second) return first.distance > second.distance end)

  for _, item in visible do
    item.draw(item)
  end
end

function _init()
  local bottom = { x = 0, y = 0, z = 0 }

  models = {
    load_model("pine.obj", 4.5, bottom),
    load_model("pine.obj", 3.5, bottom),
    load_model("tree.obj", 4, bottom),
    load_model("autumn.obj", 3.5, bottom),
    load_model("rock.obj", 3, bottom),
  }
  ship_model = load_model("craft.obj", 1, { x = 2, y = 0.4, z = 1.5 })

  make_map()
  make_fog()
  add_things(THINGS_AT_START)
end

function _update()
  if keyp("escape") then exit() end
  if keyp("space") then add_things(THINGS_PER_KEY) end

  local turn = (btn(1) and 1 or 0) - (btn(0) and 1 or 0)
  local climb = (btn(2) and 1 or 0) - (btn(3) and 1 or 0)
  local speed = key("x") and FAST_SPEED or SPEED
  local new_height = math.clamp(ship.height + climb * CLIMB_SPEED, LOWEST, HIGHEST)

  if new_height == ship.height then
    climb = 0
  end

  ship.height = new_height
  ship.angle += turn * TURN_SPEED
  ship.roll += (turn * LARGEST_ROLL - ship.roll) * 0.1
  ship.pitch += (climb * LARGEST_PITCH - ship.pitch) * 0.1
  ship.x = (ship.x + math.cos(ship.angle) * speed) % MAP_SIZE
  ship.z = (ship.z + math.sin(ship.angle) * speed) % MAP_SIZE
end

function _draw()
  local start = os.clock()
  local forward_x, forward_z = math.cos(ship.angle), math.sin(ship.angle)
  local camera_x, camera_z = ship.x - forward_x * SHIP_DISTANCE, ship.z - forward_z * SHIP_DISTANCE

  camera_height = ship.height + CAMERA_ABOVE_SHIP
  triangle_count = 0

  clear(SKY_COLOR)
  turn_models(forward_x, forward_z)
  turn_ship()
  draw_floor(camera_x, camera_z, forward_x, forward_z)
  draw_things(camera_x, camera_z, forward_x, forward_z)

  fillrect(0, 0, WIDTH, 24, PANEL_COLOR)
  text("Arrow keys: fly   X: faster   Space: more trees", 8, 8, TEXT_COLOR)
  text(string.format("%d triangles, %.1f ms", triangle_count, draw_time * 1000), 452, 8, TEXT_COLOR)
  draw_time += (os.clock() - start - draw_time) * 0.05
end
