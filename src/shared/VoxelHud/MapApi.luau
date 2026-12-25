--!strict
-- MapApi: FRONTEND-ONLY interface for the Travel Map. No remotes, no travel or unlock logic.
-- Every card, marker, filter chip and list row is generated from the data set here.
--
--   local Map = require(game.ReplicatedStorage.VoxelHud.MapApi)
--   Map.SetCategories({ { id = "clinic", name = "Clinics", icon = "rbxassetid://..." }, ... })   -- display info per category
--   Map.SetWorlds({ {
--       id = "meadow", name = "Meadow", thumb = "rbxassetid://...", banner = "rbxassetid://...", icon = "rbxassetid://...",
--       accent = Color3.fromRGB(120, 220, 110), levelText = "Wild Lv. 1 - 2", description = "...",
--       locked = false, lockNote = "Trail badge needed", discovered = true, favorite = false,
--       map = { image = "rbxassetid://...", aspect = 1.27 },          -- aspect = width / height of the map art
--       locations = { { id = "clinic", name = "Clinic", category = "clinic", x = 0.19, y = 0.53,   -- x / y are 0..1 of the map art
--                       state = nil } },                             -- nil | "locked" | "undiscovered"
--       encounters = { { name = "Fox", detail = "Lv. 1 - 2", image = "rbxassetid://..." } },  -- or paint = function(host) end
--   } })
--   Map.SetCurrent("meadow", 0.21, 0.77)       -- where the player is: world id + map position (x / y optional)
--   Map.Open()                                 -- opens on the current world
--   Map.OnTravel:Connect(function(worldId, locationId) end)  -- locationId is nil when travelling to the world itself
--   Map.OnFavorite:Connect(function(worldId, isFavorite) end)
--
-- Filters are generated from the categories present in the selected world; unknown categories fall under "Other".

local Map = {}
local function signal()
	local be = Instance.new("BindableEvent")
	return { Event = be.Event, Fire = function(_, ...) be:Fire(...) end, Connect = function(_, fn) return be.Event:Connect(fn) end }
end
Map.OnTravel = signal()    -- (worldId: string, locationId: string?)
Map.OnFavorite = signal()  -- (worldId: string, isFavorite: boolean)
Map.OnSelect = signal()    -- (worldId: string, locationId: string?)
Map.OnClose = signal()
Map.Changed = signal()     -- (field) internal

Map.State = { open = false, worlds = {} :: { any }, categories = {} :: { any }, currentWorld = nil :: string?, currentX = nil :: number?, currentY = nil :: number? }
local S = Map.State
local function set(k, v) (S :: any)[k] = v; Map.Changed:Fire(k) end

function Map.Open() set("open", true) end
function Map.Close() set("open", false) end
function Map.SetWorlds(list: { any }) set("worlds", list) end
function Map.SetCategories(list: { any }) set("categories", list) end
function Map.SetCurrent(worldId: string?, x: number?, y: number?)
	S.currentWorld, S.currentX, S.currentY = worldId, x, y
	Map.Changed:Fire("current")
end

return Map
