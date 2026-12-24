-- Shows: playsound and stopsound. There are only 4 channels, so a fifth key at the same time is silent.
local ui = include("ui.lua")

local CHANNELS = 4
local LOUDEST = 127
local MIDDLE = 128
local OCTAVE = 12

local WHITE_KEYS = {
  { key = "a", note = 0 },
  { key = "s", note = 2 },
  { key = "d", note = 4 },
  { key = "f", note = 5 },
  { key = "g", note = 7 },
  { key = "h", note = 9 },
  { key = "j", note = 11 },
  { key = "k", note = 12 },
}
local BLACK_KEYS = {
  { key = "w", note = 1, place = 1 },
  { key = "e", note = 3, place = 2 },
  { key = "t", note = 6, place = 4 },
  { key = "y", note = 8, place = 5 },
  { key = "u", note = 10, place = 6 },
}

local KEYS_LEFT = 120
local KEYS_TOP = 180
local WHITE_WIDTH = 50
local WHITE_HEIGHT = 130
local BLACK_WIDTH = 30
local BLACK_HEIGHT = 75

local BACKGROUND_COLOR = 24
local TEXT_COLOR = 3
local WHITE_COLOR = 3
local BLACK_COLOR = 0
local PRESSED_COLOR = 14
local WAVE_COLOR = 22
local EMPTY_COLOR = 25

local WAVES = { "Square", "Triangle", "Saw", "Sine", "Noise" }

local wave = WAVES[1]
local sounds = {}
local octave = 0
local keys = {}
local channels = {}

local function release(piano_key)
  if piano_key.channel then
    stopsound(piano_key.channel)
    channels[piano_key.channel] = nil
    piano_key.channel = nil
  end
end

local function press(piano_key)
  piano_key.channel = playsound(sounds[wave], nil, piano_key.note + octave * OCTAVE)

  if piano_key.channel then
    channels[piano_key.channel] = piano_key
  end
end

local function draw_key(piano_key, x, width, height, normal_color, text_color)
  local color = piano_key.channel and PRESSED_COLOR or normal_color

  fillrect(x, KEYS_TOP, width, height, color)
  rect(x, KEYS_TOP, width, height, BLACK_COLOR)
  text(piano_key.key:upper(), x + width // 2 - 3, KEYS_TOP + height - 20, text_color)
end

local function draw_keys()
  for i, piano_key in WHITE_KEYS do
    draw_key(piano_key, KEYS_LEFT + (i - 1) * WHITE_WIDTH, WHITE_WIDTH, WHITE_HEIGHT, WHITE_COLOR, BLACK_COLOR)
  end

  for _, piano_key in BLACK_KEYS do
    local x = KEYS_LEFT + piano_key.place * WHITE_WIDTH - BLACK_WIDTH // 2
    draw_key(piano_key, x, BLACK_WIDTH, BLACK_HEIGHT, BLACK_COLOR, piano_key.channel and BLACK_COLOR or WHITE_COLOR)
  end
end

local function draw_channels()
  for channel = 0, CHANNELS - 1 do
    local x = KEYS_LEFT + channel * 100
    local piano_key = channels[channel]

    text("Channel " .. channel, x, 120, TEXT_COLOR)
    fillrect(x, 138, 90, 20, piano_key and WAVE_COLOR or EMPTY_COLOR)

    if piano_key then
      text(piano_key.key:upper(), x + 41, 142, BLACK_COLOR)
    end
  end
end

local function draw_wave()
  local samples = sounds[wave].samples
  local before

  for x = 0, 199 do
    local sample = samples:byte(x % #samples + 1)
    local y = 70 - (sample - MIDDLE) / LOUDEST * 24

    line(320 + x, before or y, 321 + x, y, WAVE_COLOR)
    before = y
  end
end

local function draw_wave_buttons()
  for i, name in WAVES do
    local column, row = (i - 1) % 3, (i - 1) // 3

    if ui.button(name, KEYS_LEFT + column * 66, 42 + row * 30, 62, 24, { is_selected = name == wave }) then
      wave = name
    end
  end
end

function _init()
  for _, name in WAVES do
    sounds[name] = loadsound(name:lower())
  end

  for _, group in { WHITE_KEYS, BLACK_KEYS } do
    for _, piano_key in group do
      table.insert(keys, piano_key)
    end
  end
end

function _update()
  if keyp("escape") then exit() end
  if btnp(2) then octave = math.min(octave + 1, 3) end
  if btnp(3) then octave = math.max(octave - 1, -3) end

  for _, piano_key in keys do
    if not key(piano_key.key) then
      release(piano_key)
    elseif keyp(piano_key.key) and not piano_key.channel then
      press(piano_key)
    end
  end
end

function _draw()
  clear(BACKGROUND_COLOR)
  ui.start()
  draw_wave_buttons()
  draw_wave()
  draw_channels()
  draw_keys()
  text("Play with the letters on the keys   Up and Down: octave " .. octave, KEYS_LEFT, 330, TEXT_COLOR)
end
