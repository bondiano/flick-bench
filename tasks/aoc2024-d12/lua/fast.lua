-- aoc2024-d12, fast: a flat array of bytes with a border of zeros (stride
-- W + 2), so neighbours need no bounds checks; a visited array and one
-- preallocated stack.

local f = assert(io.open(arg[1], "rb"))
local text = f:read("a")
f:close()

local w = text:find("\n", 1, true) - 1
local h = #text // (w + 1)
local stride = w + 2
local size = stride * (h + 2)
-- Bordered cell (x, y), both 1-based inside the grid, lives at grid[y * stride + x + 1].
local grid, seen, stack = {}, {}, {}
for i = 1, size do
  grid[i], seen[i] = 0, false
end
for y = 1, h do
  local base = (y - 1) * (w + 1)
  for x = 1, w do
    grid[y * stride + x + 1] = text:byte(base + x)
  end
end
for k = 1, w * h do
  stack[k] = 0
end

local price, discounted = 0, 0
for start = stride + 2, stride * (h + 1) do
  local c = grid[start]
  if c ~= 0 and not seen[start] then
    seen[start] = true
    stack[1] = start
    local top = 1
    local area, perimeter, corners = 0, 0, 0
    while top > 0 do
      local i = stack[top]
      top = top - 1
      area = area + 1
      local n, s = i - stride, i + stride
      local bn, be, bs, bw = grid[n] == c, grid[i + 1] == c, grid[s] == c, grid[i - 1] == c
      perimeter = perimeter + 4
      -- A corner on each diagonal: outer when both sides towards it leave
      -- the region, inner when both stay and the diagonal leaves.
      if bn == be and (not bn or grid[n + 1] ~= c) then
        corners = corners + 1
      end
      if be == bs and (not be or grid[s + 1] ~= c) then
        corners = corners + 1
      end
      if bs == bw and (not bs or grid[s - 1] ~= c) then
        corners = corners + 1
      end
      if bw == bn and (not bw or grid[n - 1] ~= c) then
        corners = corners + 1
      end
      if bn then
        perimeter = perimeter - 1
        if not seen[n] then
          seen[n] = true
          top = top + 1
          stack[top] = n
        end
      end
      if be then
        perimeter = perimeter - 1
        if not seen[i + 1] then
          seen[i + 1] = true
          top = top + 1
          stack[top] = i + 1
        end
      end
      if bs then
        perimeter = perimeter - 1
        if not seen[s] then
          seen[s] = true
          top = top + 1
          stack[top] = s
        end
      end
      if bw then
        perimeter = perimeter - 1
        if not seen[i - 1] then
          seen[i - 1] = true
          top = top + 1
          stack[top] = i - 1
        end
      end
    end
    price = price + area * perimeter
    discounted = discounted + area * corners
  end
end
print(string.format("%d %d", price, discounted))
