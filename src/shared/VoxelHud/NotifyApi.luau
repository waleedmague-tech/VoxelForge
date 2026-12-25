--!strict
-- NotifyApi: FRONTEND-ONLY universal notification component (one template, everything driven by data).
--
--   local Notify = require(game.ReplicatedStorage.VoxelHud.NotifyApi)
--   Notify.Show({ type = "summon", text = "Sent out [Brookfin]", icon = "rbxassetid://..." })
--   Notify.Show({ type = "item", key = "prism", count = 3, text = "+{count} [Bright Prism]", icon = ... })
--        -- same key while visible/queued: merges (counts add up, timer restarts, a little pop)
--   Notify.Show({ text = "Not enough coins", type = "error" })
--
-- Fields of a notification (all optional except text):
--   text       string. [square brackets] = highlighted words; {count} = the merged count.
--   segments   { { text = "Sent out " }, { text = "Brookfin", color = Color3, bold = true } } instead of text
--   icon       image id (Voxel portraits, item icons, any artwork); iconColor, iconScale (1 = default)
--   type       a key of Notify.Types (supplies defaults for everything below)
--   theme      a key of Notify.Themes, or a theme table (see Themes)
--   duration   seconds on screen (default Config.Duration)
--   priority   number; higher shows first and may bump lower ones when the stack is full
--   key        merge key (defaults to type .. text when merge = true)
--   merge      false to never merge
--   count      number added up when merging (default 1)
--   sound      sound id, a key of Notify.Sounds, or false for silence; volume, pitch
--   fx         { bounce = true, ribbon = true, shine = true, sparkles = true, star = true } any can be false
--   enter      "slide" (default) | "pop" | "drop"
-- New types / themes / sounds: just add entries, e.g. Notify.Types.fishing = { theme = "water", sound = "chime" }.

local Notify = {}
local function signal()
	local be = Instance.new("BindableEvent")
	return { Event = be.Event, Fire = function(_, ...) be:Fire(...) end, Connect = function(_, fn) return be.Event:Connect(fn) end }
end
Notify.Requested = signal()   -- (data) a notification was asked for (the controller renders it)
Notify.Cleared = signal()     -- () dismiss everything
Notify.Shown = signal()       -- (data) it appeared on screen
Notify.Dismissed = signal()   -- (data) it left the screen

Notify.Config = {
	MaxVisible = 3,        -- notices on screen at once; the rest wait in the queue (highest priority first)
	MaxVisiblePhone = 2,   -- the same on small touch screens (keeps the play area clear)
	PhoneScale = 1.05,      -- size boost on small touch screens
	Duration = 3.2,        -- default seconds on screen
	Spacing = 18,          -- gap between stacked notices (source px)
	Anchor = UDim2.fromScale(0.5, 0.025), -- where the stack starts (top centre); it grows downwards
	Scale = 0.4,           -- size on a 1080p screen; scales with the screen height, a bit larger on phones
	MaxTextWidth = 1100,   -- longer text wraps to two lines
	DefaultIcon = "rbxassetid://0", -- used when neither the notification nor its type gives an icon
}

-- Default icons per type (any notification can still pass its own icon).
local Icons = {
	bunny = "rbxassetid://0", prism = "rbxassetid://0", crystal = "rbxassetid://0",
	potion = "rbxassetid://0", scroll = "rbxassetid://0", medal = "rbxassetid://0",
	gift = "rbxassetid://0", dino = "rbxassetid://0",
}
Notify.Icons = Icons

-- Themes: art = "default" (the pink reference art) or "neutral" (tintable art). gradient/color tint the art.
Notify.Themes = {
	default = { art = "default", text = Color3.fromRGB(250, 242, 255), highlight = Color3.fromRGB(240, 150, 238), stroke = Color3.fromRGB(40, 10, 45) },
	gold = { art = "neutral", gradient = ColorSequence.new(Color3.fromRGB(255, 214, 110), Color3.fromRGB(214, 120, 70)),
		text = Color3.fromRGB(255, 250, 236), highlight = Color3.fromRGB(255, 220, 110), stroke = Color3.fromRGB(70, 34, 10) },
	heal = { art = "neutral", gradient = ColorSequence.new(Color3.fromRGB(150, 240, 170), Color3.fromRGB(40, 150, 120)),
		text = Color3.fromRGB(240, 255, 244), highlight = Color3.fromRGB(150, 255, 170), stroke = Color3.fromRGB(10, 50, 30) },
	water = { art = "neutral", gradient = ColorSequence.new(Color3.fromRGB(140, 220, 255), Color3.fromRGB(70, 110, 230)),
		text = Color3.fromRGB(240, 250, 255), highlight = Color3.fromRGB(140, 225, 255), stroke = Color3.fromRGB(10, 30, 60) },
	level = { art = "neutral", gradient = ColorSequence.new(Color3.fromRGB(150, 230, 255), Color3.fromRGB(200, 130, 255)),
		text = Color3.fromRGB(248, 244, 255), highlight = Color3.fromRGB(170, 235, 255), stroke = Color3.fromRGB(30, 20, 60) },
	error = { art = "neutral", gradient = ColorSequence.new(Color3.fromRGB(255, 120, 130), Color3.fromRGB(160, 40, 80)),
		text = Color3.fromRGB(255, 240, 242), highlight = Color3.fromRGB(255, 170, 170), stroke = Color3.fromRGB(60, 10, 20) },
}

Notify.Sounds = {
	chime = { id = "rbxassetid://0", volume = 0.3 },
	pop = { id = "rbxassetid://0", volume = 0.35 },
	whoosh = { id = "rbxassetid://0", volume = 0.22, pitch = 1.3 },
	error = { id = "rbxassetid://0", volume = 0.4, pitch = 0.6 },
}

-- Gameplay types: defaults only; every field can be overridden per notification.
Notify.Types = {
	summon = { theme = "default", sound = "whoosh", icon = Icons.bunny },
	recall = { theme = "default", sound = "whoosh", fx = { sparkles = false }, icon = Icons.bunny },
	item = { theme = "default", sound = "pop", priority = 0, icon = Icons.prism },
	quest = { theme = "default", sound = "chime", priority = 1, icon = Icons.scroll },
	achievement = { theme = "gold", sound = "chime", priority = 3, duration = 4.5, enter = "drop", icon = Icons.medal },
	levelup = { theme = "level", sound = "chime", priority = 3, duration = 4, enter = "drop", icon = Icons.dino },
	heal = { theme = "heal", sound = "chime", icon = Icons.potion },
	purchase = { theme = "gold", sound = "pop", icon = Icons.gift },
	error = { theme = "error", icon = Icons.crystal, sound = "error", priority = 2, merge = true, fx = { sparkles = false, ribbon = false }, enter = "pop" },
}

function Notify.Show(data: { [string]: any }) Notify.Requested:Fire(data) end
function Notify.Clear() Notify.Cleared:Fire() end

return Notify
