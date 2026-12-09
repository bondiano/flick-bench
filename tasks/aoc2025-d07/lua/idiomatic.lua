-- aoc2025-d07, idiomatic: a table from beam column to its number of paths, one per row.

local P = 1000003

local rows = {}
for line in io.lines(arg[1]) do
  if #line > 0 then
    rows[#rows + 1] = line
  end
end

-- Columns are 1-based string positions.
local beams = { [rows[1]:find("S", 1, true)] = 1 }
local hit = 0
for y = 2, #rows do
  local row, next = rows[y], {}
  local function add(x, paths)
    next[x] = ((next[x] or 0) + paths) % P
  end
  for x, paths in pairs(beams) do
    if row:sub(x, x) == "^" then
      hit = hit + 1
      add(x - 1, paths)
      add(x + 1, paths)
    else
      add(x, paths)
    end
  end
  beams = next
end
local total = 0
for _, paths in pairs(beams) do
  total = (total + paths) % P
end
print(string.format("%d %d", hit, total))
