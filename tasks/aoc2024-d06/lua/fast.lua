-- aoc2024-d06, fast: flat byte grid, direction bit sets with generation stamps.

local WALL, FREE = string.byte("#"), string.byte(".")
local DX = { [0] = 0, 1, 0, -1 }
local DY = { [0] = -1, 0, 1, 0 }

local f = assert(io.open(arg[1], "rb"))
local text = f:read("a")
f:close()

-- Cell (x, y), both 0-based, lives at grid[y * width + x + 1].
local width = text:find("[\r\n]") - 1
local grid, size, start = {}, 0, 0
for i = 1, #text do
  local b = text:byte(i)
  if b ~= 10 and b ~= 13 then
    size = size + 1
    grid[size] = b
    if b == 94 then -- '^'
      start = size
    end
  end
end
local height = size // width

-- stamp[i] == generation marks cell i as seen in this walk; dirs[i] holds its direction bits.
local stamp, dirs = {}, {}
for i = 1, size do
  stamp[i], dirs[i] = 0, 0
end
local generation = 0

-- Walks from the start; false when it loops. Appends first visits to path when given.
local function run(path)
  generation = generation + 1
  local g = generation
  local x, y, d = (start - 1) % width, (start - 1) // width, 0
  local i = start
  local n = 0
  while true do
    if stamp[i] ~= g then
      stamp[i] = g
      dirs[i] = 0
      if path then
        n = n + 1
        path[n] = i
      end
    end
    local bit = 1 << d
    local seen = dirs[i]
    if seen & bit ~= 0 then
      return false
    end
    dirs[i] = seen | bit
    local nx, ny = x + DX[d], y + DY[d]
    if nx < 0 or ny < 0 or nx >= width or ny >= height then
      return true
    end
    local ni = ny * width + nx + 1
    if grid[ni] == WALL then
      d = (d + 1) & 3
    else
      x, y, i = nx, ny, ni
    end
  end
end

local path = {}
run(path)
local loops = 0
for k = 1, #path do
  local c = path[k]
  if c ~= start then
    grid[c] = WALL
    if not run(nil) then
      loops = loops + 1
    end
    grid[c] = FREE
  end
end
print(string.format("%d %d", #path, loops))
