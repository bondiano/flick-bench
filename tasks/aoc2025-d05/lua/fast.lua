-- aoc2025-d05, fast: starts and ends in two flat arrays, each sorted in place;
-- a sweep writes the merged ranges over their fronts; ids are parsed from the
-- bytes and binary-searched without allocation.

local f = assert(io.open(arg[1], "rb"))
local text = f:read("a")
f:close()
local byte = string.byte
local split = text:find("\n\n", 1, true)

local starts, ends = {}, {}
local count, n = 0, 0
for i = 1, split do
  local b = byte(text, i)
  if b == 45 then
    count = count + 1
    starts[count] = n
    n = 0
  elseif b == 10 then
    ends[count] = n
    n = 0
  else
    n = n * 10 + b - 48
  end
end
table.sort(starts)
table.sort(ends)

-- The k-th smallest start never exceeds the k-th smallest end, so a merged
-- range ends at end k - 1 exactly when start k lies past it.
local m = 1
for k = 2, count do
  if starts[k] > ends[k - 1] then
    ends[m] = ends[k - 1]
    m = m + 1
    starts[m] = starts[k]
  end
end
ends[m] = ends[count]

local fresh, id = 0, 0
for i = split + 2, #text do
  local b = byte(text, i)
  if b ~= 10 then
    id = id * 10 + b - 48
  else
    -- lo becomes the number of merged ranges starting at or before id.
    local lo, hi = 0, m
    while lo < hi do
      local mid = (lo + hi) // 2
      if starts[mid + 1] <= id then lo = mid + 1 else hi = mid end
    end
    if lo > 0 and id <= ends[lo] then fresh = fresh + 1 end
    id = 0
  end
end
local total = 0
for i = 1, m do
  total = total + ends[i] - starts[i] + 1
end
print(string.format("%d %d", fresh, total))
