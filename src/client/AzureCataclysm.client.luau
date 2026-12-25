-- Press G to fire Azure Cataclysm (client-side showcase). Tune ReplicatedStorage.AzureCataclysmFX.CONFIG.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local FX = require(game:GetService("ReplicatedStorage"):WaitForChild("AzureCataclysmFX"))

local KEY = Enum.KeyCode.G
local player = Players.LocalPlayer
local busy = false
task.spawn(FX.preload)

UserInputService.InputBegan:Connect(function(input, typing)
	if typing or busy or input.KeyCode ~= KEY then return end
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	busy = true
	local ok, fx = pcall(FX.start, hrp.CFrame, char, true)
	if not ok then
		warn("Azure Cataclysm could not start: " .. tostring(fx))
		busy = false
		return
	end
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if t >= fx.length or not char.Parent then
			conn:Disconnect(); fx:destroy(); busy = false
			return
		end
		fx:step(t)
	end)
end)
