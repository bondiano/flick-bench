-- dist-gossip, fast: flat arrays of bit masks allocated once, the minstd step
-- inlined into the send loop, a mask for below(16), and a running count of
-- complete nodes kept by injection and delivery.

local f = assert(io.open(arg[1]))
local s, nodes, fanout, rumors = f:read("n", "n", "n", "n")
f:close()

local full = (1 << rumors) - 1
local known, incoming = {}, {}
for i = 1, nodes do
  known[i] = 0
  incoming[i] = 0
end
local complete, messages, t = 0, 0, 0
while true do
  if t < rumors then
    local i = t * 7919 % nodes + 1
    local was = known[i]
    known[i] = was | (1 << t)
    if was ~= full and known[i] == full then
      complete = complete + 1
    end
  end
  for i = 1, nodes do
    local m = known[i]
    if m ~= 0 then
      for _ = 1, fanout do
        s = s * 48271 % 2147483647
        local j = s % nodes + 1
        s = s * 48271 % 2147483647
        if s & 15 ~= 0 then
          incoming[j] = incoming[j] | m
        end
      end
      messages = messages + fanout
    end
  end
  for i = 1, nodes do
    local inc = incoming[i]
    if inc ~= 0 then
      local was = known[i]
      known[i] = was | inc
      incoming[i] = 0
      if was ~= full and was | inc == full then
        complete = complete + 1
      end
    end
  end
  t = t + 1
  if t >= rumors and complete == nodes then
    break
  end
end
print(string.format("%d %d", t, messages))
