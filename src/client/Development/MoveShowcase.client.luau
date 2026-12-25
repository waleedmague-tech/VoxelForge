-- MOVE SHOWCASE (2026-12-01, Studio only): every finished move loops on its station in workspace.MoveShowcase,
-- one row per element, so moves can be watched without fighting. Stations near the camera come alive
-- (creature + dummy target, full animation + VFX); sound only within EAR studs; never shakes the camera.
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then return end
local RS = game:GetService("ReplicatedStorage")
local showcase = workspace:WaitForChild("MoveShowcase", 20)
if not showcase then return end
local Actors = require(RS:WaitForChild("MeadowActors"))
local Score = require(RS:WaitForChild("MeadowChoreography"))
local MoveVFX = require(RS:WaitForChild("MeadowMoveVFX"))
local defs = require(RS:WaitForChild("Presentation"):WaitForChild("VFX"):WaitForChild("MoveRenderers"))

local WAKE, SLEEP, EAR, PAUSE = 120, 150, 24, 1.3 -- stations are 64 studs apart: only the one you stand at is heard
local folder = Instance.new("Folder"); folder.Name = "MoveShowcaseLive"; folder.Parent = workspace

local function definitionFor(station)
	local mv, sp, el = station:GetAttribute("Move"), station:GetAttribute("Species"), station:GetAttribute("Element")
	if mv == "Rush" and el ~= "ember" then return defs["*"] and defs["*"].Rush end -- shared elemental Rush (stand-ins too)
	return (defs[sp] and defs[sp][mv]) or (defs["*"] and defs["*"][mv]) or (defs.Fox and defs.Fox[mv])
end

local stations, known = {}, {}
local function scan() -- streaming can deliver the showcase after this script starts: rescan for new stations
	for _, d in showcase:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("Station") and not known[d] then
			known[d] = true
			local caster, target = d:GetAttribute("Caster"), d:GetAttribute("Target")
			local pp = Instance.new("ProximityPrompt")
			pp.ActionText = "Play move"; pp.ObjectText = tostring(d:GetAttribute("Move")); pp.KeyboardKeyCode = Enum.KeyCode.E
			pp.HoldDuration = 0; pp.MaxActivationDistance = 14; pp.RequiresLineOfSight = false; pp.Parent = d
			local entry
			pp.Triggered:Connect(function() if entry and not entry.start then entry.go = true; pp.Enabled = false end end)
			entry = {
				prompt = pp, pad = d, move = d:GetAttribute("Move"), species = d:GetAttribute("Species"), element = d:GetAttribute("Element"),
				self = d:GetAttribute("Self"), targetSpecies = d:GetAttribute("TargetSpecies"),
				casterCF = CFrame.lookAt(caster, Vector3.new(target.X, caster.Y, target.Z)),
				targetCF = CFrame.lookAt(target, Vector3.new(caster.X, target.Y, caster.Z)),
				def = definitionFor(d), seed = math.random() * 3,
			}
			table.insert(stations, entry)
		end
	end
end
scan()
task.spawn(function() while showcase.Parent do task.wait(2); scan() end end)

local function wake(st)
	st.caster = Actors.new(st.species, folder)
	if not st.caster then return end -- model still downloading; try again next frame
	if not st.self then
		st.target = Actors.new(st.targetSpecies, folder)
		if not st.target then st.caster.model:Destroy(); st.caster = nil; return end
	end
	st.start = nil
end
local function sleep(st)
	if st.caster then st.caster.model:Destroy(); st.caster = nil end
	if st.target then st.target.model:Destroy(); st.target = nil end
	if st.fx then st.fx:Destroy(); st.fx = nil end
	st.start = nil; st.go = false; if st.prompt then st.prompt.Enabled = true end
end

