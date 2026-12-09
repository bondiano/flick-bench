-- aoc2024-d23, fast: names as codes 26*a + b (0..676), the neighbours of each
-- code as a bit set of 11 64-bit words in one flat table; Bron–Kerbosch over
-- bit sets.

local N, W = 676, 11

-- Names starting with t have codes 494 .. 519.
local function is_t(c)
  return c >= 494 and c < 520
end

-- The position of each single-bit word.
local POSITION = {}
for i = 0, 63 do
  POSITION[1 << i] = i
end

local function popcount(v)
  v = v - ((v >> 1) & 0x5555555555555555)
  v = (v & 0x3333333333333333) + ((v >> 2) & 0x3333333333333333)
  v = (v + (v >> 4)) & 0x0f0f0f0f0f0f0f0f
  return (v * 0x0101010101010101) >> 56
end

-- adj[c * W + k + 1] is word k of the neighbours of code c.
local adj = {}
for i = 1, N * W do
  adj[i] = 0
end
local everyone, nobody = {}, {}
for k = 1, W do
  everyone[k], nobody[k] = 0, 0
end

local data = io.open(arg[1], "rb"):read("a")
local la, lb = {}, {}
for i = 1, #data - 4, 6 do
  local b1, b2, _, b4, b5 = data:byte(i, i + 4)
  local a, b = 26 * (b1 - 97) + b2 - 97, 26 * (b4 - 97) + b5 - 97
  adj[a * W + b // 64 + 1] = adj[a * W + b // 64 + 1] | (1 << (b % 64))
  adj[b * W + a // 64 + 1] = adj[b * W + a // 64 + 1] | (1 << (a % 64))
  everyone[a // 64 + 1] = everyone[a // 64 + 1] | (1 << (a % 64))
  everyone[b // 64 + 1] = everyone[b // 64 + 1] | (1 << (b % 64))
  la[#la + 1], lb[#lb + 1] = math.min(a, b), math.max(a, b)
end

local triangles = 0
for i = 1, #la do
  local a, b = la[i], lb[i]
  local t = is_t(a) or is_t(b)
  for k = 0, W - 1 do
    local word = adj[a * W + k + 1] & adj[b * W + k + 1]
    while word ~= 0 do
      local low = word & -word
      local c = k * 64 + POSITION[low]
      if c > b and (t or is_t(c)) then
        triangles = triangles + 1
      end
      word = word ~ low
    end
  end
end

local function is_empty(s)
  for k = 1, W do
    if s[k] ~= 0 then
      return false
    end
  end
  return true
end

-- The members of s that are neighbours of v.
local function near(s, v)
  local out, base = {}, v * W
  for k = 1, W do
    out[k] = s[k] & adj[base + k]
  end
  return out
end

-- The larger of best and the largest maximal clique that extends r with
-- members of p and none of x.
local function bron_kerbosch(r, p, x, best)
  if is_empty(p) then
    if is_empty(x) and #r > #best then
      return table.move(r, 1, #r, 1, {})
    end
    return best
  end
  local pivot, most = 0, -1
  for k = 1, W do
    local word = p[k] | x[k]
    while word ~= 0 do
      local low = word & -word
      local u, c = (k - 1) * 64 + POSITION[low], 0
      for j = 1, W do
        c = c + popcount(p[j] & adj[u * W + j])
      end
      if c > most then
        pivot, most = u, c
      end
      word = word ~ low
    end
  end
  for k = 1, W do
    local word = p[k] & ~adj[pivot * W + k]
    while word ~= 0 do
      local low = word & -word
      local v = (k - 1) * 64 + POSITION[low]
      r[#r + 1] = v
      best = bron_kerbosch(r, near(p, v), near(x, v), best)
      r[#r] = nil
      p[k] = p[k] & ~low
      x[k] = x[k] | low
      word = word ~ low
    end
  end
  return best
end

local best = bron_kerbosch({}, everyone, nobody, {})
table.sort(best)
local checksum = 0
for i, c in ipairs(best) do
  checksum = checksum + i * c
end
print(string.format("%d %d %d", triangles, #best, checksum))
