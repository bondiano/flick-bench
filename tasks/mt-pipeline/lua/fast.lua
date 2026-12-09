-- mt-pipeline, fast: the coroutine pipeline of idiomatic.lua with batches of
-- 256 values per message (workers rewrite a batch in place and pass it on),
-- the minstd step inlined with constants in locals and a mask for `mod 1024`.
-- Lua has no threads: the T workers are coroutines on one thread.

local M, P, BATCH = 2147483647, 1000003, 256

local Chan = {}
Chan.__index = Chan

local function chan(capacity)
  return setmetatable({ items = {}, head = 1, count = 0, capacity = capacity, closed = false }, Chan)
end

function Chan:send(x)
  while self.count == self.capacity do
    coroutine.yield()
  end
  self.items[(self.head + self.count - 1) % self.capacity + 1] = x
  self.count = self.count + 1
end

-- nil once the channel is closed and drained
function Chan:recv()
  while self.count == 0 do
    if self.closed then
      return nil
    end
    coroutine.yield()
  end
  local x = self.items[self.head]
  self.items[self.head] = nil
  self.head = self.head % self.capacity + 1
  self.count = self.count - 1
  return x
end

local f = assert(io.open(arg[1]))
local seed, items, capacity = f:read("n", "n", "n")
f:close()
local threads = tonumber(arg[2]) or 1

local a, b = chan(capacity), chan(capacity)
local working = threads
local hist = {}
for i = 1, 1024 do
  hist[i] = 0
end
local acc = 0

local stages = {
  coroutine.create(function()
    local m = M
    local s = seed
    for start = 1, items, BATCH do
      local batch = {}
      for i = 1, math.min(BATCH, items - start + 1) do
        s = s * 48271 % m
        batch[i] = s
      end
      a:send(batch)
    end
    a.closed = true
  end),
  coroutine.create(function()
    local p = P
    for batch in Chan.recv, b do
      for i = 1, #batch do
        local w = batch[i]
        local k = (w & 1023) + 1
        hist[k] = hist[k] + 1
        acc = (acc + w % p * (w % 1009)) % p
      end
    end
  end),
}
for _ = 1, threads do
  stages[#stages + 1] = coroutine.create(function()
    local m = M
    for batch in Chan.recv, a do
      for i = 1, #batch do
        local w = batch[i]
        for _ = 1, 32 do
          w = w * 48271 % m
        end
        batch[i] = w
      end
      b:send(batch)
    end
    working = working - 1
    if working == 0 then
      b.closed = true
    end
  end)
end

while #stages > 0 do
  local live = {}
  for _, co in ipairs(stages) do
    assert(coroutine.resume(co))
    if coroutine.status(co) ~= "dead" then
      live[#live + 1] = co
    end
  end
  stages = live
end

local h = 0
for i = 1, 1024 do
  h = (h + hist[i] % P * i) % P
end
print(string.format("%d %d", h, acc))
