--!strict
-- HudApi: the ONE integration surface between gameplay systems and the
-- Exploration HUD. Game code pushes state in with the setters and listens to
-- the request signals; the HUD never talks to remotes or game systems itself.
--
-- Client-only. Example (from your own LocalScript):
--   local Hud = require(game.ReplicatedStorage.VoxelHud.HudApi)
--   Hud.SetCurrency(24160, 340)
--   Hud.Requests.Summon:Connect(function(voxelId) MyCreatureSystem:Summon(voxelId) end)
--
-- Nothing here fakes a backend. Until a system calls a setter, the HUD shows
-- whatever was last set (the HudDemo script fills it with the reference values).

export type Voxel = {
	id: string,          -- your unique voxel id
	species: string,     -- portrait key: "bunny" | "dino" | "panda" | "fox" | "frost", or any species when paint is given
	paint: ((host: Frame) -> ())?, -- optional: draws your own portrait art into host (used instead of the built-in images)
	level: number,
	hp: number,
	maxHp: number,
}

export type Quest = { title: string, progress: number, goal: number }

local HudApi = {}

local function signal()
	local be = Instance.new("BindableEvent")
	return { Event = be.Event, Fire = function(_, ...) be:Fire(...) end, Connect = function(self, fn) return be.Event:Connect(fn) end }
end

-- Outbound requests: the HUD fires these when the player acts. Connect your systems.
HudApi.Requests = {
	Navigate = signal(),       -- (name: "Shop"|"Voxels"|"Satchel"|"Quests"|"Camp"|"Menu")
	BuyCurrency = signal(),    -- (kind: "Coins"|"Gems")   the + buttons
	Summon = signal(),         -- (voxelId: string?)  active voxel
	Recall = signal(),         -- ()
	SetActiveVoxel = signal(), -- (voxelId: string)   player clicked a portrait
	Interact = signal(),       -- (actionId: string)  E prompt
	ToggleQuestTracker = signal(), -- (collapsed: boolean)
	MenuNavigate = signal(),   -- (page: "Voxels"|"Satchel"|"Dex"|"Map"|"Activities"|"Social"|"Log"|"Settings")
	MenuClose = signal(),      -- () player closed the Trainer Menu
	BattleCommand = signal(),  -- (cmd: "Fight"|"Bag"|"Voxels"|"Run")
	BattleSwitch = signal(),   -- (partyIndex: number) player clicked a rail slot
}

-- Inbound state: the HUD controller listens to Changed and re-renders.
HudApi.Changed = signal() -- (field: string)

local state = {
	location = "",
	coins = 0,
	gems = 0,
	party = {} :: { Voxel },
	activeId = nil :: string?,
	summoned = false,
	summonLabel = "Summon",
	canRecall = true,
	summonHidden = false,
	quest = nil :: Quest?,
	interaction = nil :: { id: string, text: string, key: string }?,
	badges = {} :: { [string]: boolean },
	menuOpen = false,
	battleOpen = false,
	battle = nil :: any, -- { turn, enemy = Voxel+name, ally = Voxel+name, party = { Voxel }, active, canAct }
	trainer = { name = "", partyMax = 6, coins = 0, location = "" },
}
HudApi.State = state

local function set(field: string, value: any)
	(state :: any)[field] = value
	HudApi.Changed:Fire(field)
end

function HudApi.SetLocation(name: string) set("location", name) end
function HudApi.SetCurrency(coins: number?, gems: number?)
	if coins then state.coins = coins end
	if gems then state.gems = gems end
	HudApi.Changed:Fire("currency")
end
function HudApi.SetParty(party: { Voxel }, activeId: string?)
	state.party = party
	if activeId then state.activeId = activeId end
	HudApi.Changed:Fire("party")
end
function HudApi.SetHp(voxelId: string, hp: number, maxHp: number?)
	for _, v in state.party do
		if v.id == voxelId then
			v.hp = hp
			if maxHp then v.maxHp = maxHp end
		end
	end
	HudApi.Changed:Fire("hp")
end
function HudApi.SetActive(voxelId: string) set("activeId", voxelId) end
function HudApi.SetSummoned(isOut: boolean) set("summoned", isOut) end
-- label: text on the Summon pill ("Summon" | "Recall" | ...); canRecall dims the recall button
function HudApi.SetSummonState(label: string, canRecall: boolean, hidden: boolean?)
	state.summonLabel, state.canRecall, state.summonHidden = label, canRecall, hidden == true
	HudApi.Changed:Fire("summoned")
end
function HudApi.SetQuest(q: Quest?) set("quest", q) end
-- Contextual world prompt; pass nil to hide. key is the PC key shown on the keycap.
function HudApi.SetInteraction(id: string?, text: string?, key: string?)
	set("interaction", if id then { id = id, text = text or "", key = key or "E" } else nil)
end
-- Trainer Menu: open/close it, and the player card data (party comes from SetParty)
function HudApi.SetMenuOpen(open: boolean) set("menuOpen", open) end
function HudApi.SetTrainer(t: { name: string?, partyMax: number?, coins: number?, location: string? })
	for k, v in t do (state.trainer :: any)[k] = v end
	HudApi.Changed:Fire("trainer")
end
-- Battle HUD
function HudApi.SetBattleOpen(open: boolean) set("battleOpen", open) end
function HudApi.SetBattle(b: any) set("battle", b) end
function HudApi.SetBadge(nav: string, on: boolean)
	state.badges[nav] = on
	HudApi.Changed:Fire("badges")
end

-- Notifications: short toast. Controller animates in, holds, dismisses.
HudApi.Notified = signal() -- (text: string, kind: string?)
function HudApi.Notify(text: string, kind: string?) HudApi.Notified:Fire(text, kind) end

return HudApi
