-- Atomic NPC rigs arrive together. Start fetching outfit art on stream-in, even behind the camera.
local tags=game:GetService("CollectionService")
local content=game:GetService("ContentProvider")
local tag="PreloadNpcOutfit"
local seen={}
local queue={}
local running=false
local function enqueue(model)
 if not model:IsDescendantOf(workspace) then return end
 for _,item in model:GetDescendants() do
  local key
  if item:IsA("MeshPart") then key="mesh:"..item.MeshId.."|"..item.TextureID
  elseif item:IsA("Shirt") then key=item.ShirtTemplate
  elseif item:IsA("Pants") then key=item.PantsTemplate
  elseif item:IsA("SpecialMesh") then key="mesh:"..item.MeshId.."|"..item.TextureId end
  if key and key~="" and not seen[key] then
   seen[key]=true;table.insert(queue,{key,item})
  end
 end
 if running or #queue==0 then return end
 running=true
 task.defer(function()
  while #queue>0 do
   local batch,keys={},{}
   for i=1,math.min(16,#queue) do
    local row=table.remove(queue)
    if row[2]:IsDescendantOf(workspace) then table.insert(batch,row[2]);table.insert(keys,row[1]) else seen[row[1]]=nil end
   end
   local complete=true
   local ok=pcall(function() content:PreloadAsync(batch,function(_,status)
    if status~=Enum.AssetFetchStatus.Success then complete=false end
   end) end)
   if not ok or not complete then for _,key in keys do seen[key]=nil end end
  end
  running=false
 end)
end
tags:GetInstanceAddedSignal(tag):Connect(enqueue)
for _,npc in tags:GetTagged(tag) do enqueue(npc) end
