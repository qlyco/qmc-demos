-- Shows: everything in ui.lua. Start here if you want to make an app with buttons.
local ui = include("ui.lua")

local TITLE_COLOR = 22
local TEXT_COLOR = 3
local PANEL_COLOR = 24
local PAD = { x = 380, y = 200, width = 220, height = 110 }
local SIZES = { "Small", "Medium", "Large" }

local click_count = 0
local is_on = false
local size = 1
local volume = 40
local pad_x, pad_y = 0, 0
local right_clicks = 0

function _update()
  if keyp("escape") then exit() end
end

function _draw()
  clear(0)
  -- Always call this first. It reads the mouse for all buttons below.
  ui.start()

  text("Button", 40, 24, TITLE_COLOR)

  if ui.button("Click me", 40, 44, 110, 30) then
    click_count += 1
  end

  text("Clicks: " .. click_count, 164, 53, TEXT_COLOR)

  text("Switch", 40, 100, TITLE_COLOR)

  if ui.button(is_on and "On" or "Off", 40, 120, 110, 30, { color = is_on and 17 or 1 }) then
    is_on = not is_on
  end

  text("Choose one", 40, 176, TITLE_COLOR)

  for i, name in SIZES do
    if ui.button(name, 40 + (i - 1) * 90, 196, 80, 30, { is_selected = size == i }) then
      size = i
    end
  end

  text("Slider", 40, 252, TITLE_COLOR)
  volume = ui.slider("volume", 40, 274, 220, volume, 0, 100)
  text(tostring(volume), 274, 276, TEXT_COLOR)

  text("Label", 380, 24, TITLE_COLOR)
  fillrect(380, 44, 220, 106, PANEL_COLOR)
  ui.label("Centered", 380, 44, 220, 106, TEXT_COLOR, size)

  text("Any area: hold left, or right click", 340, 176, TITLE_COLOR)
  fillrect(PAD.x, PAD.y, PAD.width, PAD.height, PANEL_COLOR)

  local x, y = ui.held(PAD.x, PAD.y, PAD.width, PAD.height)

  if x then
    pad_x, pad_y = x - PAD.x, y - PAD.y
  end

  if ui.pressed(PAD.x, PAD.y, PAD.width, PAD.height, 2) then
    right_clicks += 1
  end

  fillcircle(PAD.x + pad_x, PAD.y + pad_y, 4, 14)
  text("x " .. pad_x .. "  y " .. pad_y .. "  right clicks " .. right_clicks, 380, 318, TEXT_COLOR)
end
