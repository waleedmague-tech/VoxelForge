--!strict
-- HomesteadApi: FRONTEND-ONLY interface for the Homestead (Camp) window. No remotes here.
--
--   local Home = require(game.ReplicatedStorage.VoxelHud.HomesteadApi)
--   Home.SetStatus("Your garden bed is empty.\nStart planting to grow your first crops!")
--   Home.SetRows({                                   -- fixed slots: 1 green, 2 brown, 3 purple, 4 blue
--       { id = "travel", title = "Travel Home", note = "Return to your homestead and manage your garden." },
--       { id = "plant", title = "Plant a Seed", note = "...", enabled = false },
--       ... })
--   Home.Open()
--   Home.OnRow:Connect(function(id) end)             -- an enabled row was pressed
--   Home.OnTab:Connect(function(tab) end)            -- "Home" | "Plants" | "Helpers" | "Stools"

local Home = {}
local function signal()
	local be = Instance.new("BindableEvent")
	return { Event = be.Event, Fire = function(_, ...) be:Fire(...) end, Connect = function(_, fn) return be.Event:Connect(fn) end }
end
Home.OnRow = signal()
Home.OnTab = signal()
Home.OnClose = signal()
Home.Changed = signal()

Home.State = { open = false, rows = {} :: { any }, status = "" }
local S = Home.State
local function set(k, v) (S :: any)[k] = v; Home.Changed:Fire(k) end

function Home.Open() set("open", true) end
function Home.Close() set("open", false) end
function Home.SetRows(list: { any }) set("rows", list) end
function Home.SetStatus(text: string) set("status", text) end

return Home
