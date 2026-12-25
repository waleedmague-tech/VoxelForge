-- Distance detail for dense, static algae. The retained prefix is spatially
-- distributed within each clump by the authoring bake.
local tags = game:GetService("CollectionService")
local tag = "MeadowAlgaePatch"
local patches = {}
local running = true
local lastEye
local dirty = true

local function levelAt(distance, previous)
 if distance < (previous == 0 and 125 or 105) then return 0 end
 if distance < (previous == 2 and 215 or 245) then return 1 end
 return 2
end

local function apply(entry, blade)
 local rank = blade:GetAttribute("MeadowFoliageRank")
 if type(rank) ~= "number" or not blade:IsA("MeshPart") then return end
 local prior = entry.hidden[blade]
 if rank > entry.limit then
  if prior == nil and blade.LocalTransparencyModifier < 1 then
   entry.hidden[blade] = blade.LocalTransparencyModifier
   blade.LocalTransparencyModifier = 1
  end
 elseif prior ~= nil then
  if blade.LocalTransparencyModifier == 1 then blade.LocalTransparencyModifier = prior end
  entry.hidden[blade] = nil
 end
end

local function restore(entry, blade)
 local prior = entry.hidden[blade]
 if prior ~= nil and blade.LocalTransparencyModifier == 1 then blade.LocalTransparencyModifier = prior end
 entry.hidden[blade] = nil
end

local function register(patch)
 if patches[patch] or not patch:IsDescendantOf(workspace) then return end
 local entry = {hidden={},limit=math.huge}
 patches[patch] = entry
 entry.added = patch.ChildAdded:Connect(function(blade) apply(entry,blade) end)
 entry.removed = patch.ChildRemoved:Connect(function(blade) restore(entry,blade) end)
 dirty = true
end

local function unregister(patch)
 local entry = patches[patch]
 if not entry then return end
 patches[patch] = nil
 entry.added:Disconnect()
 entry.removed:Disconnect()
 for blade in entry.hidden do restore(entry,blade) end
end

local added = tags:GetInstanceAddedSignal(tag):Connect(register)
local removed = tags:GetInstanceRemovedSignal(tag):Connect(unregister)
local settingsChanged = script:GetAttributeChangedSignal("FullDetail"):Connect(function() dirty=true end)
script.Destroying:Connect(function()
 running=false
 added:Disconnect()
 removed:Disconnect()
 settingsChanged:Disconnect()
 for patch in patches do unregister(patch) end
end)
for _,patch in tags:GetTagged(tag) do register(patch) end

while running do
 local camera=workspace.CurrentCamera
 if camera then
  local eye=camera.CFrame.Position
  if dirty or not lastEye or (eye-lastEye).Magnitude>4 then
   dirty=false
   lastEye=eye
   local full=script:GetAttribute("FullDetail")==true
   local slice=os.clock()
   for patch,entry in patches do
    local center=patch:GetAttribute("MeadowFoliageCenter")
    local count=patch:GetAttribute("MeadowFoliageCount")
    if typeof(center)~="Vector3" or type(count)~="number" then dirty=true;continue end
    local level=full and 0 or levelAt((center-eye).Magnitude,entry.level)
    if level~=entry.level then
     entry.level=level
     entry.limit=level==0 and math.huge or math.max(3,math.ceil(count*(level==1 and .5 or .25)))
     for _,blade in patch:GetChildren() do apply(entry,blade) end
    end
    if os.clock()-slice>.0015 then task.wait();if not running then return end;slice=os.clock() end
   end
  end
 end
 task.wait(.25)
end
