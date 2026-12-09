-- mt-pipeline, idiomatic: coroutines as stages and bounded channels as ring
-- buffers; one message per value. A stage that would block yields, and a
-- round-robin scheduler resumes every live stage in turn. Lua has no threads:
-- the T workers are coroutines on one thread.

local M, P = 2147483647, 1000003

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

local function next_state(s)
  return s * 48271 % M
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
    local s = seed
    for _ = 1, items do
      s = next_state(s)
      a:send(s)
    end
    a.closed = true
  end),
  coroutine.create(function()
    for w in Chan.recv, b do
      local i = w % 1024 + 1
      hist[i] = hist[i] + 1
      acc = (acc + (w % P) * (w % 1009)) % P
    end
  end),
}
for _ = 1, threads do
  stages[#stages + 1] = coroutine.create(function()
    for v in Chan.recv, a do
      local w = v
      for _ = 1, 32 do
        w = next_state(w)
      end
      b:send(w)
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
for i, count in ipairs(hist) do
  h = (h + (count % P) * i) % P
end
print(string.format("%d %d", h, acc))
