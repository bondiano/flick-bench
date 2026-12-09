-- aoc2024-d20, fast: distances in a flat array with a margin of wall cells
-- around the grid, scanned with precomputed diamond offsets.

local MIN_SAVING = 100
local MARGIN = 20 -- the largest shortcut radius: no diamond leaves the array
local WALL = -1
local UNSEEN = math.maxinteger

local f = assert(io.open(arg[1], "rb"))
local text = f:read("a")
f:close()

-- Bordered position i (0-based) lives at dist[i + 1].
local n = text:find("\n", 1, true) - 1
local rows = #text // (n + 1)
local width = n + 2 * MARGIN
local dist = {}
for i = 1, width * (rows + 2 * MARGIN) do
  dist[i] = WALL
end
local start, finish = 0, 0
for y = 0, rows - 1 do
  for x = 0, n - 1 do
    local c = text:byte(y * (n + 1) + x + 1)
    if c ~= 35 then -- '#'
      local i = (y + MARGIN) * width + x + MARGIN + 1
      dist[i] = UNSEEN
      if c == 83 then -- 'S'
        start = i
      elseif c == 69 then -- 'E'
        finish = i
      end
    end
  end
end

local steps = { 1, width, -1, -width }
local track, len = { start }, 1
local cur = start
dist[cur] = 0
while cur ~= finish do
  for j = 1, 4 do
    local next = cur + steps[j]
    if dist[next] == UNSEEN then
      dist[next] = dist[cur] + 1
      cur = next
      break
    end
  end
  len = len + 1
  track[len] = cur
end

-- The number of shortcuts of at most `radius` steps saving at least
-- MIN_SAVING; walls hold -1, so they never save enough.
local function shortcuts(radius)
  local delta, length, k = {}, {}, 0
  for dy = -radius, radius do
    local rest = radius - math.abs(dy)
    for dx = -rest, rest do
      k = k + 1
      delta[k] = dy * width + dx
      length[k] = math.abs(dx) + math.abs(dy)
    end
  end
  local count = 0
  for t = 1, len do
    local a = track[t]
    local least = dist[a] + MIN_SAVING
    for j = 1, k do
      if dist[a + delta[j]] - length[j] >= least then
        count = count + 1
      end
    end
  end
  return count
end

print(string.format("%d %d", shortcuts(2), shortcuts(20)))
