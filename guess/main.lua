-- Shows: a script with input, print and color.
local HIGHEST = 100
local GOOD_COLOR = 18
local HINT_COLOR = 14

local secret = math.random(1, HIGHEST)
local tries = 0

print("I picked a number from 1 to " .. HIGHEST .. ". Can you guess it?")

while true do
  local guess = tonumber(input("Your guess: "))

  if guess == nil then
    print("Type a number, or press Ctrl+C to stop")
  else
    tries += 1

    if guess == secret then
      color(GOOD_COLOR)
      print("Yes! You needed " .. tries .. (tries == 1 and " try." or " tries."))
      exit()
    end

    color(HINT_COLOR)
    print(guess < secret and "Too low" or "Too high")
    color()
  end
end
