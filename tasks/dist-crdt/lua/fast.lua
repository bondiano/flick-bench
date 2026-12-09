-- dist-crdt, fast: a replica keeps one sorted array per element (with a
-- separate length) whose entries are tag * 2 + removed, so a merge is one
-- linear merge per element into a reused scratch array that is then swapped
-- in, and a remove sets the flag bits.

local P = 1000003

local f = assert(io.open(arg[1]))
local seed, n, ops, elements = f:read("n", "n", "n", "n")
f:close()

local state = seed
local function below(k)
  state = state * 48271 % 2147483647
  return state % k
end

local scratch = {}

-- Replica r's set of element e becomes its union with b[1..nb].
local function merge_set(r, e, b, nb)
  if nb == 0 then
    return
  end
  local a, na = r.sets[e], r.lens[e]
  local out = scratch
  local i, j, m = 1, 1, 0
  while i <= na and j <= nb do
    local x, y = a[i], b[j]
    local tx, ty = x >> 1, y >> 1
    m = m + 1
    if tx < ty then
      out[m] = x
      i = i + 1
    elseif ty < tx then
      out[m] = y
      j = j + 1
    else
      out[m] = x | y
      i = i + 1
      j = j + 1
    end
  end
  for k = i, na do
    m = m + 1
    out[m] = a[k]
  end
  for k = j, nb do
    m = m + 1
    out[m] = b[k]
  end
  scratch = a
  r.sets[e] = out
  r.lens[e] = m
end

local function merge(r, q)
  local rc, qc = r.counter, q.counter
  for i = 1, n do
    if qc[i] > rc[i] then
      rc[i] = qc[i]
    end
  end
  local qs, ql = q.sets, q.lens
  for e = 1, elements do
    merge_set(r, e, qs[e], ql[e])
  end
end

local replicas = {}
for i = 1, n do
  local counter, sets, lens = {}, {}, {}
  for j = 1, n do
    counter[j] = 0
  end
  for e = 1, elements do
    sets[e] = {}
    lens[e] = 0
  end
  replicas[i] = { counter = counter, sets = sets, lens = lens, seq = 0 }
end

for _ = 1, ops do
  local r = below(n)
  local rep = replicas[r + 1]
  local k = below(10)
  if k <= 3 then
    rep.counter[r + 1] = rep.counter[r + 1] + 1 + below(5)
  elseif k <= 6 then
    local e = below(elements) + 1
    rep.seq = rep.seq + 1
    local entry = ((r << 20) | rep.seq) << 1
    local set, len = rep.sets[e], rep.lens[e]
    local lo, hi = 1, len + 1
    while lo < hi do
      local mid = (lo + hi) // 2
      if set[mid] < entry then
        lo = mid + 1
      else
        hi = mid
      end
    end
    for i = len, lo, -1 do
      set[i + 1] = set[i]
    end
    set[lo] = entry
    rep.lens[e] = len + 1
  elseif k <= 8 then
    local e = below(elements) + 1
    local set = rep.sets[e]
    for i = 1, rep.lens[e] do
      set[i] = set[i] | 1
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
for e = 1, elements do
  local set, live = first.sets[e], 0
  for i = 1, first.lens[e] do
    live = live + (set[i] & 1 ~ 1)
  end
  if live > 0 then
    c = c + 1
    d = (d + e * live) % P
  end
end
print(string.format("%d %d %d", v % P, c, d))
