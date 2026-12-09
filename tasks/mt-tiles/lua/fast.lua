-- mt-tiles, fast: the escape loop inlined with the real parts precomputed once.
-- `// 4096` is the floor division the task's `>> 12` means (Lua's `>>` is a
-- logical shift). Lua has no threads: the thread count is accepted and one
-- worker takes every row.

local P = 1000003

local f = assert(io.open(arg[1]))
local width, height, maxiter = f:read("n", "n", "n")
f:close()

local cxs = {}
for px = 0, width - 1 do
  cxs[px + 1] = -10240 + px * 14336 // width
end
local s, n = 0, 0
for py = 0, height - 1 do
  local cy = -6144 + py * 12288 // height
  for px = 1, width do
    local cx = cxs[px]
    local x, y, i = 0, 0, 0
    while i < maxiter do
      local x2, y2 = x * x // 4096, y * y // 4096
      if x2 + y2 > 16384 then
        break
      end
      y = x * y // 2048 + cy
      x = x2 - y2 + cx
      i = i + 1
    end
    s = (s + i) % P
    if i == maxiter then
      n = n + 1
    end
  end
end
print(string.format("%d %d", s, n))
