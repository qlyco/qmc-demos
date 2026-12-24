-- Shows: text with a scale, fillcircle, line and os.date.
local CENTER_X = 180
local CENTER_Y = 180
local RADIUS = 140
local FULL_CIRCLE = math.pi * 2

local FACE_COLOR = 1
local MARK_COLOR = 2
local HAND_COLOR = 3
local SECOND_COLOR = 6

local function point_at(part, length)
  -- Zero is at the top, and the hand moves to the right from there.
  local angle = part * FULL_CIRCLE
  return CENTER_X + math.sin(angle) * length, CENTER_Y - math.cos(angle) * length
end

local function draw_hand(part, length, width, hand_color)
  local x, y = point_at(part, length)

  for offset_x = -width, width do
    for offset_y = -width, width do
      line(CENTER_X + offset_x, CENTER_Y + offset_y, x + offset_x, y + offset_y, hand_color)
    end
  end
end

function _update()
  if keyp("escape") then exit() end
end

function _draw()
  local now = os.date("*t")
  local minutes = now.min + now.sec / 60

  clear(0)
  fillcircle(CENTER_X, CENTER_Y, RADIUS, FACE_COLOR)
  circle(CENTER_X, CENTER_Y, RADIUS, HAND_COLOR)

  for hour = 1, 12 do
    local x, y = point_at(hour / 12, RADIUS - 18)
    local label = tostring(hour)
    text(label, x - #label * 4, y - 6, MARK_COLOR)
  end

  draw_hand((now.hour % 12 + minutes / 60) / 12, 70, 2, HAND_COLOR)
  draw_hand(minutes / 60, 105, 1, HAND_COLOR)
  draw_hand(now.sec / 60, 118, 0, SECOND_COLOR)
  fillcircle(CENTER_X, CENTER_Y, 5, SECOND_COLOR)

  text(string.format("%02d:%02d:%02d", now.hour, now.min, now.sec), 360, 140, HAND_COLOR, 4)
  text(tostring(os.date("%A, %d %B %Y")), 362, 200, MARK_COLOR)
end
