-- aoc2025-d09, fast: sorted coordinate arrays searched by bisection, the
-- vertical edges sorted by column once, one flat array of prefix sums.

local f = assert(io.open(arg[1], "rb"))
local text = f:read("a")
f:close()

local px, py, n = {}, {}, 0
local x, v = 0, 0
for i = 1, #text do
  local b = text:byte(i)
  if b >= 48 and b <= 57 then
    v = v * 10 + b - 48
  elseif b == 44 then
    x, v = v, 0
  elseif b == 10 then
    n = n + 1
    px[n], py[n], v = x, v, 0
  end
end

-- The sorted distinct values c and c + 1 of the coordinates c.
local function compress(coords)
  local all = {}
  for i = 1, n do
    all[2 * i - 1], all[2 * i] = coords[i], coords[i] + 1
  end
  table.sort(all)
  local m = 0
  for i = 1, #all do
    if m == 0 or all[i] ~= all[m] then
      m = m + 1
      all[m] = all[i]
    end
  end
  for i = #all, m + 1, -1 do
    all[i] = nil
  end
  return all
end

-- The 0-based position of v in the sorted array values, which holds it.
local function index(values, v)
  local lo, hi = 1, #values + 1
  while hi - lo > 1 do
    local mid = (lo + hi) // 2
    if values[mid] <= v then
      lo = mid
    else
      hi = mid
    end
  end
  return lo - 1
end

local xs, ys = compress(px), compress(py)
local order = {}
for i = 1, n do
  local j = i % n + 1
  if px[i] == px[j] then
    order[#order + 1] = { index(xs, px[i]), math.min(py[i], py[j]), math.max(py[i], py[j]) }
  end
end
table.sort(order, function(a, b)
  return a[1] < b[1]
end)
local ecol, elo, ehi, m = {}, {}, {}, #order
for k, e in ipairs(order) do
  ecol[k], elo[k], ehi[k] = e[1], e[2], e[3]
end

-- sums[j * stride + i + 1]: the inside cells in rows ..j - 1 and columns
-- ..i - 1. A tile of row y is inside when it is in the closure of an inside
-- run of the line just above the row or of the line just below it.
local w, h = #xs, #ys
local stride = w + 1
local sums, row = {}, {}
for k = 1, (h + 1) * stride do
  sums[k] = 0
end
for i = 1, w do
  row[i] = 0
end
for j = 1, h do
  local y = ys[j]
  for t = y - 1, y do
    -- stamp the closed runs that the edges crossing the line between rows t
    -- and t + 1 cut from the row
    local start = -1
    for k = 1, m do
      if elo[k] <= t and t < ehi[k] then
        if start < 0 then
          start = ecol[k]
        else
          for i = start + 1, ecol[k] + 1 do
            row[i] = j
          end
          start = -1
        end
      end
    end
  end
  local prev, base, acc = (j - 1) * stride + 1, j * stride + 1, 0
  for i = 1, w do
    if row[i] == j then
      acc = acc + 1
    end
    sums[base + i] = sums[prev + i] + acc
  end
end

local cols, rows = {}, {}
for k = 1, n do
  cols[k], rows[k] = index(xs, px[k]), index(ys, py[k])
end
local part1, part2 = 0, 0
for a = 1, n do
  local ax, ay, ac, ar = px[a], py[a], cols[a], rows[a]
  for b = a + 1, n do
    local dx, dy = ax - px[b], ay - py[b]
    if dx < 0 then
      dx = -dx
    end
    if dy < 0 then
      dy = -dy
    end
    local area = (dx + 1) * (dy + 1)
    if area > part1 then
      part1 = area
    end
    local bc, br = cols[b], rows[b]
    local c0, c1, r0, r1
    if ac < bc then
      c0, c1 = ac, bc + 1
    else
      c0, c1 = bc, ac + 1
    end
    if ar < br then
      r0, r1 = ar, br + 1
    else
      r0, r1 = br, ar + 1
    end
    local lo, hi = r0 * stride + 1, r1 * stride + 1
    local count = sums[hi + c1] - sums[lo + c1] - sums[hi + c0] + sums[lo + c0]
    if count == (c1 - c0) * (r1 - r0) and area > part2 then
      part2 = area
    end
  end
end
print(part1 .. " " .. part2)
