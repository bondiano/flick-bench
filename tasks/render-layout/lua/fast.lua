-- render-layout, fast: structure of flat arrays, 0-based ids at index id + 1.
-- Sizes and positions are one array per axis (1 is x and width, 2 is y and
-- height), so rows and columns share one code path along the main axis; the
-- children are in CSR form (start, kids), ordered by id.

local P = 1000003

local f = assert(io.open(arg[1]))
local seed, n, edits = f:read("n", "n", "n")
f:close()

local state = seed
local function below(k)
  state = state * 48271 % 2147483647
  return state % k
end

local parent, axis, pad, gap = {}, {}, {}, {}
local leaf = { {}, {} }
for i = 0, n - 1 do
  parent[i + 1] = i > 0 and below(i) + 1 or 0
  axis[i + 1] = below(2) + 1
  leaf[1][i + 1] = 1 + below(100)
  leaf[2][i + 1] = 1 + below(30)
  pad[i + 1] = below(5)
  gap[i + 1] = below(4)
end
-- CSR: the children of v are kids[start[v] .. start[v + 1] - 1].
-- Every array is filled in index order first, so it stays in Lua's array part.
local start, kids = {}, {}
for v = 1, n + 1 do
  start[v] = 0
end
for j = 1, n - 1 do
  kids[j] = 0
end
for v = 2, n do
  start[parent[v] + 1] = start[parent[v] + 1] + 1
end
start[1] = 1
for v = 1, n do
  start[v + 1] = start[v + 1] + start[v]
end
local fill = {}
for v = 1, n do
  fill[v] = start[v]
end
for v = 2, n do
  local q = parent[v]
  kids[fill[q]] = v
  fill[q] = fill[q] + 1
end
local size = { {}, {} }
local pos = { {}, {} }
for v = 1, n do
  size[1][v], size[2][v], pos[1][v], pos[2][v] = 0, 0, 0, 0
end

local function measure(v)
  local s, e = start[v], start[v + 1]
  if s == e then
    size[1][v] = leaf[1][v]
    size[2][v] = leaf[2][v]
    return
  end
  local a = axis[v]
  local along, across = size[a], size[3 - a]
  local main, cross = 0, 0
  for j = s, e - 1 do
    local c = kids[j]
    main = main + along[c]
    local x = across[c]
    if x > cross then
      cross = x
    end
  end
  along[v] = 2 * pad[v] + main + gap[v] * (e - s - 1)
  across[v] = 2 * pad[v] + cross
end

-- Parents have smaller ids than their children: decreasing ids is bottom-up.
for v = n, 1, -1 do
  measure(v)
end
local width, height = size[1], size[2]
local s = 0
for _ = 1, edits do
  local v = below(n) + 1
  if start[v] == start[v + 1] then
    leaf[1][v] = 1 + below(100)
    leaf[2][v] = 1 + below(30)
  else
    gap[v] = below(4)
  end
  while v > 0 do
    measure(v)
    v = parent[v]
  end
  s = (s + width[1] * 31 + height[1]) % P
end
-- Increasing ids is top-down.
for v = 1, n do
  local a = axis[v]
  local along, across = pos[a], pos[3 - a]
  local at = along[v] + pad[v]
  local cross = across[v] + pad[v]
  local g, sz = gap[v], size[a]
  for j = start[v], start[v + 1] - 1 do
    local c = kids[j]
    along[c] = at
    across[c] = cross
    at = at + sz[c] + g
  end
end
local xs, ys = pos[1], pos[2]
local d = 0
for v = 1, n do
  d = (d + xs[v] * 31 + ys[v] * 17 + width[v] * 7 + height[v]) % P
end
print(string.format("%d %d", s, d))
