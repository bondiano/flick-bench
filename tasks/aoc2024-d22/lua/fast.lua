-- aoc2024-d22, fast: flat arrays of 19^4 totals and buyer stamps, indexed by
-- a rolling base-19 number of the last four changes.

local P = 1000003
local MASK = (1 << 24) - 1
local SEQS = 19 * 19 * 19 * 19

local f = assert(io.open(arg[1], "rb"))
local text = f:read("a")
f:close()

-- Sequence k (0-based) lives at index k + 1.
local totals, stamp = {}, {}
for k = 1, SEQS do
  totals[k], stamp[k] = 0, 0
end
local buyer, sum = 0, 0
for digits in text:gmatch("%d+") do
  buyer = buyer + 1
  local s = tonumber(digits)
  local price, key = s % 10, 0
  for i = 0, 1999 do
    s = (s ~ (s << 6)) & MASK
    s = s ~ (s >> 5)
    s = (s ~ (s << 11)) & MASK
    local q = s % 10
    key = (key * 19 + q + 9 - price) % SEQS
    price = q
    -- stamp[ix] == buyer marks the sequence as already offered by this buyer.
    local ix = key + 1
    if i >= 3 and stamp[ix] ~= buyer then
      stamp[ix] = buyer
      totals[ix] = totals[ix] + q
    end
  end
  sum = (sum + s) % P
end
local best = 0
for k = 1, SEQS do
  if totals[k] > best then
    best = totals[k]
  end
end
print(string.format("%d %d", sum, best))
