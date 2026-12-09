-- aoc2024-d06, idiomatic: a grid of character rows, sets keyed by "x,y" and "x,y,dir" strings.

local DIRS = { { 0, -1 }, { 1, 0 }, { 0, 1 }, { -1, 0 } }

local function read_grid(path)
  local grid = {}
  for line in io.lines(path) do
    line = line:gsub("\r$", "")
    local row = {}
    for ch in line:gmatch(".") do
      row[#row + 1] = ch
    end
    grid[#grid + 1] = row
  end
  return grid
end

-- Cells visited by the walk as a map from "x,y" to {x, y}, or nil when the walk loops.
local function walk(grid, sx, sy, ex, ey)
  local height, width = #grid, #grid[1]
  local x, y, dir = sx, sy, 1
  local visited, states = {}, {}
  while true do
    local key = x .. "," .. y
    if not visited[key] then
      visited[key] = { x, y }
    end
    local state = key .. "," .. dir
    if states[state] then
      return nil
    end
    states[state] = true
    local nx, ny = x + DIRS[dir][1], y + DIRS[dir][2]
    if nx < 1 or ny < 1 or nx > width or ny > height then
      return visited
    end
    if (nx == ex and ny == ey) or grid[ny][nx] == "#" then
      dir = dir % 4 + 1
    else
      x, y = nx, ny
    end
  end
end

local grid = read_grid(arg[1])
local sx, sy
for y, row in ipairs(grid) do
  for x, ch in ipairs(row) do
    if ch == "^" then
      sx, sy = x, y
    end
  end
end

local path = walk(grid, sx, sy)
local cells, loops = 0, 0
for _, cell in pairs(path) do
  cells = cells + 1
  local x, y = cell[1], cell[2]
  if not (x == sx and y == sy) and walk(grid, sx, sy, x, y) == nil then
    loops = loops + 1
  end
end
print(string.format("%d %d", cells, loops))
