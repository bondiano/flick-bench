-- aoc2024-d22, idiomatic: a table of totals keyed by "a,b,c,d" strings of the
-- four changes and a table per buyer as the set of sequences already offered.

local P = 1000003
local MASK = (1 << 24) - 1

local function next_secret(s)
  s = (s ~ (s << 6)) & MASK
  s = (s ~ (s >> 5)) & MASK
  return (s ~ (s << 11)) & MASK
end

local sum = 0
local totals = {}
for line in io.lines(arg[1]) do
  local s = tonumber(line)
  if s then
    local prices = { s % 10 }
    for _ = 1, 2000 do
      s = next_secret(s)
      prices[#prices + 1] = s % 10
    end
    sum = (sum + s) % P
    -- changes[i] leads from prices[i] to prices[i + 1]
    local changes = {}
    for i = 1, #prices - 1 do
      changes[i] = prices[i + 1] - prices[i]
    end
    local seen = {}
    for i = 5, #prices do
      local key = table.concat(changes, ",", i - 4, i - 1)
      if not seen[key] then
        seen[key] = true
        totals[key] = (totals[key] or 0) + prices[i]
      end
    end
  end
end
local best = 0
for _, total in pairs(totals) do
  best = math.max(best, total)
end
print(string.format("%d %d", sum, best))
