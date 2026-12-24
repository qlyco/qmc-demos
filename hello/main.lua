-- Looks like the start of an old home computer.
local LEFT, TOP = 32, 32
local WIDTH, HEIGHT = 256, 176
local LINE_HEIGHT = 12
local FRAMES_PER_LETTER = 6
local FRAMES_PER_BLINK = 30

local BORDER_COLOR = 27
local SCREEN_COLOR = 25
local TEXT_COLOR = 27
local COMMAND = 'PRINT "HELLO WORLD"'

local frames = 0

function _update()
  if keyp("escape") then exit() end

  frames += 1
end

function _draw()
  local typed_letters = math.min(frames // FRAMES_PER_LETTER, #COMMAND)
  local lines = { "", "      **** HELLO QMC ****", "", "READY.", COMMAND:sub(1, typed_letters) }

  if typed_letters == #COMMAND then
    for _, line in { "HELLO WORLD", "", "READY.", "" } do
      table.insert(lines, line)
    end
  end

  clear(BORDER_COLOR)
  fillrect(LEFT, TOP, WIDTH, HEIGHT, SCREEN_COLOR)

  for i, line in lines do
    text(line, LEFT, TOP + (i - 1) * LINE_HEIGHT, TEXT_COLOR)
  end

  if frames // FRAMES_PER_BLINK % 2 == 0 then
    fillrect(LEFT + #lines[#lines] * 8, TOP + (#lines - 1) * LINE_HEIGHT, 8, LINE_HEIGHT, TEXT_COLOR)
  end
end