local function fire(st, now, cam)
	st.start = now
	local b = Score.beat(st.move, st.species)
	st.len = math.max(b[1] + b[2] + b[3], 2.4) + PAUSE
	st.hitAt = b[1] + b[2]
	if st.fx then st.fx:Destroy() end
	local fx = Instance.new("Folder"); fx.Name = st.move .. "_" .. st.element; fx.Parent = folder; st.fx = fx
	if not st.def then return end
	local a, t = st.caster, st.target or st.caster
	local near = (st.pad.Position - cam).Magnitude <= EAR
	do -- the camera sits well behind the player: also count the character, and the station nearest to it
		local ch = game:GetService("Players").LocalPlayer.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
		if hrp then
			local best, bd = nil, math.huge
			for _, o in stations do local d = (o.pad.Position - hrp.Position).Magnitude; if d < bd then best, bd = o, d end end
			if best == st and bd <= 45 then near = true end
		end
	end
	local ctx = {
		age = 0, duration = st.len - PAUSE, size = t.height, height = t.height, hit = true, missed = false,
		sourceModel = a.model, targetModel = t.model, defenseFrom = 0, element = st.element,
		mute = not near, noShake = true, showcase = true,
		targetGround = (st.self and st.casterCF or st.targetCF).Position,
	}
	if st.def.context == "rush" then
		ctx.travelAt = function() return a.base and a.base.Position end
		ctx.frontAt = function() return a.base and Actors.point(a, "mouth") end
		ctx.impactAt = function() return t.base and Actors.point(t, "chest") end
	else
		ctx.sourceGround = st.casterCF.Position; ctx.sourceHeight = a.height
		ctx.origin = Actors.point(a, "mouth")
		ctx.target = Actors.point(t, "chest")
	end
	task.defer(function() pcall(MoveVFX.play, st.def, fx, ctx, workspace:GetServerTimeNow()) end)
end

local clock = 0
RunService.RenderStepped:Connect(function(dt)
	clock += dt
	local camera = workspace.CurrentCamera
	if not camera then return end
	local cam = camera.CFrame.Position
	local now = os.clock()
	for _, st in stations do
		local dist = (st.pad.Position - cam).Magnitude
		if not st.caster then
			if dist < WAKE then wake(st) end
			continue
		elseif dist > SLEEP then sleep(st); continue end
		local a, t = st.caster, st.target
		if not a.base then Actors.pose(a, st.casterCF, Score.idle(st.species, clock, 0, "battle", 0), 1, 0) end
		if t and not t.base then Actors.pose(t, st.targetCF, Score.idle(st.targetSpecies, clock, 0, "battle", 0), 1, 0) end
		if st.start and now - st.start >= st.len then st.start = nil; st.prompt.Enabled = true end
		if st.go then st.go = false; fire(st, now, cam) end
		local age = st.start and (now - st.start) or math.huge
		local p = Score.idle(st.species, clock + st.seed, 0, "battle", 0)
		if st.start and age < st.len - PAUSE then
			local reach = 1
			if t then
				local span = math.max(.3, (st.casterCF.Position - st.targetCF.Position).Magnitude - (a.depth + t.depth) * .47)
				reach = span / a.height
			end
			pcall(Score.performance, p, st.species, st.move, age, reach, "impact")
		end
		Actors.pose(a, st.casterCF, p, 1, 0)
		if t then
			local q = Score.idle(st.targetSpecies, clock + st.seed + 1, 0, "battle", 0)
			local ht = (st.start and (age - st.hitAt) or -1) + ((st.move == "VerdantStorm" or st.move == "CinderBarrage" or st.move == "Inferno") and .8 or 0) + (st.move == "Ripple" and .7 or 0) + (st.move == "Riptide" and 4.4 or 0)
			local win = st.move == "Leafage" and 1.7 or st.move == "VerdantStorm" and 8.8 or st.move == "CinderBarrage" and 5.7 or st.move == "Inferno" and 11.1 or st.move == "SplashJet" and 7.33 or st.move == "Ripple" and 3.4 or st.move == "Riptide" and 7.0 or .7
			if ht >= 0 and ht < win then pcall(Score.reaction, q, st.targetSpecies, st.move == "Rush" and "rushHit" or st.move == "Leafage" and "leafageHit" or st.move == "VerdantStorm" and "stormHit" or st.move == "CinderBarrage" and "cinderHit" or st.move == "Inferno" and "infernoHit" or st.move == "SplashJet" and "splashHit" or st.move == "Ripple" and "rippleHit" or st.move == "Riptide" and "riptideHit" or "hit", ht / win, false) end
			Actors.pose(t, st.targetCF, q, 1, 0)
		end
	end
end)
