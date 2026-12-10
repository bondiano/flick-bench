-- aoc2025-d05, idiomatic: {start, end} pairs sorted with table.sort, merged
-- into disjoint ranges, and a plain binary search per id.

local ranges, ids = {}, {}
local in_ranges = true
for line in io.lines(arg[1]) do
  if line == "" then
    in_ranges = false
  elseif in_ranges then
    local a, b = line:match("^(%d+)-(%d+)$")
    ranges[#ranges + 1] = { tonumber(a), tonumber(b) }
  else
    ids[#ids + 1] = tonumber(line)
  end
end
table.sort(ranges, function(x, y) return x[1] < y[1] end)

local merged = {}
for _, r in ipairs(ranges) do
  local last = merged[#merged]
  if last and r[1] <= last[2] then
    last[2] = math.max(last[2], r[2])
  else
    merged[#merged + 1] = { r[1], r[2] }
  end
end

-- The number of merged ranges that start at or before id.
local function starting_up_to(id)
  local lo, hi = 0, #merged
  while lo < hi do
    local mid = (lo + hi) // 2
    if merged[mid + 1][1] <= id then lo = mid + 1 else hi = mid end
  end
  return lo
end

local fresh = 0
for _, id in ipairs(ids) do
  local i = starting_up_to(id)
  if i > 0 and id <= merged[i][2] then fresh = fresh + 1 end
end
local total = 0
for _, r in ipairs(merged) do
  total = total + r[2] - r[1] + 1
end
print(string.format("%d %d", fresh, total))
