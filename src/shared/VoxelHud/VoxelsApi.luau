--!strict
-- VoxelsApi: FRONTEND-ONLY interface for the "Your Voxels" window. No remotes here.
--
--   local Voxels = require(game.ReplicatedStorage.VoxelHud.VoxelsApi)
--   Voxels.SetParty({ { id, name, species, level, hp, maxHp, type, xpCur, xpMax, friendship,
--                       moves = { { name, type, pp, maxPp } }, paint?(host), model?(host), image? } }, leaderIndex)
--   Voxels.Open()
--   Voxels.OnAction:Connect(function(action, index, voxel) end)
-- Extra voxel fields for the Partner Dossier: nature ("Bold"), skill ("Bramble"), evolveNote ("Needs Shard")
--     action: "SendOut" | "PartyLeader" | "LearnMove" | "Ride" | "Evolve" | "Favorite" | "Rename" | "TeamOrder" | "Details" | "AddSlot"
--
-- paint(host) draws the small row portrait; model(host) draws the big stage figure (a ViewportFrame is fine).

local Voxels = {}
local function signal()
	local be = Instance.new("BindableEvent")
	return { Event = be.Event, Fire = function(_, ...) be:Fire(...) end, Connect = function(_, fn) return be.Event:Connect(fn) end }
end
Voxels.OnAction = signal() -- (action: string, index: number, voxel: table?)
Voxels.OnSelect = signal() -- (index: number, voxel: table)
Voxels.OnClose = signal()  -- ()
Voxels.Changed = signal()  -- (field) internal

Voxels.State = { open = false, party = {} :: { any }, leader = 1, selected = 1, dossier = false }
local S = Voxels.State
local function set(k, v) (S :: any)[k] = v; Voxels.Changed:Fire(k) end

function Voxels.Open() set("open", true) end
function Voxels.Close() set("open", false) end
function Voxels.SetParty(list: { any }, leader: number?)
	S.party = list
	if leader then S.leader = leader end
	Voxels.Changed:Fire("party")
end
function Voxels.Select(i: number) set("selected", i) end
-- Partner Dossier for the selected voxel (Details opens it)
function Voxels.OpenDossier() set("dossier", true) end
function Voxels.CloseDossier() set("dossier", false) end

return Voxels
