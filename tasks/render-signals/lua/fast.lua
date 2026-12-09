-- render-signals, fast: forward and reverse edges in flat CSR arrays, a
-- binary min-heap of ids in a flat array, and per-batch stamps for "written"
-- and "queued" instead of clearing. Arrays are 1-based: id i is at i + 1.

local P = 1000003

local f = assert(io.open(arg[1], "r"))
local seed, n, batches, batch = f:read("n", "n", "n", "n")
f:close()

local state = seed
local function below(k)
  state = state * 48271 % 2147483647
  return state % k
end

local sources = n // 8
local m = n - sources
local values = {}
for i = 1, n do values[i] = 0 end
for i = 1, sources do values[i] = below(1000) end
-- Derived signal j (id sources + j, j 1-based) reads dep[start[j] .. start[j + 1] - 1].
local start, dep, op = { 1 }, {}, {}
local rev_start = {}
for i = 1, n + 1 do rev_start[i] = 0 end
local edges = 0
for i = sources, n - 1 do
  for _ = 1, 1 + below(3) do
    local d = below(i)
    edges = edges + 1
    dep[edges] = d
    rev_start[d + 2] = rev_start[d + 2] + 1
  end
  local j = i - sources + 1
  start[j + 1] = edges + 1
  op[j] = below(3)
end

local function evaluate(i)
  local j = i - sources + 1
  local lo, hi = start[j], start[j + 1] - 1
  local o = op[j]
  if o == 0 then
    local sum = 0
    for e = lo, hi do sum = sum + values[dep[e] + 1] end
    return sum % 1000
  elseif o == 1 then
    local best = 0
    for e = lo, hi do
      local v = values[dep[e] + 1]
      if v > best then best = v end
    end
    return best
  end
  return (3 * values[dep[lo] + 1] + values[dep[hi] + 1]) % 1000
end

for i = sources, n - 1 do values[i + 1] = evaluate(i) end
-- Dependents of id i: rev[rev_start[i + 1] + 1 .. rev_start[i + 2]].
for i = 1, n do rev_start[i + 1] = rev_start[i + 1] + rev_start[i] end
local fill, rev = {}, {}
for i = 1, n do fill[i] = rev_start[i] end
for e = 1, edges do rev[e] = 0 end
for j = 1, m do
  for e = start[j], start[j + 1] - 1 do
    local d = dep[e] + 1
    fill[d] = fill[d] + 1
    rev[fill[d]] = sources + j - 1
  end
end

local written, before, touched, queued, heap = {}, {}, {}, {}, {}
for i = 1, sources do written[i], before[i] = 0, 0 end
for i = 1, n do queued[i], heap[i] = 0, 0 end
local size = 0

local function push(x)
  size = size + 1
  local i = size
  while i > 1 do
    local up = i // 2
    if heap[up] <= x then break end
    heap[i] = heap[up]
    i = up
  end
  heap[i] = x
end

local function pop()
  local top, last = heap[1], heap[size]
  size = size - 1
  local i = 1
  while true do
    local c = 2 * i
    if c > size then break end
    if c < size and heap[c + 1] < heap[c] then c = c + 1 end
    if heap[c] >= last then break end
    heap[i] = heap[c]
    i = c
  end
  heap[i] = last
  return top
end

local recomputed, h = 0, 0
local b = 0

local function changed(i)
  h = (h + (i + 1) * (values[i + 1] + 1)) % P
  for e = rev_start[i + 1] + 1, rev_start[i + 2] do
    local d = rev[e]
    if queued[d + 1] ~= b then
      queued[d + 1] = b
      push(d)
    end
  end
end

for batch_no = 1, batches do
  b = batch_no
  local count = 0
  for _ = 1, batch do
    local s = below(sources) + 1
    if written[s] ~= b then
      written[s] = b
      before[s] = values[s]
      count = count + 1
      touched[count] = s
    end
    values[s] = below(1000)
  end
  for t = 1, count do
    local s = touched[t]
    if values[s] ~= before[s] then changed(s - 1) end
  end
  while size > 0 do
    local i = pop()
    recomputed = recomputed + 1
    local v = evaluate(i)
    if v ~= values[i + 1] then
      values[i + 1] = v
      changed(i)
    end
  end
end

local total = 0
for i = 1, n do total = (total + i * values[i]) % P end
print(string.format("%d %d %d", recomputed, h, total))
