-- aoc2024-d12, idiomatic: a grid of character rows, a set of visited "x,y"
-- keys and a flood fill with a table as the stack.

local NEIGHBOURS = { { 0, -1 }, { 1, 0 }, { 0, 1 }, { -1, 0 } }
local DIAGONALS = { { 1, -1 }, { 1, 1 }, { -1, 1 }, { -1, -1 } }

local grid = {}
for line in io.lines(arg[1]) do
  local row = {}
  for ch in line:gmatch(".") do
    row[#row + 1] = ch
  end
  grid[#grid + 1] = row
end
local height, width = #grid, #grid[1]

local function at(x, y)
  local row = grid[y]
  return row and row[x]
end

-- Corners of the region on cell (x, y): outer when both sides towards a
-- diagonal leave the region, inner when both stay in it but the diagonal
-- cell does not.
local function corners(x, y)
  local letter = at(x, y)
  local n = 0
  for _, d in ipairs(DIAGONALS) do
    local side = at(x + d[1], y) == letter
    local other = at(x, y + d[2]) == letter
    local diagonal = at(x + d[1], y + d[2]) == letter
    if (not side and not other) or (side and other and not diagonal) then
      n = n + 1
    end
  end
  return n
end

local visited = {}
local price, discounted = 0, 0
for y = 1, height do
  for x = 1, width do
    if not visited[x .. "," .. y] then
      visited[x .. "," .. y] = true
      local letter = grid[y][x]
      local stack = { { x, y } }
      local area, perimeter, sides = 0, 0, 0
      while #stack > 0 do
        local cell = table.remove(stack)
        local cx, cy = cell[1], cell[2]
        area = area + 1
        sides = sides + corners(cx, cy)
        for _, d in ipairs(NEIGHBOURS) do
          local nx, ny = cx + d[1], cy + d[2]
          if at(nx, ny) ~= letter then
            perimeter = perimeter + 1
          elseif not visited[nx .. "," .. ny] then
            visited[nx .. "," .. ny] = true
            stack[#stack + 1] = { nx, ny }
          end
        end
      end
      price = price + area * perimeter
      discounted = discounted + area * sides
    end
  end
end
print(string.format("%d %d", price, discounted))
