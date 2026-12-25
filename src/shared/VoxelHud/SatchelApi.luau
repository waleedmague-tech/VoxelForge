--!strict
-- SatchelApi: FRONTEND-ONLY interface for the Field Satchel window (battle Bag + field Satchel).
-- Set items/targets from your inventory system; listen to OnUse / OnClose. No remotes here.
--
--   local Satchel = require(game.ReplicatedStorage.VoxelHud.SatchelApi)
--   Satchel.SetItems({ { id = "potion", name = "Sprout", icon = "rbxassetid://...", count = 4,
--                        category = "care", description = "Restores 18 HP." }, ... })
--   Satchel.SetTargets({ { id = "party", name = "Your Party" }, { id = "v1", name = "Fox" } })
--   Satchel.Open("battle")                       -- or "field"
--   Satchel.OnUse:Connect(function(itemId, targetId) ... end)
--
-- category: "care" | "prisms" | "gear" | "materials"   (the All tab shows everything)

local Satchel = {}
local function signal()
	local be = Instance.new("BindableEvent")
	return { Event = be.Event, Fire = function(_, ...) be:Fire(...) end, Connect = function(_, fn) return be.Event:Connect(fn) end }
end
Satchel.OnUse = signal()    -- (itemId: string, targetId: string?)
Satchel.OnClose = signal()  -- ()
Satchel.Changed = signal()  -- (field) internal

Satchel.State = { open = false, context = "field", items = {} :: { any }, targets = {} :: { any } }
local S = Satchel.State
local function set(k, v) (S :: any)[k] = v; Satchel.Changed:Fire(k) end

function Satchel.Open(context: string?) S.context = context or "field"; set("open", true) end
function Satchel.Close() set("open", false) end
function Satchel.SetItems(list: { any }) set("items", list) end
function Satchel.SetTargets(list: { any }) set("targets", list) end
function Satchel.SetCount(id: string, n: number)
	for _, it in S.items do if it.id == id then it.count = n end end
	Satchel.Changed:Fire("items")
end

return Satchel
