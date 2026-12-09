-- render-keyed-diff, fast: rows are dense ids; labels, versions and old positions
-- live in arrays indexed by id with generation stamps, buffers are reused, an
-- update bumps a version instead of comparing strings, and the sort breaks label
-- ties with the stamped old position (table.sort is not stable).

local ADJ = {
  "quick", "silent", "brave", "tiny", "bright", "calm", "eager", "fancy", "gentle", "happy",
  "jolly", "kind", "lively", "merry", "nimble", "odd", "proud", "quiet", "rapid", "witty",
}
local COLOUR = { "red", "amber", "green", "teal", "blue", "indigo", "violet", "white", "black", "grey" }
local NOUN = {
  "table", "lamp", "river", "cloud", "piano", "garden", "rocket", "pencil", "window", "bridge",
  "candle", "harbor",
}
local P = 1000003

local f = assert(io.open(arg[1]))
local seed, n, rounds = f:read("n", "n", "n")
f:close()

local state = seed
local labels, version = {}, {}
local next_id = 1
-- old_stamp[id] == generation marks id as present before the operation, new_stamp after it.
local old_stamp, new_stamp, old_pos, old_version = {}, {}, {}, {}
local generation = 0
-- list[1..len] is the current list, old[1..old_len] the one before the operation.
local list, len = {}, 0
local old, old_len = {}, 0
local tails = {}
local inserted, removed, updated, moved = 0, 0, 0, 0

local function below(k)
  state = state * 48271 % 2147483647
  return state % k
end

local function new_row()
  local a = below(20)
  local c = below(10)
  local m = below(12)
  local id = next_id
  next_id = id + 1
  labels[id] = ADJ[a + 1] .. " " .. COLOUR[c + 1] .. " " .. NOUN[m + 1]
  version[id] = 0
  old_stamp[id], new_stamp[id], old_pos[id], old_version[id] = 0, 0, 0, 0
  return id
end

-- Shrinks list to new_len, clearing the tail so table.sort sees the right length.
local function truncate(new_len)
  for i = new_len + 1, len do
    list[i] = nil
  end
  len = new_len
end

local function by_label(a, b)
  local la, lb = labels[a], labels[b]
  if la ~= lb then
    return la < lb
  end
  return old_pos[a] < old_pos[b]
end

for _ = 1, rounds do
  for k = 0, 7 do
    generation = generation + 1
    local g = generation
    for i = 1, len do
      local id = list[i]
      old[i] = id
      old_stamp[id] = g
      old_pos[id] = i
      old_version[id] = version[id]
    end
    old_len = len

    if k == 0 then
      truncate(0)
      for i = 1, n do
        list[i] = new_row()
      end
      len = n
    elseif k == 1 then
      for i = 1, len, 10 do
        local id = list[i]
        labels[id] = labels[id] .. " !!!"
        version[id] = version[id] + 1
      end
    elseif k == 2 then
      if len >= 4 then
        list[2], list[len - 1] = list[len - 1], list[2]
      end
    elseif k == 3 then
      if len > 0 then
        local i = below(len) + 1
        table.move(list, i + 1, len, i)
        truncate(len - 1)
      end
    elseif k == 4 then
      for i = len + 1, len + n do
        list[i] = new_row()
      end
      len = len + n
    elseif k == 5 then
      table.sort(list, by_label)
    elseif k == 6 then
      local w = 0
      for r = 1, len do
        local id = list[r]
        if id % 3 ~= 0 then
          w = w + 1
          list[w] = id
        end
      end
      truncate(w)
      for _ = 1, 10 do
        local i = below(len + 1) + 1
        local id = new_row()
        table.move(list, i, len, i + 1)
        list[i] = id
        len = len + 1
      end
    elseif len > 2 * n then
      table.move(list, len - n + 1, len, 1)
      truncate(n)
    end

    for i = 1, len do
      new_stamp[list[i]] = g
    end
    for i = 1, old_len do
      if new_stamp[old[i]] ~= g then
        removed = removed + 1
      end
    end
    local kept, lis = 0, 0
    for i = 1, len do
      local id = list[i]
      if old_stamp[id] ~= g then
        inserted = inserted + 1
      else
        if old_version[id] ~= version[id] then
          updated = updated + 1
        end
        kept = kept + 1
        local v = old_pos[id]
        local lo, hi = 1, lis + 1
        while lo < hi do
          local mid = (lo + hi) // 2
          if tails[mid] < v then
            lo = mid + 1
          else
            hi = mid
          end
        end
        tails[lo] = v
        if lo > lis then
          lis = lo
        end
      end
    end
    moved = moved + kept - lis
  end
end

local h = 0
for i = 1, len do
  local id = list[i]
  h = (h * 31 + id % P) % P
  local label = labels[id]
  for j = 1, #label do
    h = (h * 31 + label:byte(j)) % P
  end
end
print(string.format("%d %d %d %d %d", inserted, removed, updated, moved, h))
