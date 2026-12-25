--!nonstrict
-- Azure Cataclysm: massive blue explosion ultimate built from three measured vault effects (child module Layers):
--   core   = VFXAssets/Particles/BlueExplosion (index 529): the air-burst hero (blue + black, LE -1, Br 35)
--   kaboom = VFXAssets/Particles/Kaboom (index 560, "One" set): ground blast with lightning, cracks, shockwaves
--   smoke  = StarkkVFX/WindExplosion (index 580): ground dust/smoke ring
-- Per-layer values are the authors'. Mine: placement, per-set scale, pacing, camera, light, impact frames.
-- fx = FX.start(originCF, character?, live?) ; fx:step(t) every frame until fx.length ; fx:destroy()
local FX = {}
FX.CONFIG = { distance = 55, height = 12, ringR = 24, finaleR = 34, postfx = true }
FX.LENGTH = 8.5

local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local DATA = require(script:WaitForChild("Layers"))
local C = FX.CONFIG

local CHARGE = { 0, 0.45, 0.85, 1.15, 1.35 } -- small core pulses, tightening
local T_HIT = 1.6
local SURGE = { 2.7, 3.4 }
local T_FIN = 4.6

function FX.preload()
	local seen, list = {}, {}
	for _, group in DATA do
		for _, r in ipairs(group) do
			if not seen[r.tex] then seen[r.tex] = true; local d = Instance.new("Decal"); d.Texture = "rbxassetid://" .. r.tex; table.insert(list, d) end
		end
	end
	game:GetService("ContentProvider"):PreloadAsync(list)
end

local function nseq(v, s)
	if v == nil then return NumberSequence.new(0) end
	if type(v) == "number" then return NumberSequence.new(v * s) end
	local k = {}
	for _, p in v do table.insert(k, NumberSequenceKeypoint.new(p[1], p[2] * s, (p[3] or 0) * s)) end
	return NumberSequence.new(k)
end
local function range(v, s)
	s = s or 1
	if v == nil then return NumberRange.new(0) end
	if type(v) == "number" then return NumberRange.new(v * s) end
	return NumberRange.new(math.min(v[1], v[2]) * s, math.max(v[1], v[2]) * s)
end
local function cseq(v)
	if type(v) == "string" then return ColorSequence.new(Color3.fromHex(v)) end
	local k = {}
	for _, p in v do table.insert(k, ColorSequenceKeypoint.new(p[1], Color3.fromHex(p[2]))) end
	return ColorSequence.new(k)
end
local function emitter(rec, parent, sc)
	local p = rec.p
	local e = Instance.new("ParticleEmitter")
	e.Name = rec.n
	e.Texture = "rbxassetid://" .. rec.tex
	e.Size = nseq(p.Size, sc)
	e.Speed = range(p.Speed, sc)
	local acc = p.Acceleration or { 0, 0, 0 }
	e.Acceleration = Vector3.new(acc[1], acc[2], acc[3]) * sc
	e.Lifetime = range(p.Lifetime)
	e.Transparency = nseq(p.Transparency, 1)
	e.Squash = nseq(p.Squash, 1)
	e.Color = cseq(p.Color)
	e.Rotation = range(p.Rotation)
	e.RotSpeed = range(p.RotSpeed)
	local sa = p.SpreadAngle or { 0, 0 }
	e.SpreadAngle = Vector2.new(sa[1], sa[2])
	e.Drag = p.Drag or 0
	e.LightEmission = p.LightEmission or 0
	e.Brightness = p.Brightness or 1
	e.LightInfluence = p.LightInfluence or 0
	e.ZOffset = p.ZOffset or 0
	e.TimeScale = p.TimeScale or 1
	e.LockedToPart = p.LockedToPart or false
	e.VelocityInheritance = p.VelocityInheritance or 0
	e.Orientation = Enum.ParticleOrientation[p.Orientation]
	e.Shape = Enum.ParticleEmitterShape[p.Shape or "Box"]
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle[p.ShapeStyle or "Volume"]
	e.ShapePartial = p.ShapePartial or 1
	e.EmissionDirection = Enum.NormalId[p.EmissionDirection or "Top"]
	if p.FlipbookLayout then
		e.FlipbookLayout = Enum.ParticleFlipbookLayout[p.FlipbookLayout]
		e.FlipbookMode = Enum.ParticleFlipbookMode[p.FlipbookMode or "OneShot"]
		e.FlipbookFramerate = range(p.FlipbookFramerate or 1)
		e.FlipbookStartRandom = p.FlipbookStartRandom or false
	end
	e.Rate = p.Rate or 0
	e.Enabled = false
	e.Parent = parent
	return e
