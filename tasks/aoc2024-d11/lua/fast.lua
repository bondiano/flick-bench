-- aoc2024-d11, fast: two tables reused across blinks (cleared, not rebuilt),
-- digit counts by a table of powers of ten. Stone values are Lua 5.4 64-bit
-- integers.

local P = 1000003
local POW10 = { [0] = 1 }
for i = 1, 18 do
  POW10[i] = POW10[i - 1] * 10
end

local f = assert(io.open(arg[1]))
local nums = {}
for w in f:read("a"):gmatch("%d+") do
  nums[#nums + 1] = tonumber(w)
end
f:close()
local cur, nxt = {}, {}
for i = 2, #nums do
  cur[nums[i]] = (cur[nums[i]] or 0) + 1
end

local function add(t, m, count)
  local c = (t[m] or 0) + count
  t[m] = c >= P and c - P or c
end

local function total(t)
  local sum = 0
  for _, count in pairs(t) do
    sum = (sum + count) % P
  end
  return sum
end

local part1 = 0
for i = 1, nums[1] do
  for k in pairs(nxt) do
    nxt[k] = nil
  end
  for n, count in pairs(cur) do
    if n == 0 then
      add(nxt, 1, count)
    else
      local digits = 1
      while digits <= 18 and n >= POW10[digits] do
        digits = digits + 1
      end
      if digits & 1 == 1 then
        add(nxt, n * 2024, count)
      else
        local div = POW10[digits >> 1]
        add(nxt, n // div, count)
        add(nxt, n % div, count)
      end
    end
  end
  cur, nxt = nxt, cur
  if i == 25 then
    part1 = total(cur)
  end
end
print(part1 .. " " .. total(cur))
