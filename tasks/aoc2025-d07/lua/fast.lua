-- aoc2025-d07, fast: two flat arrays of path counts, swapped between rows.
-- A count is kept in 1..P (P standing for 0), so 0 marks a column without a beam.

local P = 1000003
local SPLITTER = string.byte("^")
local byte = string.byte

local f = assert(io.open(arg[1], "rb"))
local text = f:read("a")
f:close()

-- Column x (1-based) of row y (0-based) is text byte y * (width + 1) + x.
local width = text:find("\n", 1, true) - 1
local height = #text // (width + 1)
local cur, next = {}, {}
for x = 1, width do
  cur[x], next[x] = 0, 0
end
cur[text:find("S", 1, true)] = 1

local hit = 0
for y = 1, height - 1 do
  local base = y * (width + 1)
  for x = 1, width do
    local n = cur[x]
    if n ~= 0 then
      cur[x] = 0
      if byte(text, base + x) == SPLITTER then
        hit = hit + 1
        local s = next[x - 1] + n
        next[x - 1] = s > P and s - P or s
        s = next[x + 1] + n
        next[x + 1] = s > P and s - P or s
      else
        local s = next[x] + n
        next[x] = s > P and s - P or s
      end
    end
  end
  cur, next = next, cur
end
local total = 0
for x = 1, width do
  total = (total + cur[x]) % P
end
print(string.format("%d %d", hit, total))
