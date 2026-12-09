-- aoc2024-d20, idiomatic: a table from "x,y" keys of track cells to their
-- distance from the start, and a scan of the diamond around every track cell.

local MIN_SAVING = 100

local rows = {}
for line in io.lines(arg[1]) do
  if line ~= "" then
    rows[#rows + 1] = line
  end
end

local function key(x, y)
  return x .. "," .. y
end

-- The distance of every track cell, by one walk from S to E.
local function distances()
  local sx, sy, ex, ey
  for y, row in ipairs(rows) do
    local s, e = row:find("S", 1, true), row:find("E", 1, true)
    if s then
      sx, sy = s, y
    end
    if e then
      ex, ey = e, y
    end
  end
  local dist = { [key(sx, sy)] = 0 }
  local px, py, x, y = sx, sy, sx, sy
  while x ~= ex or y ~= ey do
    for _, n in ipairs({ { x + 1, y }, { x, y + 1 }, { x - 1, y }, { x, y - 1 } }) do
      local nx, ny = n[1], n[2]
      if (nx ~= px or ny ~= py) and rows[ny]:sub(nx, nx) ~= "#" then
        dist[key(nx, ny)] = dist[key(x, y)] + 1
        px, py, x, y = x, y, nx, ny
        break
      end
    end
  end
  return dist
end

-- The number of shortcuts of at most `radius` steps saving at least MIN_SAVING.
local function shortcuts(dist, radius)
  local count = 0
  for k, from in pairs(dist) do
    local x, y = k:match("(-?%d+),(-?%d+)")
    x, y = tonumber(x), tonumber(y)
    for dy = -radius, radius do
      local rest = radius - math.abs(dy)
      for dx = -rest, rest do
        local to = dist[key(x + dx, y + dy)]
        if to and to - from - math.abs(dx) - math.abs(dy) >= MIN_SAVING then
          count = count + 1
        end
      end
    end
  end
  return count
end

local dist = distances()
print(string.format("%d %d", shortcuts(dist, 2), shortcuts(dist, 20)))
