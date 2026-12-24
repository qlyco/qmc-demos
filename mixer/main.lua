-- Shows: palette, and buttons and sliders from ui.lua.
local ui = include("ui.lua")

local COLOR_COUNT = 32
local SHADES = 4
local SWATCH_WIDTH = 72
local SWATCH_HEIGHT = 36
local LEFT = 32
local TOP = 36
local SLIDER_TOP = 200
local SLIDER_WIDTH = 330
local SLIDER_GAP = 30

local BACKGROUND_COLOR = 0
local TEXT_COLOR = 3
local PARTS = { "Red", "Green", "Blue" }

local selected = 6

function _update()
  if keyp("escape") then exit() end

  if btnp(0) then selected -= SHADES end
  if btnp(1) then selected += SHADES end
  if btnp(2) then selected -= 1 end
  if btnp(3) then selected += 1 end

  selected %= COLOR_COUNT
end

local function draw_swatches()
  for number = 0, COLOR_COUNT - 1 do
    local x = LEFT + number // SHADES * SWATCH_WIDTH
    local y = TOP + number % SHADES * SWATCH_HEIGHT

    fillrect(x, y, SWATCH_WIDTH - 2, SWATCH_HEIGHT - 2, number)

    if number == selected then
      rect(x - 1, y - 1, SWATCH_WIDTH, SWATCH_HEIGHT, TEXT_COLOR)
      rect(x, y, SWATCH_WIDTH - 2, SWATCH_HEIGHT - 2, BACKGROUND_COLOR)
    end

    if ui.pressed(x, y, SWATCH_WIDTH, SWATCH_HEIGHT) then
      selected = number
    end
  end
end

local function draw_sliders()
  local values = { palette(selected) }

  for i, name in PARTS do
    local y = SLIDER_TOP + (i - 1) * SLIDER_GAP

    text(name, LEFT, y + 2, TEXT_COLOR)
    values[i] = ui.slider(name, LEFT + 56, y, SLIDER_WIDTH, values[i], 0, 255)
    text(tostring(values[i]), LEFT + 56 + SLIDER_WIDTH + 12, y + 2, TEXT_COLOR)
  end

  palette(selected, values[1], values[2], values[3])
  fillrect(480, SLIDER_TOP, 126, 76, selected)
end

function _draw()
  clear(BACKGROUND_COLOR)
  ui.start()

  text("Color " .. selected, LEFT, 14, TEXT_COLOR)
  text("Click a color, then move the sliders", 318, 14, TEXT_COLOR)
  draw_swatches()
  draw_sliders()

  if ui.button("Original colors", LEFT, 304, 150, 30) then
    palette()
  end

  if ui.button("Leave", LEFT + 162, 304, 100, 30) then
    exit()
  end

  -- The call that makes this color, ready to use in your own code.
  local red, green, blue = palette(selected)
  text(string.format("palette(%d, %d, %d, %d)", selected, red, green, blue), LEFT + 290, 313, TEXT_COLOR)
end
