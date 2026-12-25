-- Shows: playsong, songposition and volume. The song is airship.qsong, change it with: tracker airship.qsong
chdir(appdir())

local ui = include("ui")

local CHANNELS = 4
local ROWS = 32
local CELL_BYTES = 3
local NOTE_OFF = 1
local BAR_LEFT = 130
local BAR_WIDTH = 330
local BAR_HEIGHT = 30
local BAR_STEP = 48
local BAR_FADE = 0.93

local BACKGROUND_COLOR = 24
local TEXT_COLOR = 3
local QUIET_COLOR = 2
local EMPTY_COLOR = 25
local NOTE_COLOR = 22
local EFFECT_COLOR = 14

local song = loadsong("airship.qsong")
local coin = loadsound("coin.wav")
local explosion = loadsound("explosion.wav")

local bars = {}
local volumes = { 100, 100, 100, 100 }
local master_volume = 100
local last_row = nil

local function light_bar(channel, name, color, width)
  bars[channel + 1] = { name = name, color = color, width = width }
end

local function play_effect(sound, name)
  local channel = playsound(sound, CHANNELS - 1)

  if channel then
    light_bar(channel, name, EFFECT_COLOR, 1)
  end
end

local function show_notes(place, row)
  local pattern = song.patterns[song.order[place]]

  for channel = 0, CHANNELS - 1 do
    local start = (row * CHANNELS + channel) * CELL_BYTES + 1
    local note, instrument = pattern:byte(start, start + 1)
    local bar = bars[channel + 1]
    local is_effect = bar.color == EFFECT_COLOR and bar.width > 0.3

    if note > NOTE_OFF and not is_effect then
      light_bar(channel, song.instruments[instrument].path, NOTE_COLOR, 1)
    end
  end
end

function _init()
  for i = 1, CHANNELS do
    bars[i] = { name = "", color = NOTE_COLOR, width = 0 }
  end

  playsong(song)
end

function _update()
  if keyp("escape") then exit() end
  if keyp("c") then play_effect(coin, "coin.wav") end
  if keyp("e") then play_effect(explosion, "explosion.wav") end

  local place, row = songposition()

  if row and row ~= last_row then
    show_notes(place, row)
  end

  last_row = row

  for _, bar in bars do
    bar.width *= BAR_FADE
  end
end

local function draw_channels()
  for i, bar in bars do
    local y = 80 + (i - 1) * BAR_STEP
    local value = ui.slider("channel" .. i, 480, y + 7, 110, volumes[i], 0, 100)

    text("Channel " .. i - 1, 40, y + 9, TEXT_COLOR)
    fillrect(BAR_LEFT, y, BAR_WIDTH, BAR_HEIGHT, EMPTY_COLOR)
    fillrect(BAR_LEFT, y, BAR_WIDTH * bar.width * volumes[i] / 100, BAR_HEIGHT, bar.color)
    text(bar.name, BAR_LEFT + 8, y + 9, TEXT_COLOR)

    if value ~= volumes[i] then
      volumes[i] = value
      volume(value / 100, i - 1)
    end
  end
end

function _draw()
  local place, row = songposition()

  clear(BACKGROUND_COLOR)
  ui.start()
  text("airship.qsong", 40, 26, TEXT_COLOR, 2)

  if row then
    text(string.format("Pattern %d of %d, row %02d of %d", place, #song.order, row, ROWS), BAR_LEFT + 130, 32, QUIET_COLOR)
  end

  text("Volume", 480, 60, TEXT_COLOR)
  draw_channels()
  text("Master", 40, 290, TEXT_COLOR)

  local value = ui.slider("master", BAR_LEFT, 288, 200, master_volume, 0, 100)

  if value ~= master_volume then
    master_volume = value
    volume(value / 100)
  end

  text("C: coin   E: explosion   They replace the drums on channel 3", 40, 326, TEXT_COLOR)
end
