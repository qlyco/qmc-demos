-- Shows: sprline and sprtransform. The same maze as raycast_dungeon, with a floor, a ceiling and a map that turns.
-- The walls and monsters are sprites from dungeon.bmp, change them with: paint dungeon.bmp
chdir(appdir())

local WIDTH = 640
local HEIGHT = 360
local HORIZON = HEIGHT / 2
local TEXTURE_SIZE = 16
local SHADES_PER_COLOR = 4
local DARKEST = 3
local CELLS_PER_SHADE = 5

local VIEW_WIDTH = 0.8
local WALK_SPEED = 0.05
local TURN_SPEED = 0.035
local BODY_SIZE = 0.2

local FLOOR_SPRITES = { 48, 48, 48, 49, 51, 42 }
local CEILING_SPRITE = 14
local TEXT_COLOR = 3

local MAP_LEFT = 536
local MAP_TOP = 8
local MAP_VIEW = 96
local MAP_ZOOM = 0.75
local BORDER_COLOR = 2
local PLAYER_COLOR = 3

local MAP = {
  "####B######B####",
  "#......#.......#",
  "D......#.......D",
  "#..==..F..==...#",
  "B..==.....==...B",
  "#......#.......#",
  "####.#B#D#.##F##",
  "#......=.......#",
  "#......=...#...#",
  "B..F...........B",
  "#......=...#...#",
  "#......=.......#",
  "###F######D#####",
}
local MAP_WIDTH = #MAP[1] * TEXTURE_SIZE
local MAP_HEIGHT = #MAP * TEXTURE_SIZE

local WALL_SPRITES = { ["#"] = 40, ["="] = 28, ["B"] = 29, ["D"] = 45, ["F"] = 20 }
local TRANSPARENT = 32

local MONSTERS = {
  { x = 5, y = 10, sprite = 108 },
  { x = 13, y = 9, sprite = 109 },
  { x = 14, y = 3, sprite = 110 },
  { x = 3, y = 3, sprite = 121 },
  { x = 9, y = 6, sprite = 122 },
}
local MONSTER_SIZE = 0.6
local MONSTER_STEPS_PER_CELL = 64
local HOP_SPEED = 8
local HOP_HEIGHT = 0.06
local CLOSEST_MONSTER = 0.3
local DIRECTIONS = { { x = 1, y = 0 }, { x = 0, y = 1 }, { x = -1, y = 0 }, { x = 0, y = -1 } }

local sheets = {}
local floors = {}
local ceilings = {}
local overview
local monsters = {}
local wall_distances = {}
local x, y = 2.5, 11.5
local angle = -0.6

-- Each group of 4 colors goes from dark to light, so a darker shade is a lower number.
local function darken(number, darkness)
  return number - math.min(number % SHADES_PER_COLOR, darkness)
end

local function make_shades(sprites)
  local shades = {}

  for darkness = 0, DARKEST do
    local pixels = buffer.fromstring(sprites.pixels)

    for i = 0, buffer.len(pixels) - 1 do
      local number = buffer.readu8(pixels, i)

      if number < TRANSPARENT then
        buffer.writeu8(pixels, i, darken(number, darkness))
      end
    end

    shades[darkness] = { width = sprites.width, height = sprites.height, pixels = buffer.tostring(pixels) }
  end

  return shades
end

-- Puts one tile for each cell of the level into one big sprite.
local function make_big_sprite(sheet, choose_tile)
  local pixels = buffer.create(MAP_WIDTH * MAP_HEIGHT)
  local tiles = buffer.fromstring(sheet.pixels)

  for row = 0, #MAP - 1 do
    for column = 0, #MAP[1] - 1 do
      local tile = choose_tile(MAP[row + 1]:sub(column + 1, column + 1)) * TEXTURE_SIZE * TEXTURE_SIZE

      for line = 0, TEXTURE_SIZE - 1 do
        local position = (row * TEXTURE_SIZE + line) * MAP_WIDTH + column * TEXTURE_SIZE
        buffer.copy(pixels, position, tiles, tile + line * TEXTURE_SIZE, TEXTURE_SIZE)
      end
    end
  end

  return { width = MAP_WIDTH, height = MAP_HEIGHT, pixels = buffer.tostring(pixels) }
end

