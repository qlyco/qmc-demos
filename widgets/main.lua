-- Shows: everything in ui.lua. Start here if you want to make an app with buttons.
local ui = include("ui.lua")

local TITLE_COLOR = 22
local TEXT_COLOR = 3
local PANEL_COLOR = 24
local PAD = { x = 440, y = 200, width = 176, height = 110 }
local SIZES = { "Small", "Medium", "Large" }
local FRUITS = { "Apple", "Banana", "Cherry", "Grape", "Kiwi", "Lemon", "Mango", "Orange", "Peach", "Pear", "Plum" }

local click_count = 0
local is_on = false
local size = "Small"
local volume = 40
local fruit = 1
local name = ""
local pad_x, pad_y = 0, 0
local right_clicks = 0

function _update()
  if keyp("escape") and not ui.is_typing() then exit() end
end

local function draw_left()
  text("Button and toast", 24, 24, TITLE_COLOR)

  if ui.button("Click me", 24, 44, 100, 26) then
    click_count += 1
    ui.toast("Clicks: " .. click_count)
  end

  text("Switch", 24, 92, TITLE_COLOR)

  if ui.button(is_on and "On" or "Off", 24, 112, 100, 26, { color = is_on and 17 or 1 }) then
    is_on = not is_on
  end

  text("Choice", 24, 160, TITLE_COLOR)
  size = ui.choice(SIZES, size, 24, 180, 180, 26)

  text("Slider", 24, 228, TITLE_COLOR)
  volume = ui.slider("volume", 24, 248, 180, volume, 0, 100)

  text("Progress", 24, 286, TITLE_COLOR)
  ui.progress(volume / 100, 24, 306, 180, 12)
end

local function draw_middle()
  text("List", 236, 24, TITLE_COLOR)
  fruit = ui.list(FRUITS, fruit, 236, 44, 172, 7)

  text("Input", 236, 160, TITLE_COLOR)
  name = ui.input("name", name, 236, 180, 172)
  text(name == "" and "Click it and type" or "Hello " .. name, 236, 208, TEXT_COLOR)
end

local function draw_right()
  text("Label", 440, 24, TITLE_COLOR)
  fillrect(440, 44, 176, 94, PANEL_COLOR)
  ui.label(FRUITS[fruit], 440, 44, 176, 94, TEXT_COLOR, table.find(SIZES, size))

  text("Hold or right click", 440, 180, TITLE_COLOR)
  fillrect(PAD.x, PAD.y, PAD.width, PAD.height, PANEL_COLOR)

  local x, y = ui.held(PAD.x, PAD.y, PAD.width, PAD.height)

  if x then
    pad_x, pad_y = x - PAD.x, y - PAD.y
  end

  if ui.pressed(PAD.x, PAD.y, PAD.width, PAD.height, 2) then
    right_clicks += 1
  end

  fillcircle(PAD.x + pad_x, PAD.y + pad_y, 4, 14)
  text("Right clicks: " .. right_clicks, 440, 318, TEXT_COLOR)
end

function _draw()
  clear(0)
  -- Always call this first. It reads the mouse for everything below.
  ui.start()

  ui.bar("Bar", "with text on both sides", 0)
  draw_left()
  draw_middle()
  draw_right()
  ui.status("Status", "Esc: leave")

  -- And this last, because it draws the toast on top.
  ui.finish()
end
