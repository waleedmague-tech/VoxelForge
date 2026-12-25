-- Private menu templates are passive ScreenGuis. Each player receives a given screen once.
local storage = game:GetService("ServerStorage"):WaitForChild("MenuTemplates")
local endpoint = game:GetService("ReplicatedStorage"):WaitForChild("VoxelHud"):WaitForChild("RequestScreen")
local Players = game:GetService("Players")
local budgets = {}
Players.PlayerRemoving:Connect(function(player) budgets[player] = nil end)
endpoint.OnServerInvoke = function(player, name)
 if type(name) ~= "string" or #name > 64 then return end
 local template = storage:FindFirstChild(name)
 local gui = player:FindFirstChildOfClass("PlayerGui")
 if not template or not template:IsA("ScreenGui") or not gui then return end
 local existing=gui:FindFirstChild(name)
 if existing then return existing:GetAttribute("AuthoredObjectCount") end
 local now = os.clock()
 local budget = budgets[player] or {time=now, tokens=3}
 budgets[player]=budget
 budget.tokens=math.min(3,budget.tokens+(now-budget.time)*4)
 budget.time=now
 if budget.tokens<1 then return false end
 budget.tokens-=1
 local screen=template:Clone()
 local expected=#screen:GetDescendants()
 screen:SetAttribute("AuthoredObjectCount",expected)
 screen.Enabled=false
 screen.Parent=gui
 return expected
end
