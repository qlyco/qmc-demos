-- Shows: many sprites at once with sprscale and sprrotate, a floor made with sprline, and fog.
chdir(appdir())

local WIDTH = 640
local HEIGHT = 360
local HORIZON = 120
local LENS = 300
local CAMERA_HEIGHT = 50
local CLOSEST = 20
local FARTHEST = 430
local VIEW_MIDDLE = FARTHEST / 2

local TILE_SIZE = 16
local MAP_TILES = 64
local MAP_SIZE = MAP_TILES * TILE_SIZE

local BAT_DISTANCE = 90
local BAT_SCALE = 3
local BAT_SIZE = 8
local SPEED = 3
local SLOW_SPEED = 1.5
local FAST_SPEED = 5
local TURN_SPEED = 0.035
local LARGEST_TILT = 0.5
local FLYING_HEIGHT = 14

local FOG_START = 130
local FOG_STEPS = 16
local FOG_PATTERN = {
  { 0, 8, 2, 10 },
  { 12, 4, 14, 6 },
  { 3, 11, 1, 9 },
  { 15, 7, 13, 5 },
}

local FIREBALLS_AT_START = 10
local FIREBALLS_PER_KEY = 50
local SECONDS_UNTIL_FASTEST = 60
local SLOWEST_SPAWN = 60
local FASTEST_SPAWN = 6
local SPAWN_DISTANCE = 450
local AIM_ERROR = 0.6
local FIREBALL_SIZE = 7
local FIREBALL_SPIN = 0.2
local TRAIL_DISTANCE = 9

local LIVES = 3
local SAFE_FRAMES = 120
local EXPLOSION_FRAMES = 24
local BLINK_FRAMES = 6

local SKY_COLOR = 27
local PANEL_COLOR = 0
local SHADOW_COLOR = 16
local TEXT_COLOR = 3
local TITLE_COLOR = 6
local TRANSPARENT = 32

local GRASS = { 0, 0, 0, 0, 0, 1, 1, 2 }
local ROAD = 25
local ROAD_EVERY = 16
local TREES = { 28, 27, 5 }
local TREE_COUNT = 220
local BAT = 120
local HEART = 44
local SPINNING_FIRE = 2
local EXPLOSION = 3
local SMOKE = 4

-- The fire has two colors, 14 outside and 3 inside. The end of the trail is darker.
local TRAIL_COLORS = { { 14, 3 }, { 10, 14 }, { 5, 10 } }

local tiles = loadsprites("town.bmp", 16, 16)
local monsters = loadsprites("dungeon.bmp", 16, 16)
local icons = loadsprites("platformer.bmp", 18, 18)
local fire = loadsprites("fire.bmp", 16, 16)
local explosion_sound = loadsound("explosion.wav")
local tune = loadsong("airship.qsong")
local map = { width = MAP_SIZE, height = MAP_SIZE, pixels = "" }
local shadow = { width = TILE_SIZE, height = TILE_SIZE, pixels = "" }
local trail = {}
local fog = {}

local trees = {}
local fireballs = {}
local bat = { x = 0, y = 0, angle = 0, tilt = 0 }
local lives = 0
local frame = 0
local best = 0
local safe_frames = 0
local frames_until_spawn = 0
local draw_time = 0

local function is_road(column, row)
  return column % ROAD_EVERY < 2 or row % ROAD_EVERY < 2
end

