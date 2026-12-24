-- Shows: coroutines. Each robot follows its own list of steps, written like a script,
-- and all of them move at the same time.
local FRAMES_PER_SECOND = 60
local SPEED = 2
local ROBOT_SIZE = 20
local TEXT_COLOR = 3

local robots = {}

local function wait_frames(count)
  for _ = 1, count do
    coroutine.yield()
  end
end

local function go_to(robot, x, y)
  while math.abs(robot.x - x) > SPEED or math.abs(robot.y - y) > SPEED do
    robot.x += math.clamp(x - robot.x, -SPEED, SPEED)
    robot.y += math.clamp(y - robot.y, -SPEED, SPEED)
    coroutine.yield()
  end
end

local function say(robot, message)
  robot.message = message
  wait_frames(FRAMES_PER_SECOND)
  robot.message = nil
end

local function guard(robot)
  while true do
    go_to(robot, 100, 80)
    say(robot, "All clear")
    go_to(robot, 540, 80)
    say(robot, "Nobody here")
  end
end

local function walker(robot)
  while true do
    go_to(robot, 120, 160)
    go_to(robot, 520, 160)
    go_to(robot, 520, 300)
    go_to(robot, 120, 300)
    say(robot, "One more round!")
  end
end

local function dreamer(robot)
  while true do
    say(robot, "Zzz...")
    wait_frames(FRAMES_PER_SECOND)
    go_to(robot, math.random(200, 440), math.random(190, 270))
  end
end

local function add_robot(steps, x, y, number)
  local robot = { x = x, y = y, color = number }

  robot.thread = coroutine.create(steps)
  table.insert(robots, robot)
end

add_robot(guard, 320, 80, 6)
add_robot(walker, 120, 300, 18)
add_robot(dreamer, 320, 230, 26)

function _update()
  if keyp("escape") then exit() end

  for _, robot in robots do
    -- Every robot continues until its next yield.
    local is_ok, problem = coroutine.resume(robot.thread, robot)

    if not is_ok then
      error(problem)
    end
  end
end

function _draw()
  clear(0)
  text("Three robots, three coroutines", 8, 8, 2)

  for _, robot in robots do
    local left = robot.x - ROBOT_SIZE / 2
    local top = robot.y - ROBOT_SIZE / 2

    fillrect(left, top, ROBOT_SIZE, ROBOT_SIZE, robot.color)
    fillrect(left + 4, top + 5, 4, 4, 0)
    fillrect(left + 12, top + 5, 4, 4, 0)
    line(robot.x, top, robot.x, top - 5, robot.color)

    if robot.message then
      text(robot.message, robot.x - #robot.message * 4, top - 20, TEXT_COLOR)
    end
  end
end
