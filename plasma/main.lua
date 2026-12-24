-- Shows: palette. The picture is drawn only once.
-- After that only the 32 colors move, and the whole screen seems to flow.
local WIDTH = 640
local HEIGHT = 360
local CELL = 4
local COLOR_COUNT = 32
local WAVE_COUNT = 4
local FULL_CIRCLE = math.pi * 2
local SPEED = 0.25

local time_passed = 0
local is_drawn = false

local function draw_picture()
  for y = 0, HEIGHT - 1, CELL do
    for x = 0, WIDTH - 1, CELL do
      local distance = math.sqrt((x - 320) ^ 2 + (y - 180) ^ 2)
      local value = math.sin(x / 60) + math.sin(y / 40) + math.sin((x + y) / 70) + math.sin(distance / 45)
      -- The value goes from -4 to 4.
      local number = math.floor((value + WAVE_COUNT) / (WAVE_COUNT * 2) * COLOR_COUNT * 2)

      fillrect(x, y, CELL, CELL, number)
    end
  end
end

local function wave(position)
  return math.floor(128 + 127 * math.sin(position * FULL_CIRCLE))
end

function _update()
  if keyp("escape") then exit() end

  time_passed += SPEED / 60

  for number = 0, COLOR_COUNT - 1 do
    local position = number / COLOR_COUNT + time_passed
    palette(number, wave(position), wave(position + 1 / 3), wave(position + 2 / 3))
  end
end

function _draw()
  if not is_drawn then
    draw_picture()
    is_drawn = true
  end
end
