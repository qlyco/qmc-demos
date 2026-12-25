-- Shows: sprtransform. The four numbers a, b, c and d turn, scale and skew a sprite.
chdir(appdir())

local ui = include("ui")

local KNIGHT = 96
local WALL = 40
local PANEL_WIDTH = 180
local LEFT = 16
local SLIDER_WIDTH = 148
local MIDDLE_X = PANEL_WIDTH + (640 - PANEL_WIDTH) / 2
local MIDDLE_Y = 180
local LARGEST = 80
local STEPS_PER_ONE = 10

local PANEL_COLOR = 0
local BACKGROUND_COLOR = 1
local TEXT_COLOR = 3

local PRESETS = {
  { name = "Big", 80, 0, 0, 80 },
  { name = "Turn", 57, -57, 57, 57 },
  { name = "Skew", 60, 40, 0, 60 },
  { name = "Flip", -60, 0, 0, 60 },
}

local sprites = loadsprites("dungeon.bmp", 16, 16)
local values = { 60, 0, 0, 60 }
local is_background = false

local function draw_sliders()
  for i, name in { "a", "b", "c", "d" } do
    local y = 20 + (i - 1) * 48

    text(name .. " = " .. values[i] / STEPS_PER_ONE, LEFT, y, TEXT_COLOR)
    values[i] = ui.slider(name, LEFT, y + 16, SLIDER_WIDTH, values[i], -LARGEST, LARGEST)
  end
end

local function draw_buttons()
  for i, preset in PRESETS do
    local x = LEFT + (i - 1) % 2 * 76
    local y = 220 + (i - 1) // 2 * 30

    if ui.button(preset.name, x, y, 72, 24) then
      values = { preset[1], preset[2], preset[3], preset[4] }
    end
  end

  if ui.button("Background", LEFT, 290, SLIDER_WIDTH, 24, { is_selected = is_background }) then
    is_background = not is_background
  end
end

function _update()
  if keyp("escape") then exit() end
end

function _draw()
  local number = is_background and WALL or KNIGHT
  local a, b = values[1] / STEPS_PER_ONE, values[2] / STEPS_PER_ONE
  local c, d = values[3] / STEPS_PER_ONE, values[4] / STEPS_PER_ONE

  clear(BACKGROUND_COLOR)
  sprtransform(sprites, number, MIDDLE_X, MIDDLE_Y, a, b, c, d, is_background)

  fillrect(0, 0, PANEL_WIDTH, 360, PANEL_COLOR)
  ui.start()
  draw_sliders()
  draw_buttons()
end
