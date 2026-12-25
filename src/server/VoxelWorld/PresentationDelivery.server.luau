-- Packages are cosmetics with a finite private transfer and no gameplay authority.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local packages = game:GetService("ServerStorage"):WaitForChild("PresentationPackages")
local request = ReplicatedStorage.Presentation.VFX:WaitForChild("RequestPackage")
local states = {}

local function release(state, id, expected)
	if state.active[id] ~= expected then return end
	state.active[id] = nil
	state.count -= 1
	expected:Destroy()
end

Players.PlayerRemoving:Connect(function(player)
	local state = states[player]
	if not state then return end
	states[player] = nil
	for id, payload in state.active do release(state, id, payload) end
end)

request.OnServerEvent:Connect(function(player, id, receipt)
	if type(id) ~= "string" or #id > 64 then return end
	local state = states[player]
	if receipt ~= nil then
		local payload = state and state.active[id]
		if payload and receipt == payload:GetAttribute("Receipt") then release(state, id, payload) end
		return
	end
	local source = packages:FindFirstChild(id)
	local gui = player:FindFirstChildOfClass("PlayerGui")
	if not source or not source:IsA("Folder") or not gui then return end
	local now = os.clock()
	if not state then
		state = {active={}, count=0, receipt=0, tokens=4, updated=now}
		states[player] = state
	end
	if state.active[id] or state.count >= 4 then return end
	state.tokens = math.min(4, state.tokens + (now-state.updated)/5)
	state.updated = now
	if state.tokens < 1 then return end
	state.tokens -= 1
	state.receipt += 1
	local payload = source:Clone()
	payload.Name = "MovePackage_" .. id
	local expected = #payload:GetDescendants()
	payload:SetAttribute("ExpectedObjects", expected)
	payload:SetAttribute("Receipt", state.receipt)
	state.active[id] = payload
	state.count += 1
	payload.Parent = gui
	task.delay(30, function() release(state, id, payload) end)
end)
