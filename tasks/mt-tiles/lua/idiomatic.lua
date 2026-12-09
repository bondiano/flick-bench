-- mt-tiles, idiomatic: an escape function per pixel. Lua has no threads: the
-- thread count is accepted and one worker takes every row.

local P = 1000003

-- The escape count of the fixed-point point (cx, cy); `// 4096` is the floor
-- division the task's `>> 12` means (Lua's `>>` is a logical shift).
local function escape(cx, cy, maxiter)
  local x, y = 0, 0
  for i = 0, maxiter - 1 do
    local x2, y2 = x * x // 4096, y * y // 4096
    if x2 + y2 > 16384 then
      return i
    end
    x, y = x2 - y2 + cx, 2 * x * y // 4096 + cy
  end
  return maxiter
end

local f = assert(io.open(arg[1]))
local width, height, maxiter = f:read("n", "n", "n")
f:close()

local s, n = 0, 0
for py = 0, height - 1 do
  local cy = -6144 + py * 12288 // height
  for px = 0, width - 1 do
    local count = escape(-10240 + px * 14336 // width, cy, maxiter)
    s = (s + count) % P
    if count == maxiter then
      n = n + 1
    end
  end
end
print(string.format("%d %d", s, n))
