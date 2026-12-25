--!strict
-- LoadingApi: FRONTEND-ONLY interface for the VOXEL WORLD loading screen. No remotes, no fake progress.
-- The screen appears by itself the moment the client starts (LoadingController in ReplicatedFirst);
-- game code only reports real progress and calls Finish() when the player can enter.
--
--   local Loading = require(game:GetService("ReplicatedFirst"):WaitForChild("VoxelLoading"):WaitForChild("LoadingApi"))
--   Loading.SetMessage("Opening your field journal...")   -- crossfades to the new line
--   Loading.SetProgress(0.72)                             -- 0..1: the GAME's own loading (player data etc.)
--                                                         -- the bar shows game + UI image downloads, weighted
--                                                         -- by Loading.Config.Weights (UI images load by themselves)
--   Loading.SetStage(4)                                   -- stages before 4 are done, 4 is active
--   Loading.SetStages({ { id = "world", icon = "mountain" }, { id = "nature", icon = "sprout" },
--                       { id = "items", icon = "crate" }, { id = "voxels", icon = "crystal" } })
--                                                         -- optional; icon = one of those names or an rbxassetid
--   Loading.Finish()                                      -- fills to 100%, lights every stage, fades out
--   Loading.OnFinished:Connect(function() end)            -- the game and Exploration HUD are now visible
--   Loading.Config.FailsafeSeconds = 90                   -- leaves the screen if Finish() is never called

local Loading = {}
local function signal()
	local be = Instance.new("BindableEvent")
	return { Event = be.Event, Fire = function(_, ...) be:Fire(...) end, Connect = function(_, fn) return be.Event:Connect(fn) end }
end
Loading.Changed = signal()
Loading.OnFinished = signal()
Loading.Config = {
	FailsafeSeconds = 90,
	PreloadTimeout = 15,                -- Finish() waits at most this long for UI images still downloading
	Weights = { game = 0.5, ui = 0.5 }, -- share of the bar each part fills
}

Loading.DefaultStages = {
	{ id = "world", icon = "mountain" },
	{ id = "nature", icon = "sprout" },
	{ id = "items", icon = "crate" },
	{ id = "voxels", icon = "crystal" },
}
Loading.State = { open = true, finishing = false, finished = false, progress = 0, stage = 1,
	message = "Opening your field journal...", stages = Loading.DefaultStages :: { any },
	parts = { game = 0, ui = 0 } :: { [string]: number }, uiDone = false }
local S = Loading.State
local function set(k: string, v: any) (S :: any)[k] = v; Loading.Changed:Fire(k) end

local function recompute()
	local w, sum, total = Loading.Config.Weights, 0, 0
	for k, a in S.parts do local wk = w[k] or 0; sum += wk * a; total += wk end
	set("progress", total > 0 and sum / total or 0)
end
-- One part of the loading (e.g. "game", "ui") reports how far it is, 0..1.
function Loading.SetPart(name: string, alpha: number) S.parts[name] = math.clamp(alpha, 0, 1); recompute() end
function Loading.SetProgress(alpha: number) Loading.SetPart("game", alpha) end
function Loading.SetMessage(text: string) set("message", text) end
function Loading.SetStage(index: number) set("stage", index) end
function Loading.SetStages(list: { any }) set("stages", list) end
function Loading.Finish() if not S.finished then set("finishing", true) end end
function Loading.IsOpen(): boolean return S.open end
-- Shows the screen again from 0% (used by the FOR UI preview; not needed in the game).
function Loading.Show() S.finishing = false; S.finished = false; S.progress = 0; S.stage = 1; S.parts.game = 0; set("open", true) end

return Loading
