-- render-signals, idiomatic: signal tables with dependency and dependent
-- lists, a table of each batch's writes, a table of queued ids and a binary
-- min-heap of ids (Lua has no priority queue).

local P = 1000003

local f = assert(io.open(arg[1], "r"))
local seed, n, batches, batch = f:read("n", "n", "n", "n")
f:close()

local state = seed
local function below(k)
  state = state * 48271 % 2147483647
  return state % k
end

local Heap = {}
Heap.__index = Heap

function Heap.new()
  return setmetatable({ items = {} }, Heap)
end

function Heap:push(x)
  local a = self.items
  local i = #a + 1
  a[i] = x
  while i > 1 do
    local up = i // 2
    if a[up] <= a[i] then break end
    a[up], a[i] = a[i], a[up]
    i = up
  end
end

function Heap:pop()
  local a = self.items
  local top, size = a[1], #a
  a[1] = a[size]
  a[size] = nil
  size = size - 1
  local i = 1
  while true do
    local l, r, m = 2 * i, 2 * i + 1, i
    if l <= size and a[l] < a[m] then m = l end
    if r <= size and a[r] < a[m] then m = r end
    if m == i then break end
    a[m], a[i] = a[i], a[m]
    i = m
  end
  return top
end

function Heap:empty()
  return #self.items == 0
end

-- Signal ids are 0-based; signals[id + 1] holds signal id.
local sources = n // 8
local signals = {}
for _ = 1, sources do
  signals[#signals + 1] = { value = below(1000), dependents = {} }
end
for i = sources, n - 1 do
  local deps = {}
  for _ = 1, 1 + below(3) do
    deps[#deps + 1] = below(i)
  end
  signals[#signals + 1] = { value = 0, deps = deps, op = below(3), dependents = {} }
end

local function evaluate(s)
  local vals = {}
  for _, d in ipairs(s.deps) do
    vals[#vals + 1] = signals[d + 1].value
  end
  if s.op == 0 then
    local sum = 0
    for _, v in ipairs(vals) do sum = sum + v end
    return sum % 1000
  elseif s.op == 1 then
    return math.max(table.unpack(vals))
  end
  return (3 * vals[1] + vals[#vals]) % 1000
end

for i = sources, n - 1 do
  local s = signals[i + 1]
  s.value = evaluate(s)
  for _, d in ipairs(s.deps) do
    local list = signals[d + 1].dependents
    list[#list + 1] = i
  end
end

local recomputed, h = 0, 0
for _ = 1, batches do
  local writes = {}
  for _ = 1, batch do
    local s = below(sources)
    writes[s] = below(1000)
  end
  local queue, queued = Heap.new(), {}
  local function changed(i)
    h = (h + (i + 1) * (signals[i + 1].value + 1)) % P
    for _, d in ipairs(signals[i + 1].dependents) do
      if not queued[d] then
        queued[d] = true
        queue:push(d)
      end
    end
  end
  for s, v in pairs(writes) do
    if signals[s + 1].value ~= v then
      signals[s + 1].value = v
      changed(s)
    end
  end
  while not queue:empty() do
    local i = queue:pop()
    recomputed = recomputed + 1
    local v = evaluate(signals[i + 1])
    if v ~= signals[i + 1].value then
      signals[i + 1].value = v
      changed(i)
    end
  end
end

local total = 0
for i, s in ipairs(signals) do
  total = (total + i * s.value) % P
end
print(string.format("%d %d %d", recomputed, h, total))
