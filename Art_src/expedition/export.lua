-- 프로젝트 루트에서 aseprite -b --script Art_src/expedition/export.lua
-- 잘못된 캔버스나 태그가 하나라도 있으면 PNG를 쓰기 전에 중단한다.
local join = app.fs.joinPath
local root = app.params.root or app.fs.currentPath
local source = join(root, "Art_src", "expedition")
local output = app.params.out or join(root, "Art", "expedition")
local jobs = {}
local function render(key, columns, clips)
  local sprite = app.open(join(source, key .. ".aseprite"))
  local w, h = 640, 360
  if clips then w, h = 64, 64 end
  assert(sprite.width == w and sprite.height == h, key .. " expects " .. w .. "x" .. h)
  local count = 0
  if clips then
    for _, clip in ipairs(clips) do
      local tag
      for _, candidate in ipairs(sprite.tags) do
        if candidate.name == clip[1] then tag = candidate end
      end
      assert(tag and tag.fromFrame.frameNumber == count + 1 and
        tag.toFrame.frameNumber == count + clip[2], key .. " invalid tag " .. clip[1])
      count = count + clip[2]
    end
  else
    count = 1
  end
  assert(#sprite.frames == count, key .. " expects " .. count .. " frames")
  local sheet = Image(columns * w, math.ceil(count / columns) * h, ColorMode.RGB)
  for i = 1, count do
    local frame = Image(w, h, ColorMode.RGB)
    frame:drawSprite(sprite, i)
    assert(not frame:isEmpty(), key .. " has empty frame " .. i)
    sheet:drawImage(frame, Point(((i - 1) % columns) * w, math.floor((i - 1) / columns) * h))
  end
  sprite:close()
  table.insert(jobs, { key, sheet })
end

for _, key in ipairs({"crew", "decapolis", "office", "outskirts", "square", "village", "reliquary"}) do
  render(key, 1)
end
for _, key in ipairs({"hero", "holt", "wes", "ines"}) do
  render(key, 8, {{"idle", 8}, {"attack", 8}, {"hit", 6}})
end
for _, key in ipairs({"void_hound", "rift_watcher"}) do
  render(key, 3, {{"idle", 1}, {"attack", 1}, {"hit", 1}})
end
render("charms", 3, {{"feather", 1}, {"aegis", 1}, {"fang", 1}})

for _, job in ipairs(jobs) do
  local file = join(output, job[1] .. ".png")
  local sheet = job[2]
  local unchanged = app.fs.isFile(file) and Image{fromFile=file}:isEqual(sheet)
  if not unchanged then
    if app.params.check then
      error("Export differs from " .. file)
    end
    sheet:saveAs(file)
    print("Exported " .. file)
  end
end
print("Validated " .. #jobs .. " expedition assets.")
