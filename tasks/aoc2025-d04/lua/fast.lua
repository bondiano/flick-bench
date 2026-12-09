-- aoc2025-d04, fast: flat arrays with a border of empty cells (stride
-- W + 2), so neighbours need no bounds checks; a count array and one
-- preallocated queue.

local f = assert(io.open(arg[1], "rb"))
local text = f:read("a")
f:close()

local w = text:find("\n", 1, true) - 1
local h = #text // (w + 1)
local stride = w + 2
local size = stride * (h + 2)
-- Bordered cell (x, y), both 1-based inside the grid, lives at roll[y * stride + x + 1].
local roll, count, queue = {}, {}, {}
for i = 1, size do
  roll[i], count[i] = 0, 0
end
for y = 1, h do
  local base = (y - 1) * (w + 1)
  for x = 1, w do
    if text:byte(base + x) == 64 then
      roll[y * stride + x + 1] = 1
    end
  end
end
for k = 1, w * h do
  queue[k] = 0
end
local offsets = { -stride - 1, -stride, -stride + 1, -1, 1, stride - 1, stride, stride + 1 }

local tail = 0
for y = 1, h do
  for i = y * stride + 2, y * stride + w + 1 do
    if roll[i] == 1 then
      local c = 0
      for k = 1, 8 do
        c = c + roll[i + offsets[k]]
      end
      count[i] = c
      if c < 4 then
        tail = tail + 1
        queue[tail] = i
      end
    end
  end
end
local accessible = tail
local head = 0
while head < tail do
  head = head + 1
  local i = queue[head]
  roll[i] = 0
  for k = 1, 8 do
    local j = i + offsets[k]
    if roll[j] == 1 then
      local c = count[j] - 1
      count[j] = c
      if c == 3 then
        tail = tail + 1
        queue[tail] = j
      end
    end
  end
end
print(string.format("%d %d", accessible, head))
