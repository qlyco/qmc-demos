-- Shows: writing every pixel yourself. The whole picture is made in a buffer and drawn as one big sprite.
-- The walls and monsters are sprites from dungeon.qspr, change them with: paint dungeon.qspr
local WIDTH = 640
local HEIGHT = 360
local COLUMN_WIDTH = 2
local SAME_COLOR_TWICE = 257
local TEXTURE_SIZE = 16
local SHADES_PER_COLOR = 4
local DARKEST = 3
local CELLS_PER_SHADE = 5

local VIEW_WIDTH = 0.8
local WALK_SPEED = 0.05
local TURN_SPEED = 0.035
local BODY_SIZE = 0.2

local CEILING_COLOR = 24
local FLOOR_COLOR = 0
local TEXT_COLOR = 3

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

local frame = buffer.create(WIDTH * HEIGHT)
local background = buffer.create(WIDTH * HEIGHT)
local picture = { width = WIDTH, height = HEIGHT, pixels = "" }
local walls = {}
local monsters = {}
local wall_distances = {}
local x, y = 2.5, 11.5
local angle = -0.6

-- Each group of 4 colors goes from dark to light, so a darker shade is a lower number.
local function darken(number, darkness)
  return number - math.min(number % SHADES_PER_COLOR, darkness)
end

-- Everything is drawn in columns, so the texture is stored in columns too.
local function make_texture(sheet, number, darkness)
  local texture = buffer.create(TEXTURE_SIZE * TEXTURE_SIZE)
  local start = number * TEXTURE_SIZE * TEXTURE_SIZE

  for column = 0, TEXTURE_SIZE - 1 do
    for row = 0, TEXTURE_SIZE - 1 do
      local color_number = sheet.pixels:byte(start + row * TEXTURE_SIZE + column + 1)
      buffer.writeu8(texture, column * TEXTURE_SIZE + row, darken(color_number, darkness))
    end
  end

  return texture
end

local function make_shades(sheet, number)
  local shades = {}

  for darkness = 0, DARKEST do
    shades[darkness] = make_texture(sheet, number, darkness)
  end

  return shades
end

local function load_level()
  local sheet = loadsprites("dungeon.qspr")

  for letter, number in WALL_SPRITES do
    walls[letter] = make_shades(sheet, number)
  end

  for _, monster in MONSTERS do
    table.insert(monsters, {
      x = monster.x + 0.5,
      y = monster.y + 0.5,
      shades = make_shades(sheet, monster.sprite),
      direction = DIRECTIONS[1],
      steps_left = 0,
    })
  end
end

local function draw_background()
  for row = 0, HEIGHT - 1 do
    local first_color = row < HEIGHT / 2 and CEILING_COLOR or FLOOR_COLOR
    local light = math.abs(row - HEIGHT / 2) / (HEIGHT / 2) * 2

    for column = 0, WIDTH - 1 do
      local dither = (column + row) % 2 * 0.5
      buffer.writeu8(background, row * WIDTH + column, first_color + (light + dither) // 1)
    end
  end
end

local function wall_at(map_x, map_y)
  return walls[MAP[map_y]:sub(map_x, map_x)]
end

-- Goes from one map line to the next until there is a wall.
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

local function draw_column(column, texture, texture_column, top, height)
  local first = math.max(0, math.round(top))
  local last = math.min(HEIGHT, math.round(top + height)) - 1
  local texture_step = TEXTURE_SIZE / height
  local texture_row = (first + 0.5 - top) * texture_step
  local texture_start = texture_column * TEXTURE_SIZE
  local position = first * WIDTH + column

  for _ = first, last do
    local row = texture_row // 1 % TEXTURE_SIZE
    local pixel_color = buffer.readu8(texture, texture_start + row)

    -- Two bytes at once are two pixels next to each other.
    if pixel_color ~= TRANSPARENT then
      buffer.writeu16(frame, position, pixel_color * SAME_COLOR_TWICE)
    end

    texture_row += texture_step
    position += WIDTH
  end
end

local function get_shade(shades, distance, extra_darkness)
  return shades[math.min(DARKEST, distance // CELLS_PER_SHADE + extra_darkness)]
end

local function draw_walls(forward_x, forward_y)
  for column = 0, WIDTH - 1, COLUMN_WIDTH do
    local side = (column / WIDTH * 2 - 1) * VIEW_WIDTH
    local wall, distance, place, is_side = find_wall(forward_x - forward_y * side, forward_y + forward_x * side)
    local texture_column = place * TEXTURE_SIZE // 1
    local height = HEIGHT / distance

    local texture = get_shade(wall, distance, is_side and 1 or 0)

    draw_column(column, texture, texture_column, (HEIGHT - height) / 2, height)
    wall_distances[column] = distance
  end
end

local function draw_monster(monster)
  local distance = monster.distance
  local size = HEIGHT / distance * MONSTER_SIZE
  local hop = math.abs(math.sin(time() * HOP_SPEED)) * HOP_HEIGHT * size
  local top = (HEIGHT + HEIGHT / distance) / 2 - size - hop
  local center = (monster.side / distance / VIEW_WIDTH + 1) / 2 * WIDTH
  local left = (center - size / 2) // COLUMN_WIDTH * COLUMN_WIDTH
  local texture = get_shade(monster.shades, distance, 0)

  for column = math.max(0, left), math.min(WIDTH, left + size) - 1, COLUMN_WIDTH do
    if distance < wall_distances[column] then
      draw_column(column, texture, (column - left) / size * TEXTURE_SIZE // 1, top, size)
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
  draw_background()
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

  buffer.copy(frame, 0, background)
  draw_walls(forward_x, forward_y)
  draw_monsters(forward_x, forward_y)

  picture.pixels = buffer.tostring(frame)
  sprite(picture, 0, 0, 0)
  text("Arrow keys: walk and turn", 8, 8, TEXT_COLOR)
end
