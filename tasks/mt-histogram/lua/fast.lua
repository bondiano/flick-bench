-- mt-histogram, fast: the minstd step inlined into the loop, constants in locals,
-- a mask for `mod 1024` and a preallocated histogram. Lua has no threads: the
-- thread count is accepted and one worker takes every chunk.

local M, P = 2147483647, 1000003

local f = assert(io.open(arg[1]))
local seed, chunks, per_chunk = f:read("n", "n", "n")
f:close()

local hist = {}
for b = 1, 1024 do
  hist[b] = 0
end
local acc = 0
for c = 0, chunks - 1 do
  local s = 1 + (seed + c * 7919) % (M - 1)
  for _ = 1, per_chunk do
    s = s * 48271 % M
    local b = (s & 1023) + 1
    hist[b] = hist[b] + 1
    acc = (acc + s % P * (s % 1009)) % P
  end
end

local h = 0
for b = 1, 1024 do
  h = (h + hist[b] % P * b) % P
end
print(string.format("%d %d", h, acc))
