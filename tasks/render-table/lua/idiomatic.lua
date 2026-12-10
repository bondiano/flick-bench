-- render-table, idiomatic: an array of row tables; per query a filter loop, a
-- full table.sort of the selected rows with a comparator (ties broken by id,
-- so the order is total), the first k, and a group-by into a table from
-- category to its sum.

local P = 1000003

local f = assert(io.open(arg[1]))
local seed, n, queries = f:read("n", "n", "n")
f:close()

local state = seed
local function below(k)
  state = state * 48271 % 2147483647
  return state % k
end

local rows = {}
for id = 0, n - 1 do
  local category = below(16)
  local price = 1 + below(100000)
  local qty = below(100)
  local day = below(365)
  rows[#rows + 1] = { id = id, category = category, price = price, qty = qty, day = day }
end

local orders = {
  [0] = function(a, b)
    if a.price ~= b.price then return a.price > b.price end
    return a.id < b.id
  end,
  function(a, b)
    if a.qty ~= b.qty then return a.qty > b.qty end
    return a.id < b.id
  end,
  function(a, b)
    if a.day ~= b.day then return a.day < b.day end
    return a.id < b.id
  end,
}

local A, B = 0, 0
for _ = 1, queries do
  local mask = 1 + below(65535)
  local lo = below(365)
  local hi = lo + below(365 - lo)
  local k = 1 + below(50)
  local key = below(3)
  local selected = {}
  for _, r in ipairs(rows) do
    if (mask >> r.category) & 1 == 1 and r.day >= lo and r.day <= hi then
      selected[#selected + 1] = r
    end
  end
  table.sort(selected, orders[key])
  for j = 1, math.min(k, #selected) do
    A = (A + j * (selected[j].id + 1)) % P
  end
  local sums = {}
  for _, r in ipairs(selected) do
    sums[r.category] = (sums[r.category] or 0) + r.price * r.qty
  end
  for c, s in pairs(sums) do
    B = (B + (c + 1) * (s % P)) % P
  end
end
print(string.format("%d %d", A, B))
