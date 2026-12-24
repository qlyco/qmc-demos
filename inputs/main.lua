-- Shows: key, keyp, btn, readtext and mouse.
local KEY_NAMES = { "left", "right", "up", "down", "space", "enter", "shift", "ctrl", "alt", "tab" }
local BUTTON_NAMES = { "left", "right", "up", "down", "Z", "X" }
local MOUSE_NAMES = { "left", "right", "middle" }
local MAX_TEXT = 60

local OFF_COLOR = 1
local ON_COLOR = 17
local TEXT_COLOR = 3
local TITLE_COLOR = 22

local typed = ""
local press_counts = {}
local wheel_total = 0

local function draw_light(label, x, y, is_on)
  fillrect(x, y, 56, 24, is_on and ON_COLOR or OFF_COLOR)
  text(label, x + 28 - #label * 4, y + 6, TEXT_COLOR)
end

function _update()
  if keyp("escape") then exit() end

  for _, name in KEY_NAMES do
    if keyp(name) then
      press_counts[name] = (press_counts[name] or 0) + 1
    end
  end

  typed = typed .. readtext()

  if keyp("backspace") then
    typed = ""
  end

  if (utf8.len(typed) or #typed) > MAX_TEXT then
    typed = ""
  end

  local _, _, _, wheel = mouse()
  wheel_total += wheel
end

function _draw()
  clear(0)

  text("key: held down now, keyp: how often it was pressed", 20, 16, TITLE_COLOR)

  for i, name in KEY_NAMES do
    local x = 20 + (i - 1) * 60
    draw_light(name, x, 34, key(name))
    text(tostring(press_counts[name] or 0), x + 24, 64, TEXT_COLOR)
  end

  text("btn: the six game buttons", 20, 96, TITLE_COLOR)

  for i, name in BUTTON_NAMES do
    draw_light(name, 20 + (i - 1) * 60, 114, btn(i - 1))
  end

  text("readtext: type something, Backspace clears it", 20, 160, TITLE_COLOR)
  text(typed .. "_", 20, 178, TEXT_COLOR)

  local x, y, buttons = mouse()

  text("mouse: position, buttons and wheel", 20, 216, TITLE_COLOR)
  text(string.format("x %d  y %d  wheel %d", x, y, wheel_total), 20, 234, TEXT_COLOR)

  for i, name in MOUSE_NAMES do
    draw_light(name, 20 + (i - 1) * 60, 254, bit32.btest(buttons, 2 ^ (i - 1)))
  end

  line(x - 12, y, x + 12, y, 14)
  line(x, y - 12, x, y + 12, 14)
end
