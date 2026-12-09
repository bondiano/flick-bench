-- aoc2025-d04, idiomatic: a set of roll "x,y" keys, a table of neighbour
-- counts and a table as the queue.

local OFFSETS = { { -1, -1 }, { 0, -1 }, { 1, -1 }, { -1, 0 }, { 1, 0 }, { -1, 1 }, { 0, 1 }, { 1, 1 } }

local rolls = {}
local y = 0
for line in io.lines(arg[1]) do
  y = y + 1
  for x = 1, #line do
    if line:sub(x, x) == "@" then
      rolls[x .. "," .. y] = { x, y }
    end
  end
end

-- The keys and positions of the rolls around (x, y).
local function near(x, y)
  local out = {}
  for _, d in ipairs(OFFSETS) do
    local key = (x + d[1]) .. "," .. (y + d[2])
    if rolls[key] then
      out[#out + 1] = key
    end
  end
  return out
end

local counts, queue = {}, {}
for key, p in pairs(rolls) do
  counts[key] = #near(p[1], p[2])
  if counts[key] < 4 then
    queue[#queue + 1] = key
  end
end
local accessible = #queue
local head = 1
while head <= #queue do
  local key = queue[head]
  head = head + 1
  local p = rolls[key]
  rolls[key] = nil
  for _, n in ipairs(near(p[1], p[2])) do
    counts[n] = counts[n] - 1
    if counts[n] == 3 then
      queue[#queue + 1] = n
    end
  end
end
print(string.format("%d %d", accessible, head - 1))
