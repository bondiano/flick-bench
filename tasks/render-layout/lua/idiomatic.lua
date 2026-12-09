-- render-layout, idiomatic: node tables linked by references, each with its own
-- list of children, and a list of all nodes by id.

local P = 1000003

local f = assert(io.open(arg[1]))
local seed, n, edits = f:read("n", "n", "n")
f:close()

local state = seed
local function below(k)
  state = state * 48271 % 2147483647
  return state % k
end

-- Sets the size of node from its children's current sizes.
local function measure(node)
  local children = node.children
  if #children == 0 then
    node.width, node.height = node.w, node.h
    return
  end
  local row = node.axis == "row"
  local sum, most = 0, 0
  for _, c in ipairs(children) do
    if row then
      sum = sum + c.width
      most = math.max(most, c.height)
    else
      sum = sum + c.height
      most = math.max(most, c.width)
    end
  end
  local along = 2 * node.pad + sum + node.gap * (#children - 1)
  local across = 2 * node.pad + most
  if row then
    node.width, node.height = along, across
  else
    node.width, node.height = across, along
  end
end

local nodes = {}
for i = 0, n - 1 do
  local parent = i > 0 and nodes[below(i) + 1] or nil
  local node = { parent = parent, children = {}, width = 0, height = 0, x = 0, y = 0 }
  node.axis = below(2) == 0 and "row" or "column"
  node.w = 1 + below(100)
  node.h = 1 + below(30)
  node.pad = below(5)
  node.gap = below(4)
  nodes[i + 1] = node
  if parent then
    parent.children[#parent.children + 1] = node
  end
end
-- A parent's id is below its children's: decreasing ids is bottom-up.
for i = n, 1, -1 do
  measure(nodes[i])
end
local root = nodes[1]
local s = 0
for _ = 1, edits do
  local v = nodes[below(n) + 1]
  if #v.children == 0 then
    v.w = 1 + below(100)
    v.h = 1 + below(30)
  else
    v.gap = below(4)
  end
  local u = v
  while u do
    measure(u)
    u = u.parent
  end
  s = (s + root.width * 31 + root.height) % P
end
-- Increasing ids is top-down.
for _, node in ipairs(nodes) do
  local x, y = node.x + node.pad, node.y + node.pad
  for _, c in ipairs(node.children) do
    c.x, c.y = x, y
    if node.axis == "row" then
      x = x + c.width + node.gap
    else
      y = y + c.height + node.gap
    end
  end
end
local d = 0
for _, v in ipairs(nodes) do
  d = (d + v.x * 31 + v.y * 17 + v.width * 7 + v.height) % P
end
print(string.format("%d %d", s, d))
