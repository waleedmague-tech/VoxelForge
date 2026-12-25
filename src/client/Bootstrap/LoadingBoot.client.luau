-- LoadingBoot (VOXEL WORLD): drives the loading screen with real milestones, then calls Finish().
-- The screen itself also waits for the UI preload (images downloaded + drawn) before it fades out.
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local Loading = require(ReplicatedFirst:WaitForChild("VoxelLoading"):WaitForChild("LoadingApi"))

Loading.SetStage(1); Loading.SetMessage("Waking up the world..."); Loading.SetProgress(0.05)
if not game:IsLoaded() then game.Loaded:Wait() end

Loading.SetStage(2); Loading.SetMessage("Growing the cherry blossoms..."); Loading.SetProgress(0.45)
local player = Players.LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()
character:WaitForChild("HumanoidRootPart", 15)

Loading.SetStage(3); Loading.SetMessage("Packing your satchel..."); Loading.SetProgress(0.75)
player:WaitForChild("PlayerGui"):WaitForChild("ExplorationHUD", 15)

Loading.SetStage(4); Loading.SetMessage("Opening your field journal..."); Loading.SetProgress(1)
Loading.Finish()
