-- aoc2024-d09, idiomatic: a block table with two pointers for part 1; file
-- and gap span tables with a linear search for part 2, empty gaps removed.

-- The checksum after moving single blocks; false marks a free block.
local function compact_blocks(digits)
  local blocks = {}
  for i, d in ipairs(digits) do
    local id = (i % 2 == 1) and (i - 1) // 2 or false
    for _ = 1, d do
      blocks[#blocks + 1] = id
    end
  end
  local left, right = 1, #blocks
  while true do
    while left < right and blocks[left] do
      left = left + 1
    end
    while left < right and not blocks[right] do
      right = right - 1
    end
    if left >= right then
      break
    end
    blocks[left], blocks[right] = blocks[right], false
  end
  local sum = 0
  for p, id in ipairs(blocks) do
    if id then
      sum = sum + (p - 1) * id
    end
  end
  return sum
end

-- The checksum after moving whole files.
local function compact_files(digits)
  local files, gaps = {}, {}
  local pos = 0
  for i, d in ipairs(digits) do
    if i % 2 == 1 then
      files[#files + 1] = { start = pos, len = d }
    elseif d > 0 then
      gaps[#gaps + 1] = { start = pos, len = d }
    end
    pos = pos + d
  end
  for f = #files, 1, -1 do
    local file = files[f]
    for j, gap in ipairs(gaps) do
      if gap.start >= file.start then
        break
      end
      if gap.len >= file.len then
        file.start = gap.start
        gap.start = gap.start + file.len
        gap.len = gap.len - file.len
        if gap.len == 0 then
          table.remove(gaps, j)
        end
        break
      end
    end
  end
  local sum = 0
  for f, file in ipairs(files) do
    for p = file.start, file.start + file.len - 1 do
      sum = sum + (f - 1) * p
    end
  end
  return sum
end

local f = assert(io.open(arg[1], "r"))
local line = f:read("l")
f:close()
local digits = {}
for c in line:gmatch("%d") do
  digits[#digits + 1] = tonumber(c)
end
print(string.format("%d %d", compact_blocks(digits), compact_files(digits)))
