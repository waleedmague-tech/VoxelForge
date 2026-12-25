-- Static world specimens and a single rigid assembly for carried or ridden ones.
local Rig={}

function Rig.prepare(model,attached)
 local root=model.PrimaryPart
 local reused=root and root:GetAttribute("VWStaticRoot")==true
 if not reused then
  local center=model:GetBoundingBox()
  root=Instance.new("Part")
  root.Name="CreatureRoot"
  root.Size=Vector3.one*.20
  root.CFrame=center
  root.Transparency=1
  root.CastShadow=false
  root:SetAttribute("VWStaticRoot",true)
  root.Parent=model
  model.PrimaryPart=root
 end
 local mounted=attached==true
 root.Anchored=not mounted
 root.Massless=true
 root.CanCollide,root.CanQuery,root.CanTouch=false,false,false
 if reused and root:GetAttribute("Attached")==mounted then return root end
 for _,node in model:GetDescendants() do
  if node:IsA("JointInstance") or node:IsA("WeldConstraint") then
   node:Destroy()
  elseif node~=root and node:IsA("BasePart") then
   node.Anchored=not mounted
   node.CanCollide,node.CanQuery,node.CanTouch=false,false,false
   if mounted then
    node.Massless=true
    local weld=Instance.new("WeldConstraint")
    weld.Part0=root;weld.Part1=node;weld.Parent=root
   end
  end
 end
 root:SetAttribute("Attached",mounted)
 return root
end

return Rig
