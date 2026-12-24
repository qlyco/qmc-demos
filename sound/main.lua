-- Music with sound effects. Change the song with: tracker airship.qsong
chdir(appdir())

local LEFT, TOP = 40, 88
local ROW_HEIGHT = 24
local LIGHT_FRAMES = 15
local VOLUME_STEP = 0.1

local BACKGROUND_COLOR = 24
local TEXT_COLOR = 3
local QUIET_COLOR = 2
local LIT_COLOR = 14

local song = loadsong("airship.qsong")

-- The files are played as they are, and the built-in sounds need a note. 0 is middle C.
local EFFECTS = {
  { label = "Z  coin.wav", button = 4, sound = loadsound("coin.wav") },
  { label = "X  explosion.wav", button = 5, sound = loadsound("explosion.wav") },
  { label = "C  built-in snare", button = 6, sound = loadsound("snare") },
  { label = "V  built-in square wave", button = 7, sound = loadsound("square"), note = 12 },
}

local master_volume = 1
local lit_frames = {}

EFFECTS[4].sound.decay = 0.3
EFFECTS[4].sound.sustain = 0

function _init()
  playsong(song)
end

function _update()
  if keyp("escape") then exit() end

  if keyp("enter") then
    if songposition() then stopsong() else playsong(song) end
  end

  if btnp(2) then master_volume = math.min(master_volume + VOLUME_STEP, 1) end
  if btnp(3) then master_volume = math.max(master_volume - VOLUME_STEP, 0) end

  volume(master_volume)

  for i, effect in EFFECTS do
    lit_frames[i] = math.max((lit_frames[i] or 0) - 1, 0)

    if btnp(effect.button) then
      playsound(effect.sound, 3, effect.note)
      lit_frames[i] = LIGHT_FRAMES
    end
  end
end

function _draw()
  local pattern, row = songposition()
  local position = pattern and string.format("Pattern %d of %d, row %d", pattern, #song.order, row) or "Stopped"

  clear(BACKGROUND_COLOR)
  text("airship.qsong", LEFT, 24, TEXT_COLOR, 2)
  text(position, LEFT, 56, QUIET_COLOR)

  for i, effect in EFFECTS do
    text(effect.label, LEFT, TOP + (i - 1) * ROW_HEIGHT, lit_frames[i] > 0 and LIT_COLOR or TEXT_COLOR)
  end

  text("Enter  music on or off", LEFT, 196, QUIET_COLOR)
  text(string.format("Up, Down  volume %d%%", math.round(master_volume * 100)), LEFT, 212, QUIET_COLOR)
end
