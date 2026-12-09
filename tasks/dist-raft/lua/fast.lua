-- dist-raft, fast: node fields in parallel arrays, each log an array of
-- packed entries (term << 32 | value) with an explicit length; replication
-- copies only the suffix after the common prefix.

local P = 1000003

local f = assert(io.open(arg[1]))
local seed, n, ticks, rate = f:read("n", "n", "n", "n")
f:close()

local state = seed
local term, lead, side, len, commit, logs = {}, {}, {}, {}, {}, {}
for i = 1, n do
  term[i], lead[i], side[i], len[i], commit[i], logs[i] = 0, false, 0, 0, 0, {}
end
lead[1] = true
local half = n // 2
local truncated = 0

for _ = 1, ticks do
  state = state * 48271 % 2147483647
  if state % rate == 0 then
    for i = 1, n do
      state = state * 48271 % 2147483647
      side[i] = state % 2
    end
  end
  local ones = 0
  for i = 1, n do ones = ones + side[i] end
  local maj = ones > half and 1 or 0

  local high, top, has = 0, 0, false
  for i = 1, n do
    local t = term[i]
    if t > top then top = t end
    if side[i] == maj and t > high then high = t end
  end
  for i = 1, n do
    if side[i] == maj and lead[i] and term[i] == high then
      has = true
      break
    end
  end
  if not has then
    local cand, best_last, best_len = 0, -1, -1
    for i = 1, n do
      if side[i] == maj then
        local l = len[i]
        local last = l > 0 and logs[i][l] >> 32 or 0
        if last > best_last or (last == best_last and l > best_len) then
          cand, best_last, best_len = i, last, l
        end
        term[i] = top + 1
        lead[i] = false
      end
    end
    lead[cand] = true
  end

  for i = 1, n do
    if lead[i] then
      state = state * 48271 % 2147483647
      local l = len[i] + 1
      logs[i][l] = term[i] << 32 | state % 1000000
      len[i] = l
    end
  end

  for i = 1, n do
    if lead[i] then
      local li, ti, si, log_i = len[i], term[i], side[i], logs[i]
      for j = 1, n do
        if j ~= i and side[j] == si then
          if term[j] > ti then
            lead[i] = false
            break
          end
          term[j] = ti
          lead[j] = false
          local lj, log_j = len[j], logs[j]
          local p = li < lj and li or lj
          while p > 0 and log_i[p] >> 32 ~= log_j[p] >> 32 do p = p - 1 end
          truncated = truncated + lj - p
          for k = p + 1, li do log_j[k] = log_i[k] end
          len[j] = li
        end
      end
    end
  end

  for i = 1, n do
    local l = len[i]
    if lead[i] and side[i] == maj and l > 0 and logs[i][l] >> 32 == term[i] then
      for j = 1, n do
        if side[j] == maj then commit[j] = l end
      end
    end
  end
end

local c, lo = 0, 1
for i = 1, n do
  if commit[i] > c then c, lo = commit[i], i end
end
local d, log = 0, logs[lo]
for k = 1, c do d = (d + k * (log[k] & 0xFFFFFFFF)) % P end
print(string.format("%d %d %d", c, d, truncated))
