-- Shows: pixel, fillrect and simple 3D math.
local CENTER_X = 320
local CENTER_Y = 180
local STAR_COUNT = 900
local SPREAD = 400
local MAX_DISTANCE = 400
local ZOOM = 250
local BIG_STAR_DISTANCE = 120
local MAX_SPEED = 12

local stars = {}
local speed = 3

local function reset(star, distance)
  star.x = math.random(-SPREAD, SPREAD)
  star.y = math.random(-SPREAD, SPREAD)
  star.distance = distance
end

for i = 1, STAR_COUNT do
  stars[i] = {}
  reset(stars[i], math.random(1, MAX_DISTANCE))
end

function _update()
  if keyp("escape") then exit() end
  if btnp(2) then speed = math.min(MAX_SPEED, speed + 1) end
  if btnp(3) then speed = math.max(0, speed - 1) end

  for _, star in stars do
    star.distance -= speed

    if star.distance <= 1 then
      reset(star, MAX_DISTANCE)
    end
  end
end

function _draw()
  clear(0)

  for _, star in stars do
    -- Things that are further away move closer to the center.
    local x = CENTER_X + star.x / star.distance * ZOOM
    local y = CENTER_Y + star.y / star.distance * ZOOM
    local shade = 3 - math.floor(star.distance / MAX_DISTANCE * 3)

    if star.distance < BIG_STAR_DISTANCE then
      fillrect(x, y, 2, 2, shade)
    else
      pixel(x, y, shade)
    end
  end

  text("Speed " .. speed .. "  Up and down to change it", 8, 344, 2)
end
