-- aoc2024-d11, idiomatic: a table from stone value to count, rebuilt every blink.
-- Stone values are Lua 5.4 64-bit integers.

local P = 1000003

-- The stones that n becomes after one blink.
local function blink_one(n)
  if n == 0 then
    return { 1 }
  end
  local digits = tostring(n)
  if #digits % 2 == 0 then
    local half = #digits // 2
    return { tonumber(digits:sub(1, half)), tonumber(digits:sub(half + 1)) }
  end
  return { n * 2024 }
end

local function blink(stones)
  local next = {}
  for n, count in pairs(stones) do
    for _, m in ipairs(blink_one(n)) do
      next[m] = ((next[m] or 0) + count) % P
    end
  end
  return next
end

local function total(stones)
  local sum = 0
  for _, count in pairs(stones) do
    sum = (sum + count) % P
  end
  return sum
end

local f = assert(io.open(arg[1]))
local nums = {}
for w in f:read("a"):gmatch("%d+") do
  nums[#nums + 1] = tonumber(w)
end
f:close()
local stones = {}
for i = 2, #nums do
  stones[nums[i]] = (stones[nums[i]] or 0) + 1
end
local part1 = 0
for i = 1, nums[1] do
  stones = blink(stones)
  if i == 25 then
    part1 = total(stones)
  end
end
print(part1 .. " " .. total(stones))