end

function FX.start(originCF: CFrame, character: Model?, live: boolean?)
	local self = { events = {}, nextEv = 1, trauma = 0, fov = 0, length = FX.LENGTH }
	local folder = Instance.new("Folder"); folder.Name = "AzureCataclysm_FX"; self.folder = folder

	local look = originCF.LookVector * Vector3.new(1, 0, 1)
	look = look.Magnitude > 0.01 and look.Unit or Vector3.new(0, 0, -1)
	local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = character and { folder, character } or { folder }
	local function groundAt(p)
		local h = workspace:Raycast(p + Vector3.new(0, 40, 0), Vector3.new(0, -200, 0), rp)
		return h and h.Position.Y or originCF.Position.Y - 3
	end
	local tp = originCF.Position + look * C.distance
	local gy = groundAt(tp)
	local G = CFrame.lookAt(Vector3.new(tp.X, gy, tp.Z), Vector3.new(tp.X, gy, tp.Z) + look)

	local anchor = Instance.new("Part")
	anchor.Anchored = true; anchor.CanCollide = false; anchor.CanQuery = false; anchor.CanTouch = false
	anchor.CastShadow = false; anchor.Transparency = 1; anchor.Size = Vector3.one; anchor.CFrame = G; anchor.Parent = folder
	local function att(worldPos) local a = Instance.new("Attachment"); a.Parent = anchor; a.WorldCFrame = CFrame.new(worldPos); return a end
	local orb = att((G * CFrame.new(0, C.height, 0)).Position)
	local gz = att((G * CFrame.new(0, 0.15, 0)).Position)
	local light = Instance.new("PointLight"); light.Color = Color3.fromHex("3442ff"); light.Range = 60; light.Brightness = 0; light.Shadows = false
	light.Parent = orb

	local function at(t, f) table.insert(self.events, { t = t, f = f }) end
	local windows = {}
	local function window(e, t0, t1) table.insert(windows, { e = e, t0 = t0, t1 = t1, acc = 0 }) end
	local function build(group, holder, sc)
		local set = {}
		for _, r in ipairs(group) do table.insert(set, { e = emitter(r, holder, sc), r = r }) end
		return set
	end
	local function fire(set, t0, durMul)
		for _, s in set do
			local a = s.r.a or {}
			local t = t0 + (a.EmitDelay or 0)
			local n, dur = a.EmitCount or 0, (a.EmitDuration or 0) * (durMul or 1)
			local e = s.e
			if n > 0 then at(t, function() e:Emit(n) end) end
			if dur > 0 then window(e, t, t + dur) end
		end
	end

	-- 1. charge: the BlueExplosion core small at the orb, pulsing faster
	local coreSmall = build(DATA.core, orb, 0.6)
	for _, t in CHARGE do fire(coreSmall, t, 0.15) end
	-- 2. hit: core air burst big + Kaboom at ground zero + Starkk dust ring + Kaboom ring of 3 (authored 0.15 s stagger)
	local coreBig = build(DATA.core, orb, 2.6)
	fire(coreBig, T_HIT, 0.6)
	local kabCenter = build(DATA.kaboom, gz, 2.4)
	fire(kabCenter, T_HIT)
	local smokeC = build(DATA.smoke, gz, 1.6)
	fire(smokeC, T_HIT + 0.05)
	local ring = {}
	for i = 1, 6 do
		local ang = (i - 1) * math.pi / 3
		local a = att((G * CFrame.new(math.cos(ang) * C.ringR, 0.15, math.sin(ang) * C.ringR)).Position)
		ring[i] = build(DATA.kaboom, a, 1.4)
	end
	for i, k in { 1, 3, 5 } do fire(ring[k], T_HIT + 0.15 * i) end
	-- 3. sustain: two surges (core mid size + the other half of the ring)
	local coreMid = build(DATA.core, orb, 1.6)
	fire(coreMid, SURGE[1], 0.3); fire(coreMid, SURGE[2], 0.3)
	for i, k in { 2, 4, 6 } do fire(ring[k], SURGE[1] + 0.12 * (i - 1)) end
	-- 4. finale: biggest core, bigger Kaboom, dust again, wide ring of 6
	local coreHuge = build(DATA.core, orb, 3.4)
	fire(coreHuge, T_FIN, 0.8)
	local kabFin = build(DATA.kaboom, gz, 3.2)
	fire(kabFin, T_FIN)
	fire(smokeC, T_FIN + 0.05)
	for i = 1, 6 do
		local ang = (i - 0.5) * math.pi / 3
		local a = att((G * CFrame.new(math.cos(ang) * C.finaleR, 0.15, math.sin(ang) * C.finaleR)).Position)
		fire(build(DATA.kaboom, a, 1.8), T_FIN + 0.08 + 0.03 * i)
	end
	table.sort(self.events, function(x, y) return x.t < y.t end)

	local cam = live and workspace.CurrentCamera
	local baseFov = cam and cam.FieldOfView
	if cam then
		pcall(function() RunService:UnbindFromRenderStep("AzureCataclysmCam") end)
		RunService:BindToRenderStep("AzureCataclysmCam", Enum.RenderPriority.Camera.Value + 1, function()
			local s = self.trauma * self.trauma
			if s > 0.0001 then
				local tt = os.clock() * 24
				cam.CFrame = cam.CFrame * CFrame.new(math.noise(tt, 1.7) * 1.2 * s, math.noise(2.3, tt) * 1.2 * s, 0)
					* CFrame.Angles(math.noise(tt, 0.3) * math.rad(4) * s, math.noise(0.7, tt) * math.rad(4) * s, math.noise(tt, 5.1) * math.rad(2) * s)
			end
			cam.FieldOfView = baseFov + self.fov
		end)
	end
	local cc
	if C.postfx then cc = Instance.new("ColorCorrectionEffect"); cc.Name = "AzureCataclysm_CC"; cc.Parent = Lighting end
	folder.Parent = workspace

	local imp = {}
	function self:step(t: number)
		while self.events[self.nextEv] and self.events[self.nextEv].t <= t do
			self.events[self.nextEv].f()
			self.nextEv += 1
		end
		local t1 = self.lastT or t
		self.lastT = t
		for _, w in windows do
			local span = math.min(t, w.t1) - math.max(t1, w.t0)
			if span > 0 then
				w.acc += w.e.Rate * span
				local n = math.floor(w.acc)
				if n > 0 then w.e:Emit(n); w.acc -= n end
			end
		end
		local function after(t0, amp, tau) return t >= t0 and amp * math.exp(-(t - t0) / tau) or 0 end
		local trauma, glow, fov = 0, 0, 0
		for _, c in CHARGE do trauma = math.max(trauma, after(c, 0.15 + c * 0.12, 0.12)); glow = math.max(glow, after(c, 1 + c * 2, 0.15)) end
		if t >= 1.0 and t < T_HIT then fov = -8 * math.clamp((t - 1.0) / 0.5, 0, 1) end
		trauma = math.max(trauma, after(T_HIT, 1, 0.6), after(SURGE[1], 0.45, 0.25), after(SURGE[2], 0.45, 0.25), after(T_FIN, 1, 0.9))
		glow = math.max(glow, after(T_HIT, 12, 0.5), after(SURGE[1], 5, 0.25), after(SURGE[2], 5, 0.25), after(T_FIN, 14, 0.8))
		if t >= T_HIT then fov = -8 * math.exp(-(t - T_HIT) / 0.03) + after(T_HIT, 12, 0.4) + after(T_FIN, 14, 0.5) end
		self.trauma, self.fov = math.clamp(trauma, 0, 1), fov
		light.Brightness = glow
		if cc then -- two-frame impact (inverted, then black world / bright energy) on the hit and the finale
			local sat, con, bri = 0, 0, 0
			for _, h in { T_HIT, T_FIN } do
				local s = imp[h] or {}; imp[h] = s
				if t >= h and not s.done then
					if not s.inv or t < h + 0.02 then s.inv = true; sat, con, bri = -1, -11, 3.5
					elseif not s.thr or t < h + 0.05 then s.thr = true; sat, con, bri = -1, 9, -3
					else s.done = true end
				end
			end
			cc.Saturation, cc.Contrast, cc.Brightness = sat, con, bri
		end
	end

	function self:destroy()
		if cam then
			pcall(function() RunService:UnbindFromRenderStep("AzureCataclysmCam") end)
			cam.FieldOfView = baseFov
		end
		if cc then cc:Destroy() end
		folder:Destroy()
	end
	return self
end

return FX
