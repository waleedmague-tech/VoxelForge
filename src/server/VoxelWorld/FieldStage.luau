local CreatureModels = require(script.Parent.CreatureModels)
local Rig = require(script.Parent.Rig)
local Stage = {}
local followers = {}

function Stage.removeFollower(player)
 local model = followers[player]
 if model then
  followers[player] = nil
  model:Destroy()
 end
 player:SetAttribute("FieldCompanion", nil)
end

function Stage.deploy(player, profile, id)
 local voxel = profile.voxels[id]
 assert(voxel and table.find(profile.party, id) and voxel.hp > 0, "Choose a healthy party member")
 assert(not profile.mount and not profile.battle, "Finish your current activity")
 if player:GetAttribute("FieldCompanion") == id then
  Stage.removeFollower(player)
  return "Companion recalled"
 end
 local character = player.Character
 local body = character and character:FindFirstChild("HumanoidRootPart")
 local humanoid = character and character:FindFirstChildOfClass("Humanoid")
 assert(body and humanoid and humanoid.Health > 0, "Character unavailable")
 local template = CreatureModels.resolve(voxel.species)
 assert(template, "Companion model unavailable")

 -- 2026-12-01: every species is a lightweight marker drawn by the client follower (was Fox only; others were a welded clone)
 local model = Instance.new("Model")
 if false then
  local center, size = model:GetBoundingBox()
  local beside = body.Size.X * .5 + size.X * .5 + .75
  local foot = character:FindFirstChild("LeftFoot") or character:FindFirstChild("Left Leg")
  local floor = foot and foot.Position.Y - foot.Size.Y * .5 or body.Position.Y - body.Size.Y * .5 - humanoid.HipHeight
  local relativeHeight = floor - body.Position.Y + size.Y * .5
  model:PivotTo(body.CFrame * CFrame.new(beside, relativeHeight, 1) * center:ToObjectSpace(model:GetPivot()))
  local mountPoint = Rig.prepare(model, true)
  local weld = Instance.new("WeldConstraint")
  weld.Part0 = body
  weld.Part1 = mountPoint
  weld.Parent = mountPoint
 end
 model.Name = "FieldCompanion"
 model:SetAttribute("Owner", player.UserId)
 model:SetAttribute("Unit", id)
 model:SetAttribute("Species", voxel.species)
 model:SetAttribute("Rare", voxel.rare == true)
 Stage.removeFollower(player)
 followers[player] = model
 model.Parent = character
 player:SetAttribute("FieldCompanion", id)
 return "Sent out "..(voxel.nickname or voxel.species)
end

return Stage
