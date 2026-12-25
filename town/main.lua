-- Shows: loadmap, drawmap, gettile and camera. The masks tell what is solid and what is tall.
chdir(appdir())

local SCREEN_WIDTH = 640
local SCREEN_HEIGHT = 360
local TILE_SIZE = 16
local SPEED = 2

local SOLID = 1
local TALL = 2

local MINI_SCALE = 1.6
local MINI_TOP = 10

local KNIGHT = 96
local FEET_LEFT = 4
local FEET_RIGHT = 11
local FEET_HEIGHT = 4

local GRASS_COLOR = 18
local TREE_COLOR = 17
local PLAYER_COLOR = 6
local TEXT_COLOR = 3

local tiles = loadsprites("town.bmp", 16, 16)
local people = loadsprites("dungeon.bmp", 16, 16)
local ground = loadmap("town.qmap")
local things = loadmap("town_things.qmap")

local map_width = ground.width * TILE_SIZE
local map_height = ground.height * TILE_SIZE
local mini_width = ground.width * MINI_SCALE
local mini_height = ground.height * MINI_SCALE
local mini_left = SCREEN_WIDTH - mini_width - 10
local player = { x = map_width / 2, bottom = map_height / 2 + TILE_SIZE, is_facing_left = false }

local function is_solid(x, y)
  local _, mask = gettile(things, x // TILE_SIZE, y // TILE_SIZE)
  return bit32.btest(mask, SOLID)
end

local function is_blocked(x, bottom)
  local left, right = x + FEET_LEFT, x + FEET_RIGHT
  local top = bottom - FEET_HEIGHT

  return is_solid(left, top) or is_solid(right, top) or is_solid(left, bottom - 1) or is_solid(right, bottom - 1)
end

local function walk(step_x, step_y)
  local new_x = math.clamp(player.x + step_x, 0, map_width - TILE_SIZE)
  local new_bottom = math.clamp(player.bottom + step_y, TILE_SIZE, map_height)

  if not is_blocked(new_x, new_bottom) then
    player.x, player.bottom = new_x, new_bottom
  end
end

function _update()
  if keyp("escape") then exit() end

  if btn(0) then walk(-SPEED, 0) end
  if btn(1) then walk(SPEED, 0) end
  if btn(2) then walk(0, -SPEED) end
  if btn(3) then walk(0, SPEED) end

  if btn(0) or btn(1) then
    player.is_facing_left = btn(0)
  end
end

-- A tall tile stands on the ground some rows below it.
local function find_bottom(column, row)
  local _, mask = gettile(things, column, row)

  while bit32.btest(mask, TALL) do
    row += 1
    _, mask = gettile(things, column, row)
  end

  return (row + 1) * TILE_SIZE
end

-- Things that stand lower on the screen than the player are closer, so they are drawn again over the player.
local function draw_things(camera_x, camera_y)
  local first_column, last_column = camera_x // TILE_SIZE, (camera_x + SCREEN_WIDTH - 1) // TILE_SIZE
  local first_row, last_row = camera_y // TILE_SIZE, (camera_y + SCREEN_HEIGHT - 1) // TILE_SIZE
  local closer = {}

  for row = first_row, last_row do
    for column = first_column, last_column do
      local tile = gettile(things, column, row)

      if tile and find_bottom(column, row) > player.bottom then
        table.insert(closer, { tile = tile, x = column * TILE_SIZE, y = row * TILE_SIZE })
      end
    end
  end

  drawmap(things, tiles)
  sprite(people, KNIGHT, player.x, player.bottom - TILE_SIZE, player.is_facing_left)

  for _, thing in closer do
    sprite(tiles, thing.tile, thing.x, thing.y)
  end
end

local function draw_town()
  -- The camera follows the player, but stops at the edge of the map.
  local camera_x = math.clamp(player.x - SCREEN_WIDTH / 2, 0, map_width - SCREEN_WIDTH)
  local camera_y = math.clamp(player.bottom - SCREEN_HEIGHT / 2, 0, map_height - SCREEN_HEIGHT)

  camera(camera_x, camera_y)
  drawmap(ground, tiles)
  draw_things(camera_x, camera_y)
  camera()
end

local function draw_mini_map()
  local player_x = player.x / TILE_SIZE * MINI_SCALE
  local player_y = (player.bottom - TILE_SIZE) / TILE_SIZE * MINI_SCALE

  -- Nothing outside of the clip area is drawn, so nothing can leave the small map.
  clip(mini_left, MINI_TOP, mini_width, mini_height)
  camera(-mini_left, -MINI_TOP)
  fillrect(0, 0, mini_width, mini_height, GRASS_COLOR)

  for row = 0, things.height - 1 do
    for column = 0, things.width - 1 do
      if gettile(things, column, row) then
        fillrect(column * MINI_SCALE, row * MINI_SCALE, 2, 2, TREE_COLOR)
      end
    end
  end

  fillrect(player_x - 1, player_y - 1, 4, 4, PLAYER_COLOR)
  camera()
  clip()
  rect(mini_left - 1, MINI_TOP - 1, mini_width + 2, mini_height + 2, TEXT_COLOR)
end

function _draw()
  draw_town()
  draw_mini_map()
  fillrect(0, 340, 160, 20, 0)
  text("Arrow keys to walk", 8, 344, TEXT_COLOR)
end
