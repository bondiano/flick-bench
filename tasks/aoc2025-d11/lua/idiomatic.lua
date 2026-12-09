-- aoc2025-d11, idiomatic: tables from names to outputs, incoming counts and
-- path counts; one topological order by Kahn's algorithm.

local P = 1000003

local outputs, incoming = {}, {}
for line in io.lines(arg[1]) do
  local name, rest = line:match("^(%a+): (.*)$")
  if name then
    local outs = {}
    for o in rest:gmatch("%a+") do
      outs[#outs + 1] = o
      incoming[o] = (incoming[o] or 0) + 1
    end
    outputs[name] = outs
    incoming[name] = incoming[name] or 0
  end
end

local order = {}
for name, n in pairs(incoming) do
  if n == 0 then
    order[#order + 1] = name
  end
end
-- the queue keeps every device; `head` is the next one to take
local head = 1
while head <= #order do
  for _, o in ipairs(outputs[order[head]] or {}) do
    incoming[o] = incoming[o] - 1
    if incoming[o] == 0 then
      order[#order + 1] = o
    end
  end
  head = head + 1
end

-- part 1: paths from you; part 2: paths from svr by visited set
-- (none, dac, fft, both), indexed 1..4 by set + 1
local paths = { you = 1 }
local states = { svr = { 1, 0, 0, 0 } }
local bits = { dac = 1, fft = 2 }
for _, name in ipairs(order) do
  local here = paths[name] or 0
  local from = states[name] or { 0, 0, 0, 0 }
  for _, o in ipairs(outputs[name] or {}) do
    paths[o] = ((paths[o] or 0) + here) % P
    local bit = bits[o] or 0
    local to = states[o] or { 0, 0, 0, 0 }
    states[o] = to
    for seen = 0, 3 do
      local slot = (seen | bit) + 1
      to[slot] = (to[slot] + from[seen + 1]) % P
    end
  end
end
print(string.format("%d %d", paths.out or 0, (states.out or { 0, 0, 0, 0 })[4]))
