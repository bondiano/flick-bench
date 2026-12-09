-- aoc2024-d16, idiomatic: a small binary heap of {cost, x, y, dir} entries (Lua
-- has no priority queue) and tables keyed by "x,y,dir" strings.

-- East, south, west, north: turning right adds 1.
local DIRS = { { 1, 0 }, { 0, 1 }, { -1, 0 }, { 0, -1 } }

local function heap_push(heap, item)
  heap[#heap + 1] = item
  local i = #heap
  while i > 1 do
    local parent = i // 2
    if heap[parent][1] <= heap[i][1] then
      break
    end
    heap[parent], heap[i] = heap[i], heap[parent]
    i = parent
  end
end

local function heap_pop(heap)
  local top = heap[1]
  heap[1] = heap[#heap]
  heap[#heap] = nil
  local i, n = 1, #heap
  while true do
    local l, r, m = 2 * i, 2 * i + 1, i
    if l <= n and heap[l][1] < heap[m][1] then
      m = l
    end
    if r <= n and heap[r][1] < heap[m][1] then
      m = r
    end
    if m == i then
      break
    end
    heap[m], heap[i] = heap[i], heap[m]
    i = m
  end
  return top
end

local function key(x, y, dir)
  return x .. "," .. y .. "," .. dir
end

-- The cheapest cost of every reachable state from the seeds, keyed by
-- "x,y,dir"; sign is 1 for steps forward and -1 for steps backward.
local function search(grid, seeds, sign)
  local dist, queue = {}, {}
  local function relax(x, y, dir, cost)
    local k = key(x, y, dir)
    local old = dist[k]
    if old == nil or cost < old then
      dist[k] = cost
      heap_push(queue, { cost, x, y, dir })
    end
  end
  for _, s in ipairs(seeds) do
    relax(s[1], s[2], s[3], 0)
  end
  while #queue > 0 do
    local cost, x, y, dir = table.unpack(heap_pop(queue))
    if cost <= dist[key(x, y, dir)] then
      relax(x, y, dir % 4 + 1, cost + 1000)
      relax(x, y, (dir + 2) % 4 + 1, cost + 1000)
      local nx, ny = x + sign * DIRS[dir][1], y + sign * DIRS[dir][2]
      if grid[ny][nx] ~= "#" then
        relax(nx, ny, dir, cost + 1)
      end
    end
  end
  return dist
end

local grid = {}
local sx, sy, ex, ey
for line in io.lines(arg[1]) do
  line = line:gsub("\r$", "")
  local row = {}
  for ch in line:gmatch(".") do
    row[#row + 1] = ch
    if ch == "S" then
      sx, sy = #row, #grid + 1
    elseif ch == "E" then
      ex, ey = #row, #grid + 1
    end
  end
  grid[#grid + 1] = row
end

local forward = search(grid, { { sx, sy, 1 } }, 1)
local ends = {}
for dir = 1, 4 do
  ends[dir] = { ex, ey, dir }
end
local backward = search(grid, ends, -1)
local best = math.huge
for _, s in ipairs(ends) do
  best = math.min(best, forward[key(s[1], s[2], s[3])] or math.huge)
end
local tiles, count = {}, 0
for k, f in pairs(forward) do
  local b = backward[k]
  if b and f + b == best then
    local cell = k:match("^(%-?%d+,%-?%d+)")
    if not tiles[cell] then
      tiles[cell] = true
      count = count + 1
    end
  end
end
print(string.format("%d %d", best, count))
