-- Client presentation only. Keys are the stable species and move IDs from battle events.
-- A renderer exports play(parent, context), and may export preload().
-- Return false to request the default effect when an asset is unavailable.
local bank = script.Parent
local Registry = {}
local assets = game:GetService("ReplicatedStorage"):WaitForChild("Presentation"):WaitForChild("VFX")
local catalog = assets:WaitForChild("MoveRenderers",5)
local bySpecies = {}
if catalog and catalog:IsA("ModuleScript") then
 local ok,definitions=pcall(require,catalog)
 if ok and type(definitions)=="table" then bySpecies=definitions
 else warn("[Battle VFX] MoveRenderers unavailable") end
end

local prepared = setmetatable({}, { __mode = "k" })
local reported = {}

local function report(name, reason)
	local message = name .. ": " .. tostring(reason)
	if reported[message] then return end
	reported[message] = true
	warn("[Battle VFX] " .. message)
end

local function rendererModule(name)
 local folder=assets:FindFirstChild("Renderers")
 return (folder and folder:FindFirstChild(name)) or bank:FindFirstChild(name)
end

local function load(definition)
	local name = definition.module
	local asset = rendererModule(name)
	if not asset or not asset:IsA("ModuleScript") then
		report(name, "missing renderer module")
		return
	end
	local ok, renderer = pcall(require, asset)
	if not ok or type(renderer) ~= "table" or type(renderer.play) ~= "function" then
		report(name, ok and "renderer must export play(parent, context)" or renderer)
		return
	end
	return renderer
end

function Registry.get(species, move)
	local moves = bySpecies[species]
	local shared = bySpecies["*"]
	return (moves and moves[move]) or (shared and shared[move])
end
local function movesFor(species)
	local merged = table.clone(bySpecies["*"] or {})
	for k, v in bySpecies[species] or {} do merged[k] = v end
	return merged
end

local packages = require(assets:WaitForChild("ClientPackages"))
function Registry.release(owner)
	packages.retain(owner, {})
end
function Registry.prepare(species, moves, owner)
	local player = game:GetService("Players").LocalPlayer
	if not player then return end
	local effectsEnabled = player:GetAttribute("VW_effects") ~= false
	if owner then
		local needed = {}
		if effectsEnabled then
			for move, definition in movesFor(species) do
				if definition.package and (not moves or table.find(moves, move)) then needed[definition.package] = true end
			end
		end
		packages.retain(owner, needed)
	end
	local names = moves
	if not names and effectsEnabled then
		local content = require(bank:WaitForChild("VoxelAdventure"):WaitForChild("Content"))
		local creature = content.creatureDefinitions[species]
		names = creature and creature.Learnset
	end
	if effectsEnabled then require(bank.MeadowEffects).prepareMoves(names) end
	if not effectsEnabled then return end
	for move, definition in movesFor(species) do
		if moves and not table.find(moves, move) then continue end
		local name = definition.module
		local asset = rendererModule(name)
		if not asset then continue end
		if prepared[asset] then continue end
		prepared[asset] = true
		task.defer(function()
			if rendererModule(name) ~= asset then prepared[asset]=nil;return end
			local renderer = load(definition)
			if not renderer then
				prepared[asset] = nil
				return
			end
			if type(renderer.preload) ~= "function" then prepared[asset]=nil;return end
			local speculative = owner ~= nil and definition.package ~= nil
			local function wanted() return not speculative or packages.retained(definition.package) end
			if not wanted() then prepared[asset]=nil; return end
			local ok, failure = pcall(renderer.preload, speculative)
			if ok and failure == false and wanted() then
				-- One bounded recovery for a partial delivery while this move remains relevant.
				task.wait(5.1)
				if wanted() and rendererModule(name) == asset then ok, failure = pcall(renderer.preload, speculative) end
			end
			-- Renderer caches may expire between encounters. Only coalesce in-flight warmups.
			prepared[asset] = nil
			if not ok then
				report(name, failure)
			end
		end)
	end
end

-- Called from a deferred task so a renderer can safely yield for asset readiness.
function Registry.play(definition, parent, context, occurred)
	local renderer = load(definition)
	if not renderer or not parent:IsDescendantOf(workspace) then return false end
	if definition.assetFolder then
		local folder = bank:FindFirstChild(definition.assetFolder)
		if not folder or not folder:FindFirstChild(definition.assetModule) then
			report(definition.module, "missing " .. definition.assetFolder .. "/" .. definition.assetModule)
			return false
		end
	end
	context.age = math.max(0, workspace:GetServerTimeNow() - occurred)
	local ok, result = pcall(renderer.play, parent, context)
	if not ok then
		report(definition.module, result)
		return false
	end
	return result ~= false and (not definition.requireResult or result ~= nil)
end

return Registry