local function make_map()
  local pixels = buffer.create(MAP_SIZE * MAP_SIZE)
  local tile_pixels = buffer.fromstring(tiles.pixels)

  for row = 0, MAP_TILES - 1 do
    for column = 0, MAP_TILES - 1 do
      local tile = is_road(column, row) and ROAD or GRASS[math.random(#GRASS)]
      local tile_start = tile * TILE_SIZE * TILE_SIZE
      local map_start = (row * MAP_SIZE + column) * TILE_SIZE

      for line_number = 0, TILE_SIZE - 1 do
        local from = tile_start + line_number * TILE_SIZE
        buffer.copy(pixels, map_start + line_number * MAP_SIZE, tile_pixels, from, TILE_SIZE)
      end
    end
  end

  map.pixels = buffer.tostring(pixels)
end

local function make_shadow()
  local pixels = buffer.create(TILE_SIZE * TILE_SIZE)
  local middle = (TILE_SIZE - 1) / 2

  for row = 0, TILE_SIZE - 1 do
    for column = 0, TILE_SIZE - 1 do
      local is_inside = math.sqrt((column - middle) ^ 2 + (row - middle) ^ 2) < TILE_SIZE / 2
      buffer.writeu8(pixels, row * TILE_SIZE + column, is_inside and SHADOW_COLOR or TRANSPARENT)
    end
  end

  shadow.pixels = buffer.tostring(pixels)
end

-- The fog has the color of the sky. Every step covers more pixels than the one before it.
local function make_fog()
  for step = 1, FOG_STEPS - 1 do
    local distance = FOG_START + (FARTHEST - FOG_START) * step / FOG_STEPS
    local height = CAMERA_HEIGHT * LENS // distance
    local pixels = buffer.create(WIDTH * height)

    for row = 0, height - 1 do
      for column = 0, WIDTH - 1 do
        local is_fog = FOG_PATTERN[row % 4 + 1][column % 4 + 1] < step
        buffer.writeu8(pixels, row * WIDTH + column, is_fog and SKY_COLOR or TRANSPARENT)
      end
    end

    fog[step] = { distance = distance, width = WIDTH, height = height, pixels = buffer.tostring(pixels) }
  end
end

local function make_trail()
  for i, colors in TRAIL_COLORS do
    local new_colors = { [string.char(14)] = string.char(colors[1]), [string.char(3)] = string.char(colors[2]) }
    local pixels = fire.pixels:gsub(".", new_colors)

    trail[i] = { width = fire.width, height = fire.height, pixels = pixels }
  end
end

local function add_trees()
  local used = {}

  while #trees < TREE_COUNT do
    local column, row = math.random(0, MAP_TILES - 1), math.random(0, MAP_TILES - 1)
    local place = row * MAP_TILES + column

    if not used[place] and not is_road(column, row) then
      used[place] = true
      table.insert(trees, {
        x = (column + 0.5) * TILE_SIZE,
        y = (row + 0.5) * TILE_SIZE,
        sprite = TREES[math.random(#TREES)],
      })
    end
  end
end

-- New fireballs start far away and fly in the direction of the bat, but not exactly.
local function add_fireball()
  local place = math.random() * math.pi * 2
  local direction = place + math.pi + (math.random() * 2 - 1) * AIM_ERROR

  table.insert(fireballs, {
    x = bat.x + math.cos(place) * SPAWN_DISTANCE,
    y = bat.y + math.sin(place) * SPAWN_DISTANCE,
    direction_x = math.cos(direction),
    direction_y = math.sin(direction),
    speed = 0.8 + math.random() * 1.4,
    spin = math.random() * math.pi,
  })
end

local function restart()
  bat = { x = MAP_SIZE / 2, y = MAP_SIZE / 2, angle = -math.pi / 2, tilt = 0 }
  lives = LIVES
  frame = 0
  safe_frames = 0
  frames_until_spawn = SLOWEST_SPAWN
  fireballs = {}

  for _ = 1, FIREBALLS_AT_START do
    add_fireball()
  end
end

-- The map repeats, so this finds the closest copy of something.
local function shortest_way(from, to)
  return (to - from + MAP_SIZE / 2) % MAP_SIZE - MAP_SIZE / 2
end

local function seconds_survived()
  return frame // 60
end

local function spawn_fireballs()
  frames_until_spawn -= 1

  if frames_until_spawn <= 0 then
    local progress = math.min(1, seconds_survived() / SECONDS_UNTIL_FASTEST)
    frames_until_spawn = SLOWEST_SPAWN + (FASTEST_SPAWN - SLOWEST_SPAWN) * progress
    add_fireball()
  end
end

local function move_fireballs()
  for _, fireball in fireballs do
    fireball.x = (fireball.x + fireball.direction_x * fireball.speed) % MAP_SIZE
    fireball.y = (fireball.y + fireball.direction_y * fireball.speed) % MAP_SIZE
    fireball.spin += FIREBALL_SPIN
  end
end

local function move_bat()
  local turn = (btn(1) and 1 or 0) - (btn(0) and 1 or 0)
  local speed = btn(2) and FAST_SPEED or btn(3) and SLOW_SPEED or SPEED

  bat.angle += turn * TURN_SPEED
  bat.tilt += (turn * LARGEST_TILT - bat.tilt) * 0.1
  bat.x = (bat.x + math.cos(bat.angle) * speed) % MAP_SIZE
  bat.y = (bat.y + math.sin(bat.angle) * speed) % MAP_SIZE
end

local function is_bat_hit()
  for _, fireball in fireballs do
    local to_x, to_y = shortest_way(bat.x, fireball.x), shortest_way(bat.y, fireball.y)

    if to_x * to_x + to_y * to_y < (BAT_SIZE + FIREBALL_SIZE) ^ 2 then
      return true
    end
  end

  return false
end

local function check_hit()
  safe_frames = math.max(0, safe_frames - 1)

  if safe_frames == 0 and is_bat_hit() then
    lives -= 1
    playsound(explosion_sound)
    safe_frames = SAFE_FRAMES
    best = math.max(best, seconds_survived())
  end
end

local function draw_floor(camera_x, camera_y, forward_x, forward_y)
  local first_row = HORIZON + CAMERA_HEIGHT * LENS // FARTHEST

  for row = first_row, HEIGHT - 1 do
    local distance = CAMERA_HEIGHT * LENS / (row - HORIZON)
    local step_x = -forward_y * distance / LENS
    local step_y = forward_x * distance / LENS
    local left_x = camera_x + forward_x * distance - step_x * WIDTH / 2
    local left_y = camera_y + forward_y * distance - step_y * WIDTH / 2

    sprline(map, 0, 0, row, WIDTH - 1, row, left_x, left_y, step_x, step_y)
  end
end

local function draw_shadow(screen_x, ground, scale)
  sprscale(shadow, 0, screen_x, ground, scale * 0.8, scale * 0.25)
end

local function draw_tree(tree, screen_x, ground, scale)
  sprscale(tiles, tree.sprite, screen_x, ground - TILE_SIZE / 2 * scale, scale)
end

local function draw_flame(number, screen_x, ground, scale, spin)
  sprrotate(trail[number], SPINNING_FIRE, screen_x, ground - FLYING_HEIGHT * scale, spin, scale * (1.2 - number * 0.2))
end

local function draw_fireball(fireball, screen_x, ground, scale)
  draw_shadow(screen_x, ground, scale)
  draw_flame(1, screen_x, ground, scale, fireball.spin)
end

local function draw_trail_middle(fireball, screen_x, ground, scale)
  draw_flame(2, screen_x, ground, scale, -fireball.spin)
end

local function draw_trail_end(fireball, screen_x, ground, scale)
  draw_flame(3, screen_x, ground, scale, fireball.spin)
end

local function draw_bat(_, screen_x, ground, scale)
  local wobble = math.sin(time() * 6) * 6
  local bat_y = ground - FLYING_HEIGHT * scale + wobble
  local explosion_frame = SAFE_FRAMES - safe_frames
  local is_exploding = safe_frames > 0 and explosion_frame < EXPLOSION_FRAMES
  local is_hidden = lives == 0 or safe_frames // BLINK_FRAMES % 2 == 1

  if not is_hidden then
    draw_shadow(screen_x, ground, scale)
    sprrotate(monsters, BAT, screen_x, bat_y, bat.tilt, BAT_SCALE)
  end

  if is_exploding then
    local explosion_sprite = explosion_frame < EXPLOSION_FRAMES / 2 and EXPLOSION or SMOKE
    sprscale(fire, explosion_sprite, screen_x, bat_y, 4 + explosion_frame / 4)
  end
end

local function draw_fog(layer)
  sprite(layer, 0, 0, HORIZON)
end

local function draw_things(camera_x, camera_y, forward_x, forward_y)
  local visible = {}
  local ahead_x, ahead_y = forward_x * VIEW_MIDDLE, forward_y * VIEW_MIDDLE

  local function add(draw, thing, thing_x, thing_y)
    local to_x = shortest_way(camera_x + ahead_x, thing_x) + ahead_x
    local to_y = shortest_way(camera_y + ahead_y, thing_y) + ahead_y
    local distance = to_x * forward_x + to_y * forward_y
    local side = to_y * forward_x - to_x * forward_y

    if distance > CLOSEST and distance < FARTHEST and math.abs(side) < distance * 1.2 + TILE_SIZE then
      table.insert(visible, { distance = distance, side = side, draw = draw, thing = thing })
    end
  end

  for _, tree in trees do
    add(draw_tree, tree, tree.x, tree.y)
  end

  for _, fireball in fireballs do
    local back_x, back_y = fireball.direction_x * TRAIL_DISTANCE, fireball.direction_y * TRAIL_DISTANCE

    add(draw_fireball, fireball, fireball.x, fireball.y)
    add(draw_trail_middle, fireball, fireball.x - back_x, fireball.y - back_y)
    add(draw_trail_end, fireball, fireball.x - back_x * 2, fireball.y - back_y * 2)
  end

  for _, layer in fog do
    table.insert(visible, { distance = layer.distance, side = 0, draw = draw_fog, thing = layer })
  end

  add(draw_bat, bat, bat.x, bat.y)
  table.sort(visible, function(first, second) return first.distance > second.distance end)

  for _, item in visible do
    local scale = LENS / item.distance
    item.draw(item.thing, WIDTH / 2 + item.side * scale, HORIZON + CAMERA_HEIGHT * scale, scale)
  end
end

local function draw_status()
  for i = 1, lives do
    sprscale(icons, HEART, 20 + (i - 1) * 32, 20, 2)
  end

  text(tostring(seconds_survived()), WIDTH / 2 - 12, 8, TEXT_COLOR, 3)
  text(string.format("%d fireballs, %.1f ms", #fireballs, draw_time * 1000), 450, 8, PANEL_COLOR)
end

local function draw_game_over()
  fillrect(170, 120, 300, 120, PANEL_COLOR)
  rect(170, 120, 300, 120, TEXT_COLOR)
  text("GAME OVER", 212, 134, TITLE_COLOR, 3)
  text(string.format("%d seconds, best %d", seconds_survived(), best), 236, 184, TEXT_COLOR)
  text("Press Enter to play again", 220, 208, TEXT_COLOR)
end

function _init()
  make_map()
  make_shadow()
  make_trail()
  make_fog()
  add_trees()
  restart()
  playsong(tune)
end

function _update()
  if keyp("escape") then exit() end

  if keyp("space") then
    for _ = 1, FIREBALLS_PER_KEY do
      add_fireball()
    end
  end

  move_fireballs()

  if lives == 0 then
    safe_frames = math.max(0, safe_frames - 1)
    if keyp("enter") then restart() end
    return
  end

  frame += 1
  spawn_fireballs()
  move_bat()
  check_hit()
end

function _draw()
  local start = os.clock()
  local forward_x, forward_y = math.cos(bat.angle), math.sin(bat.angle)
  local camera_x, camera_y = bat.x - forward_x * BAT_DISTANCE, bat.y - forward_y * BAT_DISTANCE

  clear(SKY_COLOR)
  draw_floor(camera_x, camera_y, forward_x, forward_y)
  draw_things(camera_x, camera_y, forward_x, forward_y)
  draw_status()

  if lives == 0 then
    draw_game_over()
  end

  draw_time += (os.clock() - start - draw_time) * 0.05
end
