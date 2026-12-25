-- BattleTheme: the ONE place that decides how battle controls and move buttons look.
-- Add a new element by adding a row to Theme.types (and optionally an icon). Nothing else needs to change.
--
--   main  = rim / glow colour (bright)        dark = body colour (deep)
--   chip  = { top, bottom } gradient of the type pill
--   icon  = big icon inside the diamond (any image id, or a sprite table {image, offset, size})
--   name  = label in the type pill (a BattleHUD.Commands.Moves attribute TypeName_<type> still wins)
local Theme = {}
local rgb = Color3.fromRGB

Theme.art = {
	mv_fill = "rbxassetid://0", mv_rim = "rbxassetid://0", mv_sheen = "rbxassetid://0",
	dia_fill = "rbxassetid://0", dia_rim = "rbxassetid://0", gem = "rbxassetid://0",
	cmd_fill = "rbxassetid://0", cmd_rim = "rbxassetid://0", cmd_wave = "rbxassetid://0",
	crystal = "rbxassetid://0", back_arrow = "rbxassetid://0",
	flower_tl = "rbxassetid://0", flower_br = "rbxassetid://0",
	ribbon_top = "rbxassetid://0", ribbon_bot = "rbxassetid://0",
}
Theme.font = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Bold)

-- the four main commands (keyed by command name)
Theme.commands = {
	Fight = { label = "FIGHT", icon = "rbxassetid://0", main = rgb(255, 64, 110), dark = rgb(64, 8, 24) },
	Bag = { label = "BAG", icon = "rbxassetid://0", main = rgb(255, 176, 56), dark = rgb(58, 30, 8) },
	Voxels = { label = "VOXELS", icon = "rbxassetid://0", main = rgb(204, 96, 255), dark = rgb(38, 12, 58) },
	Run = { label = "RUN", icon = "rbxassetid://0", main = rgb(40, 232, 214), dark = rgb(6, 44, 44) },
}

-- elemental types (keys are what BattleApi moves use in `type`)
local L = require(script.Parent:WaitForChild("BattleLayout"))
local oldIcon = L.types or {}
Theme.types = {
	ember = { name = "Fire", main = rgb(255, 48, 88), dark = rgb(58, 4, 14), chip = { rgb(255, 92, 64), rgb(222, 20, 30) }, icon = "rbxassetid://0" },
	normal = { name = "Norm", main = rgb(226, 212, 255), dark = rgb(30, 28, 40), chip = { rgb(224, 210, 232), rgb(150, 132, 168) }, icon = "rbxassetid://0" },
	stone = { name = "Rock", main = rgb(255, 186, 64), dark = rgb(52, 32, 10), chip = { rgb(242, 192, 100), rgb(186, 126, 40) }, icon = "rbxassetid://0" },
	air = { name = "Wind", main = rgb(40, 236, 206), dark = rgb(4, 42, 36), chip = { rgb(126, 232, 74), rgb(52, 168, 30) }, icon = "rbxassetid://0" },
	leaf = { name = "Leaf", main = rgb(96, 236, 110), dark = rgb(8, 46, 24), chip = { rgb(120, 222, 92), rgb(36, 146, 64) }, icon = oldIcon.leaf },
	tide = { name = "Water", main = rgb(70, 150, 255), dark = rgb(8, 20, 60), chip = { rgb(110, 182, 255), rgb(38, 98, 222) }, icon = oldIcon.tide },
	electric = { name = "Spark", main = rgb(255, 228, 60), dark = rgb(58, 46, 6), chip = { rgb(255, 234, 90), rgb(214, 164, 20) }, icon = oldIcon.electric },
	ice = { name = "Ice", main = rgb(150, 240, 255), dark = rgb(26, 56, 76), chip = { rgb(214, 250, 255), rgb(100, 200, 236) }, icon = oldIcon.ice },
	psychic = { name = "Mind", main = rgb(255, 110, 220), dark = rgb(54, 8, 48), chip = { rgb(255, 140, 226), rgb(200, 60, 170) }, icon = oldIcon.psychic },
	ghost = { name = "Spirit", main = rgb(168, 120, 255), dark = rgb(28, 12, 56), chip = { rgb(186, 150, 255), rgb(112, 70, 210) }, icon = oldIcon.ghost },
}
-- other spellings that map onto a type above
Theme.aliases = { plain = "normal", fire = "ember", water = "tide", rock = "stone", wind = "air", gale = "air", nature = "leaf",
	grass = "leaf", spark = "electric", mind = "psychic", spirit = "ghost" }
-- states
Theme.depleted = { main = rgb(150, 140, 160), dark = rgb(26, 24, 30), pp = rgb(255, 130, 140) }
Theme.lowPp = rgb(255, 214, 140)
Theme.ppText = rgb(255, 244, 252)

function Theme.type(t)
	t = t and string.lower(tostring(t)) or "normal"
	t = Theme.aliases[t] or t
	local th = Theme.types[t] or Theme.types.normal
	return th, (Theme.types[t] and t or "normal")
end
function Theme.icon(th) return th.icon or Theme.types.normal.icon end

return Theme
