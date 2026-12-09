-- dist-gossip, idiomatic: each node's knowledge is a set of rumor ids (a table
-- keyed by id, with its size alongside); the deliveries of a round collect in a
-- table from node to set and are merged once the round's sends are done.

local f = assert(io.open(arg[1]))
local seed, nodes, fanout, rumors = f:read("n", "n", "n", "n")
f:close()

local state = seed
local function below(k)
  state = state * 48271 % 2147483647
  return state % k
end

local function add(set, r)
  if not set.ids[r] then
    set.ids[r] = true
    set.size = set.size + 1
  end
end

-- Adds every rumor of `from` to the set `into`.
local function union(into, from)
  for r in pairs(from.ids) do
    add(into, r)
  end
end

local function new_set()
  return { ids = {}, size = 0 }
end

local known = {}
for i = 1, nodes do
  known[i] = new_set()
end
local messages = 0
local t = 0
while true do
  if t < rumors then
    add(known[t * 7919 % nodes + 1], t)
  end
  local incoming = {}
  for i = 1, nodes do
    local m = known[i]
    if m.size > 0 then
      for _ = 1, fanout do
        local j = below(nodes) + 1
        local lost = below(16) == 0
        messages = messages + 1
        if not lost then
          incoming[j] = incoming[j] or new_set()
          union(incoming[j], m)
        end
      end
    end
  end
  for j, got in pairs(incoming) do
    union(known[j], got)
  end
  t = t + 1
  if t >= rumors then
    local all = true
    for i = 1, nodes do
      if known[i].size ~= rumors then
        all = false
        break
      end
    end
    if all then
      break
    end
  end
end
print(string.format("%d %d", t, messages))
