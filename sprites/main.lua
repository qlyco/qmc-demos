-- Shows: loadsprites, sprite and playsound. See the pictures with: view platformer.bmp
chdir(appdir())

local TILE_SIZE = 18
local PLAYER_SIZE = 24
local SPEED = 2
local STEP_SECONDS = 0.12
local FLOOR = 15 * TILE_SIZE

local STANDING = 0
local WALKING = 1
local COIN_FRAMES = { 151, 152 }
local SKY_COLOR = 27
local TEXT_COLOR = 0

local TILES = {
  g = 22, d = 122, l = 1, m = 2, r = 3,
  t = 126, c = 127, s = 128, p = 124, q = 125,
  B = 10, W = 6, ["1"] = 153, ["2"] = 154, ["3"] = 155,
}

local LEVEL = {
  "                                    ",
  "                                    ",
  "    123                             ",
  "                       123          ",
  "                                    ",
  "             123                    ",
  "                                    ",
  "         t                          ",
  "      lmmmmmr                       ",
  "                          p s       ",
  "                        lmmmmmmr    ",
  "                                    ",
  "              BBB                   ",
  "                                    ",
  "  t p          s   q  t      W    c ",
  "gggggggggggggggggggggggggggggggggggg",
  "dddddddddddddddddddddddddddddddddddd",
  "dddddddddddddddddddddddddddddddddddd",
  "dddddddddddddddddddddddddddddddddddd",
  "dddddddddddddddddddddddddddddddddddd",
}

local tiles = loadsprites("platformer.bmp", 18, 18)
local characters = loadsprites("characters.bmp", 24, 24)
local coin_sound = loadsound("coin.wav")
local x = 308
local is_walking = false
local is_facing_right = false
local coin_x = 450
local score = 0

local function is_second_frame()
  return time() % (STEP_SECONDS * 2) < STEP_SECONDS
end

local function draw_level()
  for row, line in LEVEL do
    for column = 1, #line do
      local tile = TILES[line:sub(column, column)]

      if tile then
        sprite(tiles, tile, (column - 1) * TILE_SIZE, (row - 1) * TILE_SIZE)
      end
    end
  end
end

function _update()
  if keyp("escape") then exit() end

  is_walking = btn(0) or btn(1)

  if btn(0) then
    x -= SPEED
    is_facing_right = false
  elseif btn(1) then
    x += SPEED
    is_facing_right = true
  end

  x = math.clamp(x, 0, 640 - PLAYER_SIZE)

  if math.abs(x - coin_x) < TILE_SIZE then
    score += 1
    playsound(coin_sound)
    coin_x = math.random(0, 640 - TILE_SIZE)
  end
end

function _draw()
  local player = is_walking and is_second_frame() and WALKING or STANDING
  local coin = COIN_FRAMES[time() * 3 // 1 % #COIN_FRAMES + 1]

  clear(SKY_COLOR)
  draw_level()
  sprite(tiles, coin, coin_x, FLOOR - TILE_SIZE)
  sprite(characters, player, x, FLOOR - PLAYER_SIZE, is_facing_right)
  text("Left and Right to walk    Coins: " .. score, 16, 8, TEXT_COLOR)
end
