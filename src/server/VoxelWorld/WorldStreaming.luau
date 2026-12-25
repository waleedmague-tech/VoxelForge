-- Configure a completed world prefab before parenting it, or apply to an authored world in Studio.
-- These are replication unit limits, not player distances. Roblox tracks distance per client.
local WorldStreaming={}
local Players=game:GetService("Players")
local function inherited(model)
 local parent=model.Parent
 while parent and parent~=workspace do
  if parent:IsA("Model") and (Players:GetPlayerFromCharacter(parent) or parent.ModelStreamingMode~=Enum.ModelStreamingMode.Default) then return true end
  parent=parent.Parent
 end
 return false
end

local function configure(model)
 if model.ModelStreamingMode~=Enum.ModelStreamingMode.Default or Players:GetPlayerFromCharacter(model) then return false end
 local parts=0
 local budget=256
 local function inspect(container)
  local children=container:GetChildren()
  budget-=#children
  if budget<0 then return false end
  for _,child in children do
   if child:IsA("Model") and child.ModelStreamingMode~=Enum.ModelStreamingMode.Default and child.ModelStreamingMode~=Enum.ModelStreamingMode.Atomic then return false end
   if child:IsA("BasePart") then parts+=1 end
   if not inspect(child) then return false end
  end
  return true
 end
 if not inspect(model) or parts==0 then return false end
 local size=model:GetExtentsSize()
 if math.max(size.X,size.Y,size.Z)>256 then return false end
 model.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
 return true
end

function WorldStreaming.prepare(model)
 if not model:IsA("Model") or inherited(model) then return false end
 return configure(model)
end

function WorldStreaming.prepareTree(root)
 local count=0
 local function visit(obj)
  if obj:IsA("Model") then
   if obj.ModelStreamingMode~=Enum.ModelStreamingMode.Default or Players:GetPlayerFromCharacter(obj) then return end
   if configure(obj) then count+=1;return end
  end
  for _,child in obj:GetChildren() do
   if child:IsA("Folder") or child:IsA("Model") then visit(child) end
  end
 end
 if not inherited(root) then visit(root) end
 return count
end
return WorldStreaming
