-- aoc2024-d16, fast: flat cost arrays over states cell*4+facing and a
-- hand-written binary heap of packed integer keys cost << shift | state.

local WALL = string.byte("#")
local UNSEEN = math.maxinteger

local f = assert(io.open(arg[1], "rb"))
local text = f:read("a")
f:close()

-- Cell c (0-based) lives at grid[c + 1]; state s = c * 4 + d at dist[s + 1].
local width = text:find("[\r\n]") - 1
local grid, size, start, finish = {}, 0, 0, 0
for i = 1, #text do
  local b = text:byte(i)
  if b ~= 10 and b ~= 13 then
    grid[size + 1] = b
    if b == 83 then -- 'S'
      start = size
    elseif b == 69 then -- 'E'
      finish = size
    end
    size = size + 1
  end
end
local states = size * 4
local shift = 0
while (1 << shift) < states do
  shift = shift + 1
end
local mask = (1 << shift) - 1

local heap, len = {}, 0

local function push(key)
  len = len + 1
  local i = len
  while i > 1 do
    local parent = i // 2
    local p = heap[parent]
    if p <= key then
      break
    end
    heap[i] = p
    i = parent
  end
  heap[i] = key
end

local function pop()
  local top = heap[1]
  local last = heap[len]
  heap[len] = nil
  len = len - 1
  local i = 1
  while true do
    local child = 2 * i
    if child > len then
      break
    end
    local c = heap[child]
    if child < len and heap[child + 1] < c then
      child = child + 1
      c = heap[child]
    end
    if c >= last then
      break
    end
    heap[i] = c
    i = child
  end
  if len > 0 then
    heap[i] = last
  end
  return top
end

-- The cheapest cost of every state from the seeds, where a step moves from
-- cell c facing d to c + steps[d + 1].
local function search(seeds, steps)
  local dist = {}
  for s = 1, states do
    dist[s] = UNSEEN
  end
  local function relax(t, next)
    if next < dist[t + 1] then
      dist[t + 1] = next
      push(next << shift | t)
    end
  end
  for _, s in ipairs(seeds) do
    relax(s, 0)
  end
  while len > 0 do
    local key = pop()
    local cost, s = key >> shift, key & mask
    if cost <= dist[s + 1] then
      local c, d = s >> 2, s & 3
      local ahead = c + steps[d + 1]
      if grid[ahead + 1] ~= WALL then
        relax(ahead * 4 + d, cost + 1)
      end
      relax(c * 4 + ((d + 1) & 3), cost + 1000)
      relax(c * 4 + ((d + 3) & 3), cost + 1000)
    end
  end
  return dist
end

local forward = search({ start * 4 }, { 1, width, -1, -width })
local ends = { finish * 4, finish * 4 + 1, finish * 4 + 2, finish * 4 + 3 }
local backward = search(ends, { -1, -width, 1, width })
local best = UNSEEN
for _, s in ipairs(ends) do
  best = math.min(best, forward[s + 1])
end
local tiles = 0
for c = 0, size - 1 do
  for s = c * 4 + 1, c * 4 + 4 do
    local fw, bw = forward[s], backward[s]
    if fw ~= UNSEEN and bw ~= UNSEEN and fw + bw == best then
      tiles = tiles + 1
      break
    end
  end
end
print(string.format("%d %d", best, tiles))
