--!strict
-- BattleApi: FRONTEND-ONLY interface between the battle system (Codex) and the Battle HUD.
-- The HUD renders whatever is set here and reports player choices through the On* signals.
-- No remotes, no combat logic: call these setters from your own client battle code.
--
--   local Battle = require(game.ReplicatedStorage.VoxelHud.BattleApi)
--   Battle.Show()
--   Battle.SetTurn(1)
--   Battle.SetEnemy({ id = "e1", name = "Fox", species = "fox", level = 2, hp = 31, maxHp = 31 })
--   Battle.SetAlly({ ... })                 -- same shape; optional status = "BRN" | "PSN" | ...
--   Battle.SetParty(list, activeIndex)      -- up to 5 voxels, same shape as the exploration HUD
--   Battle.SetMoves({ { id, name, type, pp, maxPp, power, accuracy, description }, ... })
--   Battle.OnCommand:Connect(function(cmd) end)   -- "Fight" | "Bag" | "Voxels" | "Run"
--   Battle.OnMove:Connect(function(index, move) end)
--   Battle.OnSwitch:Connect(function(partyIndex, voxel) end)
--
-- Voxel fields: id, name, species, level, hp, maxHp, type?, status?, xp? (0..1, ally), tag? ("Wild"/"Trainer", enemy), paint?(host) / image?
-- Reserve screen extras (optional): xpCur/xpMax, friendship (0..3), moves = { same shape as SetMoves }
-- type: "ember" | "leaf" | "tide" | "stone" | "air" | "normal"

local Battle = {}
local function signal()
	local be = Instance.new("BindableEvent")
	return { Event = be.Event, Fire = function(_, ...) be:Fire(...) end, Connect = function(_, fn) return be.Event:Connect(fn) end }
end

Battle.OnCommand = signal()  -- (cmd: string)
Battle.OnMove = signal()     -- (index: number, move: table)
Battle.OnSwitch = signal()   -- (partyIndex: number, voxel: table)
Battle.OnBack = signal()     -- () player left the move list
Battle.OnReserveBack = signal() -- () player closed Choose a Reserve without switching
Battle.Changed = signal()    -- (field: string) internal: the HUD listens to this

Battle.State = {
	open = false,
	turn = 1,
	enemy = nil :: any,
	ally = nil :: any,
	party = {} :: { any },
	active = 1,
	moves = {} :: { any },
	menu = "commands", -- "commands" | "moves"
	reserveOpen = false,
	canAct = true,
}
local S = Battle.State
local function set(field, value)
	(S :: any)[field] = value
	Battle.Changed:Fire(field)
end

function Battle.Show() set("open", true) end
function Battle.Hide() set("open", false) end
function Battle.SetTurn(n: number) set("turn", n) end
function Battle.SetEnemy(v: any) set("enemy", v) end
function Battle.SetAlly(v: any) set("ally", v) end
function Battle.SetParty(list: { any }, activeIndex: number?)
	S.party = list
	if activeIndex then S.active = activeIndex end
	Battle.Changed:Fire("party")
end
-- side: "enemy" | "ally"; updates the plate (and the party slot when it's your active voxel)
function Battle.SetHp(side: string, hp: number, maxHp: number?)
	local v = S[side]
	if not v then return end
	v.hp = hp
	if maxHp then v.maxHp = maxHp end
	if side == "ally" and S.party[S.active] then
		S.party[S.active].hp = hp
		if maxHp then S.party[S.active].maxHp = maxHp end
		Battle.Changed:Fire("party")
	end
	Battle.Changed:Fire(side)
end
function Battle.SetStatus(side: string, status: string?)
	local v = S[side]
	if v then v.status = status; Battle.Changed:Fire(side) end
end
function Battle.SetMoves(list: { any }) set("moves", list) end
function Battle.ShowMoves() set("menu", "moves") end
function Battle.ShowCommands() set("menu", "commands") end
function Battle.SetCanAct(can: boolean) set("canAct", can) end
-- Choose a Reserve (opens from the Voxels command). Confirm fires OnSwitch(index, voxel).
function Battle.ShowReserve() set("reserveOpen", true) end
function Battle.HideReserve() set("reserveOpen", false) end

return Battle
