-- aoc2025-d08, idiomatic: pairs as { dist, i, j } tables sorted by
-- (dist, i, j) with table.sort, then a union-find with path compression and
-- union by size. Lua 5.4 integers are 64-bit.

local boxes = {}
for line in io.lines(arg[1]) do
  local x, y, z = line:match("(%d+),(%d+),(%d+)")
  if x then
    boxes[#boxes + 1] = { tonumber(x), tonumber(y), tonumber(z) }
  end
end
local n = #boxes

local box_pairs = {}
for i = 1, n do
  local a = boxes[i]
  for j = i + 1, n do
    local b = boxes[j]
    local dx, dy, dz = a[1] - b[1], a[2] - b[2], a[3] - b[3]
    box_pairs[#box_pairs + 1] = { dx * dx + dy * dy + dz * dz, i, j }
  end
end
table.sort(box_pairs, function(p, q)
  if p[1] ~= q[1] then
    return p[1] < q[1]
  elseif p[2] ~= q[2] then
    return p[2] < q[2]
  end
  return p[3] < q[3]
end)

local parent, size, count = {}, {}, n
for i = 1, n do
  parent[i], size[i] = i, 1
end

local function find(i)
  if parent[i] ~= i then
    parent[i] = find(parent[i])
  end
  return parent[i]
end

-- Joins the circuits of a and b; whether they were different.
local function union(a, b)
  a, b = find(a), find(b)
  if a == b then
    return false
  end
  if size[a] < size[b] then
    a, b = b, a
  end
  parent[b] = a
  size[a] = size[a] + size[b]
  count = count - 1
  return true
end

-- The product of the sizes of the three largest circuits.
local function top3()
  local sizes = {}
  for i = 1, n do
    if parent[i] == i then
      sizes[#sizes + 1] = size[i]
    end
  end
  table.sort(sizes, function(a, b) return a > b end)
  return sizes[1] * sizes[2] * sizes[3]
end

local part1, part2 = 0, 0
for k, p in ipairs(box_pairs) do
  if k == n + 1 then
    part1 = top3()
  end
  local i, j = p[2], p[3]
  if union(i, j) and count == 1 then
    part2 = boxes[i][1] * boxes[j][1]
    break
  end
end
print(string.format("%d %d", part1, part2))
