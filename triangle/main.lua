-- Shows: palette and sprrotate. Every corner has one color, and they mix in the middle.
-- The palette has 28 mixes of red, green and blue. Between two mixes, a pattern of dots makes it look smooth.
local RADIUS = 170
local SIZE = RADIUS * 2
local THIRD_OF_CIRCLE = math.pi * 2 / 3
local TOP = -math.pi / 2
local STEPS = 6
local FIRST_COLOR = 4
local TRANSPARENT = 255
local SPEED = 0.01
-- https://en.wikipedia.org/wiki/Ordered_dithering
local DOTS = {
  { 0, 8, 2, 10 },
  { 12, 4, 14, 6 },
  { 3, 11, 1, 9 },
  { 15, 7, 13, 5 },
}

local angle = 0
local color_numbers = {}
local picture = nil

local function make_colors()
  local number = FIRST_COLOR

  for red = 0, STEPS do
    color_numbers[red] = {}

    for green = 0, STEPS - red do
      local blue = STEPS - red - green

      palette(number, red / STEPS * 255, green / STEPS * 255, blue / STEPS * 255)
      color_numbers[red][green] = number
      number += 1
    end
  end
end

-- How much of a color a pixel has: 1 in its own corner and 0 in the other two.
-- https://en.wikipedia.org/wiki/Barycentric_coordinate_system
local function share(x, y, corner_angle)
  return (1 + 2 * (x * math.cos(corner_angle) + y * math.sin(corner_angle)) / RADIUS) / 3
end

local function mix_color(x, y)
  local red = share(x - RADIUS, y - RADIUS, TOP)
  local green = share(x - RADIUS, y - RADIUS, TOP + THIRD_OF_CIRCLE)

  if red < 0 or green < 0 or red + green > 1 then
    return TRANSPARENT
  end

  local dot = (DOTS[y % 4 + 1][x % 4 + 1] + 0.5) / 16
  local red_steps = (red * STEPS + dot) // 1
  local green_steps = ((red + green) * STEPS + dot) // 1 - red_steps

  return color_numbers[red_steps][green_steps]
end

local function make_picture()
  local pixels = buffer.create(SIZE * SIZE)

  for y = 0, SIZE - 1 do
    for x = 0, SIZE - 1 do
      buffer.writeu8(pixels, y * SIZE + x, mix_color(x, y))
    end
  end

  return { width = SIZE, height = SIZE, count = 1, pixels = buffer.tostring(pixels) }
end

make_colors()
picture = make_picture()

function _update()
  if keyp("escape") then exit() end

  angle += SPEED
end

function _draw()
  clear()
  sprrotate(picture, 0, 320, 180, angle)
end
