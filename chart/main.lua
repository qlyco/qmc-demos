-- Shows: a script that draws into the command line. The chart stays there like normal text.
local BAR_HEIGHT = 12
local BAR_LEFT = 80
local BAR_WIDTH = 480
local BAR_COLOR = 21
local VALUE_COLOR = 2

local values = {}
local highest = 0

for _, argument in args do
  local label, number = argument:match("^([^=]+)=(%d+%.?%d*)$")

  if not label then
    print("usage: chart <name=number> ...")
    exit(1)
  end

  table.insert(values, { label = label, number = tonumber(number) })
end

if #values == 0 then
  print("Try: chart apples=12 pears=7 plums=20")
  values = {
    { label = "apples", number = 12 },
    { label = "pears", number = 7 },
    { label = "plums", number = 20 },
  }
end

for _, value in values do
  highest = math.max(highest, value.number)
end

for _, value in values do
  -- Printing first makes sure that there is room for the bar.
  print(value.label:sub(1, 9))

  local _, bottom = cursor()
  local width = highest > 0 and value.number / highest * BAR_WIDTH or 0

  fillrect(BAR_LEFT, bottom - BAR_HEIGHT + 1, width, BAR_HEIGHT - 2, BAR_COLOR)
  text(tostring(value.number), BAR_LEFT + width + 8, bottom - BAR_HEIGHT, VALUE_COLOR)
end
