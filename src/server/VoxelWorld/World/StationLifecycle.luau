-- Observe only tagged station parts, including tagged kits moved between storage and Workspace.
local function watchStations(tags, tag, worldRoot, enter, leave)
 local records = {}
 local function watch(marker)
  if records[marker] or not marker:IsA("BasePart") then return end
  local record = {inside = false}
  records[marker] = record
  local function transition(inside)
   if records[marker] ~= record then return end
   if record.inside == inside then return end
   record.inside = inside
   if inside then enter(marker) else leave(marker) end
  end
  record.connection = marker.AncestryChanged:Connect(function(_, parent)
   transition(parent ~= nil and (parent == worldRoot or parent:IsDescendantOf(worldRoot)))
  end)
  transition(marker:IsDescendantOf(worldRoot))
 end
 local function unwatch(marker)
  local record = records[marker]
  if not record then return end
  records[marker] = nil
  record.connection:Disconnect()
  if record.inside then leave(marker) end
 end
 local added = tags:GetInstanceAddedSignal(tag):Connect(watch)
 local removed = tags:GetInstanceRemovedSignal(tag):Connect(unwatch)
 for _, marker in tags:GetTagged(tag) do watch(marker) end

 return function()
  added:Disconnect()
  removed:Disconnect()
  for marker in records do unwatch(marker) end
 end
end

return watchStations
