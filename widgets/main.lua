-- Shows: everything in ui. Start here if you want to make an app with buttons.
chdir(appdir())

local ui = include("ui")

local TITLE_COLOR = 22
local TEXT_COLOR = 3
local PANEL_COLOR = 24
local PAD = { x = 440, y = 200, width = 176, height = 110 }
local SIZES = { "Small", "Medium", "Large" }
local WEATHERS = { "Sunny", "Rainy", "Snowy" }
local FRUITS = { "Apple", "Banana", "Cherry", "Grape", "Kiwi", "Lemon", "Mango", "Orange", "Peach", "Pear", "Plum" }

local icons = loadsprites("icons.bmp", 16, 16, 32)
local click_count = 0
local is_on = false
local is_loud = true
local size = "Small"
local volume = 40
local fruit = 1
local name = ""
local pad_x, pad_y = 0, 0
local pad_color = 14
local weather = "Sunny"
local is_playing = false

function _update()
  if keyp("escape") and not ui.is_typing() and not ui.is_popup_open() then exit() end
end

local function draw_left()
  text("Button", 24, 24, TITLE_COLOR)

  if ui.button("Click me", 24, 44, 100, 26) then
    click_count += 1
    ui.toast("Clicks: " .. click_count)
  end

  text("Message", 140, 24, TITLE_COLOR)

  if ui.button("Ask me", 140, 44, 64, 26) then
    ui.message_box("Do you like buttons?", {
      { "Yes", function() ui.toast("Me too") end },
      { "No", function() ui.toast("Oh no") end },
    })
  end

  text("Switch", 24, 92, TITLE_COLOR)
  text("Checkbox", 140, 92, TITLE_COLOR)
  is_loud = ui.checkbox("Loud", is_loud, 140, 118)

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

  text("Dropdown", 236, 232, TITLE_COLOR)
  weather = ui.dropdown(WEATHERS, weather, 236, 252, 172)

  text("Icon button", 236, 286, TITLE_COLOR)

  if ui.icon_button(icons, is_playing and 1 or 0, 236, 304, 28, 28) then
    is_playing = not is_playing
  end

  text(is_playing and "Playing" or "Paused", 272, 312, TEXT_COLOR)
end

local function draw_right()
  text("Label", 440, 24, TITLE_COLOR)
  fillrect(440, 44, 176, 94, PANEL_COLOR)
  ui.label(FRUITS[fruit], 440, 44, 176, 94, TEXT_COLOR, table.find(SIZES, size))

  text("Hold, menu", 440, 180, TITLE_COLOR)
  fillrect(PAD.x, PAD.y, PAD.width, PAD.height, PANEL_COLOR)

  local x, y = ui.held(PAD.x, PAD.y, PAD.width, PAD.height)

  if x then
    pad_x, pad_y = x - PAD.x, y - PAD.y
  end

  if ui.pressed(PAD.x, PAD.y, PAD.width, PAD.height, 2) then
    local mouse_x, mouse_y = mouse()

    ui.menu({
      { "Yellow", function() pad_color = 14 end },
      { "Green", function() pad_color = 18 end },
      { "Blue", function() pad_color = 26 end },
    }, mouse_x, mouse_y)
  end

  fillcircle(PAD.x + pad_x, PAD.y + pad_y, 4, pad_color)
  text("Right click for a menu", 440, 318, TEXT_COLOR)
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

  -- And this last, because it draws the toast and what is open on top.
  ui.finish()
end
