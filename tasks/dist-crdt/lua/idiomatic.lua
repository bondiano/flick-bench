-- dist-crdt, idiomatic: a replica is a counter array and two tables from
-- element to a set table of tags; a merge unions them.

local P = 1000003

local f = assert(io.open(arg[1]))
local seed, n, ops, elements = f:read("n", "n", "n", "n")
f:close()

local state = seed
local function below(k)
  state = state * 48271 % 2147483647
  return state % k
end

local function set_of(sets, e)
  local set = sets[e]
  if not set then
    set = {}
    sets[e] = set
  end
  return set
end

local function union(into, from)
  for e, tags in pairs(from) do
    local set = set_of(into, e)
    for t in pairs(tags) do
      set[t] = true
    end
  end
end

local function merge(r, q)
  for i = 1, n do
    r.counter[i] = math.max(r.counter[i], q.counter[i])
  end
  union(r.adds, q.adds)
  union(r.removed, q.removed)
end

local replicas = {}
for i = 1, n do
  local counter = {}
  for j = 1, n do
    counter[j] = 0
  end
  replicas[i] = { counter = counter, adds = {}, removed = {}, seq = 0 }
end

for _ = 1, ops do
  local r = below(n)
  local rep = replicas[r + 1]
  local k = below(10)
  if k <= 3 then
    rep.counter[r + 1] = rep.counter[r + 1] + 1 + below(5)
  elseif k <= 6 then
    local e = below(elements)
    rep.seq = rep.seq + 1
    set_of(rep.adds, e)[(r << 20) | rep.seq] = true
  elseif k <= 8 then
    local e = below(elements)
    local tags = rep.adds[e]
    if tags then
      local gone = set_of(rep.removed, e)
      for t in pairs(tags) do
        gone[t] = true
      end
    end
  else
    local q = below(n)
    if q ~= r then
      merge(rep, replicas[q + 1])
    end
  end
end

local first = replicas[1]
for q = 2, n do
  merge(first, replicas[q])
end
local v = 0
for i = 1, n do
  v = v + first.counter[i]
end
local c, d = 0, 0
for e = 0, elements - 1 do
  local gone = first.removed[e] or {}
  local live = 0
  for t in pairs(first.adds[e] or {}) do
    if not gone[t] then
      live = live + 1
    end
  end
  if live > 0 then
    c = c + 1
    d = (d + (e + 1) * live) % P
  end
end
print(string.format("%d %d %d", v % P, c, d))
