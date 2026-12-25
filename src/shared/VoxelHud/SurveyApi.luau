--!strict
-- SurveyApi: FRONTEND-ONLY interface for the Survey Board (quests). No remotes here.
--
--   local Survey = require(game.ReplicatedStorage.VoxelHud.SurveyApi)
--   Survey.SetProgress(0, 2)                                  -- wild species documented
--   Survey.SetTasks({ { id = "travel", title = "Travel to Meadow", note = "In Meadow village, ...", icon = "map",
--                       enabled = true }, ... })               -- up to 3; icon: "map" | "notes" | "badge"
--   Survey.Open()
--   Survey.OnTask:Connect(function(id) end)                   -- a clickable (enabled) task was pressed
--   Survey.OnTab:Connect(function(tab) end)                   -- "Tasks" | "Notes" | "Rewards"
--
-- enabled = false greys a task out; done = true shows it as finished (not clickable, not greyed).

local Survey = {}
local function signal()
	local be = Instance.new("BindableEvent")
	return { Event = be.Event, Fire = function(_, ...) be:Fire(...) end, Connect = function(_, fn) return be.Event:Connect(fn) end }
end
Survey.OnTask = signal()
Survey.OnTab = signal()
Survey.OnClose = signal()
Survey.Changed = signal()

Survey.State = { open = false, tasks = {} :: { any }, count = 0, goal = 2, tab = "Tasks", pages = {} :: { [string]: any } }
local S = Survey.State
local function set(k, v) (S :: any)[k] = v; Survey.Changed:Fire(k) end

function Survey.Open() set("open", true) end
function Survey.Close() set("open", false) end
function Survey.SetTasks(list: { any }) set("tasks", list) end
-- rows for the Notes / Rewards tabs (same shape as tasks); the Tasks tab uses SetTasks
function Survey.SetPage(tab: string, list: { any }) S.pages[tab] = list; Survey.Changed:Fire("pages") end
function Survey.SelectTab(tab: string) set("tab", tab) end
function Survey.SetProgress(count: number, goal: number)
	S.count, S.goal = count, goal
	Survey.Changed:Fire("progress")
end

return Survey
