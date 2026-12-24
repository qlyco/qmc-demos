-- Shows: a script with write, sleep and color.
local TEXT = args[1] or "Hello! This is a script. It runs from top to bottom, and sleep makes it wait."
local LETTER_TIME = 0.03
local PAUSE_TIME = 0.3
local TEXT_COLOR = 18
local COUNT_COLOR = 6

color(TEXT_COLOR)

for letter in TEXT:gmatch(utf8.charpattern) do
  write(letter)
  sleep(letter:match("[%.!,]") and PAUSE_TIME or LETTER_TIME)
end

print()
color(COUNT_COLOR)

for number = 3, 1, -1 do
  write(number .. "... ")
  sleep(1)
end

print("Done")
