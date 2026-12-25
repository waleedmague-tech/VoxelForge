local profiles = require(script.Parent.VoxelStarterProfiles)
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local store = game:GetService("DataStoreService"):GetDataStore(game:GetService("RunService"):IsStudio() and ("VoxelPlayerProfiles_Studio_v1"..(game.ServerStorage:GetAttribute("QAProfileScope") or "")) or "VoxelPlayerProfiles_v1")
local previews = Instance.new("Folder")
previews.Name = "VoxelStarterPreviews"
local private=Instance.new("Folder")
private.Name="StarterModelSources"
private.Parent=game.ServerStorage
for _,name in {"Stag","Fox","Cairnback"} do
	-- the workspace starter models are optional: a missing one is skipped (Server fills previews from ServerStorage.VoxelModels)
	local folder = workspace:FindFirstChild("starters"); local src = folder and folder:FindFirstChild(name)
	if not src then continue end
	local model = src:Clone()
	for _,v in model:GetDescendants() do
		if v:IsA("LuaSourceContainer") then v:Destroy() elseif v:IsA("BasePart") then v.Anchored=true end
	end
	model.Parent=private
end
previews.Parent=RS
local busy, nextRequest, owned = {},{},{}
local remote=Instance.new("RemoteFunction")
remote.Name="VoxelStarterRequest"
local function request(player,choice,fromClient)
	if owned[player] then return owned[player] end
	if busy[player] or (fromClient and os.clock()<(nextRequest[player] or 0)) then return {state="busy"} end
	busy[player]=true
	local result=profiles.request(store,"player_"..player.UserId,choice)
	busy[player]=nil
	if player.Parent==Players then
		if fromClient then nextRequest[player]=os.clock()+0.7 end
		if result.state=="owned" then
			owned[player]=result
			player:SetAttribute("StarterSpecies",result.species)
			player:SetAttribute("StarterVoxelId",result.id)
		end
	end
	return result
end
remote.OnServerInvoke=function(player,choice)
	return request(player,choice,true)
end
local function restore(player)
	local delaySeconds=1
	while player.Parent==Players and not owned[player] do
		local result=request(player,nil,false)
		if result.state=="owned" or result.state=="choose" then return end
		task.wait(delaySeconds)
		delaySeconds=math.min(delaySeconds*2,30)
	end
end
Players.PlayerAdded:Connect(restore)
for _,player in Players:GetPlayers() do task.spawn(restore,player) end
Players.PlayerRemoving:Connect(function(p) busy[p]=nil nextRequest[p]=nil owned[p]=nil end)
remote.Parent=RS
