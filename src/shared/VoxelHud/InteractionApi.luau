--!strict
-- InteractionApi: FRONTEND-ONLY universal interaction window (NPC dialogue, services, shops, lists, confirmations).
-- One template (StarterGui.Interaction), everything driven by data. Unused sections hide and the window resizes.
--
--   local Interaction = require(game.ReplicatedStorage.VoxelHud.InteractionApi)
--   Interaction.Open({
--     id = "infirmary", mode = "service",
--     title = "Infirmary", subtitle = "Rest and recover", icon = "medkit",
--     art = { image = "infirmary", title = "Nurse Pip", text = "Your Voxels look tired!" },
--     options = { { id = "heal", title = "Heal Party", text = "Restore health and clear conditions.", icon = "medkit" } },
--     buttons = { { id = "cancel", text = "Cancel", close = true }, { id = "ok", text = "Confirm", primary = true, icon = "sparkle" } },
--   })
--   Interaction.OnOption:Connect(function(interactionId, optionId, option) ... end)
--
-- Fields (all optional except one of title / options / dialogue / message):
--   id         string, passed back in every callback
--   mode       "service" (art + actions) | "selection" (art + scrolling list) | "dialogue" (portrait + speech) | "confirmation" (compact yes/no)
--   title, subtitle, icon         header (icon: a key of Interaction.Icons or any image id)
--   back       false hides the Back button; a string renames it (default "Back")
--   art        image id / key of Interaction.Art, or { image, title, text, scale }  (left panel; title/text optional)
--   dialogue   speech-bubble text (dialogue mode)
--   message    { title, text } (confirmation mode)
--   tabs       { { id, text, icon, options = {...}? } } ; tab = selected tab id. A tab's own options replace the list when chosen.
--   options    { { id, title, text, icon, iconColor, right (e.g. "8 coins"), progress = { value, max, color }, tag,
--                  disabled = true | "reason", locked = true | "reason", selected = true } }
--   empty      text shown when options is an empty table (default "Nothing here yet.")
--   buttons    { { id, text, icon, primary = true, disabled, close = true } } any number; none = no footer
--   accent     Color3 tint for the window glow (default pink)
--   onOption, onButton, onTab, onBack, onClose   optional functions (same arguments as the signals)
--   stayOnBack true: Back only fires OnBack; the caller closes or navigates (used by multi-page menus)
-- Any image field (icon, art.image) also accepts an atlas sprite: { image = id, offset = Vector2, size = Vector2 }.

local Interaction = {}
local function signal()
	local be = Instance.new("BindableEvent")
	return { Event = be.Event, Fire = function(_, ...) be:Fire(...) end, Connect = function(_, fn) return be.Event:Connect(fn) end,
		Once = function(_, fn) return be.Event:Once(fn) end }
end

-- controller wiring
Interaction.Requested = signal()  -- (action: "open" | "update" | "close", data)
-- callbacks for gameplay code (Codex)
Interaction.OnOption = signal()   -- (interactionId, optionId, option)       an enabled option was clicked
Interaction.OnBlocked = signal()  -- (interactionId, optionId, option)       a disabled / locked option was clicked
Interaction.OnButton = signal()   -- (interactionId, buttonId, button)       a footer button was clicked
Interaction.OnTab = signal()      -- (interactionId, tabId)
Interaction.OnBack = signal()     -- (interactionId)
Interaction.Opened = signal()     -- (interactionId)
Interaction.Closed = signal()     -- (interactionId, reason: "back" | "button" | "escape" | "api" | "replaced")

Interaction.State = { open = false, wantsOpen = false, data = nil :: any }

-- Artwork and icons (keys can be used anywhere an image is expected).
Interaction.Art = {
	potion = "rbxassetid://0", scout = "rbxassetid://0", infirmary = "rbxassetid://0",
	outfitter = "rbxassetid://0", egg = "rbxassetid://0", exchange = "rbxassetid://0",
}
Interaction.Icons = {
	medkit = "rbxassetid://0", swords = "rbxassetid://0", exchange = "rbxassetid://0",
	egg = "rbxassetid://0", gem = "rbxassetid://0", sprout = "rbxassetid://0",
	star = "rbxassetid://0", potion = "rbxassetid://0", grid = "rbxassetid://0",
	leaf = "rbxassetid://0", bag = "rbxassetid://0", sparkle = "rbxassetid://0",
	prism = "rbxassetid://0", crystal = "rbxassetid://0", scroll = "rbxassetid://0",
	medal = "rbxassetid://0", gift = "rbxassetid://0",
	-- Voxel portraits
	bunny = "rbxassetid://0", dino = "rbxassetid://0", panda = "rbxassetid://0",
	fox = "rbxassetid://0", frost = "rbxassetid://0",
}

-- Window sizes per mode (1080p source pixels). Change here, not in the controller.
Interaction.Config = {
	Width = { service = 900, selection = 900, dialogue = 780, confirmation = 700 },
	WidthNoArt = { service = 660, selection = 660, dialogue = 640, confirmation = 600 },
	ArtWidth = { service = 290, selection = 290, dialogue = 200, confirmation = 170 },
	MaxRows = 4,          -- visible option rows before the list scrolls
	PhoneBoost = 1.45,    -- extra size on touch screens (capped so the window always fits)
}

local function copy(t) local o = {} for k, v in t do o[k] = v end return o end

function Interaction.Open(data: { [string]: any })
	if Interaction.State.open and Interaction.State.data then
		Interaction.Closed:Fire(Interaction.State.data.id, "replaced")
	end
	Interaction.State.wantsOpen = true
	Interaction.State.data = copy(data)
	Interaction.Requested:Fire("open", Interaction.State.data)
end
-- Change part of the open interaction (e.g. new prices, new options) without reopening it.
function Interaction.Update(patch: { [string]: any })
	local d = Interaction.State.data
	if not d then return end
	local updated = copy(d)
	for k, v in patch do updated[k] = v end
	Interaction.State.data = updated
	Interaction.Requested:Fire("update", updated)
end
function Interaction.Close()
	Interaction.State.wantsOpen = false
	Interaction.Requested:Fire("close")
end
function Interaction.IsOpen(): boolean return Interaction.State.open end

return Interaction
