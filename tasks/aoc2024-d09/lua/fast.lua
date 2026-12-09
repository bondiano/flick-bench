-- aoc2024-d09, fast: two pointers over a flat block array for part 1; for
-- part 2, nine hand-written binary min-heaps of gap starts in one flat
-- array, heap k (gaps of length exactly k) in heap[base(k) + 1 .. base(k) + size[k]].

local f = assert(io.open(arg[1], "rb"))
local text = f:read("a")
f:close()
local n = (text:find("\n", 1, true) or #text + 1) - 1

-- digits[i] and starts[i] are 0-based by position i.
local digits, starts = {}, {}
local total = 0
for i = 0, n - 1 do
  local d = text:byte(i + 1) - 48
  digits[i], starts[i] = d, total
  total = total + d
end

-- Part 1: blocks[p] (0-based) is the file at p or -1; positions >= right are consumed.
local blocks = {}
for p = 0, total - 1 do
  blocks[p] = -1
end
for i = 0, n - 1, 2 do
  local id = i // 2
  for p = starts[i], starts[i] + digits[i] - 1 do
    blocks[p] = id
  end
end
local part1 = 0
local left, right = 0, total
while left < right do
  local id = blocks[left]
  if id >= 0 then
    part1 = part1 + left * id
  else
    right = right - 1
    while right > left and blocks[right] < 0 do
      right = right - 1
    end
    if right == left then
      break
    end
    part1 = part1 + left * blocks[right]
  end
  left = left + 1
end

-- Part 2.
local cap = n // 2 + 1
local heap, size = {}, {}
for k = 1, 9 do
  size[k] = 0
end
for i = 1, 9 * cap do
  heap[i] = 0
end

local function push(k, v)
  local base = (k - 1) * cap
  local j = size[k]
  size[k] = j + 1
  while j > 0 do
    local p = (j - 1) // 2
    local pv = heap[base + p + 1]
    if pv <= v then
      break
    end
    heap[base + j + 1] = pv
    j = p
  end
  heap[base + j + 1] = v
end

-- Removes the smallest start of heap k, which is not empty.
local function pop(k)
  local base = (k - 1) * cap
  local m = size[k] - 1
  size[k] = m
  local v = heap[base + m + 1]
  local j = 0
  while true do
    local c = 2 * j + 1
    if c >= m then
      break
    end
    local cv = heap[base + c + 1]
    if c + 1 < m then
      local c2 = heap[base + c + 2]
      if c2 < cv then
        c, cv = c + 1, c2
      end
    end
    if cv >= v then
      break
    end
    heap[base + j + 1] = cv
    j = c
  end
  heap[base + j + 1] = v
end

for i = 1, n - 1, 2 do
  if digits[i] > 0 then
    push(digits[i], starts[i])
  end
end
local part2 = 0
for i = (n - 1) // 2 * 2, 0, -2 do
  local len, start = digits[i], starts[i]
  local best, best_k = start, 0
  for k = len, 9 do
    if size[k] > 0 then
      local top = heap[(k - 1) * cap + 1]
      if top < best then
        best, best_k = top, k
      end
    end
  end
  if best_k > 0 then
    pop(best_k)
    if best_k > len then
      push(best_k - len, best + len)
    end
    start = best
  end
  part2 = part2 + (i // 2) * (len * start + len * (len - 1) // 2)
end
print(string.format("%d %d", part1, part2))
