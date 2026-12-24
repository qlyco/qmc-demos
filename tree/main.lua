-- Shows: a script with ls and fstat.
local FOLDER_COLOR = 26
local LINE_COLOR = 1

local file_count = 0
local folder_count = 0

local function show_folder(path, indent)
  for _, name in ls(path) do
    local full_name = path .. "/" .. name
    local kind, size = fstat(full_name)

    color(LINE_COLOR)
    write(indent .. "- ")

    if kind == "folder" then
      folder_count += 1
      color(FOLDER_COLOR)
      print(name .. "/")
      show_folder(full_name, indent .. "  ")
    else
      file_count += 1
      color()
      print(name, "(" .. (size or 0) .. " bytes)")
    end
  end
end

local start = fullpath(args[1] or ".")

print(start)
show_folder(start, "")
color()
print(folder_count .. " folders, " .. file_count .. " files")