local function load_level()
  local sheet = loadsprites("dungeon.bmp", 16, 16)

  sheets = make_shades(sheet)
  floors = make_shades(make_big_sprite(sheet, function() return FLOOR_SPRITES[math.random(#FLOOR_SPRITES)] end))
  ceilings = make_shades(make_big_sprite(sheet, function() return CEILING_SPRITE end))
  overview = make_big_sprite(sheet, function(letter) return WALL_SPRITES[letter] or FLOOR_SPRITES[1] end)

  for _, monster in MONSTERS do
    table.insert(monsters, {
      x = monster.x + 0.5,
      y = monster.y + 0.5,
      sprite = monster.sprite,
      direction = DIRECTIONS[1],
      steps_left = 0,
    })
  end
end

local function wall_at(map_x, map_y)
  return WALL_SPRITES[MAP[map_y]:sub(map_x, map_x)]
end

-- Goes from one map line to the next until there is a wall.
-- https://lodev.org/cgtutor/raycasting.html
local function find_wall(ray_x, ray_y)
  local map_x, map_y = x // 1, y // 1
  local step_x = ray_x < 0 and -1 or 1
  local step_y = ray_y < 0 and -1 or 1
  local cell_x = math.abs(1 / ray_x)
  local cell_y = math.abs(1 / ray_y)
  local next_x = (ray_x < 0 and x - map_x or map_x + 1 - x) * cell_x
  local next_y = (ray_y < 0 and y - map_y or map_y + 1 - y) * cell_y

  while true do
    local is_side = next_x < next_y
    local distance

    if is_side then
      distance = next_x
      next_x += cell_x
      map_x += step_x
    else
      distance = next_y
      next_y += cell_y
      map_y += step_y
    end

    local wall = wall_at(map_x, map_y)

    if wall then
      local place = is_side and y + ray_y * distance or x + ray_x * distance
      return wall, distance, place % 1, is_side
    end
  end
end

local function get_shade(shades, distance, extra_darkness)
  return shades[math.min(DARKEST, distance // CELLS_PER_SHADE + extra_darkness)]
end

-- Every row of the floor has its own distance. The ceiling is the same, but upside down.
-- https://lodev.org/cgtutor/raycasting2.html
local function draw_floor_and_ceiling(forward_x, forward_y)
  for row = 0, HORIZON - 1 do
    local distance = HORIZON / (row + 0.5)
    local step = distance * VIEW_WIDTH * 2 / WIDTH * TEXTURE_SIZE
    local step_x, step_y = -forward_y * step, forward_x * step
    local left_x = (x - 1 + forward_x * distance) * TEXTURE_SIZE - step_x * WIDTH / 2
    local left_y = (y - 1 + forward_y * distance) * TEXTURE_SIZE - step_y * WIDTH / 2
    local floor_row = HORIZON + row
    local ceiling_row = HORIZON - 1 - row

    sprline(get_shade(floors, distance, 1), 0, 0, floor_row, WIDTH - 1, floor_row, left_x, left_y, step_x, step_y)
    sprline(get_shade(ceilings, distance, 2), 0, 0, ceiling_row, WIDTH - 1, ceiling_row, left_x, left_y, step_x, step_y)
  end
end

local function draw_column(column, sheet, number, texture_column, top, height)
  local first = math.max(0, math.round(top))
  local last = math.min(HEIGHT, math.round(top + height)) - 1
  local step = TEXTURE_SIZE / height

  if first <= last then
    sprline(sheet, number, column, first, column, last, texture_column, (first + 0.5 - top) * step, 0, step)
  end
end

local function draw_walls(forward_x, forward_y)
  for column = 0, WIDTH - 1 do
    local side = (column / WIDTH * 2 - 1) * VIEW_WIDTH
    local wall, distance, place, is_side = find_wall(forward_x - forward_y * side, forward_y + forward_x * side)
    local height = HEIGHT / distance
    local sheet = get_shade(sheets, distance, is_side and 1 or 0)

    draw_column(column, sheet, wall, place * TEXTURE_SIZE, (HEIGHT - height) / 2, height)
    wall_distances[column] = distance
  end
end

local function draw_monster(monster)
  local distance = monster.distance
  local size = HEIGHT / distance * MONSTER_SIZE
  local hop = math.abs(math.sin(time() * HOP_SPEED)) * HOP_HEIGHT * size
  local top = (HEIGHT + HEIGHT / distance) / 2 - size - hop
  local center = (monster.side / distance / VIEW_WIDTH + 1) / 2 * WIDTH
  local left = (center - size / 2) // 1
  local sheet = get_shade(sheets, distance, 0)

  for column = math.max(0, left), math.min(WIDTH, left + size) - 1 do
    if distance < wall_distances[column] then
      draw_column(column, sheet, monster.sprite, (column - left) / size * TEXTURE_SIZE, top, size)
    end
  end
end

local function draw_monsters(forward_x, forward_y)
  for _, monster in monsters do
    local to_x, to_y = monster.x - x, monster.y - y
    monster.distance = to_x * forward_x + to_y * forward_y
    monster.side = to_y * forward_x - to_x * forward_y
  end

  -- The far ones first, so that the near ones cover them.
  table.sort(monsters, function(a, b) return a.distance > b.distance end)

  for _, monster in monsters do
    if monster.distance > CLOSEST_MONSTER then
      draw_monster(monster)
    end
  end
end

-- The map turns so that you always look up.
local function draw_map()
  local middle_x, middle_y = MAP_LEFT + MAP_VIEW / 2, MAP_TOP + MAP_VIEW / 2
  local a, b = -math.sin(angle) * MAP_ZOOM, math.cos(angle) * MAP_ZOOM
  local c, d = -b, a
  local to_x = MAP_WIDTH / 2 - (x - 1) * TEXTURE_SIZE
  local to_y = MAP_HEIGHT / 2 - (y - 1) * TEXTURE_SIZE

  clip(MAP_LEFT, MAP_TOP, MAP_VIEW, MAP_VIEW)
  fillrect(MAP_LEFT, MAP_TOP, MAP_VIEW, MAP_VIEW, 0)
  sprtransform(overview, 0, middle_x + a * to_x + b * to_y, middle_y + c * to_x + d * to_y, a, b, c, d)
  filltriangle(middle_x, middle_y - 6, middle_x - 4, middle_y + 4, middle_x + 4, middle_y + 4, PLAYER_COLOR)
  rect(MAP_LEFT, MAP_TOP, MAP_VIEW, MAP_VIEW, BORDER_COLOR)
  clip()
end

local function choose_direction(monster)
  local choices = {}

  for _, direction in DIRECTIONS do
    local is_open = not wall_at(monster.x // 1 + direction.x, monster.y // 1 + direction.y)
    local is_back = direction.x == -monster.direction.x and direction.y == -monster.direction.y

    if is_open and not is_back then
      table.insert(choices, direction)
    end
  end

  monster.direction = choices[math.random(math.max(1, #choices))] or { x = -monster.direction.x, y = -monster.direction.y }
  monster.steps_left = MONSTER_STEPS_PER_CELL
end

local function move_monster(monster)
  local is_near_player = math.max(math.abs(monster.x - x), math.abs(monster.y - y)) < 1

  if is_near_player then
    return
  end

  if monster.steps_left == 0 then
    choose_direction(monster)
  end

  monster.x += monster.direction.x / MONSTER_STEPS_PER_CELL
  monster.y += monster.direction.y / MONSTER_STEPS_PER_CELL
  monster.steps_left -= 1
end

local function walk(distance)
  local new_x = x + math.cos(angle) * distance
  local new_y = y + math.sin(angle) * distance
  local body_x = new_x + math.sign(new_x - x) * BODY_SIZE
  local body_y = new_y + math.sign(new_y - y) * BODY_SIZE

  if not wall_at(body_x // 1, y // 1) then x = new_x end
  if not wall_at(x // 1, body_y // 1) then y = new_y end
end

function _init()
  load_level()
end

function _update()
  if keyp("escape") then exit() end
  if btn(0) then angle -= TURN_SPEED end
  if btn(1) then angle += TURN_SPEED end
  if btn(2) then walk(WALK_SPEED) end
  if btn(3) then walk(-WALK_SPEED) end

  for _, monster in monsters do
    move_monster(monster)
  end
end

function _draw()
  local forward_x, forward_y = math.cos(angle), math.sin(angle)

  draw_floor_and_ceiling(forward_x, forward_y)
  draw_walls(forward_x, forward_y)
  draw_monsters(forward_x, forward_y)

  draw_map()
  text("Arrow keys: walk and turn", 8, 8, TEXT_COLOR)
end
