-- render-keyed-diff, idiomatic: row tables in a list, a table from id to old
-- index, table.sort made stable with the old position, patience-sorting LIS.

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

local Model = {}
Model.__index = Model

function Model.new(seed)
  return setmetatable({ state = seed, next_id = 1 }, Model)
end

function Model:below(k)
  self.state = self.state * 48271 % 2147483647
  return self.state % k
end

function Model:new_row()
  local a = self:below(20)
  local c = self:below(10)
  local n = self:below(12)
  local row = { id = self.next_id, label = ADJ[a + 1] .. " " .. COLOUR[c + 1] .. " " .. NOUN[n + 1] }
  self.next_id = self.next_id + 1
  return row
end

local function copy(list)
  return table.move(list, 1, #list, 1, {})
end

local function lis(seq)
  local tails = {}
  for _, v in ipairs(seq) do
    local lo, hi = 1, #tails + 1
    while lo < hi do
      local mid = (lo + hi) // 2
      if tails[mid] < v then
        lo = mid + 1
      else
        hi = mid
      end
    end
    tails[lo] = v
  end
  return #tails
end

local function diff(old, new, totals)
  local old_index = {}
  for i, row in ipairs(old) do
    old_index[row.id] = i
  end
  local new_ids = {}
  for _, row in ipairs(new) do
    new_ids[row.id] = true
  end
  for _, row in ipairs(old) do
    if not new_ids[row.id] then
      totals.removed = totals.removed + 1
    end
  end
  local kept = {}
  for _, row in ipairs(new) do
    local i = old_index[row.id]
    if i == nil then
      totals.inserted = totals.inserted + 1
    else
      if old[i].label ~= row.label then
        totals.updated = totals.updated + 1
      end
      kept[#kept + 1] = i
    end
  end
  totals.moved = totals.moved + #kept - lis(kept)
end

local f = assert(io.open(arg[1]))
local seed, n, rounds = f:read("n", "n", "n")
f:close()

local model = Model.new(seed)
local list = {}
local totals = { inserted = 0, removed = 0, updated = 0, moved = 0 }
for _ = 1, rounds do
  for k = 0, 7 do
    local old = copy(list)
    if k == 0 then
      list = {}
      for i = 1, n do
        list[i] = model:new_row()
      end
    elseif k == 1 then
      for i = 1, #list, 10 do
        local row = list[i]
        list[i] = { id = row.id, label = row.label .. " !!!" }
      end
    elseif k == 2 then
      if #list >= 4 then
        local last = #list - 1
        list[2], list[last] = list[last], list[2]
      end
    elseif k == 3 then
      if #list > 0 then
        table.remove(list, model:below(#list) + 1)
      end
    elseif k == 4 then
      for _ = 1, n do
        list[#list + 1] = model:new_row()
      end
    elseif k == 5 then
      -- table.sort is not stable: ties keep their order through the old position.
      local pos = {}
      for i, row in ipairs(list) do
        pos[row] = i
      end
      table.sort(list, function(a, b)
        if a.label ~= b.label then
          return a.label < b.label
        end
        return pos[a] < pos[b]
      end)
    elseif k == 6 then
      local kept = {}
      for _, row in ipairs(list) do
        if row.id % 3 ~= 0 then
          kept[#kept + 1] = row
        end
      end
      list = kept
      for _ = 1, 10 do
        local i = model:below(#list + 1)
        table.insert(list, i + 1, model:new_row())
      end
    elseif #list > 2 * n then
      list = table.move(list, #list - n + 1, #list, 1, {})
    end
    diff(old, list, totals)
  end
end

local h = 0
for _, row in ipairs(list) do
  h = (h * 31 + row.id % P) % P
  for i = 1, #row.label do
    h = (h * 31 + row.label:byte(i)) % P
  end
end
print(string.format("%d %d %d %d %d", totals.inserted, totals.removed, totals.updated, totals.moved, h))
