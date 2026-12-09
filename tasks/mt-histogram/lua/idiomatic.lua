-- mt-histogram, idiomatic: a minstd closure per chunk. Lua has no threads: the
-- thread count is accepted and one worker takes every chunk.

local M, P = 2147483647, 1000003

local function minstd(seed)
  local state = seed
  return function()
    state = state * 48271 % M
    return state
  end
end

local f = assert(io.open(arg[1]))
local seed, chunks, per_chunk = f:read("n", "n", "n")
f:close()

local hist = {}
for b = 1, 1024 do
  hist[b] = 0
end
local acc = 0
for c = 0, chunks - 1 do
  local next_value = minstd(1 + (seed + c * 7919) % (M - 1))
  for _ = 1, per_chunk do
    local v = next_value()
    local b = v % 1024 + 1
    hist[b] = hist[b] + 1
    acc = (acc + (v % P) * (v % 1009)) % P
  end
end

local h = 0
for b, count in ipairs(hist) do
  h = (h + (count % P) * b) % P
end
print(string.format("%d %d", h, acc))
