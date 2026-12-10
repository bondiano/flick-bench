-- render-table, fast: rows in flat column arrays; one pass per query keeps the
-- best k in a bounded max-heap of packed cost * n + id keys, adds into 16
-- per-category accumulators and sorts only the k kept keys at the end.

local P = 1000003

local f = assert(io.open(arg[1]))
local seed, n, queries = f:read("n", "n", "n")
f:close()

local state = seed
local function below(k)
  state = state * 48271 % 2147483647
  return state % k
end

-- Columns are 1-based: row id i lives at index i + 1.
local category, price, qty, day = {}, {}, {}, {}
for i = 1, n do
  category[i] = below(16)
  price[i] = 1 + below(100000)
  qty[i] = below(100)
  day[i] = below(365)
end
-- Sort costs, smaller first: descending price, descending qty, ascending day.
local costs = { [0] = {}, {}, day }
for i = 1, n do
  costs[0][i] = 100000 - price[i]
  costs[1][i] = 99 - qty[i]
end

local heap, acc, page = {}, {}, {}

-- Restores the max-heap order of heap[1 .. size] below the root.
local function sift_down(size)
  local i = 1
  while true do
    local l = 2 * i
    if l > size then return end
    if l < size and heap[l + 1] > heap[l] then l = l + 1 end
    if heap[l] <= heap[i] then return end
    heap[i], heap[l] = heap[l], heap[i]
    i = l
  end
end

local A, B = 0, 0
for _ = 1, queries do
  local mask = 1 + below(65535)
  local lo = below(365)
  local hi = lo + below(365 - lo)
  local k = 1 + below(50)
  local cost = costs[below(3)]
  for c = 0, 15 do acc[c] = 0 end
  local size = 0
  for i = 1, n do
    local c, d = category[i], day[i]
    if (mask >> c) & 1 == 1 and d >= lo and d <= hi then
      acc[c] = acc[c] + price[i] * qty[i]
      local x = cost[i] * n + (i - 1)
      if size < k then
        size = size + 1
        local j = size
        while j > 1 and heap[j // 2] < x do
          heap[j] = heap[j // 2]
          j = j // 2
        end
        heap[j] = x
      elseif x < heap[1] then
        heap[1] = x
        sift_down(size)
      end
    end
  end
  for j = 1, size do page[j] = heap[j] end
  for j = size + 1, #page do page[j] = nil end
  table.sort(page)
  for j = 1, size do
    A = (A + j * (page[j] % n + 1)) % P
  end
  for c = 0, 15 do
    B = (B + (c + 1) * (acc[c] % P)) % P
  end
end
print(string.format("%d %d", A, B))
