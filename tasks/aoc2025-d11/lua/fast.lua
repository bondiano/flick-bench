-- aoc2025-d11, fast: names packed to 0..17575, outputs in compressed sparse
-- rows, Kahn's queue and path counts in flat arrays (index code + 1).

local P = 1000003
local CODES = 26 * 26 * 26

local f = assert(io.open(arg[1], "rb"))
local b = f:read("a")
f:close()
local byte = string.byte

local function code(s, i)
  local x, y, z = byte(s, i, i + 2)
  return ((x - 97) * 26 + y - 97) * 26 + z - 97
end

-- first pass: out-degrees and in-degrees; a line is `abc: def ghi\n`
local start, indeg = {}, {}
for c = 1, CODES + 1 do
  start[c] = 0
  indeg[c] = 0
end
local sources, lines = {}, 0
local i, len = 1, #b
while i <= len do
  local from = code(b, i)
  lines = lines + 1
  sources[lines] = from
  i = i + 4
  while byte(b, i) == 32 do
    start[from + 2] = start[from + 2] + 1
    local t = code(b, i + 1) + 1
    indeg[t] = indeg[t] + 1
    i = i + 4
  end
  i = i + 1
end
for c = 1, CODES do
  start[c + 1] = start[c + 1] + start[c]
end
-- second pass: targets, each line's in its own row; row c is targets[start[c + 1] + 1 .. start[c + 2]]
local targets, fill = {}, {}
for c = 1, CODES do
  fill[c] = start[c]
end
i = 1
while i <= len do
  local from = code(b, i) + 1
  i = i + 4
  while byte(b, i) == 32 do
    fill[from] = fill[from] + 1
    targets[fill[from]] = code(b, i + 1)
    i = i + 4
  end
  i = i + 1
end
-- Kahn: every device with a line or as a target; out has no line but is a target
local order, tail = {}, 0
for k = 1, lines do
  if indeg[sources[k] + 1] == 0 then
    tail = tail + 1
    order[tail] = sources[k]
  end
end
local head = 1
while head <= tail do
  local u = order[head] + 1
  for j = start[u] + 1, start[u + 1] do
    local v = targets[j] + 1
    indeg[v] = indeg[v] - 1
    if indeg[v] == 0 then
      tail = tail + 1
      order[tail] = v - 1
    end
  end
  head = head + 1
end

local dac, fft = code("dac", 1), code("fft", 1)
local paths, states = {}, {}
for c = 1, CODES do
  paths[c] = 0
end
for c = 1, CODES * 4 do
  states[c] = 0
end
paths[code("you", 1) + 1] = 1
states[code("svr", 1) * 4 + 1] = 1
for k = 1, tail do
  local u = order[k]
  local here = paths[u + 1]
  local s = u * 4
  local a0, a1, a2, a3 = states[s + 1], states[s + 2], states[s + 3], states[s + 4]
  for j = start[u + 1] + 1, start[u + 2] do
    local v = targets[j]
    paths[v + 1] = (paths[v + 1] + here) % P
    local t = v * 4
    if v == dac then
      states[t + 2] = (states[t + 2] + a0 + a1) % P
      states[t + 4] = (states[t + 4] + a2 + a3) % P
    elseif v == fft then
      states[t + 3] = (states[t + 3] + a0 + a2) % P
      states[t + 4] = (states[t + 4] + a1 + a3) % P
    else
      states[t + 1] = (states[t + 1] + a0) % P
      states[t + 2] = (states[t + 2] + a1) % P
      states[t + 3] = (states[t + 3] + a2) % P
      states[t + 4] = (states[t + 4] + a3) % P
    end
  end
end
local out = code("out", 1)
print(string.format("%d %d", paths[out + 1], states[out * 4 + 4]))
