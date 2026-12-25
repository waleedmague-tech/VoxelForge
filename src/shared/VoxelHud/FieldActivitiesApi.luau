--!strict
-- FieldActivitiesApi: FRONTEND-ONLY interface for the Field Activities window. No remotes here.
--
--   local Activities = require(game.ReplicatedStorage.VoxelHud.FieldActivitiesApi)
--   Activities.Open()
--   Activities.SetLocked("Breeding", true)              -- dims a card and makes it unclickable
--   Activities.OnActivity:Connect(function(id) end)     -- "Cooking" | "Farming" | "Mining" | "Lumbering"
--                                                       -- | "Fishing" | "Building" | "Breeding" | "Special"
--   Activities.OnTab:Connect(function(tab) end)         -- "Journal" | "Survey" | "Quests" | "Achievements"
--   Activities.OnClose:Connect(function() end)

local Activities = {}
local function signal()
	local be = Instance.new("BindableEvent")
	return { Event = be.Event, Fire = function(_, ...) be:Fire(...) end, Connect = function(_, fn) return be.Event:Connect(fn) end }
end
Activities.OnActivity = signal()
Activities.OnTab = signal()
Activities.OnClose = signal()
Activities.Changed = signal()

Activities.State = { open = false, locked = {} :: { [string]: boolean } }
local S = Activities.State
local function set(k, v) (S :: any)[k] = v; Activities.Changed:Fire(k) end

function Activities.Open() set("open", true) end
function Activities.Close() set("open", false) end
function Activities.SetLocked(id: string, locked: boolean) S.locked[id] = locked or nil; Activities.Changed:Fire("locked") end

-- Route to the API state even while the destination ScreenGui is still replicating.
local destinations: { [string]: ModuleScript } = {
	Journal = script.Parent.JournalApi,
	Achievements = script.Parent.AchievementsApi,
}
local routeVersion = 0
Activities.OnTab:Connect(function(tab: string)
	routeVersion += 1
	local destination = destinations[tab]
	if not destination then return end
	local version = routeVersion
	Activities.Close()
	task.delay(0.25, function()
		if version == routeVersion then require(destination).Open() end
	end)
end)

return Activities
