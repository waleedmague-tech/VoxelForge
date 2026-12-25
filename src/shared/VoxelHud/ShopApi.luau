--!strict
-- ShopApi: FRONTEND-ONLY interface for the Field Outfitter. No remotes, no economy logic.
-- Everything on screen is generated from the data set here, so any number of items / categories works.
--
--   local Shop = require(game.ReplicatedStorage.VoxelHud.ShopApi)
--   Shop.SetCoins(86)
--   Shop.SetCategories({ { id = "prisms", name = "Prisms", icon = "rbxassetid://...",
--                          title = "Prisms", subtitle = "Upgrade your Voxels...", banner = "rbxassetid://..." }, ... })
--   Shop.SetItems({ { id = "prism", name = "Prism", icon = "rbxassetid://...", category = "prisms", price = 8,
--                     owned = 12, rarity = "common", description = "...", effectsTitle = "Upgrade Effects",
--                     effects = { "+5% Voxel EXP Gain" }, available = true, maxQty = 99 }, ... })
--   Shop.SetSellCategories({ { id = "materials", name = "Materials", icon = "rbxassetid://..." }, ... })
--   Shop.SetInventory({ { id = "sprout", name = "Sprout", icon = "rbxassetid://...", category = "crops",
--                         sellPrice = 5, count = 24 }, ... })
--   Shop.Open("buy")                                   -- "buy" | "sell"
--   Shop.OnBuy:Connect(function(itemId, qty, totalCost) end)
--   Shop.OnSell:Connect(function(lines, totalEarned) end)   -- lines = { { id = "sprout", qty = 24 }, ... }
--
-- rarity: "common" | "uncommon" | "rare" | "epic" | "legendary" | "bright" (anything else draws as common).
-- available = false shows the item as sold out. Buy and sell prices are separate fields (price / sellPrice).
-- The "all" category is built in; don't add it to SetCategories / SetSellCategories.

local Shop = {}
local function signal()
	local be = Instance.new("BindableEvent")
	return { Event = be.Event, Fire = function(_, ...) be:Fire(...) end, Connect = function(_, fn) return be.Event:Connect(fn) end }
end
Shop.OnBuy = signal()      -- (itemId: string, qty: number, totalCost: number)
Shop.OnSell = signal()     -- (lines: { { id: string, qty: number } }, totalEarned: number)
Shop.OnClose = signal()
Shop.OnLocked = signal()   -- (note: string) Buy / Sell pressed while trading is locked
Shop.Changed = signal()    -- (field) internal

Shop.State = {
	open = false, page = "buy", coins = 0, locked = nil :: string?,
	categories = {} :: { any }, items = {} :: { any },
	sellCategories = {} :: { any }, inventory = {} :: { any },
}
local S = Shop.State
local function set(k, v) (S :: any)[k] = v; Shop.Changed:Fire(k) end

function Shop.Open(page: string?) S.page = page or "buy"; set("open", true) end
function Shop.Close() set("open", false) end
function Shop.SetCoins(n: number) set("coins", n) end
-- a reason string browses read-only (Buy / Sell dimmed); nil allows trading
function Shop.SetLocked(note: string?) if S.locked ~= note then set("locked", note) end end
function Shop.SetCategories(list: { any }) set("categories", list) end
function Shop.SetItems(list: { any }) set("items", list) end
function Shop.SetSellCategories(list: { any }) set("sellCategories", list) end
function Shop.SetInventory(list: { any }) set("inventory", list) end

return Shop
