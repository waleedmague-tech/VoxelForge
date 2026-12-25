--!strict
-- AchievementsApi: FRONTEND-ONLY interface for the Achievements window (opened from Field Activities). No remotes here.
-- Categories and achievements are plain data, so new ones need no UI change.
--
--   local Ach = require(game.ReplicatedStorage.VoxelHud.AchievementsApi)
--   Ach.SetCategories({ { id = "all", name = "All", icon = "all" }, { id = "exploration", name = "Exploration", icon = "exploration" }, ... })
--        -- icon: "all" | "exploration" | "activities" | "voxels" | "progression" | "special" | any rbxassetid
--        -- the category with id "all" lists every achievement
--   Ach.SetAchievements({
--        { id = "explorer", category = "exploration", title = "Explorer", description = "Discover new areas across the world.",
--          icon = "explorer",              -- "explorer" | "voxel" | "sprout" | any rbxassetid (the medallion)
--          progress = 5, goal = 10,
--          reward = "rbxassetid://...",    -- optional reward image (default: the gift)
--          claimed = false },             -- progress >= goal and not claimed: the gift bounces and can be claimed
--   })
--   Ach.Update("explorer", { progress = 6 })     -- change some fields of one achievement (bar animates)
--   Ach.Open("all")
--   Ach.OnClaim:Connect(function(id) end)         -- the player pressed a ready reward; the backend grants it
--                                                 -- and calls Ach.Update(id, { claimed = true })
--   Ach.OnCategory:Connect(function(categoryId) end)
--   Ach.OnClose:Connect(function() end)

local Ach = {}
local function signal()
	local be = Instance.new("BindableEvent")
	return { Event = be.Event, Fire = function(_, ...) be:Fire(...) end, Connect = function(_, fn) return be.Event:Connect(fn) end }
end
Ach.OnClaim = signal()
Ach.OnCategory = signal()
Ach.OnClose = signal()
Ach.Changed = signal()

Ach.State = { open = false, categories = {} :: { any }, achievements = {} :: { any }, category = "all" }
local S = Ach.State
local function set(k: string, v: any) (S :: any)[k] = v; Ach.Changed:Fire(k) end

function Ach.SetCategories(list: { any }) set("categories", list) end
function Ach.SetAchievements(list: { any }) set("achievements", list) end
function Ach.Update(id: string, fields: { [string]: any })
	for _, a in S.achievements do
		if a.id == id then
			for k, v in fields do a[k] = v end
			Ach.Changed:Fire("achievement", id)
			return
		end
	end
end
function Ach.Select(categoryId: string) set("category", categoryId) end
function Ach.Open(categoryId: string?)
	if categoryId then S.category = categoryId end
	set("open", true)
end
function Ach.Close() set("open", false) end

return Ach
