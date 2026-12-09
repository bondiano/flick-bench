-- aoc2025-d09, idiomatic: compressed coordinates with a table from coordinate
-- to index, cell flags and prefix sums as tables of rows, and every pair of red
-- tiles.

-- The sorted distinct values c and c + 1 of the coordinates c, and the 1-based
-- index of each: compressed cell i is the tile range values[i] .. values[i + 1] - 1.
local function compress(coords)
  local seen, values = {}, {}
  for _, c in ipairs(coords) do
    for _, v in ipairs({ c, c + 1 }) do
      if not seen[v] then
        seen[v] = true
        values[#values + 1] = v
      end
    end
  end
  table.sort(values)
  local index = {}
  for i, v in ipairs(values) do
    index[v] = i
  end
  return values, index
end

local red, cx, cy = {}, {}, {}
for line in io.lines(arg[1]) do
  local x, y = line:match("(%d+),(%d+)")
  if x then
    red[#red + 1] = { x = tonumber(x), y = tonumber(y) }
    cx[#cx + 1], cy[#cy + 1] = red[#red].x, red[#red].y
  end
end
local n = #red
local xs, x_index = compress(cx)
local ys, y_index = compress(cy)
local edges = {}
for i, a in ipairs(red) do
  local b = red[i % n + 1]
  if a.x == b.x then
    edges[#edges + 1] = { x = a.x, lo = math.min(a.y, b.y), hi = math.max(a.y, b.y) }
  end
end

-- A tile of row y is in the polygon when it is in the closure of an inside run
-- of the line just above the row or of the line just below it.
local inside = {}
for j, y in ipairs(ys) do
  local row = {}
  for i = 1, #xs do
    row[i] = false
  end
  for _, above in ipairs({ true, false }) do
    local cuts = {}
    for _, e in ipairs(edges) do
      local crosses
      if above then
        crosses = e.lo <= y and y < e.hi
      else
        crosses = e.lo < y and y <= e.hi
      end
      if crosses then
        cuts[#cuts + 1] = e.x
      end
    end
    table.sort(cuts)
    for k = 1, #cuts - 1, 2 do
      for i = x_index[cuts[k]], x_index[cuts[k + 1]] do
        row[i] = true
      end
    end
  end
  inside[j] = row
end

-- sums[j + 1][i + 1]: the inside cells in rows ..j and columns ..i (1-based).
local sums = { {} }
for i = 1, #xs + 1 do
  sums[1][i] = 0
end
for j, row in ipairs(inside) do
  local prev, next = sums[j], { 0 }
  for i, cell in ipairs(row) do
    next[i + 1] = prev[i + 1] + next[i] - prev[i] + (cell and 1 or 0)
  end
  sums[j + 1] = next
end

for _, t in ipairs(red) do
  t.col, t.row = x_index[t.x], y_index[t.y]
end
local function filled(a, b)
  local x0, x1 = math.min(a.col, b.col), math.max(a.col, b.col) + 1
  local y0, y1 = math.min(a.row, b.row), math.max(a.row, b.row) + 1
  local count = sums[y1][x1] - sums[y0][x1] - sums[y1][x0] + sums[y0][x0]
  return count == (x1 - x0) * (y1 - y0)
end

local part1, part2 = 0, 0
for a = 1, n do
  local p = red[a]
  for b = a + 1, n do
    local q = red[b]
    local area = (math.abs(p.x - q.x) + 1) * (math.abs(p.y - q.y) + 1)
    part1 = math.max(part1, area)
    if filled(p, q) then
      part2 = math.max(part2, area)
    end
  end
end
print(part1 .. " " .. part2)
