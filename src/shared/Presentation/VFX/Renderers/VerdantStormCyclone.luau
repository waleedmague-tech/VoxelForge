--!nonstrict
-- VERDANT STORM (leaf tier 4 finisher, ~5 s). A living forest cyclone, every stage layered:
-- CHARGE: huge leaf mandala + vine tendrils erupt around the caster, ground pulses, energy gathers, cracks race to the foe.
-- SUMMON: a funnel of ~135 leaves spirals up out of the ground at the foe (rings widen and speed up toward the base), ribbon leaves
--         carve helixes through it, six whole trees are ripped out of the ground and orbit inside it, dirt and wind everywhere.
-- ENGULF: the trees slam into the foe one after another (each with a full impact stack, camera nudge and flying leaf bits).
-- FINISH: the cyclone collapses into the foe, flash + shockwaves + ground spikes + a tall light pillar, a giant flower blooms,
--         leaves and petals rain down and a whole garden grows, then everything fades away.
local Kit = require(script.Parent:WaitForChild("MoveKit"))
local StormPath = require(script.Parent.Parent.Parent:WaitForChild("Animations"):WaitForChild("StormPoses")).Path
local L = require(script.Parent:WaitForChild("RootDrain"):WaitForChild("RootLayers"))
for _, g in L do Kit.expand(g) end
for _, r in L.gcrack do if r.n:find("Spec") then r.p.Lifetime = {.6, 1.2} elseif r.n:find("Smoke") then r.p.Lifetime = {.9, 1.5} elseif r.n:find("Shad") then r.p.Lifetime = {1.8, 2.2} end end
for _, r in L.seeds do r.p.Lifetime = {.6, 1.2} end
local M = {}
M.T = {tH = 1.7, tF = 3.05, life = 10.4}
local T = M.T
local TEX = {
	snap = {id = 0, grid = "Grid4x4", life = .8},
	burst = {id = 0, grid = "Grid4x4", life = 1.2},
	crack = {id = 0, grid = "Grid4x4", life = .6, add = true},
	ground = {id = 0, grid = "Grid4x4", life = 1.6},
	roar = {id = 0, grid = "Grid4x4", life = 1.3},
}
M.TEX = TEX
do
	local base = Kit.preloader({L.spikes, L.rocks, L.seeds, L.absorb, L.gcrack, L.slam, L.flowers, L.heal}, {0, 0})
	M.preload = function()
		local ids = {}
		for _, t in TEX do ids[#ids + 1] = "rbxassetid://" .. t.id end
		pcall(function() game:GetService("ContentProvider"):PreloadAsync(ids) end)
		return base()
	end
end
local G1, G2, G3 = Color3.fromRGB(46, 140, 54), Color3.fromRGB(96, 205, 84), Color3.fromRGB(196, 246, 128)
local STEM, RIB = Color3.fromRGB(86, 120, 44), Color3.fromRGB(214, 250, 160)
local NEON, LIME, GOLD, EARTH = Color3.fromRGB(110, 255, 80), Color3.fromRGB(170, 255, 110), Color3.fromRGB(255, 226, 122), Color3.fromRGB(190, 150, 100)
local MOSS, BARK, BARK2 = Color3.fromRGB(70, 150, 60), Color3.fromRGB(150, 110, 76), Color3.fromRGB(96, 66, 44)
local PET = {Color3.fromRGB(255, 150, 190), Color3.fromRGB(255, 226, 122), Color3.fromRGB(255, 255, 255), Color3.fromRGB(190, 160, 255), Color3.fromRGB(255, 130, 120)}
local function HIDE(p) if p.Transparency ~= 1 then p.Transparency = 1 end end
local function SHOW(p) if p.Transparency ~= 0 then p.Transparency = 0 end end
local function sm(u) u = math.clamp(u, 0, 1); return u * u * (3 - 2 * u) end
local function bo(u) u = math.clamp(u, 0, 1); local c = 1.70158; return 1 + (c + 1) * (u - 1) ^ 3 + c * (u - 1) ^ 2 end
local NR, NLP, NT, NH, NK = 10, 17, 6, 10, 16 -- cyclone rings, leaves per ring, trees, ribbon leaves, rocks
local TREE_T0, SLAM_T0, SLAM_GAP = .75, 1.7, .24 -- first tree erupts, first slam, gap between slams

function M.play(parent, ctx)
	local K, keep = Kit.new(parent, ctx, {name = "VerdantStorm", life = T.life})
	if not K then return keep end
	task.defer(M.preload)
	local f = K.f
	local up = Kit.up
	local h = f.h
	local ground = f.src
	local model = ctx.sourceModel
	local okB, bcf, bsz = pcall(function() return model:GetBoundingBox() end)
	if not okB or not bcf then bcf, bsz = CFrame.new(ground + up * h * .5), Vector3.new(h * .8, h, h) end
	local H = math.max(bsz.Y, h * .6)
	local width = math.max(bsz.X, bsz.Z) * 1.1
	local center = bcf.Position
	local src = ctx.origin or (center + up * H * .45)
	local tModel = ctx.targetModel
	local okT, tcf, tsz = false, nil, nil
	if tModel and tModel ~= model and tModel:IsDescendantOf(workspace) then okT, tcf, tsz = pcall(function() return tModel:GetBoundingBox() end) end
	local tc = (okT and tcf) and tcf.Position or (ctx.target or (src + f.dir * h * 2))
	local tw = (okT and tsz) and math.max(tsz.X, tsz.Z) * 1.1 or width
	local th = (okT and tsz) and math.max(tsz.Y, h * .5) or H
	local tBase = (okT and tsz) and (tc.Y - tsz.Y / 2) or f.dst.Y
	local P = Vector3.new(tc.X, tBase, tc.Z)
	local floorY = ground.Y
	local G0 = Vector3.new(ground.X, floorY, ground.Z)
	local flat = Vector3.new(P.X - G0.X, 0, P.Z - G0.Z)
	local dirF = flat.Magnitude > .01 and flat.Unit or Vector3.new(f.dir.X, 0, f.dir.Z).Unit
	local sideV = dirF:Cross(up)
	local rng = Random.new(77)
	local clock = 0
	local U = math.max(H, th, 3.2) -- storm unit
	local Hc = U * 3.3 -- funnel height
	local r0 = math.max(tw * 1.0, U * .85)
	local r1 = r0 + U * 1.5
	local function rAt(hh) return r0 + (r1 - r0) * (hh / Hc) ^ 1.3 end
	local LS = math.clamp(U * .42, 1.1, 3) -- cyclone leaf length
	local C = center + up * (bsz.Y * .5 + H * .3)
	local tF, tH = T.tF, T.tH
	local function hz(a, r) return (sideV * math.cos(a) + dirF * math.sin(a)) * r end

	local function E(r, holder, scale, over) return K:emitter(r, holder, scale, over or {}) end
	local function holderAt(name, pos) return K:holder(name, CFrame.new(pos), Vector3.one * .3) end
	local function floorH(name, pos) return K:holder(name, CFrame.new(pos.X, floorY + .15, pos.Z), Vector3.one * .3) end
	local function cube(name, col, mat)
		local p = K:holder(name, CFrame.new(G0), Vector3.one * .2)
		p.Material = mat or Enum.Material.SmoothPlastic; p.Color = col
		p.CastShadow = false; p.CanQuery = false; p.CanTouch = false; p.CanCollide = false
		HIDE(p); return p
	end
	local function ell(name, col)
		local p = cube(name, col)
		local m_ = Instance.new("SpecialMesh"); m_.MeshType = Enum.MeshType.Sphere; m_.Parent = p
		return p
	end
	-- v4: blurry ParticleFX card flipbooks (ground, roar, burst) dropped; the measured vault layers carry those beats. Remaining cards (crack, snap) shrunk.
	local SKIPFLIP = {ground = true, roar = true, burst = true}
	local FLIPSIZE = .3
	local function flip(key, pos, size, t0, opts)
		if SKIPFLIP[key] then return nil end
		size = size * FLIPSIZE
		local d = TEX[key]; opts = opts or {}
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxassetid://" .. d.id
		e.FlipbookLayout = Enum.ParticleFlipbookLayout[d.grid]
		e.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
		e.Lifetime = NumberRange.new(opts.life or d.life)
		e.Rate = 0; e.Speed = NumberRange.new(opts.flat and .01 or 0)
		e.Size = NumberSequence.new(size)
		e.Transparency = opts.tr or NumberSequence.new(0)
		e.LightEmission = d.add and 1 or .15
		e.Brightness = d.add and 3 or 1.6
		e.LightInfluence = 0
		e.Color = ColorSequence.new(opts.color or Color3.new(1, 1, 1))
		e.ZOffset = opts.z or 0
		e.Rotation = NumberRange.new(opts.rot or 0); e.RotSpeed = NumberRange.new(0)
		e.Drag = 0; e.Acceleration = Vector3.zero; e.Enabled = false
		if opts.flat then e.Orientation = Enum.ParticleOrientation.VelocityPerpendicular; e.EmissionDirection = Enum.NormalId.Top end
		e.Parent = (typeof(pos) == "Vector3") and holderAt("Flip", pos) or pos
		K:at(t0, function() e:Emit(1) end)
	end
	local function trailOn(part, w, life, c0, c1)
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position = Vector3.new(-w, 0, 0); a1.Position = Vector3.new(w, 0, 0); a0.Parent = part; a1.Parent = part
		local tr = Instance.new("Trail")
		tr.Attachment0 = a0; tr.Attachment1 = a1; tr.Lifetime = life; tr.LightEmission = .6; tr.FaceCamera = true; tr.Enabled = false
		tr.Color = ColorSequence.new(c0, c1)
		tr.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, .3), NumberSequenceKeypoint.new(1, 1)})
		tr.Parent = part
		return tr
	end

	local upd = {}
	local FP = floorH("FoeFeet", P)
	local FB = holderAt("FoeBody", P + up * th * .5)
	local feet = floorH("Feet", G0)
	local feetUp = K:holder("FeetUp", CFrame.new(G0 + up * .5), Vector3.one * .3)
	local crownH = holderAt("Crown", C)
	local mid = holderAt("FunnelMid", P + up * Hc * .35)
	local top = holderAt("FunnelTop", P + up * Hc * .8)
	local slams = {}
	for i = 1, NT do slams[i] = SLAM_T0 + (i - 1) * SLAM_GAP end
	local lastSlam = slams[NT]
	-- live positions of the caster's body: the VFX ride his body wherever the choreography takes him
	local legParts = {}
	for _, nm in {"LegFR", "LegFL", "LegBR", "LegBL"} do legParts[nm] = model and model:FindFirstChild(nm, true) or nil end
	local antPart = model and (model:FindFirstChild("Antlers", true) or model:FindFirstChild("Head", true)) or nil
	local function hoofPos(nm)
		local pt = legParts[nm]
		if pt and pt.Parent then
			local c = pt.CFrame * Vector3.new(0, -pt.Size.Y * .5, 0)
			return Vector3.new(c.X, floorY + .12, c.Z)
		end
		return Vector3.new(G0.X, floorY + .12, G0.Z)
	end
	local stagT, stagP = -1, G0
	local function stagGround()
		if stagT == clock then return stagP end
		stagT = clock
		local sx, sz, n = 0, 0, 0
		for _, pt in legParts do if pt.Parent then local c = pt.Position; sx += c.X; sz += c.Z; n += 1 end end
		stagP = (n > 0) and Vector3.new(sx / n, floorY, sz / n) or G0
		return stagP
	end
	local function antlerPos() return (antPart and antPart.Parent) and antPart.Position or (G0 + up * H) end
	local EV = StormPath.EV
	local foeH = ((okT and tsz) and tsz.Y) or th
	local function foeCenter(tm)
		local f = StormPath.foe(tm - StormPath.S0)
		return P + (dirF * f.a + sideV * f.b + up * f.z) * foeH + up * foeH * .5
	end
	-- ===== the cyclone: rings of leaves, widening and speeding toward the base =====
	local function growth(t) return sm((t - .85) / .95) end
	local function collapse(t) return 1 - sm((t - tF + 1.45) / .8) end -- the funnel contracts as the Stag charges in, so the gallop and the ram read clearly
	local cyc = {}
	for k = 1, NR do
		for j = 1, NLP do
			local o = {k = k, p = ell("Cyc", ({G1, G2, G3})[(j + k) % 3 + 1])}
			o.a0 = (j - 1) / NLP * 6.2832 + k * .7 + rng:NextNumber(-.15, .15)
			o.hf = (k - 1) / (NR - 1) + rng:NextNumber(-.025, .025)
			o.s = rng:NextNumber(.7, 1.3)
			o.tw0 = rng:NextNumber(0, 6.28); o.tws = rng:NextNumber(2, 6)
			cyc[#cyc + 1] = o
		end
	end
	local cycHidden = true
	upd[#upd + 1] = function(t)
		local g, cz = growth(t), collapse(t)
		if g < .01 or cz < .01 then
			if not cycHidden then cycHidden = true; for _, o in cyc do HIDE(o.p) end end
			return
		end
		cycHidden = false
		local spinT = t - .85
		for _, o in cyc do
			local hf = math.clamp(o.hf, 0, 1)
			local hh = hf * Hc * g * (.3 + .7 * cz)
			local rr = rAt(hf * Hc) * (.25 + .75 * g) * (cz ^ .7)
			local a = o.a0 + (3.3 + 2.8 * (1 - hf)) * spinT + 9 * math.max(0, t - (tF - .3)) ^ 2
			local pos = P + hz(a, rr) + up * (hh + math.sin(a * 2 + t * 3) * .03 * Hc)
			local tan = -sideV * math.sin(a) + dirF * math.cos(a)
			local sz = LS * o.s * (.35 + .65 * cz)
			o.p.Size = Vector3.new(sz * .5, sz * .07, sz)
			o.p.CFrame = CFrame.lookAt(pos, pos + tan + up * (.35 * (1 - hf))) * CFrame.Angles(0, 0, o.tw0 + t * o.tws)
			SHOW(o.p)
		end
	end

	-- ===== ribbon leaves: big leaves that carve glowing helixes through the funnel =====
	local hero = {}
	for i = 1, NH do
		local p = ell("Hero", (i % 2 == 0) and G3 or LIME)
		hero[i] = {p = p, tr = trailOn(p, LS * .35, .55, G3, G1), i = i}
	end
	upd[#upd + 1] = function(t)
		local g, cz = growth(t), collapse(t)
		for _, o in hero do
			if g < .02 or cz < .02 then HIDE(o.p); o.tr.Enabled = false
			else
				local hf = .5 + .42 * math.sin(t * 1.9 + o.i * 1.05)
				local a = o.i * .785 + (4.6 + 1.5 * (1 - hf)) * (t - .85) * 1.15 + 9 * math.max(0, t - (tF - .3)) ^ 2
				local rr = rAt(hf * Hc) * 1.1 * (.25 + .75 * g) * (cz ^ .7)
				local pos = P + hz(a, rr) + up * (hf * Hc * g * (.3 + .7 * cz))
				local tan = -sideV * math.sin(a) + dirF * math.cos(a)
				local sz = LS * 1.7 * (.4 + .6 * cz)
				o.p.Size = Vector3.new(sz * .5, sz * .08, sz)
				o.p.CFrame = CFrame.lookAt(pos, pos + tan) * CFrame.Angles(0, 0, t * 4 + o.i)
				SHOW(o.p); o.tr.Enabled = true
			end
		end
	end

	-- ===== dirt and rocks whirling low in the funnel =====
	local rocks = {}
	for i = 1, NK do rocks[i] = {p = cube("Petal", (i % 4 == 0) and Color3.new(1, 1, 1) or PET[i % 5 + 1]), a0 = i / NK * 6.28, hf = rng:NextNumber(.02, .3), s = rng:NextNumber(.15, .32) * U, ax = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)).Unit} end
	upd[#upd + 1] = function(t)
		local g, cz = sm((t - .95) / .6), collapse(t)
		for _, o in rocks do
			if g < .02 or cz < .02 then HIDE(o.p) else
				local a = o.a0 + 6 * (t - .9) + 9 * math.max(0, t - (tF - .3)) ^ 2
				local rr = rAt(o.hf * Hc) * .8 * g * (cz ^ .7)
				local pos = P + hz(a, rr) + up * (o.hf * Hc * g + math.sin(t * 5 + o.a0) * .5)
				o.p.Size = Vector3.new(o.s, o.s * .8, o.s * 1.1) * (.5 + .5 * cz)
				o.p.CFrame = CFrame.new(pos) * CFrame.fromAxisAngle(o.ax, t * 5)
				SHOW(o.p)
			end
		end
	end

	-- ===== six whole trees ripped out of the ground: erupt, orbit inside the funnel, then slam into the foe one after another =====
	local trees = {}
	local function mkTreeParts(i)
		local L_ = {}
		local function add(p, sz, off) L_[#L_ + 1] = {p = p, sz = sz, off = off} end
		local function blk(col, sz, off) add(cube("TreeBlk", col), sz, off) end
		blk(BARK2, Vector3.new(.2, .2, 1.5), Vector3.new(0, 0, 0))
		blk(BARK2, Vector3.new(.46, .46, .16), Vector3.new(0, 0, .74))
		blk(BARK2, Vector3.new(.14, .14, .3), Vector3.new(.2, .2, .7))
		blk(BARK2, Vector3.new(.14, .14, .3), Vector3.new(-.2, -.2, .7))
		if i % 2 == 1 then
			blk(MOSS, Vector3.new(1.15, 1.15, .4), Vector3.new(0, 0, -.85))
			blk(G2, Vector3.new(.9, .9, .4), Vector3.new(0, 0, -1.22))
			blk(G3, Vector3.new(.55, .55, .35), Vector3.new(0, 0, -1.55))
			blk(G1, Vector3.new(.4, .4, .4), Vector3.new(.65, 0, -.9))
			blk(G2, Vector3.new(.4, .4, .4), Vector3.new(-.65, 0, -.9))
			blk(G1, Vector3.new(.4, .4, .4), Vector3.new(0, .65, -.9))
			blk(G2, Vector3.new(.4, .4, .4), Vector3.new(0, -.65, -.9))
			blk(PET[1], Vector3.new(.15, .15, .15), Vector3.new(.58, .58, -1.0))
			blk(PET[3], Vector3.new(.13, .13, .13), Vector3.new(-.58, -.58, -1.05))
			blk(PET[2], Vector3.new(.13, .13, .13), Vector3.new(.3, -.6, -1.3))
		else
			blk(G1, Vector3.new(1.2, 1.2, .3), Vector3.new(0, 0, -.62))
			blk(MOSS, Vector3.new(.9, .9, .3), Vector3.new(0, 0, -.92))
			blk(G2, Vector3.new(.62, .62, .3), Vector3.new(0, 0, -1.22))
			blk(G3, Vector3.new(.36, .36, .3), Vector3.new(0, 0, -1.52))
			blk(G3, Vector3.new(.14, .14, .26), Vector3.new(0, 0, -1.78))
			blk(PET[2], Vector3.new(.12, .12, .12), Vector3.new(0, 0, -1.95))
		end
		return L_
	end
	for i = 1, NT do
		local a_ = i / NT * 6.2832 + .5
		local o = {i = i, a = a_, ts = TREE_T0 + (i - 1) * .1, tl = slams[i] - .22, th = slams[i], rr = r0 * 1.25 + U * .35, sz = U * (.62 + .08 * ((i % 3))),
			parts = mkTreeParts(i)}
		o.plant = P + hz(a_ + .45, r0 * 1.25 * 1.75 + U * .5)
		o.p0 = P + hz(a_ + (o.tl - o.ts) * 4.8, o.rr) + up * (o.sz * .9 + Hc * .42)
		o.tEnd = EV.fin - .1 + .05 * (i % 3)
		o.aim = foeCenter(slams[i]) + sideV * rng:NextNumber(-.12, .12) * tw + up * rng:NextNumber(-.1, .1) * th
		o.bits = {}
		for b = 1, 5 do
			local ang = rng:NextNumber(0, 6.28)
			o.bits[b] = {p = ell("Bit", (b % 2 == 0) and G2 or G3), v = hz(ang, rng:NextNumber(3, 8)) + up * rng:NextNumber(3, 8), spin = rng:NextNumber(-12, 12), ax = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)).Unit, life = rng:NextNumber(.8, 1.5), s = LS * rng:NextNumber(.16, .3)}
		end
		trees[i] = o
	end
	local function drawTree(o, cf, s)
		local sz = o.sz * s
		for _, d in o.parts do d.p.Size = d.sz * sz; d.p.CFrame = cf * CFrame.new(d.off * sz); SHOW(d.p) end
	end
	local function hideTree(o) for _, d in o.parts do HIDE(d.p) end end
	upd[#upd + 1] = function(t)
		for _, o in trees do
			if t < o.ts or t > o.tEnd then hideTree(o)
			elseif t < o.ts + .5 then
				local u = (t - o.ts) / .5
				local base = P + hz(o.a, o.rr)
				drawTree(o, CFrame.lookAt(base + up * (o.sz * .9 * bo(u)), base + up * 20), .3 + .7 * bo(u))
			elseif t < o.tl then
				local u = (t - o.ts - .5) / math.max(o.tl - o.ts - .5, .01)
				local a = o.a + (t - o.ts) * (3.6 + 1.2 * u)
				local rr = o.rr * (1 + .12 * math.sin(t * 3 + o.i))
				local pos = P + hz(a, rr) + up * (o.sz * .9 + sm(u) * Hc * .42 + math.sin(t * 4 + o.i) * .4)
				local tan = -sideV * math.sin(a) + dirF * math.cos(a)
				drawTree(o, CFrame.lookAt(pos, pos + tan + up * (.9 * math.sin(t * 2.2 + o.i))) * CFrame.Angles(0, 0, t * 1.5 + o.i), 1)
			elseif t < o.th then
				local u = (t - o.tl) / (o.th - o.tl)
				local e = u ^ 2
				local pos = o.p0:Lerp(o.aim, e)
				drawTree(o, CFrame.lookAt(pos, pos + (o.aim - o.p0)), 1 - .15 * e)
			else
				local u = (t - o.th) / .55
				local shrink = 1 - sm((t - (o.tEnd - .7)) / .7)
				if shrink < .02 then hideTree(o) else
					local rest = o.plant + up * (o.sz * .9 * .85)
					local cfP = CFrame.lookAt(rest, rest + up * 20)
					if u < 1 then
						local e = sm(u)
						local pos = o.aim:Lerp(rest, e) + up * math.sin(u * math.pi) * U * .7
						drawTree(o, CFrame.lookAt(pos, pos + (o.aim - o.p0)):Lerp(cfP, e), .85 * shrink)
					else
						local sw = 1 + .03 * math.sin((t - o.th) * 2.4 + o.i)
						drawTree(o, cfP * CFrame.Angles(0, 0, math.sin((t - o.th) * 1.3 + o.i) * .03), .85 * shrink * sw)
					end
				end
			end
			for _, b in o.bits do
				local age = t - o.th
				if age >= 0 and age < b.life then
					local u = age / b.life
					local posb = o.aim + b.v * age + Vector3.new(0, -9 * age * age * .5, 0)
					local s = b.s * (1 - .65 * sm((u - .55) / .45)) * math.min(1, age / .04)
					b.p.Size = Vector3.new(s * .7, s * .1, s)
					b.p.CFrame = CFrame.new(posb) * CFrame.fromAxisAngle(b.ax, b.spin * age)
					b.p.Transparency = sm((u - .5) / .5)
				else HIDE(b.p) end
			end
		end
	end

	-- ===== GARDEN: pretty flowers and mushrooms pop up all over the meadow as the move goes =====
	do
		local CAPS = {Color3.fromRGB(235, 70, 90), Color3.fromRGB(200, 130, 255), Color3.fromRGB(255, 170, 70), Color3.fromRGB(255, 120, 190)}
		local CREAM = Color3.fromRGB(250, 240, 215)
		local gard = {}
		local function mk(kind, pos, t0, t1, unit, orb)
			local o = {pos = pos, t0 = t0, t1 = t1, unit = unit * (orb and 1 or .72), orb = orb, parts = {}}
			local function add(p, sz, off, ry) o.parts[#o.parts + 1] = {p = p, sz = sz, off = off, ry = ry or 0} end
			if kind == 1 then
				local pc = PET[rng:NextInteger(1, 5)]
				add(cube("Stem", STEM), Vector3.new(.08, 1, .08), Vector3.new(0, .5, 0))
				add(cube("FlLeaf", G2), Vector3.new(.3, .06, .16), Vector3.new(.2, .3, 0), .4)
				add(cube("FlLeaf", G2), Vector3.new(.3, .06, .16), Vector3.new(-.2, .45, 0), -.4)
				for k = 1, 4 do
					local an = k / 4 * 6.2832
					add(cube("FlPetal", pc), Vector3.new(.3, .12, .3), Vector3.new(math.cos(an) * .3, 1.0, math.sin(an) * .3), 0)
				end
				add(cube("FlCenter", GOLD), Vector3.new(.3, .16, .3), Vector3.new(0, 1.04, 0))
			else
				local cc = CAPS[rng:NextInteger(1, 4)]
				add(cube("Stalk", CREAM), Vector3.new(.26, .6, .26), Vector3.new(0, .3, 0))
				add(cube("Cap", cc), Vector3.new(.95, .24, .95), Vector3.new(0, .62, 0)); add(cube("Cap", cc), Vector3.new(.6, .2, .6), Vector3.new(0, .82, 0))
				add(cube("Spot", Color3.new(1, 1, 1)), Vector3.new(.16, .06, .16), Vector3.new(.3, .75, .1))
				add(cube("Spot", Color3.new(1, 1, 1)), Vector3.new(.14, .06, .14), Vector3.new(-.3, .75, .2))
				add(cube("Spot", Color3.new(1, 1, 1)), Vector3.new(.14, .06, .14), Vector3.new(.04, .93, -.2))
			end
			gard[#gard + 1] = o
		end
		local fin = EV.fin
		for i = 1, 4 do mk(i % 2 + 1, G0 + hz(i / 4 * 6.28 + rng:NextNumber(-.2, .2), width * rng:NextNumber(1.1, 2.3)), .2 + i * .09, fin, U * rng:NextNumber(.6, .9)) end
		for i = 1, 4 do
			local u_ = i / 5
			local side = (i % 2 == 0 and 1 or -1) * U * rng:NextNumber(1.0, 1.8)
			mk((i + 1) % 2 + 1, G0:Lerp(P, u_) + sideV * side, 1.3 + u_ * 1.8, fin, U * rng:NextNumber(.6, .9))
		end
		for i = 1, 8 do
			mk(i % 2 + 1, P + hz(rng:NextNumber(0, 6.28), rng:NextNumber(r0 * 1.15, r1 * 1.9)), 1.0 + (i - 1) / 8 * 6.3, fin + rng:NextNumber(-.1, .2), U * rng:NextNumber(.6, .95))
		end
		-- a few plants are swept up INTO the storm: they spin round inside the funnel with stems and caps sticking out
		for i = 1, 7 do mk(i % 2 + 1, P, 1.0 + i * .13, tF - .1, U * rng:NextNumber(.85, 1.1), {a0 = i / 7 * 6.28 + rng:NextNumber(-.3, .3), hf = .18 + .6 * ((i * .37) % 1), tw = rng:NextNumber(0, 6.28)}) end
		upd[#upd + 1] = function(t)
			for _, o in gard do
				if o.orb then
					local g0, cz = growth(t), collapse(t)
					local k = o.orb
					local fade = 1 - sm((t - o.t1) / .4)
					if t < o.t0 or fade < .02 or g0 < .02 or cz < .02 then for _, d in o.parts do HIDE(d.p) end
					else
						local a = k.a0 + (3.3 + 2.8 * (1 - k.hf)) * (t - .85)
						local rr = rAt(k.hf * Hc) * (.25 + .75 * g0) * (cz ^ .7) * .95
						local pos = P + hz(a, rr) + up * (k.hf * Hc * g0 * (.3 + .7 * cz))
						local rad = hz(a, 1)
						-- plant points outward-and-up from the spinning wall, tumbling gently
						local rot = CFrame.lookAt(Vector3.zero, up + rad * .9 + (-sideV * math.sin(a) + dirF * math.cos(a)) * .5) * CFrame.Angles(-math.pi / 2, 0, 0) * CFrame.Angles(0, t * 3 + k.tw, math.sin(t * 2 + k.tw) * .3)
						local g = o.unit * bo((t - o.t0) / .4) * fade
						for _, d in o.parts do
							d.p.Size = Vector3.new(math.max(d.sz.X * g, .02), math.max(d.sz.Y * g, .02), math.max(d.sz.Z * g, .02))
							d.p.CFrame = CFrame.new(pos) * rot * CFrame.new(d.off * g - Vector3.new(0, .5 * g, 0)) * CFrame.Angles(0, d.ry, 0)
							SHOW(d.p)
						end
					end
					continue
				end
				local u = bo((t - o.t0) / .5)
				local fade = 1 - sm((t - o.t1) / .6)
				if t < o.t0 or fade < .02 then for _, d in o.parts do HIDE(d.p) end
				else
					local g = o.unit * math.max(u, 0) * fade
					for _, d in o.parts do
						d.p.Size = Vector3.new(math.max(d.sz.X * g, .02), math.max(d.sz.Y * g, .02), math.max(d.sz.Z * g, .02))
						d.p.CFrame = CFrame.new(o.pos + d.off * g + Vector3.new(0, .05, 0)) * CFrame.Angles(0, d.ry, 0)
						SHOW(d.p)
					end
				end
			end
		end
	end

	-- ===== CHARGE: caster's giant leaf mandala, vine tendrils, spokes =====
	do
		local NG = {16, 11, 7}
		local mand = {}
		for ringI = 1, 3 do for k = 1, NG[ringI] do mand[#mand + 1] = {p = ell("Mandala", (k % 2 == 0) and G2 or G1), ring = ringI, k = k, n = NG[ringI]} end end
		local spokes = {}
		for k = 1, 8 do spokes[k] = cube("Spoke", STEM) end
		upd[#upd + 1] = function(t)
			local s0 = bo((t - .04) / .55) * (1 - sm((t - 2.1) / .6))
			for _, m_ in mand do
				if s0 < .02 then HIDE(m_.p) else
					local rad = width * ({1.7, 1.2, .75})[m_.ring]
					local a = (m_.k - 1) / m_.n * 6.2832 + t * ({.6, -.9, 1.3})[m_.ring]
					local radial = hz(a, 1)
					local pos = G0 + up * .13 + radial * rad * s0
					local sz = LS * ({.36, .28, .22})[m_.ring] * s0
					m_.p.Size = Vector3.new(sz * .42, .05, sz)
					m_.p.CFrame = CFrame.lookAt(pos, pos + radial)
					m_.p.Transparency = 0
				end
			end
			for k, sp in spokes do
				if s0 < .02 then HIDE(sp) else
					local a = (k - 1) / 8 * 6.2832 + t * .3
					local rad = width * 1.55 * s0
					sp.Size = Vector3.new(.09, .06, rad); sp.CFrame = CFrame.lookAt(G0 + up * .12 + hz(a, rad / 2), G0 + up * .12 + hz(a, rad)); SHOW(sp)
				end
			end
		end
		local tend = {}
		for i = 1, 6 do
			local o = {i = i, a = i / 6 * 6.2832 + .2, segs = {}, ts = .1 + i * .06}
			for s = 1, 9 do o.segs[s] = cube("Tendril", (s % 2 == 0) and STEM or MOSS) end
			tend[i] = o
		end
		upd[#upd + 1] = function(t)
			for _, o in tend do
				local life = (t - o.ts)
				local grow = bo(life / .55) * (1 - sm((t - 1.55) / .45))
				if life < 0 or grow < .02 then for _, sg in o.segs do HIDE(sg) end
				else
					local radial = hz(o.a, 1)
					local side_ = hz(o.a + 1.57, 1)
					local pts = {}
					for s = 0, 9 do
						local u = s / 9 * grow
						pts[s + 1] = G0 + radial * (width * 1.0 + U * .55 * math.sin(u * 2.6)) + side_ * math.sin(t * 3 + u * 6 + o.i) * U * .12 * u + up * (U * 1.9 * u ^ .85)
					end
					for s = 1, 9 do
						local a_, b_ = pts[s], pts[s + 1]
						local len = (b_ - a_).Magnitude
						local wd = U * .1 * (1 - .65 * (s / 9))
						o.segs[s].Size = Vector3.new(wd, wd, math.max(len, .05)); o.segs[s].CFrame = CFrame.lookAt((a_ + b_) / 2, b_); SHOW(o.segs[s])
					end
				end
			end
		end
	end

	-- ===== v2: ghost funnel shell + light core: gives the cyclone a readable solid silhouette =====
	do
		local shell = {}
		for i = 1, 10 do
			local p = cube("Shell", NEON); p.Material = Enum.Material.Neon
			local cm = Instance.new("CylinderMesh"); cm.Parent = p
			shell[i] = {p = p, hf = (i - .5) / 10}
		end
		local core = cube("Core", LIME); core.Material = Enum.Material.Neon
		local cmc = Instance.new("CylinderMesh"); cmc.Parent = core
		upd[#upd + 1] = function(t)
			local g, cz = growth(t), collapse(t)
			if g < .02 or cz < .02 then
				for _, o in shell do HIDE(o.p) end; HIDE(core); return
			end
			local hh = Hc * g * (.3 + .7 * cz)
			for _, o in shell do
				local r = rAt(o.hf * Hc) * (.25 + .75 * g) * (cz ^ .7) * 1.04
				o.p.Size = Vector3.new(r * 2, hh / 10 * .92, r * 2)
				o.p.CFrame = CFrame.new(P + up * (o.hf * hh))
				o.p.Transparency = .9 + .05 * o.hf + .03 * math.sin(t * 9 + o.hf * 12)
			end
			core.Size = Vector3.new(U * .5 * cz, hh, U * .5 * cz)
			core.CFrame = CFrame.new(P + up * (hh / 2))
			core.Transparency = .8 + .08 * math.sin(t * 17)
		end

		-- wind streaks: orbiting heads with long textured ribbon trails carve a clear helix silhouette
		local function windTrail(part, w, life)
			local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
			a0.Position = Vector3.new(-w, 0, 0); a1.Position = Vector3.new(w, 0, 0); a0.Parent = part; a1.Parent = part
			local tr = Instance.new("Trail")
			tr.Attachment0 = a0; tr.Attachment1 = a1; tr.Lifetime = life; tr.LightEmission = 1; tr.FaceCamera = true; tr.Enabled = false
			tr.Texture = "rbxassetid://0"; tr.TextureMode = Enum.TextureMode.Stretch; tr.TextureLength = 1
			tr.Color = ColorSequence.new(Color3.fromRGB(220, 255, 190), Color3.fromRGB(120, 235, 90))
			tr.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, .45), NumberSequenceKeypoint.new(1, 1)})
			tr.Parent = part
			return tr
		end
		local winds = {}
		for i = 1, 22 do
			local p = cube("Wind", LIME)
			winds[i] = {p = p, tr = windTrail(p, U * .2, .95), hf = (i - .5) / 22, a0 = rng:NextNumber(0, 6.28), k = rng:NextNumber(.9, 1.15)}
		end
		upd[#upd + 1] = function(t)
			local g, cz = growth(t), collapse(t)
			for _, o in winds do
				if g < .05 or cz < .05 then o.tr.Enabled = false else
					local a = o.a0 + o.k * (3.3 + 2.8 * (1 - o.hf)) * (t - .85) + 9 * math.max(0, t - (tF - .3)) ^ 2
					local rr = rAt(o.hf * Hc) * (1.0 + .08 * math.sin(t * 4 + o.a0)) * (.25 + .75 * g) * (cz ^ .7)
					o.p.CFrame = CFrame.new(P + hz(a, rr) + up * (o.hf * Hc * g * (.3 + .7 * cz)))
					o.tr.Enabled = true
				end
			end
		end

		-- caster halo: leaves orbit the Stag while it channels
		local halo = {}
		for i = 1, 14 do
			local p = ell("Halo", (i % 2 == 0) and G3 or LIME)
			local tr = trailOn(p, LS * .16, .5, G3, G1)
			halo[i] = {p = p, tr = tr, i = i}
		end
		upd[#upd + 1] = function(t)
			local s0 = sm((t - .5) / .45) * (1 - sm((t - tF + .5) / .4))
			for _, o in halo do
				if s0 < .02 then HIDE(o.p); o.tr.Enabled = false else
					local a = o.i / 14 * 6.2832 + t * (3.2 + (o.i % 3) * .8)
					local ht = (.1 + .9 * ((o.i * .37) % 1)) * H * 1.35
					local rad = width * (.95 + .25 * math.sin(t * 2 + o.i)) * (.4 + .6 * s0)
					local pos = stagGround() + hz(a, rad) + up * ht
					local tan = -sideV * math.sin(a) + dirF * math.cos(a)
					local sz = LS * .55 * s0
					o.p.Size = Vector3.new(sz * .5, sz * .07, sz)
					o.p.CFrame = CFrame.lookAt(pos, pos + tan) * CFrame.Angles(0, 0, t * 5 + o.i)
					SHOW(o.p); o.tr.Enabled = true
				end
			end
		end

		-- finisher debris: leaf shrapnel bursts out of the foe and rains down
		local deb = {}
		for i = 1, 70 do
			deb[i] = {p = ell("Deb", ({G1, G2, G3, LIME})[i % 4 + 1]), v = hz(rng:NextNumber(0, 6.28), rng:NextNumber(6, 22)) + up * rng:NextNumber(8, 26),
				ax = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)).Unit, spin = rng:NextNumber(-14, 14), life = rng:NextNumber(1.2, 2.2), s = LS * rng:NextNumber(.35, .8)}
		end
		upd[#upd + 1] = function(t)
			local age = t - tF
			for _, o in deb do
				if age >= 0 and age < o.life then
					local u = age / o.life
					local pos = P + up * th * .5 + o.v * age * (1 - .35 * u) + Vector3.new(0, -14 * age * age * .5, 0)
					local s = o.s * (1 - sm((u - .6) / .4))
					o.p.Size = Vector3.new(s * .5, s * .08, s)
					o.p.CFrame = CFrame.new(pos) * CFrame.fromAxisAngle(o.ax, o.spin * age)
					SHOW(o.p)
				else HIDE(o.p) end
			end
		end
	end

	-- ===== storm base: a ring of leaves spinning on the ground around the foe =====
	do
		local ring = {}
		for k = 1, 18 do ring[k] = {p = ell("BaseRing", (k % 2 == 0) and G2 or G1), k = k} end
		upd[#upd + 1] = function(t)
			local s0 = sm((t - .8) / .5) * (1 - sm((t - tF + .4) / .5))
			for _, m_ in ring do
				if s0 < .02 then HIDE(m_.p) else
					local a = (m_.k - 1) / 18 * 6.2832 - t * 2.2
					local radial = hz(a, 1)
					local pos = P + up * .14 + radial * r1 * 1.15 * s0
					local sz = LS * .38 * s0
					m_.p.Size = Vector3.new(sz * .42, .05, sz)
					m_.p.CFrame = CFrame.lookAt(pos, pos + radial); m_.p.Transparency = 0
				end
			end
		end
	end
	-- ===== particle layers: charge, cracks racing to the foe, funnel wind, dirt =====
	do
		local sc = width * .02
		K:window(E(L.absorb[7], feetUp, sc, {Color = NEON}), 0, 1.5, 90, true)
		K:window(E(L.absorb[3], feetUp, sc, {Color = GOLD}), .05, 1.5, 80, true)
		K:window(E(L.absorb[1], feetUp, sc, {Color = LIME}), .1, 1.5, 20, true)
		K:window(E(L.seeds[1], feetUp, width * .7, {Color = {{0, "ffe27a"}, {1, "7bd77f"}}, LightEmission = 1}), 0, 1.6, 70, true)
		K:window(E(L.absorb[2], crownH, width * .02, {Color = NEON}), .3, 1.6, 55, true)
		K:window(E(L.flowers[1], crownH, U * .9, {Color = Color3.fromRGB(120, 235, 90)}), .3, 1.7, 26, true)
		K:window(E(L.seeds[1], crownH, U * .5, {Color = {{0, "eaffc0"}, {1, "5fe36a"}}, LightEmission = 1}), .35, 1.7, 60, true)
		for n, pt in {.3, .55, .8} do
			K:burst(E(L.spikes[6], feet, width * (.5 + .18 * n), {Color = EARTH}), 10 + 4 * n, pt)
			K:burst(E(L.gcrack[5], feet, width * .07 * n, {Color = {{0, "d8f5a0"}, {1, "7bd77f"}}, Brightness = 3}), 1, pt)
			K:burst(E(L.slam[4], feet, width * .12 * n, {Color = LIME}), 1, pt)
			flip("ground", feet, width * (1.0 + .4 * n), pt, {flat = true, color = Color3.fromRGB(160, 235, 130)})
		end
		K:burst(E(L.rocks[1], feet, width * .5, {Color = EARTH}), 7, .06)
		for _, ts_ in {.5, .8, 1.1, 1.4} do flip("roar", crownH, U * 2.2, ts_, {color = Color3.fromRGB(170, 255, 120), z = -1}) end
		for n = 1, 6 do
			local u = n / 7
			local pos = G0:Lerp(P, u)
			local hh = floorH("PathCrack" .. n, pos)
			local tt = .6 + u * .5
			flip("crack", hh, U * 1.5, tt, {flat = true, rot = rng:NextNumber(0, 360), color = Color3.fromRGB(190, 255, 150)})
			K:burst(E(L.gcrack[1], hh, U * .07, {Color = {{0, "dff7a0"}, {.25, "7bd77f"}, {.6, "3a281c"}, {1, "1c120a"}}}), 1, tt)
			K:burst(E(L.spikes[6], hh, U * .25, {Color = EARTH}), 4, tt)
		end
		local t0, t1 = .85, tF - 1.2
		K:window(E(L.flowers[1], mid, U * 2.6, {Color = Color3.fromRGB(120, 235, 90)}), t0, t1, 18, true)
		K:window(E(L.flowers[1], mid, U * 2.2, {Color = GOLD}), t0 + .3, t1, 7, true)
		K:window(E(L.flowers[1], top, U * 2.4, {Color = Color3.fromRGB(150, 245, 100)}), t0 + .3, t1, 12, true)
		K:window(E(L.seeds[1], mid, U * 1.4, {Color = {{0, "eaffc0"}, {1, "5fe36a"}}, LightEmission = 1}), t0, t1, 30, true)
		K:window(E(L.rocks[1], FP, U * .6, {Color = EARTH}), t0, t1, 16, true)
		K:window(E(L.slam[9], FP, U * 1.0, {Color = EARTH}), t0 + .2, t1, 10, true)
		K:window(E(L.absorb[2], FP, U * .05, {Color = NEON}), t0, t1, 55, true)
		K:window(E(L.slam[11], mid, U * .06, {Color = {{0, "f0ffd0"}, {1, "6cf078"}}, Brightness = 1}), t0 + .4, t1, 12, true)
		for n = 0, 5 do
			local tt = 1.0 + n * .22
			flip("roar", mid, U * 3.6, tt, {color = Color3.fromRGB(170, 255, 120), z = -1, rot = n * 37})
			if n % 2 == 0 then flip("roar", FP, U * 3.0, tt + .05, {color = Color3.fromRGB(200, 255, 160), z = -1, rot = n * 53}) end
			if tt < tF - .2 then K:burst(E(L.spikes[6], FP, U * (.6 + .05 * n), {Color = EARTH}), 6, tt) end
		end
		flip("ground", FP, r1 * 1.8, .85, {flat = true, color = Color3.fromRGB(160, 235, 130)})
		flip("ground", FP, r1 * 2.2, 1.35, {flat = true, color = Color3.fromRGB(190, 255, 150)})
		flip("ground", FP, r1 * 2.6, 1.9, {flat = true, color = Color3.fromRGB(160, 235, 130)})
		
		for i, o in trees do
			local base = floorH("TreeBase" .. i, P + hz(o.a, o.rr))
			flip("crack", base, U * 1.2, o.ts, {flat = true, rot = rng:NextNumber(0, 360), color = Color3.fromRGB(190, 255, 150)})
			K:burst(E(L.spikes[6], base, U * .5, {Color = EARTH}), 10, o.ts)
			K:burst(E(L.rocks[1], base, U * .35, {Color = EARTH}), 5, o.ts)
			K:burst(E(L.slam[9], base, U * .6, {Color = EARTH}), 8, o.ts + .02)
			K:burst(E(L.flowers[1], base, U * 1.0, {Color = Color3.fromRGB(120, 235, 90)}), 6, o.ts + .1)
			K:burst(E(L.gcrack[5], base, U * .12, {Color = {{0, "d8f5a0"}, {1, "7bd77f"}}, Brightness = 2}), 1, o.ts)
			local trh = holderAt("TreeAt" .. i, P + up * 2)
			K:window(E(L.seeds[1], trh, U * .4, {Color = {{0, "eaffc0"}, {1, "5fe36a"}}, LightEmission = 1}), o.ts + .5, o.th, 70, true)
			upd[#upd + 1] = function(t) if t >= o.ts + .5 and t <= o.th then local a = o.a + (t - o.ts) * 4.4; local pos = (t < o.tl) and (P + hz(a, o.rr) + up * (o.sz * .9 + sm((t - o.ts - .5) / math.max(o.tl - o.ts - .5, .01)) * Hc * .42)) or o.aim; trh.CFrame = CFrame.new(pos) end end
		end
	end

	-- ===== IMPACT: every tree that lands =====
	for i, o in trees do
		local last = i == NT
		local kk = 1.25 + (last and .3 or 0)
		local fu = holderAt("FoeHit" .. i, o.aim)
		flip("crack", fu, tw * 1.1 * kk, o.th, {rot = rng:NextNumber(-60, 60)})
		flip("crack", fu, tw * .75 * kk, o.th + .02, {rot = rng:NextNumber(-60, 60) + 90})
		flip("burst", fu, tw * 1.1 * kk, o.th + .01, {color = G3})
		flip("snap", fu, tw * .6 * kk, o.th, {z = 1, color = Color3.fromRGB(170, 240, 150), tr = NumberSequence.new({NumberSequenceKeypoint.new(0, .25), NumberSequenceKeypoint.new(1, 1)})})
		flip("ground", FP, tw * (1.8 + .35 * i), o.th, {flat = true, color = Color3.fromRGB(170, 240, 140), tr = NumberSequence.new({NumberSequenceKeypoint.new(0, .15), NumberSequenceKeypoint.new(1, 1)})})
		K:burst(E(L.slam[11], fu, tw * .08 * kk, {Color = {{0, "f0ffd0"}, {1, "6cf078"}}, Brightness = 1.4}), 20, o.th + .02)
		K:burst(E(L.gcrack[5], fu, tw * .12 * kk, {Color = {{0, "e8ffb0"}, {1, "5fe36a"}}, Brightness = 2}), 1, o.th)
		K:burst(E(L.gcrack[9], fu, tw * .36 * kk, {Color = {{0, "ffe27a"}, {1, "7bd77f"}}, Brightness = 2}), 12, o.th)
		K:burst(E(L.flowers[1], fu, tw * 1.0 * kk, {Color = Color3.fromRGB(120, 235, 90)}), 6, o.th + .04)
		K:burst(E(L.slam[9], FP, tw * .8, {Color = EARTH}), 10, o.th)
		K:burst(E(L.spikes[6], FP, tw * .5, {Color = EARTH}), 8, o.th + .02)
		if i % 2 == 0 then K:burst(E(L.flowers[1], fu, tw * 1.0 * kk, {Color = GOLD}), 4, o.th + .08) end
	end

	-- ===== FINISH: the cyclone collapses into the foe: flash, shockwaves, spikes, pillar, a giant flower, rain =====
	do
		local tc_ = tF
		
		
		flip("crack", FB, U * 2.4, tc_, {rot = 20})
		flip("crack", FB, U * 1.8, tc_ + .02, {rot = 110})
		for n = 1, 4 do flip("ground", FP, tw * (2.2 + n * 1.2), tc_ + n * .08, {flat = true, color = (n % 2 == 0) and Color3.fromRGB(190, 255, 150) or Color3.fromRGB(160, 235, 130), tr = NumberSequence.new({NumberSequenceKeypoint.new(0, .1 * n), NumberSequenceKeypoint.new(1, 1)})}) end
		K:burst(E(L.slam[4], FP, tw * .3, {Color = LIME}), 3, tc_)
		K:burst(E(L.slam[6], FP, tw * .22, {Color = {{0, "cfff90"}, {1, "3fd060"}}, Brightness = 1}), 2, tc_)
		K:burst(E(L.slam[9], FB, U * 1.4, {Color = EARTH}), 28, tc_)
		K:burst(E(L.slam[8], FB, U * 1.4, {Color = EARTH}), 14, tc_)
		K:burst(E(L.slam[3], FB, U * .9, {Color = {{0, "c8a878"}, {1, "5a4630"}}, Brightness = 1}), 10, tc_)
		K:burst(E(L.slam[11], FB, tw * .12, {Color = {{0, "f0ffd0"}, {1, "6cf078"}}, Brightness = .7}), 16, tc_ + .02)
		K:burst(E(L.spikes[6], FP, tw * 1.1, {Color = EARTH}), 26, tc_)
		K:burst(E(L.rocks[1], FP, tw * .5, {Color = EARTH}), 8, tc_)
		K:burst(E(L.gcrack[1], FP, tw * .1, {Color = {{0, "dff7a0"}, {.25, "7bd77f"}, {.6, "3a281c"}, {1, "1c120a"}}}), 3, tc_)
		K:burst(E(L.gcrack[9], FB, tw * .5, {Color = {{0, "ffe27a"}, {1, "7bd77f"}}, Brightness = 1}), 10, tc_)
		for n = 1, 8 do
			local ph = floorH("Spike" .. n, P + hz(n * .785 + .2, tw * (.8 + .5 * (n % 2))))
			K:burst(E(L.spikes[6], ph, tw * .4, {Color = EARTH}), 7, tc_ + .03 + n * .02)
		end
		K:window(E(L.seeds[1], FB, tw * .9, {Color = {{0, "ffe27a"}, {1, "7bd77f"}}, LightEmission = 1}), tc_, tc_ + 1.6, 60, true)
		K:window(E(L.flowers[1], holderAt("LeafRain", P + up * Hc * .9), U * 2.6, {Color = Color3.fromRGB(120, 235, 90)}), tc_, tc_ + 1.6, 30, true)
		K:window(E(L.flowers[1], holderAt("PetalRain", P + up * Hc * .8), U * 2.2, {Color = Color3.fromRGB(255, 160, 200)}), tc_ + .1, tc_ + 1.6, 18, true)
		local pil = cube("Pillar", LIME, Enum.Material.Neon)
		local core = cube("PillarCore", LIME, Enum.Material.Neon)
		upd[#upd + 1] = function(t)
			local u = (t - tc_) / .8
			if u < 0 or u > 1 then HIDE(pil); HIDE(core) else
				local wd = tw * .45 * (1 - .6 * u)
				local ph = Hc * 1.7
				pil.Size = Vector3.new(wd, ph, wd); pil.CFrame = CFrame.new(P + up * ph / 2); pil.Transparency = .88 + .12 * sm(u)
				core.Size = Vector3.new(wd * .38, ph * 1.05, wd * .38); core.CFrame = CFrame.new(P + up * ph * .53); core.Transparency = .72 + .28 * sm(u * 1.2)
			end
		end
		-- the giant flower: layered, curled, segmented petals rise as a cupped bud around the foe, then open; glow disc, pollen, moss carpet
		local RB = U * 2.0
		local cupR = math.max(RB * .2, tw * .65)
		local base = P + up * .25
		local tiers = {
			{n = 12, segs = 4, L = RB * 1.0, W = RB * .27, r0 = cupR * 1.25, a0 = 82, a1 = 30, cC = -.25, cO = -.15, off = 0, c0 = Color3.fromRGB(235, 70, 140), c1 = Color3.fromRGB(255, 205, 225), dir = 1},
			{n = 10, segs = 4, L = RB * .8, W = RB * .23, r0 = cupR * 1.05, a0 = 85, a1 = 56, cC = -.2, cO = -.3, off = .5, c0 = Color3.fromRGB(255, 120, 170), c1 = Color3.fromRGB(255, 236, 244), dir = -1.2},
			{n = 8, segs = 3, L = RB * .62, W = RB * .2, r0 = cupR * .9, a0 = 88, a1 = 74, cC = -.3, cO = -.4, off = .25, c0 = Color3.fromRGB(255, 160, 70), c1 = Color3.fromRGB(255, 240, 170), dir = .8},
		}
		local allParts = {}
		for ti, T in tiers do
			T.petals = {}
			for k = 1, T.n do
				local pet = {}
				local vary = rng:NextNumber(-.08, .08)
				for i = 1, T.segs do
					local p = ell("BloomPetal", T.c0:Lerp(T.c1, math.clamp((i - .5) / T.segs + vary, 0, 1)))
					pet[i] = p; allParts[#allParts + 1] = p
				end
				T.petals[k] = pet
			end
		end
		local core = ell("BloomCore", Color3.fromRGB(255, 205, 70)); core.Material = Enum.Material.Neon; allParts[#allParts + 1] = core
		local fil, bulbs = {}, {}
		for k = 1, 14 do
			fil[k] = cube("Filament", Color3.fromRGB(255, 240, 170)); allParts[#allParts + 1] = fil[k]
			bulbs[k] = ell("Anther", Color3.fromRGB(255, 190, 60)); bulbs[k].Material = Enum.Material.Neon; allParts[#allParts + 1] = bulbs[k]
		end
		local disc = cube("BloomGlow", Color3.fromRGB(255, 110, 180)); disc.Material = Enum.Material.Neon
		local dm = Instance.new("CylinderMesh"); dm.Parent = disc; allParts[#allParts + 1] = disc
		local pol = {}
		for i = 1, 40 do
			local p = ell("Pollen", (i % 3 == 0) and Color3.fromRGB(255, 250, 200) or GOLD); p.Material = Enum.Material.Neon
			pol[i] = {p = p, a = rng:NextNumber(0, 6.28), r = rng:NextNumber(.1, 1), vy = rng:NextNumber(2.5, 7), t0 = rng:NextNumber(0, .9), life = rng:NextNumber(1.2, 2.0), s = rng:NextNumber(.1, .26)}
		end
		local moss = {}
		for i = 1, 34 do
			local d = RB * rng:NextNumber(.22, .5)
			moss[i] = {p = ell("Moss", ({G1, G2, MOSS, G3})[i % 4 + 1]), a = rng:NextNumber(0, 6.28), r = RB * 1.75 * math.sqrt(rng:NextNumber(.08, 1)), d = d, ry = rng:NextNumber(0, 3), dl = rng:NextNumber(0, .6)}
		end
		local tc_ = StormPath.EV.hit - .75 -- the flower now blooms at the second impact
		local hiddenAll = false
		upd[#upd + 1] = function(t)
			local u = bo((t - tc_ - .05) / .75)
			local fade = 1 - sm((t - (tc_ + 2.25)) / .8)
			if t < tc_ + .05 or fade < .01 then
				if not hiddenAll then
					hiddenAll = true
					for _, p in allParts do HIDE(p) end
					for _, o in pol do HIDE(o.p) end
					for _, o in moss do HIDE(o.p) end
				end
				return
			end
			hiddenAll = false
			local grow = math.max(u, 0) * fade
			local uc = math.min(u, 1.1)
			local rot = (t - tc_) * .35
			for ti, T in tiers do
				for k, pet in T.petals do
					local a = (k + T.off) / T.n * 6.2832 + rot * T.dir
					local ph0 = math.rad(T.a0 + (T.a1 - T.a0) * uc) + math.sin(t * 2 + k) * .03
					local curv = T.cC + (T.cO - T.cC) * uc
					local radial = hz(a, 1)
					local pos = base + radial * T.r0 * (.7 + .3 * math.min(u, 1))
					local segL = T.L * grow / T.segs
					for i = 1, T.segs do
						local s = (i - .5) / T.segs
						local phi = ph0 - curv * s
						local d = radial * math.cos(phi) + up * math.sin(phi)
						local n = -radial * math.sin(phi) + up * math.cos(phi)
						local endp = pos + d * segL
						local wd = T.W * grow * math.sin(math.pi * (.12 + .8 * s)) ^ .8 + .03
						local seg = pet[i]
						seg.Size = Vector3.new(wd, T.W * .14, segL * 1.3 + .02)
						seg.CFrame = CFrame.lookAt((pos + endp) / 2, endp, n)
						SHOW(seg); pos = endp
					end
				end
			end
			core.Size = Vector3.one * (RB * .2 * grow + .03); core.CFrame = CFrame.new(base + up * RB * .14 * math.min(u, 1)); SHOW(core)
			for k = 1, 14 do
				local a = k / 14 * 6.2832 - rot * 2
				local h_ = RB * (.34 + .08 * math.sin(t * 5 + k)) * grow
				local foot = base + hz(a, RB * .06 * grow)
				local tip = base + hz(a, RB * .16 * grow) + up * h_
				local f = fil[k]
				f.Size = Vector3.new(.05 + .02 * grow, .05 + .02 * grow, math.max((tip - foot).Magnitude, .05)); f.CFrame = CFrame.lookAt((foot + tip) / 2, tip); SHOW(f)
				bulbs[k].Size = Vector3.one * (RB * .045 * grow + .02); bulbs[k].CFrame = CFrame.new(tip); SHOW(bulbs[k])
			end
			local dsz = RB * 1.7 * math.min(u, 1) * (1 - .15 * (1 - fade))
			disc.Size = Vector3.new(dsz, .05, dsz); disc.CFrame = CFrame.new(P + up * .12)
			disc.Transparency = .86 + .14 * sm((t - tc_ - .15) / 1.1) + .14 * (1 - fade); SHOW(disc)
			for _, o in pol do
				local age = t - tc_ - .15 - o.t0
				if age > 0 and age < o.life then
					local uu = age / o.life
					o.p.Size = Vector3.one * o.s * (1 - sm((uu - .5) / .5)) * math.min(1, age / .1)
					o.p.CFrame = CFrame.new(base + hz(o.a + age * 1.6, RB * (.15 + .5 * o.r * uu)) + up * (RB * .2 + o.vy * age)); SHOW(o.p)
				else HIDE(o.p) end
			end
			for _, o in moss do
				local mu = bo((t - tc_ - .1 - o.dl) / .5)
				local sz = o.d * math.max(mu, 0) * fade
				if sz < .03 then HIDE(o.p) else
					o.p.Size = Vector3.new(sz, .05, sz * .8)
					o.p.CFrame = CFrame.new(P + hz(o.a, o.r) + up * .1) * CFrame.Angles(0, o.ry, 0); SHOW(o.p)
				end
			end
		end
	end

	-- ===== SKY: the cyclone hurls the foe far up into the sky, it falls and crashes, lies there, slowly gets up; then the giant flower blooms and blasts it again =====
	do
		local EV = StormPath.EV
		local LA, LB = StormPath.LAND.a, StormPath.LAND.b
		local PINK, PINK2, CREAMW = Color3.fromRGB(255, 140, 190), Color3.fromRGB(255, 205, 225), Color3.fromRGB(255, 245, 210)
		local FADE = NumberSequence.new({NumberSequenceKeypoint.new(0, .15), NumberSequenceKeypoint.new(1, 1)})
		local LPpos = P + (dirF * LA + sideV * LB) * foeH
		local LP = floorH("LandPt", LPpos)
		local LBd = holderAt("LandBody", LPpos + up * th * .5)
		local c2 = foeCenter(EV.land2)
		local LP2 = floorH("Land2Pt", Vector3.new(c2.X, P.Y, c2.Z))
		local LB2 = holderAt("Land2Body", Vector3.new(c2.X, P.Y + th * .5, c2.Z))
		local FF = holderAt("FoeFly", foeCenter(EV.launch))
		local function fly(t) return (t >= EV.launch and t <= EV.land + .15) or (t >= EV.hit and t <= EV.land2 + .15) end

		-- ribbon streaks spiral around the flying foe, seeds and leaves stream off it
		local tails = {}
		for i = 1, 3 do
			local p = cube("FlyTail", LIME)
			local tr = trailOn(p, U * .22, .9, (i == 3) and GOLD or Color3.fromRGB(230, 255, 200), (i == 3) and Color3.fromRGB(255, 160, 80) or G1)
			tr.Texture = "rbxassetid://0"; tr.TextureMode = Enum.TextureMode.Stretch; tr.TextureLength = 1; tr.LightEmission = 1
			tails[i] = {p = p, tr = tr, i = i}
		end
		upd[#upd + 1] = function(t)
			local on = fly(t)
			local c = foeCenter(t)
			if on then FF.CFrame = CFrame.new(c) end
			for _, o in tails do
				local ang = t * (11 + o.i * 2) + o.i * 2.1
				o.p.CFrame = CFrame.new(c + hz(ang, foeH * (.55 + .12 * o.i)) + up * math.sin(t * 7 + o.i) * foeH * .3)
				o.tr.Enabled = on
			end
		end
		for _, w in {{EV.launch, EV.land}, {EV.hit, EV.land2}} do
			K:window(E(L.seeds[1], FF, U * .3, {Color = {{0, "eaffc0"}, {1, "5fe36a"}}, LightEmission = 1}), w[1], w[2], 45, true)
			K:window(E(L.flowers[1], FF, U * .7, {Color = Color3.fromRGB(120, 235, 90)}), w[1], w[2], 9, true)
		end
		K:window(E(L.flowers[1], FF, U * .8, {Color = PINK}), EV.hit, EV.land2, 14, true)
		K:window(E(L.seeds[1], FF, U * .6, {Color = {{0, "fff0b0"}, {1, "ff8fc0"}}, LightEmission = 1}), EV.hit, EV.land2, 90, true)

		-- ballistic shower of chunks / leaf shards / petals
		local function shower(t0, origin, n, cols, vh, vu, sMul, grav, flat)
			local pcs = {}
			for i = 1, n do
				pcs[i] = {p = flat and ell("Shard", cols[i % #cols + 1]) or cube("Chunk", cols[i % #cols + 1]), v = hz(rng:NextNumber(0, 6.28), rng:NextNumber(vh[1], vh[2])) + up * rng:NextNumber(vu[1], vu[2]),
					ax = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)).Unit, spin = rng:NextNumber(-14, 14), life = rng:NextNumber(1.1, 2.0), s = U * rng:NextNumber(.08, .2) * sMul}
			end
			upd[#upd + 1] = function(t)
				local age = t - t0
				for _, o in pcs do
					if age >= 0 and age < o.life then
						local u = age / o.life
						local pos = origin + o.v * age + Vector3.new(0, -grav * age * age * .5, 0)
						if pos.Y < floorY + .1 then pos = Vector3.new(pos.X, floorY + .1, pos.Z) end
						local s = o.s * (1 - sm((u - .6) / .4)) * math.min(1, age / .04)
						if flat then o.p.Size = Vector3.new(s * .7, s * .1, s) else o.p.Size = Vector3.new(s, s * .8, s * 1.1) end
						o.p.CFrame = CFrame.new(pos) * CFrame.fromAxisAngle(o.ax, o.spin * age)
						SHOW(o.p)
					else HIDE(o.p) end
				end
			end
		end

		-- LAUNCH: a neon updraft lance under the foe, rings climbing up the sky behind it
		do
			local lance = cube("Lance", LIME, Enum.Material.Neon)
			local lm = Instance.new("CylinderMesh"); lm.Parent = lance
			local lcore = cube("LanceCore", Color3.fromRGB(240, 255, 220), Enum.Material.Neon)
			local lm2 = Instance.new("CylinderMesh"); lm2.Parent = lcore
			upd[#upd + 1] = function(t)
				local u = (t - EV.launch) / 1.0
				if u < 0 or u > 1 then HIDE(lance); HIDE(lcore) else
					local c = foeCenter(t)
					local ph = math.max(c.Y - P.Y - foeH * .4, .2)
					local wd = tw * .95 * (1 - .75 * u)
					lance.Size = Vector3.new(wd, ph, wd); lance.CFrame = CFrame.new(P + up * ph / 2); lance.Transparency = .45 + .55 * sm(u)
					lcore.Size = Vector3.new(wd * .4, ph * 1.02, wd * .4); lcore.CFrame = CFrame.new(P + up * ph * .51); lcore.Transparency = .35 + .65 * sm(u * 1.15)
				end
			end
			for n = 1, 7 do
				local tt = EV.launch + .08 + n * .15
				local pos = foeCenter(tt) - up * foeH * .5
				flip("ground", pos, U * (2.2 + .35 * n), tt, {flat = true, color = (n % 2 == 0) and Color3.fromRGB(190, 255, 150) or Color3.fromRGB(160, 235, 130), tr = FADE})
				flip("roar", pos, U * 3.2, tt + .02, {z = -1, color = Color3.fromRGB(190, 255, 150), rot = n * 41})
			end
			K:burst(E(L.gcrack[9], FB, tw * .8, {Color = {{0, "e8ffb0"}, {1, "5fe36a"}}, Brightness = 2}), 36, EV.launch + .02)
			K:burst(E(L.slam[11], FB, tw * .2, {Color = {{0, "f0ffd0"}, {1, "6cf078"}}, Brightness = 1.5}), 70, EV.launch + .04)
			K:burst(E(L.flowers[1], FB, U * 2.4, {Color = Color3.fromRGB(150, 245, 100)}), 28, EV.launch + .05)
		end

		-- APEX: a bloom of light high in the sky, a leaf-and-petal shower drifts down from it
		do
			local AP = holderAt("ApexPt", foeCenter(EV.apex))
			flip("snap", AP, U * 4.2, EV.apex - .03, {z = 2, color = Color3.fromRGB(235, 255, 200), tr = FADE})
			flip("burst", AP, U * 3.6, EV.apex, {color = G3})
			flip("crack", AP, U * 2.6, EV.apex, {rot = 40})
			flip("ground", AP, U * 6.5, EV.apex + .02, {flat = true, color = Color3.fromRGB(190, 255, 150), tr = FADE})
			flip("ground", AP, U * 9.5, EV.apex + .14, {flat = true, color = Color3.fromRGB(255, 240, 170), tr = FADE})
			K:burst(E(L.slam[11], AP, tw * .16, {Color = {{0, "f0ffd0"}, {1, "6cf078"}}, Brightness = 1.5}), 60, EV.apex + .02)
			K:burst(E(L.gcrack[9], AP, tw * .7, {Color = {{0, "ffe27a"}, {1, "7bd77f"}}, Brightness = 2}), 30, EV.apex)
			K:burst(E(L.flowers[1], AP, U * 2.2, {Color = PINK}), 22, EV.apex + .03)
			K:burst(E(L.flowers[1], AP, U * 2.2, {Color = Color3.fromRGB(150, 245, 100)}), 22, EV.apex + .05)
			K:window(E(L.seeds[1], AP, U * .9, {Color = {{0, "fff0b0"}, {1, "7bd77f"}}, LightEmission = 1}), EV.apex, EV.apex + .9, 60, true)
			shower(EV.apex, foeCenter(EV.apex), 36, {G3, LIME, PINK2, GOLD}, {2, 9}, {0, 8}, 1.2, 9, true)
		end

		-- the foe's shadow races up the ground as it falls, so you can see where it will hit
		do
			local sh = cube("FoeShadow", Color3.new(0, 0, 0))
			local shm = Instance.new("CylinderMesh"); shm.Parent = sh
			upd[#upd + 1] = function(t)
				if t < EV.launch + .4 or t > EV.land + .12 then HIDE(sh) else
					local c = foeCenter(t)
					local fr = math.clamp((t - EV.apex) / (EV.land - EV.apex), 0, 1)
					local sz = tw * (.5 + 1.3 * fr ^ 1.5) * (1 - sm((t - EV.land) / .12))
					sh.Size = Vector3.new(math.max(sz, .05), .04, math.max(sz, .05)); sh.CFrame = CFrame.new(c.X, P.Y + .07, c.Z)
					sh.Transparency = .6 - .25 * fr
				end
			end
		end

		-- CRASH: the foe slams into the ground
		do
			local tl = EV.land
			flip("snap", LBd, U * 4.4, tl - .02, {z = 2, color = Color3.fromRGB(225, 255, 190), tr = FADE})
			flip("burst", LBd, U * 3.6, tl, {color = G3})
			flip("crack", LBd, U * 2.4, tl, {rot = 25})
			for n = 1, 4 do flip("crack", LP, U * (2.4 + .9 * n), tl + .01 * n, {flat = true, rot = n * 47, color = Color3.fromRGB(190, 255, 150)}) end
			for n = 1, 5 do flip("ground", LP, tw * (2.4 + n * 1.8), tl + n * .07, {flat = true, color = (n % 2 == 0) and Color3.fromRGB(190, 255, 150) or Color3.fromRGB(160, 235, 130), tr = NumberSequence.new({NumberSequenceKeypoint.new(0, .1 * n), NumberSequenceKeypoint.new(1, 1)})}) end
			K:burst(E(L.slam[9], LBd, U * .55, {Color = EARTH}), 30, tl)
			K:burst(E(L.slam[8], LP, U * .6, {Color = EARTH}), 16, tl)
			K:burst(E(L.slam[3], LBd, U * .5, {Color = {{0, "c8a878"}, {1, "5a4630"}}, Brightness = 1}), 10, tl)
			K:burst(E(L.slam[4], LP, tw * .3, {Color = LIME}), 3, tl)
			K:burst(E(L.slam[11], LBd, tw * .14, {Color = {{0, "f0ffd0"}, {1, "6cf078"}}, Brightness = 1.4}), 50, tl + .02)
			K:burst(E(L.gcrack[9], LBd, tw * .6, {Color = {{0, "ffe27a"}, {1, "7bd77f"}}, Brightness = 2}), 22, tl)
			K:burst(E(L.gcrack[1], LP, tw * .1, {Color = {{0, "dff7a0"}, {.25, "7bd77f"}, {.6, "3a281c"}, {1, "1c120a"}}}), 3, tl)
			K:burst(E(L.rocks[1], LP, tw * .6, {Color = EARTH}), 14, tl)
			for n = 1, 8 do
				local ph = floorH("CrashSpike" .. n, LPpos + hz(n * .785 + .3, tw * (.8 + .5 * (n % 2))))
				K:burst(E(L.spikes[6], ph, tw * .45, {Color = EARTH}), 7, tl + .03 + n * .02)
			end
			K:window(E(L.seeds[1], LBd, tw * .9, {Color = {{0, "ffe27a"}, {1, "7bd77f"}}, LightEmission = 1}), tl, tl + 1.1, 55, true)
			K:window(E(L.flowers[1], holderAt("CrashLeaves", LPpos + up * Hc * .7), U * 2.2, {Color = Color3.fromRGB(120, 235, 90)}), tl, tl + 1.2, 26, true)
			shower(tl, LPpos + up * th * .3, 28, {EARTH, BARK2, BARK, EARTH}, {3, 12}, {7, 18}, 1.1, 22, false)
			shower(tl + .02, LPpos + up * th * .3, 26, {G1, G2, G3, LIME}, {4, 14}, {8, 20}, 1.5, 16, true)
			-- lying there: dust curls up, little leaves settle
			for _, tt in {tl + .35, tl + .7} do K:burst(E(L.slam[9], LP, tw * .18, {Color = EARTH}), 6, tt) end
			-- getting up in two stages: dust puffs, a few sprouts
			for _, tt in {EV.up0 + .15, EV.up0 + .95} do
				K:burst(E(L.slam[9], LP, tw * .22, {Color = EARTH}), 10, tt)
				K:burst(E(L.seeds[1], LP, tw * 1.0, {Color = {{0, "ffe27a"}, {1, "7bd77f"}}, LightEmission = 1}), 14, tt)
				K:burst(E(L.flowers[1], LP, tw * 1.0, {Color = Color3.fromRGB(120, 235, 90)}), 6, tt)
			end
		end

		-- dizzy stars circle the foe's head while it lies, stands up dazed, and after the flower
		do
			local stars = {}
			for i = 1, 5 do stars[i] = {p = cube("DizzyStar", GOLD, Enum.Material.Neon), i = i} end
			upd[#upd + 1] = function(t)
				local a1 = sm((t - EV.land - .3) / .3) * (1 - sm((t - EV.hit + .4) / .2))
				local a2 = sm((t - EV.land2 - .2) / .3) * (1 - sm((t - EV.fin + .6) / .4))
				local am = math.max(a1, a2)
				if am < .02 then for _, o in stars do HIDE(o.p) end return end
				local f = StormPath.foe(t - StormPath.S0)
				local c = foeCenter(t) + up * foeH * (.18 + .5 * (1 - f.lying))
				for _, o in stars do
					local ang = t * 4.2 + o.i * 1.2566
					local pos = c + hz(ang, tw * .5) + up * math.sin(t * 6 + o.i) * .12 * foeH
					o.p.Size = Vector3.one * foeH * .13 * am
					o.p.CFrame = CFrame.new(pos) * CFrame.Angles(t * 5, t * 3 + o.i, 0)
					SHOW(o.p)
				end
			end
		end

		-- the flower is coming: the ground glows and cracks under the foe, energy drains into the earth, then the bloom
		do
			local tw0 = EV.hit - 1.1
			for n = 1, 3 do flip("ground", FP, tw * (2.0 + n * 1.2), tw0 + .1 + (n - 1) * .28, {flat = true, color = (n % 2 == 0) and PINK2 or Color3.fromRGB(190, 255, 150), tr = FADE}) end
			flip("crack", FP, U * 3.4, tw0 + .05, {flat = true, rot = 15, color = Color3.fromRGB(255, 190, 220)})
			flip("crack", FP, U * 2.6, tw0 + .35, {flat = true, rot = 75, color = Color3.fromRGB(190, 255, 150)})
			K:window(E(L.absorb[2], FP, U * .05, {Color = PINK}), tw0, EV.hit, 60, true)
			K:window(E(L.seeds[1], FP, U * .8, {Color = {{0, "fff0b0"}, {1, "ff9ac8"}}, LightEmission = 1}), tw0, EV.hit, 60, true)
			K:burst(E(L.spikes[6], FP, tw * .6, {Color = EARTH}), 10, tw0 + .05)
		end

		-- SECOND IMPACT: the flower blasts the foe
		do
			local th_ = EV.hit
			flip("snap", FB, U * 5, th_ - .03, {z = 2, color = Color3.fromRGB(255, 235, 245), tr = FADE})
			flip("burst", FB, U * 3.8, th_, {color = Color3.fromRGB(255, 150, 200)})
			flip("crack", FB, U * 2.8, th_, {rot = 30})
			flip("crack", FB, U * 2.0, th_ + .02, {rot = 120})
			for n = 1, 5 do flip("ground", FP, tw * (2.4 + n * 1.8), th_ + n * .07, {flat = true, color = (n % 2 == 0) and PINK2 or Color3.fromRGB(255, 240, 170), tr = NumberSequence.new({NumberSequenceKeypoint.new(0, .1 * n), NumberSequenceKeypoint.new(1, 1)})}) end
			K:burst(E(L.slam[4], FP, tw * .3, {Color = PINK}), 3, th_)
			K:burst(E(L.slam[9], FB, U * .55, {Color = EARTH}), 20, th_)
			K:burst(E(L.slam[11], FB, tw * .14, {Color = {{0, "fff0f6"}, {1, "ff7ab8"}}, Brightness = 1.5}), 70, th_ + .02)
			K:burst(E(L.flowers[1], FB, U * 2.2, {Color = PINK}), 30, th_ + .02)
			K:burst(E(L.flowers[1], FB, U * 2.2, {Color = GOLD}), 16, th_ + .04)
			K:burst(E(L.gcrack[9], FB, tw * .7, {Color = {{0, "fff0b0"}, {1, "ff8fc0"}}, Brightness = 2}), 28, th_)
			K:burst(E(L.spikes[6], FP, tw * 1.2, {Color = EARTH}), 24, th_)
			K:window(E(L.flowers[1], holderAt("PetalGeyser", P + up * Hc * .3), U * 2.4, {Color = PINK}), th_, th_ + 1.4, 40, true)
			K:window(E(L.seeds[1], FB, tw * .9, {Color = {{0, "fff0b0"}, {1, "ff8fc0"}}, LightEmission = 1}), th_, th_ + 1.4, 70, true)
			shower(th_, P + up * foeH * .5, 44, {PINK, PINK2, GOLD, CREAMW}, {3, 12}, {9, 22}, 1, 12, true)
			shower(th_ + .01, P + up * foeH * .3, 18, {EARTH, BARK2}, {3, 10}, {6, 14}, 1, 22, false)
			local pp = cube("BlastPillar", PINK, Enum.Material.Neon)
			local pm = Instance.new("CylinderMesh"); pm.Parent = pp
			local pc = cube("BlastCore", Color3.fromRGB(255, 245, 250), Enum.Material.Neon)
			local pm2 = Instance.new("CylinderMesh"); pm2.Parent = pc
			upd[#upd + 1] = function(t)
				local u = (t - th_) / .8
				if u < 0 or u > 1 then HIDE(pp); HIDE(pc) else
					local wd = tw * 1.0 * (1 - .65 * u)
					local ph = Hc * 1.3
					pp.Size = Vector3.new(wd, ph, wd); pp.CFrame = CFrame.new(P + up * ph / 2); pp.Transparency = .6 + .4 * sm(u)
					pc.Size = Vector3.new(wd * .4, ph * 1.02, wd * .4); pc.CFrame = CFrame.new(P + up * ph * .51); pc.Transparency = .45 + .55 * sm(u * 1.2)
				end
			end
			-- the second crash: softer, pink and gold
			local t2 = EV.land2
			flip("snap", LB2, U * 3.2, t2 - .02, {z = 2, color = Color3.fromRGB(255, 225, 240), tr = FADE})
			flip("burst", LB2, U * 2.6, t2, {color = PINK})
			for n = 1, 3 do flip("ground", LP2, tw * (2.2 + n * 1.5), t2 + n * .07, {flat = true, color = (n % 2 == 0) and PINK2 or Color3.fromRGB(190, 255, 150), tr = FADE}) end
			flip("crack", LP2, U * 2.8, t2, {flat = true, rot = 60, color = Color3.fromRGB(255, 190, 220)})
			K:burst(E(L.slam[9], LB2, U * .4, {Color = EARTH}), 12, t2)
			K:burst(E(L.flowers[1], LB2, U * 1.6, {Color = PINK}), 14, t2 + .02)
			K:burst(E(L.slam[11], LB2, tw * .1, {Color = {{0, "fff0f6"}, {1, "ff7ab8"}}, Brightness = 1.4}), 30, t2 + .02)
			shower(t2, LP2.Position + up * th * .3, 16, {PINK, PINK2, GOLD}, {2, 8}, {5, 12}, 1, 14, true)
		end

		-- STAMPEDE: he gallops through the funnel wall and rams the foe from below with his antlers, then wheels and gallops home; the VFX ride his body
		do
			local follow = holderAt("StagFollow", G0)
			local hoofH = holderAt("HoofFX", G0)
			local dust = E(L.slam[9], hoofH, U * .2, {Color = EARTH})
			local leaves = E(L.flowers[1], hoofH, U * .55, {Color = Color3.fromRGB(120, 235, 90)})
			local sparks = E(L.gcrack[9], hoofH, U * .16, {Color = {{0, "ffe27a"}, {1, "7bd77f"}}, Brightness = 2})
			local function inGait(t)
				for _, w in StormPath.GAIT do if t >= w[1] and t <= w[2] + .1 then return true end end
				return t >= EV.launch and t <= EV.launch + .5
			end
			for _, w in StormPath.GAIT do
				K:window(E(L.slam[9], follow, U * .1, {Color = EARTH}), w[1], w[2], 26, true)
				K:window(E(L.seeds[1], follow, U * .35, {Color = {{0, "eaffc0"}, {1, "5fe36a"}}, LightEmission = 1}), w[1], w[2], 50, true)
				K:window(E(L.flowers[1], follow, U * .5, {Color = Color3.fromRGB(120, 235, 90)}), w[1], w[2], 8, true)
			end
			-- divots: little chunks of turf thrown up by every hoof beat
			local pool = {}
			for i = 1, 30 do pool[i] = {p = cube("Divot", (i % 3 == 0) and BARK2 or EARTH), t0 = -9, o = G0, v = Vector3.zero, ax = Vector3.yAxis, sp = 0, s = .2, life = 1} end
			local pi_ = 0
			local function divot(tt, pos, n)
				for _ = 1, n do
					pi_ = pi_ % #pool + 1
					local o = pool[pi_]
					o.t0 = tt; o.o = pos
					o.v = hz(rng:NextNumber(0, 6.28), rng:NextNumber(1.5, 5)) + up * rng:NextNumber(4, 9)
					o.ax = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)).Unit
					o.sp = rng:NextNumber(-12, 12); o.s = U * rng:NextNumber(.05, .11); o.life = rng:NextNumber(.7, 1.2)
				end
			end
			local ant = cube("AntlerTrailHead", LIME)
			local trA = trailOn(ant, U * .22, .5, Color3.fromRGB(235, 255, 200), G1)
			trA.Texture = "rbxassetid://0"; trA.TextureMode = Enum.TextureMode.Stretch; trA.TextureLength = 1; trA.LightEmission = 1
			-- a glowing ribbon laid flat on the floor along every hoof path, so the lap around the funnel reads even through the leaves
			local gt = cube("GroundTrailHead", LIME)
			local trG = trailOn(gt, U * .34, 1.5, Color3.fromRGB(200, 255, 150), G1)
			trG.Texture = "rbxassetid://0"; trG.TextureMode = Enum.TextureMode.Stretch; trG.TextureLength = 1; trG.LightEmission = 1; trG.FaceCamera = false
			local bod = cube("StagTrailHead", LIME)
			local trB = trailOn(bod, U * .3, .8, G3, G1)
			trB.Texture = "rbxassetid://0"; trB.TextureMode = Enum.TextureMode.Stretch; trB.TextureLength = 1; trB.LightEmission = 1
			upd[#upd + 1] = function(t)
				local sp = stagGround()
				follow.CFrame = CFrame.new(sp + up * .2)
				ant.CFrame = CFrame.new(antlerPos()); bod.CFrame = CFrame.new(sp + up * H * .35); gt.CFrame = CFrame.new(sp + up * .18)
				local on = inGait(t)
				trA.Enabled = on; trB.Enabled = on; trG.Enabled = on
				for _, o in pool do
					local age = t - o.t0
					if age >= 0 and age < o.life then
						local pos = o.o + o.v * age + Vector3.new(0, -22 * age * age * .5, 0)
						if pos.Y < floorY + .1 then pos = Vector3.new(pos.X, floorY + .1, pos.Z) end
						local s = o.s * (1 - sm((age / o.life - .6) / .4))
						o.p.Size = Vector3.new(s, s * .8, s * 1.1)
						o.p.CFrame = CFrame.new(pos) * CFrame.fromAxisAngle(o.ax, o.sp * age); SHOW(o.p)
					else HIDE(o.p) end
				end
			end
			-- every front-hoof beat: dust, leaves, sparks, divots and a flat crack at the real hoof position
			for _, ev in StormPath.FOOT do
				K:at(ev.t, function()
					local hp = hoofPos("LegF" .. ev.leg)
					hoofH.CFrame = CFrame.new(hp)
					dust:Emit(7); leaves:Emit(3); sparks:Emit(2)
					divot(ev.t, hp, 3)
				end)
				flip("crack", hoofH, U * .9, ev.t + .01, {flat = true, rot = rng:NextNumber(0, 360), color = Color3.fromRGB(190, 255, 150)})
			end
			-- THE RAM: antlers meet the foe at its real position at the launch
			local tr_ = EV.launch
			local RamPt = holderAt("RamPt", foeCenter(tr_) - dirF * foeH * .4)
			flip("snap", RamPt, U * 1.5, tr_ - .02, {z = 3, color = Color3.fromRGB(255, 240, 190), tr = NumberSequence.new({NumberSequenceKeypoint.new(0, .45), NumberSequenceKeypoint.new(1, 1)})})
			flip("burst", RamPt, U * 2.8, tr_, {color = GOLD})
			flip("crack", RamPt, U * 2.2, tr_, {rot = 70})
			flip("crack", RamPt, U * 1.6, tr_ + .02, {rot = 160})
			K:burst(E(L.slam[11], RamPt, tw * .12, {Color = {{0, "fff4c0"}, {1, "ffc040"}}, Brightness = 1.1}), 22, tr_ + .01)
			K:burst(E(L.gcrack[9], RamPt, tw * .45, {Color = {{0, "ffe27a"}, {1, "7bd77f"}}, Brightness = 1.6}), 18, tr_)
			K:burst(E(L.flowers[1], RamPt, U * 1.6, {Color = Color3.fromRGB(150, 245, 100)}), 18, tr_ + .02)
			shower(tr_ + .01, RamPt.Position, 22, {G3, LIME, GOLD, G2}, {3, 11}, {3, 12}, 1.2, 18, true)
			-- the skid: he plants his hooves, a furrow and rings at his real position
			local skid = holderAt("SkidPt", G0)
			K:at(tr_ + .04, function() skid.CFrame = CFrame.new(stagGround() + up * .12); divot(tr_ + .06, stagGround(), 8) end)
			for n = 1, 3 do flip("ground", skid, tw * (1.6 + n * .9), tr_ + .06 + n * .06, {flat = true, color = (n % 2 == 0) and Color3.fromRGB(190, 255, 150) or Color3.fromRGB(160, 235, 130), tr = FADE}) end
			flip("crack", skid, U * 2.0, tr_ + .06, {flat = true, rot = 20, color = Color3.fromRGB(190, 255, 150)})
			K:window(E(L.slam[9], follow, U * .18, {Color = EARTH}), tr_, tr_ + .45, 40, true)
			-- calling the flower: three hoof stomps at home send cracks racing to the foe's spot, then the slam
			for i, tt in {6.3, 6.55, 6.8} do
				local hh = floorH("CallStomp" .. i, G0 + dirF * H * .4)
				flip("ground", hh, tw * (2 + i * .5), tt, {flat = true, color = Color3.fromRGB(190, 255, 150), tr = FADE})
				K:burst(E(L.slam[9], hh, U * .2, {Color = EARTH}), 10, tt)
				K:burst(E(L.spikes[6], hh, U * .3, {Color = EARTH}), 5, tt)
				for n = 1, 4 do
					local ch = floorH("CallCrack" .. i .. n, G0:Lerp(P, n / 5))
					flip("crack", ch, U * 1.5, tt + n * .05, {flat = true, rot = rng:NextNumber(0, 360), color = Color3.fromRGB(255, 190, 220)})
				end
			end
			local sh_ = floorH("FlowerSlam", G0 + dirF * H * .4)
			flip("ground", sh_, tw * 3.4, EV.hit, {flat = true, color = PINK2, tr = FADE})
			flip("crack", sh_, U * 2.4, EV.hit, {flat = true, rot = 40, color = Color3.fromRGB(255, 190, 220)})
			K:burst(E(L.slam[9], sh_, U * .35, {Color = EARTH}), 14, EV.hit)
			K:burst(E(L.flowers[1], sh_, U * 1.2, {Color = PINK}), 10, EV.hit + .02)
		end
	end

	-- ===== light: swells with the cyclone, flashes on every slam, blasts on the finisher =====
	do
		local lightHold = holderAt("StormLight", C)
		local pl = Instance.new("PointLight"); pl.Color = NEON; pl.Range = 0; pl.Brightness = 0; pl.Shadows = false; pl.Parent = lightHold
		upd[#upd + 1] = function(t)
			local br = 1.4 * sm((t - .2) / 1.2) * (1 - sm((t - tF) / .5))
			for i, s in slams do br += Kit.after(t, s, .5, .15) end
			br += Kit.after(t, tF, .5, .25) + Kit.after(t, StormPath.EV.land, 1.1, .25) + Kit.after(t, StormPath.EV.hit, 2.0, .35) + Kit.after(t, StormPath.EV.land2, .6, .2) + .7 * sm((t - StormPath.EV.hit + 1.0) / .8) * (1 - sm((t - StormPath.EV.hit) / .1))
			br = math.min(br, 2.8)
			pl.Brightness = br; pl.Range = 10 + 14 * (br / 2.8)
			pl.Color = (t > StormPath.EV.hit - 1.0) and Color3.fromRGB(255, 170, 215) or NEON
			lightHold.CFrame = CFrame.new(t < .85 and C or ((t >= tF and t <= StormPath.EV.fin) and foeCenter(t) or (P + up * Hc * .35)))
		end
	end

	-- ===== GARDEN: flowers, trees, pines, bushes, mushrooms, grass grow wherever the storm touched =====
	do
		local CREAM, CAPS, GOLDP = Color3.fromRGB(240, 228, 200), {Color3.fromRGB(214, 70, 70), Color3.fromRGB(232, 150, 70), Color3.fromRGB(190, 120, 220)}, Color3.fromRGB(255, 205, 70)
		local list = {}
		local tEndS = StormPath.EV.fin - .3
		local PLACED = {}
		local function spawn(kind, base, ts, sc)
		if kind ~= 3 then return end
			if true and (kind == 2 or kind == 6) then kind = 1 end
		if kind == 2 or kind == 6 then
			for _ = 1, 14 do
				local ok = true
				for _, q in PLACED do if (q - base).Magnitude < tw * 1.1 then ok = false; break end end
				if ok then break end
				base = base + Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)) * tw * .7
			end
			PLACED[#PLACED + 1] = base
		end
		local S = {kind = kind, ts = ts, sc = sc, base = base, ph = rng:NextNumber(0, 6.28), p = {}}
			local pc = PET[rng:NextInteger(1, #PET)]
			if kind == 1 or kind == 7 then
				S.p.stem = cube("GStem", MOSS); S.p.core = cube("GCore", GOLDP)
				for k = 1, (kind == 7) and 6 or 5 do S.p["pet" .. k] = cube("GPetal", pc) end
			elseif kind == 2 then
				S.p.trunk = cube("GTrunk", BARK2); S.p.c1 = cube("GCrown", Color3.fromRGB(255, 140, 185)); S.p.c2 = cube("GCrown", Color3.fromRGB(255, 176, 208)); S.p.c3 = cube("GCrown", Color3.fromRGB(255, 214, 230))
			elseif kind == 3 then
				for k = 1, 4 do S.p["b" .. k] = cube("GBlade", (k % 2 == 0) and G2 or MOSS) end
			elseif kind == 4 then
				S.p.c1 = ell("GBush", MOSS); S.p.c2 = ell("GBush", G2); S.p.c3 = ell("GBush", G1)
			elseif kind == 5 then
				S.p.stem = cube("GMStem", CREAM); S.p.cap = ell("GCap", CAPS[rng:NextInteger(1, #CAPS)])
			else
				S.p.trunk = cube("GTrunk", BARK2)
				S.p.t1 = cube("GPine", G1); S.p.t2 = cube("GPine", MOSS); S.p.t3 = cube("GPine", G2)
			end
			list[#list + 1] = S
		end
		local function ringPos(c, rmin, rmax)
			local a_ = rng:NextNumber(0, 6.283)
			local r_ = U * rng:NextNumber(rmin, rmax)
			return Vector3.new(c.X + math.cos(a_) * r_, P.Y, c.Z + math.sin(a_) * r_)
		end
		local KINDS = {1, 3, 2, 1, 4, 5, 7, 3, 6, 1, 4, 3}
		local kc = 0
		for i, s in slams do
			for j = 1, 2 do kc += 1; local kind = KINDS[(kc - 1) % #KINDS + 1]; spawn(kind, ringPos(P, 1.1, 2.4), s + .06 + j * .05, rng:NextNumber(.8, 1.2) * ((kind == 2 or kind == 6) and 1.4 or 1)) end
		end
		for j = 1, 8 do kc += 1; local kind = KINDS[(kc - 1) % #KINDS + 1]; spawn(kind, ringPos(P, .9, 3.0), tF + .08 + j * .03, rng:NextNumber(.8, 1.3) * ((kind == 2 or kind == 6) and 1.5 or 1)) end
		for j = 1, 20 do kc += 1; local kind = KINDS[(kc - 1) % #KINDS + 1]; spawn(kind, ringPos(P, .8, 3.3), StormPath.EV.hit + .1 + j * .03, rng:NextNumber(.8, 1.3) * ((kind == 2 or kind == 6) and 1.5 or 1)) end
		for n = 1, 6 do
			local u = (n - .5) / 6
			local base = G0:Lerp(P, .15 + .7 * u) + sideV * rng:NextNumber(-1, 1) * width * .9
			spawn((n % 3 == 0) and 1 or 3, Vector3.new(base.X, floorY, base.Z), .6 + u * .55, rng:NextNumber(.6, .9))
		end
		for n = 1, 6 do
			local a_ = n / 6 * 6.283 + .4
			local r_ = width * rng:NextNumber(.9, 1.6)
			spawn((n % 2 == 0) and 1 or 3, Vector3.new(G0.X + math.cos(a_) * r_, floorY, G0.Z + math.sin(a_) * r_), .2 + n * .09, rng:NextNumber(.6, .9))
		end
		local function drawS(S, t)
			local age = t - S.ts
			if age < 0 then return end
			local u = bo(age / .45)
			local fade = 1 - sm((t - tEndS) / .8)
			if fade <= .01 then
				if not S.gone then S.gone = true; for _, p in S.p do HIDE(p) end end
				return
			end
			if S.static and fade >= .99 then return end
			S.static = (u >= .999 and fade >= .99)
			local s_ = U * .38 * S.sc * fade
			local b_ = S.base
			local k = S.kind
			local sway = math.sin(t * 2.6 + S.ph) * .08
			if k == 1 or k == 7 then
				local hgt = math.max(s_ * ((k == 7) and 2.1 or 1.15) * u, .05)
				S.p.stem.Size = Vector3.new(s_ * .09, hgt, s_ * .09); S.p.stem.CFrame = CFrame.new(b_ + up * hgt / 2)
				local tp = b_ + up * hgt
				local n = (k == 7) and 6 or 5
				for q = 1, n do
					local ang = q * (6.283 / n) + S.ph
					local dir = Vector3.new(math.cos(ang), 0, math.sin(ang))
					local pp = S.p["pet" .. q]
					pp.Size = Vector3.new(s_ * .3 * u + .02, s_ * .05, s_ * .24 * u + .02)
					pp.CFrame = CFrame.lookAt(tp + dir * s_ * .18 * u + up * s_ * .04, tp + dir * s_ * .5 + up * (s_ * .2 + sway * s_))
				end
				S.p.core.Size = Vector3.one * (s_ * ((k == 7) and .2 or .13) * u + .02); S.p.core.CFrame = CFrame.new(tp + up * s_ * .07)
			elseif k == 2 then
				local hgt = math.max(s_ * 1.7 * u, .05)
				S.p.trunk.Size = Vector3.new(s_ * .16, hgt, s_ * .16); S.p.trunk.CFrame = CFrame.new(b_ + up * hgt / 2)
				S.p.c1.Size = Vector3.one * (s_ * 1.0 * u + .02); S.p.c1.CFrame = CFrame.new(b_ + up * (hgt + s_ * .12))
				S.p.c2.Size = Vector3.one * (s_ * .74 * u + .02); S.p.c2.CFrame = CFrame.new(b_ + up * (hgt + s_ * .6) + Vector3.new(s_ * .14, 0, 0))
				S.p.c3.Size = Vector3.one * (s_ * .5 * u + .02); S.p.c3.CFrame = CFrame.new(b_ + up * (hgt + s_ * 1.0) - Vector3.new(s_ * .1, 0, s_ * .08))
			elseif k == 3 then
				for q = 1, 4 do
					local ang = q * 1.571 + S.ph
					local lean = Vector3.new(math.cos(ang), 0, math.sin(ang)) * (.35 + sway)
					local ax = (up + lean).Unit
					local len = math.max(s_ * .75 * u, .05)
					S.p["b" .. q].Size = Vector3.new(s_ * .06, s_ * .06, len)
					S.p["b" .. q].CFrame = CFrame.lookAt(b_ + ax * len / 2, b_ + ax * len)
				end
			elseif k == 4 then
				S.p.c1.Size = Vector3.new(s_ * 1.0 * u + .02, s_ * .6 * u + .02, s_ * .9 * u + .02); S.p.c1.CFrame = CFrame.new(b_ + up * s_ * .28 * u)
				S.p.c2.Size = Vector3.new(s_ * .7 * u + .02, s_ * .5 * u + .02, s_ * .7 * u + .02); S.p.c2.CFrame = CFrame.new(b_ + up * s_ * .5 * u + Vector3.new(s_ * .25, 0, 0))
				S.p.c3.Size = Vector3.new(s_ * .55 * u + .02, s_ * .42 * u + .02, s_ * .55 * u + .02); S.p.c3.CFrame = CFrame.new(b_ + up * s_ * .55 * u - Vector3.new(s_ * .2, 0, s_ * .15))
			elseif k == 5 then
				local hgt = math.max(s_ * .5 * u, .04)
				S.p.stem.Size = Vector3.new(s_ * .16, hgt, s_ * .16); S.p.stem.CFrame = CFrame.new(b_ + up * hgt / 2)
				S.p.cap.Size = Vector3.new(s_ * .62 * u + .02, s_ * .3 * u + .02, s_ * .62 * u + .02); S.p.cap.CFrame = CFrame.new(b_ + up * (hgt + s_ * .06))
			else
				local hgt = math.max(s_ * .5 * u, .05)
				S.p.trunk.Size = Vector3.new(s_ * .14, hgt, s_ * .14); S.p.trunk.CFrame = CFrame.new(b_ + up * hgt / 2)
				S.p.t1.Size = Vector3.new(s_ * .9 * u + .02, s_ * .4 * u + .02, s_ * .9 * u + .02); S.p.t1.CFrame = CFrame.new(b_ + up * (hgt + s_ * .12 * u))
				S.p.t2.Size = Vector3.new(s_ * .66 * u + .02, s_ * .4 * u + .02, s_ * .66 * u + .02); S.p.t2.CFrame = CFrame.new(b_ + up * (hgt + s_ * .5 * u))
				S.p.t3.Size = Vector3.new(s_ * .4 * u + .02, s_ * .4 * u + .02, s_ * .4 * u + .02); S.p.t3.CFrame = CFrame.new(b_ + up * (hgt + s_ * .86 * u))
			end
			for _, p in S.p do SHOW(p) end
		end
		upd[#upd + 1] = function(t) for _, S in list do drawS(S, t) end end
	end

	-- ===== camera: a rumble while the cyclone rages, a nudge on every slam, a punch on the finisher =====
	if not ctx.manual then
		local RS = game:GetService("RunService")
		local bind = "StormShake" .. tostring(math.random(1, 1e6))
		RS:BindToRenderStep(bind, Enum.RenderPriority.Camera.Value + 2, function()
			local cam = workspace.CurrentCamera
			if not cam or ctx.noShake then return end
			local a = .25 * sm((clock - .9) / .9) * (1 - sm((clock - tF) / .3))
			for i, s in slams do local u = (clock - s) / .22; if u > 0 and u < 1 then a += .5 * (1 - u) ^ 2 end end
			local u = (clock - tF) / .7; if u > 0 and u < 1 then a += 2.2 * (1 - u) ^ 2 end
			local ev_ = StormPath.EV
			local uL = (clock - ev_.land) / .55; if uL > 0 and uL < 1 then a += 1.6 * (1 - uL) ^ 2 end
			a += .3 * sm((clock - (ev_.hit - 1.0)) / .6) * (1 - sm((clock - ev_.hit) / .05))
			local uH = (clock - ev_.hit) / .9; if uH > 0 and uH < 1 then a += 2.6 * (1 - uH) ^ 2 end
			local uL2 = (clock - ev_.land2) / .4; if uL2 > 0 and uL2 < 1 then a += .8 * (1 - uL2) ^ 2 end
			if a > .002 then local n = os.clock() * 40; cam.CFrame = cam.CFrame * CFrame.Angles(math.noise(n, 1.3) * a * .014, math.noise(2.7, n) * a * .014, math.noise(n, n + 9) * a * .008) end
		end)
		local fov0 = workspace.CurrentCamera and workspace.CurrentCamera.FieldOfView or 70
		local bindF = bind .. "F"
		RS:BindToRenderStep(bindF, Enum.RenderPriority.Camera.Value + 3, function()
			local cam = workspace.CurrentCamera
			if not cam or ctx.noShake then return end
			local u = (clock - tF) / .6
			local widen = 5 * sm((clock - 1.0) / .8) * (1 - sm((clock - tF - .3) / .6))
			local ev_ = StormPath.EV
			local uL = (clock - ev_.land) / .5
			local uH = (clock - ev_.hit) / .6
			cam.FieldOfView = fov0 + widen - ((u > 0 and u < 1) and 9 * (1 - u) ^ 2 or 0) - ((uL > 0 and uL < 1) and 5 * (1 - uL) ^ 2 or 0) - ((uH > 0 and uH < 1) and 10 * (1 - uH) ^ 2 or 0)
		end)
		K.folder.Destroying:Connect(function() pcall(function() RS:UnbindFromRenderStep(bind); RS:UnbindFromRenderStep(bindF); local c = workspace.CurrentCamera; if c then c.FieldOfView = fov0 end end) end)
	end

	-- ===== SOUND: one cue per visible event (approved "one flowing sound" method; charge/funnel/finisher reuse the Leafage takes, the stampede beats are new) =====
	do
		local okS, V = pcall(function() return not ctx.manual and not ctx.mute and require(game:GetService("ReplicatedStorage"):WaitForChild("Presentation"):WaitForChild("SFX"):WaitForChild("VoxelMoveSFX", 2)) or nil end)
		V = (okS and V and V.VerdantStorm) and V or nil
		local function sfx(t, name, pos) K:at(t - .07, function() if V then V.play(name, pos) end end) end
		if V then task.defer(function() pcall(V.preload, V.VerdantStorm) end) end
		local EVs = StormPath.EV
		local HIT = {"LfHitA", "LfHitB", "LfHitC"}
		local IMP = {"LfImpA", "LfImpB", "LfImpC"}
		local HOOF = {"VsHoofA", "VsHoofB", "VsHoofC"}
		local MID = G0:Lerp(P, .5)
		-- DESIGN: a story, not a pile. One continuous bed, then ONE hero sound per story beat plus at most one small accent.
		local SMACK = {'VsSmackA', 'VsSmackB', 'VsSmackC'}
		-- 1 CHARGE: mandala blooms, ground pulses, two vines
		sfx(.04, 'VsMandala', G0); sfx(.1, 'LfGather', G0); sfx(.3, 'LfPulse', G0); sfx(.8, 'LfPulse', G0)
		sfx(.16, 'VsTendril', G0); sfx(.34, 'VsTendril', G0)
		-- 2 TREES RIP OUT, the funnel spins up
		for i, o in trees do sfx(o.ts, (i % 2 == 1) and 'VsTreeUpA' or 'VsTreeUpB', P + hz(o.a, o.rr)) end
		sfx(.9, 'VsFunnel', P); sfx(1.25, 'VsTreeOrbit', P); sfx(2.0, 'VsFunnel', P)
		-- 3 the stag rears and slams the ground
		sfx(1.1, 'VsRear', G0); sfx(1.55, 'VsStomp', G0)
		-- 4 trees smack the foe one by one
		for i, o in trees do
			sfx(o.th, SMACK[(i - 1) % 3 + 1], P)
			if i % 2 == 1 then sfx(o.th, IMP[(i - 1) % 3 + 1], P) end
		end
		-- 5 the gallop: wind sweep per run, a hoof on each real foot strike
		sfx(StormPath.GAIT[1][1] + .02, 'VsLap', MID); sfx(StormPath.GAIT[2][1] + .02, 'VsLap', MID)
		for k, ev in StormPath.FOOT do sfx(ev.t, HOOF[(k - 1) % 3 + 1], (ev.t < tF + .3) and MID or G0) end
		-- 6 THE RAM: antlers glint, then thock + shockwave + pillar, foe flung up, stag skids
		sfx(tF - .5, 'VsGlint', MID)
		sfx(tF, 'VsRam', P); sfx(tF, 'LfImpBig', P); sfx(tF + .02, 'VsShockRing', P); sfx(tF + .05, 'LfPillar', P)
		sfx(tF + .1, 'VsFlyUp', P); sfx(tF + .04, 'VsSkid', MID)
		-- 7 flight: ribbons, updraft, bloom at the top, the fall
		sfx(EVs.launch + .3, 'VsFlyTrail', foeCenter(EVs.launch + .3)); sfx(EVs.launch + .6, 'VsUpdraft', foeCenter(EVs.launch + .6))
		sfx(EVs.apex - .05, 'VsApexBloom', foeCenter(EVs.apex)); sfx(EVs.apex + .2, 'VsFall', foeCenter(EVs.apex + .2))
		-- 8 crash, get up, three call stomps
		sfx(EVs.land, 'VsCrash', P); sfx(EVs.land + .02, 'LfBoom', P); sfx(EVs.land + .15, 'VsDebris', P)
		sfx(EVs.up0, 'VsGetUp', P)
		for _, tt in {6.3, 6.55, 6.8} do sfx(tt, 'VsStomp', G0) end
		-- 9 the giant flower: bud, bloom, slam, pollen
		sfx(EVs.hit - .75, 'VsBud', P); sfx(EVs.hit - .4, 'VsBloomOpen', P)
		sfx(EVs.hit, 'VsBloomSlam', P); sfx(EVs.hit, 'LfHitBig', P); sfx(EVs.hit + .06, 'LfPetals', P); sfx(EVs.hit + .3, 'VsPollen', P)
		-- 10 second flight, crash, rain, fade
		sfx(EVs.apex2 - .05, 'VsApexBloom', foeCenter(EVs.apex2))
		sfx(EVs.land2, 'VsCrash', P); sfx(EVs.land2 + .02, 'LfBoom', P)
		sfx(EVs.hit + .6, 'LfRain', P); sfx(EVs.fin - .3, 'LfFade', P)
	end

	K:every(function(t)
		clock = t
		for _, fn in upd do fn(t) end
	end)
	return K:run()
end
return M
