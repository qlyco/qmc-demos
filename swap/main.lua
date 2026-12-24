-- Shows: palette. The boxes always use color numbers 8 to 11.
-- The buttons only change what these four numbers look like.
local ui = include("ui.lua")

local FIRST_COLOR = 8
local BOX_COUNT = 4
local BOX_SIZE = 110
local BOX_GAP = 20
local LEFT = 70
local TOP = 60
local BUTTON_TOP = 290
local FLASH_FRAMES = 12
local TEXT_COLOR = 3

local PALETTES = {
  { name = "Brick", colors = { { 90, 51, 32 }, { 160, 90, 44 }, { 232, 139, 58 }, { 255, 194, 122 } } },
  { name = "Ice", colors = { { 20, 50, 110 }, { 40, 110, 180 }, { 110, 190, 240 }, { 220, 245, 255 } } },
  { name = "Leaf", colors = { { 20, 60, 30 }, { 40, 120, 50 }, { 110, 200, 70 }, { 210, 250, 140 } } },
  { name = "Handheld", colors = { { 15, 56, 15 }, { 48, 98, 48 }, { 139, 172, 15 }, { 155, 188, 15 } } },
}

local selected = 1
local flash_frames = 0

local function use_colors(colors)
  for i, parts in colors do
    palette(FIRST_COLOR + i - 1, parts[1], parts[2], parts[3])
  end
end

local function use_white()
  for i = 1, BOX_COUNT do
    palette(FIRST_COLOR + i - 1, 255, 255, 255)
  end
end

function _update()
  if keyp("escape") then exit() end

  flash_frames = math.max(0, flash_frames - 1)

  if flash_frames > 0 then
    use_white()
  else
    use_colors(PALETTES[selected].colors)
  end
end

function _draw()
  clear(0)
  ui.start()
  text("The drawing never changes, only the palette does", 70, 24, TEXT_COLOR)

  for i = 1, BOX_COUNT do
    local number = FIRST_COLOR + i - 1
    local x = LEFT + (i - 1) * (BOX_SIZE + BOX_GAP)

    fillrect(x, TOP, BOX_SIZE, BOX_SIZE, number)
    ui.label("Color " .. number, x, TOP + BOX_SIZE + 4, BOX_SIZE, 20)

    -- The smaller box uses another number of the same four.
    fillrect(x + 35, TOP + 35, 40, 40, FIRST_COLOR + i % BOX_COUNT)
  end

  for i, choice in PALETTES do
    local x = LEFT + (i - 1) * 100

    if ui.button(choice.name, x, BUTTON_TOP, 90, 30, { is_selected = i == selected }) then
      selected = i
    end
  end

  if ui.button("Flash", LEFT + 410, BUTTON_TOP, 90, 30, { color = 5 }) then
    flash_frames = FLASH_FRAMES
  end
end
