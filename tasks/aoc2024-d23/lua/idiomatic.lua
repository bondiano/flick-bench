-- aoc2024-d23, idiomatic: a table from each name to the set (a table keyed by
-- name) of its neighbours' names; Bron–Kerbosch over such sets. Intersections
-- walk the neighbour set, as Lua tables do not know their size.

local graph, links = {}, {}
for line in io.lines(arg[1]) do
  local a, b = line:match("^(%a%a)%-(%a%a)")
  if a then
    graph[a] = graph[a] or {}
    graph[b] = graph[b] or {}
    graph[a][b] = true
    graph[b][a] = true
    if a > b then
      a, b = b, a
    end
    links[#links + 1] = { a, b }
  end
end

-- The members of the neighbour set `near` that are also in `s`.
local function intersect(s, near)
  local out = {}
  for name in pairs(near) do
    if s[name] then
      out[name] = true
    end
  end
  return out
end

local function starts_t(name)
  return name:sub(1, 1) == "t"
end

local triangles = 0
for _, link in ipairs(links) do
  local a, b = link[1], link[2]
  local t = starts_t(a) or starts_t(b)
  for c in pairs(intersect(graph[a], graph[b])) do
    if c > b and (t or starts_t(c)) then
      triangles = triangles + 1
    end
  end
end

-- The larger of best and the largest maximal clique that extends r with
-- members of p and none of x.
local function bron_kerbosch(r, p, x, best)
  if next(p) == nil then
    if next(x) == nil and #r > #best then
      return table.move(r, 1, #r, 1, {})
    end
    return best
  end
  local pivot, most = nil, -1
  for _, s in ipairs({ p, x }) do
    for u in pairs(s) do
      local c = 0
      for name in pairs(graph[u]) do
        if p[name] then
          c = c + 1
        end
      end
      if c > most then
        pivot, most = u, c
      end
    end
  end
  local candidates = {}
  for v in pairs(p) do
    if not graph[pivot][v] then
      candidates[#candidates + 1] = v
    end
  end
  for _, v in ipairs(candidates) do
    r[#r + 1] = v
    best = bron_kerbosch(r, intersect(p, graph[v]), intersect(x, graph[v]), best)
    r[#r] = nil
    p[v] = nil
    x[v] = true
  end
  return best
end

local everyone = {}
for name in pairs(graph) do
  everyone[name] = true
end
local best = bron_kerbosch({}, everyone, {}, {})
table.sort(best)
local checksum = 0
for i, name in ipairs(best) do
  checksum = checksum + i * (26 * (name:byte(1) - 97) + name:byte(2) - 97)
end
print(string.format("%d %d %d", triangles, #best, checksum))
