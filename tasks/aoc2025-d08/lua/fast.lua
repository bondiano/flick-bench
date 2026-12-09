-- aoc2025-d08, fast: every pair packed into one 64-bit integer key
-- (distance << 22 | i << 11 | j, with 0-based i and j) in a flat array
-- sorted in place; flat parent and size arrays.

local f = assert(io.open(arg[1], "rb"))
local text = f:read("a")
f:close()
local coords = {}
for v in text:gmatch("%d+") do
  coords[#coords + 1] = tonumber(v)
end
local n = #coords // 3
assert(n <= 2048, "at most 2048 boxes")

local keys, m = {}, 0
for i = 0, n - 1 do
  local x, y, z = coords[3 * i + 1], coords[3 * i + 2], coords[3 * i + 3]
  local tag = i << 11
  for j = i + 1, n - 1 do
    local dx, dy, dz = x - coords[3 * j + 1], y - coords[3 * j + 2], z - coords[3 * j + 3]
    m = m + 1
    keys[m] = (dx * dx + dy * dy + dz * dz) << 22 | tag | j
  end
end
table.sort(keys)

local parent, size = {}, {}
for i = 0, n - 1 do
  parent[i], size[i] = i, 1
end

local function find(i)
  local root = i
  while parent[root] ~= root do
    root = parent[root]
  end
  while parent[i] ~= root do
    parent[i], i = root, parent[i]
  end
  return root
end

local circuits, part1, part2 = n, 0, 0
for k = 1, m do
  if k == n + 1 then
    local t1, t2, t3 = 0, 0, 0
    for r = 0, n - 1 do
      if parent[r] == r then
        local s = size[r]
        if s > t1 then
          t1, t2, t3 = s, t1, t2
        elseif s > t2 then
          t2, t3 = s, t2
        elseif s > t3 then
          t3 = s
        end
      end
    end
    part1 = t1 * t2 * t3
  end
  local key = keys[k]
  local i, j = key >> 11 & 2047, key & 2047
  local a, b = find(i), find(j)
  if a ~= b then
    if size[a] < size[b] then
      a, b = b, a
    end
    parent[b] = a
    size[a] = size[a] + size[b]
    circuits = circuits - 1
    if circuits == 1 then
      part2 = coords[3 * i + 1] * coords[3 * j + 1]
      break
    end
  end
end
print(string.format("%d %d", part1, part2))
