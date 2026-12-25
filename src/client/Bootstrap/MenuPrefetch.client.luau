-- MenuPrefetch: after the loading screen, quietly fetch every menu screen and its images in the background,
-- so the first open of a menu is instant instead of a 0.5-1 s download. Uses the same RequestScreen endpoint
-- as AcquireScreen (which returns an already-delivered screen at once), paced under the server's budget
-- (3 requests, refilling 4/s) and paused while a battle is playing.
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ContentProvider = game:GetService("ContentProvider")
local RS = game:GetService("ReplicatedStorage")

-- most-used first
local ORDER = { "VoxelsMenu", "SatchelMenu", "TravelMap", "TrainerMenu", "Journal", "ShopMenu",
	"SurveyMenu", "FieldActivities", "HomesteadMenu", "Achievements", "DossierMenu" }

local player = Players.LocalPlayer
local gui = player:WaitForChild("PlayerGui")
local endpoint = RS:WaitForChild("VoxelHud"):WaitForChild("RequestScreen")

-- wait until the player is in the world (never compete with the loading screen's own downloads)
local Loading = require(ReplicatedFirst:WaitForChild("VoxelLoading"):WaitForChild("LoadingApi"))
local t0 = os.clock()
while not Loading.State.finished and os.clock() - t0 < 60 do task.wait(0.5) end
task.wait(2)

for _, name in ORDER do
	-- yield to battles: their effects and assets come first
	while player:GetAttribute("MeadowPlaying") do task.wait(1) end
	if not gui:FindFirstChild(name) then
		local ok, expected = pcall(endpoint.InvokeServer, endpoint, name)
		if ok and expected == false then -- server budget spent (a menu was opened meanwhile): try again shortly
			task.wait(1)
			ok, expected = pcall(endpoint.InvokeServer, endpoint, name)
		end
		if ok and type(expected) == "number" then
			local screen = gui:WaitForChild(name, 5)
			local t0 = os.clock()
			while screen and screen.Parent and #screen:GetDescendants() < expected and os.clock() - t0 < 5 do task.wait(0.1) end
			if screen then pcall(ContentProvider.PreloadAsync, ContentProvider, { screen }) end
		end
	end
	task.wait(0.4)
end
