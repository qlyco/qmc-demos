-- Shows: getpixel and mouse. There is no table with the sand in it.
-- The screen itself is the memory, and getpixel reads it back.
local CELL = 4
local WIDTH = 640
local TOP = 24
local BOTTOM = 360
local EMPTY = 0
local WALL = 2
local SAND_COLORS = { 13, 14, 10, 11 }
local BRUSH = 3
local LEFT_BUTTON = 1
local RIGHT_BUTTON = 2

local is_first_frame = true
local is_even_frame = false

local function get(x, y)
  if x < 0 or x >= WIDTH or y >= BOTTOM then
    return WALL
  end

  return getpixel(x, y)
end

local function set(x, y, number)
  fillrect(x, y, CELL, CELL, number)
end

local function draw_with(x, y, choose_color)
  x -= x % CELL
  y -= (y - TOP) % CELL

  for offset_y = -BRUSH, BRUSH do
    for offset_x = -BRUSH, BRUSH do
      local cell_x = x + offset_x * CELL
      local cell_y = y + offset_y * CELL

      if cell_y >= TOP and get(cell_x, cell_y) == EMPTY then
        set(cell_x, cell_y, choose_color())
      end
    end
  end
end

local function random_sand()
  -- Most cells stay empty, so the sand falls as loose grains.
  return math.random() < 0.15 and SAND_COLORS[math.random(#SAND_COLORS)] or EMPTY
end

local function wall()
  return WALL
end

local function fall(x, y)
  local number = getpixel(x, y)

  if number == EMPTY or number == WALL then
    return
  end

  local side = math.random() < 0.5 and CELL or -CELL

  for _, offset in { 0, side, -side } do
    if get(x + offset, y + CELL) == EMPTY then
      set(x, y, EMPTY)
      set(x + offset, y + CELL, number)
      return
    end
  end
end

function _update()
  if keyp("escape") then exit() end

  if keyp("space") then
    is_first_frame = true
  end
end

function _draw()
  if is_first_frame then
    clear(EMPTY)
    is_first_frame = false
  end

  is_even_frame = not is_even_frame

  -- From the bottom up, so that every grain moves only one cell per frame.
  for y = BOTTOM - CELL * 2, TOP, -CELL do
    for column = 0, WIDTH // CELL - 1 do
      local x = column * CELL
      fall(is_even_frame and x or WIDTH - CELL - x, y)
    end
  end

  local x, y, buttons = mouse()

  if buttons == LEFT_BUTTON then
    draw_with(x, y, random_sand)
  elseif buttons == RIGHT_BUTTON then
    draw_with(x, y, wall)
  end

  fillrect(0, 0, WIDTH, TOP, 24)
  text("Left: sand   Right: wall   Space: clear   Esc: leave", 8, 6, 3)
end
