-- dist-raft, idiomatic: a table per node with its log in a list of entry
-- tables; replication truncates a follower's log to the common prefix and
-- moves the leader's suffix in with table.move.

local P = 1000003

local f = assert(io.open(arg[1]))
local seed, n, ticks, rate = f:read("n", "n", "n", "n")
f:close()

local state = seed
local function below(k)
  state = state * 48271 % 2147483647
  return state % k
end

local function last_term(node)
  local log = node.log
  return #log > 0 and log[#log].term or 0
end

local nodes = {}
for i = 1, n do
  nodes[i] = { term = 0, log = {}, commit = 0, lead = i == 1, side = 0 }
end

-- Elects a leader on side s unless it has one with its highest term.
local function elect(s)
  local high, top = 0, 0
  for _, node in ipairs(nodes) do
    top = math.max(top, node.term)
    if node.side == s then high = math.max(high, node.term) end
  end
  for _, node in ipairs(nodes) do
    if node.side == s and node.lead and node.term == high then return end
  end
  local candidate
  for _, node in ipairs(nodes) do
    if node.side == s then
      if not candidate or last_term(node) > last_term(candidate)
        or (last_term(node) == last_term(candidate) and #node.log > #candidate.log) then
        candidate = node
      end
    end
  end
  for _, node in ipairs(nodes) do
    if node.side == s then
      node.term = top + 1
      node.lead = false
    end
  end
  candidate.lead = true
end

-- The leader overwrites the logs of the nodes on its side: the number of
-- entries truncated.
local function replicate(leader)
  local truncated = 0
  for _, f in ipairs(nodes) do
    if f ~= leader and f.side == leader.side then
      if f.term > leader.term then
        leader.lead = false
        break
      end
      f.term = leader.term
      f.lead = false
      local li, lj = #leader.log, #f.log
      local p = math.min(li, lj)
      while p > 0 and leader.log[p].term ~= f.log[p].term do p = p - 1 end
      truncated = truncated + lj - p
      for k = lj, li + 1, -1 do f.log[k] = nil end
      table.move(leader.log, p + 1, li, p + 1, f.log)
    end
  end
  return truncated
end

local truncated = 0
for _ = 1, ticks do
  if below(rate) == 0 then
    for _, node in ipairs(nodes) do node.side = below(2) end
  end
  local ones = 0
  for _, node in ipairs(nodes) do ones = ones + node.side end
  local majority = ones > n // 2 and 1 or 0
  elect(majority)
  for _, node in ipairs(nodes) do
    if node.lead then
      node.log[#node.log + 1] = { term = node.term, value = below(1000000) }
    end
  end
  for _, node in ipairs(nodes) do
    if node.lead then truncated = truncated + replicate(node) end
  end
  for _, node in ipairs(nodes) do
    if node.lead and node.side == majority and #node.log > 0 and last_term(node) == node.term then
      for _, other in ipairs(nodes) do
        if other.side == majority then other.commit = #node.log end
      end
      break
    end
  end
end

local c = 0
for _, node in ipairs(nodes) do c = math.max(c, node.commit) end
local d = 0
for _, node in ipairs(nodes) do
  if node.commit == c then
    for k = 1, c do d = (d + k * node.log[k].value) % P end
    break
  end
end
print(string.format("%d %d %d", c, d, truncated))
