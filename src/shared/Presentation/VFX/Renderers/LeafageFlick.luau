--!nonstrict
-- LEAFAGE v3 (leaf tier 1, ~2.3 s). Every stage layered:
-- CHARGE: leaf mandala unfolds on the ground, ground pulses, energy streams and seeds gather, light swells.
-- SPIN: seven real leaves spiral out of the stag, wheel into a tilted spinning crown (speeding up) with ribbon trails; a counter-rotating ring of small leaves and a leaf storm swirl around it.
-- ATTACK: leaves peel off one at a time, very fast, each with a launch whoosh, a sparkle trail and a rolling dive.
-- IMPACT: every hit stacks crack + leaf burst + snap + sparks + flare + petals + flying leaf bits + camera nudge; the last leaf lands as a finisher (shockwave, ground spikes, light pillar, leaf rain, sprout).
local Kit = require(script.Parent:WaitForChild("MoveKit"))
local L = require(script.Parent:WaitForChild("RootDrain"):WaitForChild("RootLayers"))
for _, g in L do Kit.expand(g) end
for _, r in L.gcrack do if r.n:find("Spec") then r.p.Lifetime = {.6, 1.2} elseif r.n:find("Smoke") then r.p.Lifetime = {.9, 1.5} elseif r.n:find("Shad") then r.p.Lifetime = {1.8, 2.2} end end
for _, r in L.seeds do r.p.Lifetime = {.6, 1.2} end
local M = {}
M.T = {wind = 1.25, crack = 1.67, hold = 1.95, ret = 2.27, life = 4.3}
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
local WHITEHOT = Color3.fromRGB(235, 255, 200)
local function HIDE(p) if p.Transparency ~= 1 then p.Transparency = 1 end end
local function SHOW(p) if p.Transparency ~= 0 then p.Transparency = 0 end end
local function sm(u) u = math.clamp(u, 0, 1); return u * u * (3 - 2 * u) end
local function bo(u) u = math.clamp(u, 0, 1); local c = 1.70158; return 1 + (c + 1) * (u - 1) ^ 3 + c * (u - 1) ^ 2 end
local NL, NS, NG1, NG2 = 7, 8, 14, 8
local PROF = {{.02, .12}, {.14, .30}, {.28, .43}, {.43, .49}, {.58, .43}, {.72, .31}, {.84, .19}, {.94, .08}}
local PROF2 = {{.05, .16}, {.25, .42}, {.5, .48}, {.75, .3}, {.93, .1}}
local TL0, TLG = 1.25, .09 -- first launch, gap between launches

function M.play(parent, ctx)
	local K, keep = Kit.new(parent, ctx, {name = "Leafage", life = T.life})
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
	local rng = Random.new(21)
	local clock = 0
	local LS = math.clamp(H * .62, 1.1, 3.8) -- leaf length
	local C = center + up * (bsz.Y * .5 + H * .3) -- centre of the leaf crown, above the head
	local R = math.clamp(H * .62, 1, 3.4)
	local AX = (dirF * .8 + up * .6)
	local AX2 = (dirF * .8 - up * .6)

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
	local function flip(key, pos, size, t0, opts)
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

	-- ===== real leaf: stepped pointed blade, pale midrib, stem, droop =====
	local function makeLeaf(tone, prof, sl)
		local Lf = {slices = {}, sl = sl}
		for _, pr in prof do
			Lf.slices[#Lf.slices + 1] = {p = cube("Leaf", tone:Lerp(G3, pr[1] * .5)), z = pr[1], w = pr[2] * 1.1}
		end
		Lf.rib = cube("LeafRib", RIB)
		Lf.stem = cube("LeafStem", STEM)
		Lf.at0 = Instance.new("Attachment"); Lf.at0.Parent = Lf.rib
		Lf.at1 = Instance.new("Attachment"); Lf.at1.Parent = Lf.rib
		Lf.at0.Position = Vector3.new(-LS * .1, 0, 0); Lf.at1.Position = Vector3.new(LS * .1, 0, 0)
		Lf.trail = Instance.new("Trail")
		Lf.trail.Attachment0 = Lf.at0; Lf.trail.Attachment1 = Lf.at1
		Lf.trail.Lifetime = .26; Lf.trail.LightEmission = .6; Lf.trail.FaceCamera = true; Lf.trail.Enabled = false
		Lf.trail.Color = ColorSequence.new(G3, G1)
		Lf.trail.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, .3), NumberSequenceKeypoint.new(1, 1)})
		Lf.trail.Parent = Lf.rib
		return Lf
	end
	local function setLeaf(Lf, cf, s)
		local len = LS * s
		for _, d in Lf.slices do
			d.p.Size = Vector3.new(d.w * len, len * .035, len * Lf.sl)
			d.p.CFrame = cf * CFrame.new(0, -.16 * len * (d.z - .3) ^ 2, (.5 - d.z) * len)
			SHOW(d.p)
		end
		Lf.rib.Size = Vector3.new(len * .05, len * .055, len * .9); Lf.rib.CFrame = cf * CFrame.new(0, len * .02, 0); SHOW(Lf.rib)
		Lf.stem.Size = Vector3.new(len * .045, len * .045, len * .22); Lf.stem.CFrame = cf * CFrame.new(0, 0, len * .6); SHOW(Lf.stem)
	end
	local function hideLeaf(Lf)
		for _, d in Lf.slices do HIDE(d.p) end
		HIDE(Lf.rib); HIDE(Lf.stem); Lf.trail.Enabled = false
	end

	local function phase(t) return 3 * t + 16 * math.max(0, t - .5) ^ 2 end
	local function ringAt(i, ph)
		local a = (i - 1) / NL * math.pi * 2 + ph
		local pos = C + sideV * math.cos(a) * R + AX * math.sin(a) * R + up * (math.sin(a * 2) * .05 * H)
		local tan = -sideV * math.sin(a) + AX * math.cos(a)
		return pos, CFrame.lookAt(pos, pos + tan) * CFrame.Angles(.3, 0, 0)
	end

	local upd = {}
	-- ===== the seven main leaves =====
	local leaves = {}
	for i = 1, NL do
		local o = {i = i, ts = .1 + (i - 1) * .08, side = ((i - 1) / (NL - 1) - .5) * 2}
		o.tf = o.ts + .5
		o.tl = TL0 + (i - 1) * TLG
		o.th = o.tl + .16
		o.L = makeLeaf((i % 2 == 0) and G2 or G1, PROF, .17)
		o.aim = P + up * th * (.22 + .55 * rng:NextNumber()) + sideV * o.side * tw * .26
		if i == NL then o.aim = P + up * th * .45 end
		o.bits = {}
		for b = 1, 5 do
			local ang = rng:NextNumber(0, 6.28)
			o.bits[b] = {p = ell("Bit", (b % 2 == 0) and G2 or G3), v = (sideV * math.cos(ang) + dirF * math.sin(ang)) * rng:NextNumber(3, 8) + up * rng:NextNumber(3, 8), spin = rng:NextNumber(-12, 12), ax = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)).Unit, life = rng:NextNumber(.8, 1.5), s = LS * rng:NextNumber(.16, .3)}
		end
		leaves[i] = o
	end
	local lastHit = leaves[NL].th
	upd[#upd + 1] = function(t)
		for _, o in leaves do
			local Lf = o.L
			if t < o.ts then hideLeaf(Lf)
			elseif t < o.tl then
				local pos, fin = ringAt(o.i, phase(t))
				if t < o.tf then
					local u = (t - o.ts) / (o.tf - o.ts)
					local e = sm(u)
					local w = o.i * 1.3 + t * 9
					local sw = (sideV * math.cos(w) + up * math.sin(w) + dirF * .3) * R * .9 * math.sin(math.pi * e)
					local p = src:Lerp(pos, e) + sw
					local tumble = CFrame.new(p) * CFrame.Angles(t * 21 + o.i, t * 17, t * 13)
					setLeaf(Lf, tumble:Lerp(CFrame.new(p) * (fin - fin.Position), e), .25 + .75 * bo(u))
				else
					-- crown flutter: small bank wobble so it feels alive
					local wob = CFrame.new(pos) * (fin - fin.Position) * CFrame.Angles(math.sin(t * 11 + o.i) * .12, 0, math.sin(t * 9 + o.i * 2) * .1)
					setLeaf(Lf, wob, 1)
				end
				Lf.trail.Enabled = true
			elseif t < o.th then
				local u = (t - o.tl) / (o.th - o.tl)
				local p0 = ringAt(o.i, phase(o.tl))
				local p2 = o.aim
				local p1 = (p0 + p2) / 2 + up * H * .3 + sideV * o.side * H * .25
				local function q(e) return (1 - e) ^ 2 * p0 + 2 * (1 - e) * e * p1 + e * e * p2 end
				local e = u ^ 1.5
				local pos, nxt = q(e), q(math.min(e + .05, 1))
				local fwd = nxt - pos; if fwd.Magnitude < .001 then fwd = dirF end
				setLeaf(Lf, CFrame.lookAt(pos, pos + fwd) * CFrame.Angles(0, 0, (t - o.tl) * 55), 1 + .25 * u)
				Lf.trail.Enabled = true
			else
				local u = (t - o.th) / .1
				if u < 1 then setLeaf(Lf, CFrame.lookAt(o.aim, o.aim + dirF) * CFrame.Angles(0, 0, 3), (1 - sm(u)) * 1.25); Lf.trail.Enabled = false else hideLeaf(Lf) end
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

	-- ===== counter-rotating ring of small satellite leaves (the gyroscope) =====
	do
		local sats = {}
		for i = 1, NS do sats[i] = {i = i, L = makeLeaf((i % 2 == 0) and G3 or G2, PROF2, .22), t0 = .3 + (i - 1) * .06} end
		upd[#upd + 1] = function(t)
			for _, s in sats do
				local u = (t - s.t0)
				if u < 0 or t > 2.45 then hideLeaf(s.L)
				else
					local a = (s.i - 1) / NS * math.pi * 2 - (2.2 * t + 7 * math.max(0, t - .6) ^ 2)
					local rr = R * 1.55
					local lift = sm((t - 1.4) / .7)
					local pos = C + up * H * .1 + sideV * math.cos(a) * rr + AX2 * math.sin(a) * rr + up * (lift * H * .9)
					local tan = -sideV * math.sin(a) + AX2 * math.cos(a)
					local sc = .5 * bo(u / .3) * (1 - sm((t - 1.75) / .65))
					if sc < .02 then hideLeaf(s.L) else
						setLeaf(s.L, CFrame.lookAt(pos, pos + tan) * CFrame.Angles(-.3, 0, t * 6), sc)
						s.L.trail.Enabled = sc > .1
					end
				end
			end
		end
	end

	-- ===== CHARGE: ground mandala of leaves =====
	do
		local mand = {}
		for k = 1, NG1 + NG2 do mand[k] = {p = ell("Mandala", (k % 2 == 0) and G2 or G1), outer = k <= NG1, k = (k <= NG1) and k or (k - NG1)} end
		upd[#upd + 1] = function(t)
			local s0 = bo((t - .04) / .5) * (1 - sm((t - 2.0) / .6))
			for _, m_ in mand do
				if s0 < .02 then HIDE(m_.p) else
					local n = m_.outer and NG1 or NG2
					local rad = width * (m_.outer and 1.25 or .78)
					local a = (m_.k - 1) / n * math.pi * 2 + t * (m_.outer and .7 or -1.1) + (m_.outer and 0 or .3)
					local pos = G0 + up * .13 + (sideV * math.cos(a) + dirF * math.sin(a)) * rad * s0
					local radial = (sideV * math.cos(a) + dirF * math.sin(a))
					local sz = LS * (m_.outer and .34 or .24) * s0
					m_.p.Size = Vector3.new(sz * .42, .05, sz)
					m_.p.CFrame = CFrame.lookAt(pos, pos + radial)
					m_.p.Transparency = 0
				end
			end
		end
	end
	local feet = floorH("Feet", G0)
	local feetUp = K:holder("FeetUp", CFrame.new(G0 + up * .5), Vector3.one * .3)
	local crownH = holderAt("Crown", C)
	do
		local sc = width * .02
		K:window(E(L.absorb[7], feetUp, sc, {Color = NEON}), 0, TL0, 80, true)
		K:window(E(L.absorb[3], feetUp, sc, {Color = GOLD}), .05, TL0, 70, true)
		K:window(E(L.absorb[1], feetUp, sc, {Color = LIME}), .1, TL0, 16, true)
		K:window(E(L.seeds[1], feetUp, width * .6, {Color = {{0, "ffe27a"}, {1, "7bd77f"}}, LightEmission = 1}), 0, TL0, 60, true)
		K:window(E(L.absorb[2], crownH, width * .02, {Color = NEON}), .3, TL0, 45, true)
		K:window(E(L.flowers[1], crownH, R * .9, {Color = Color3.fromRGB(120, 235, 90)}), .3, TL0 + .3, 22, true)
		K:window(E(L.seeds[1], crownH, R * .5, {Color = {{0, "eaffc0"}, {1, "5fe36a"}}, LightEmission = 1}), .35, TL0 + .5, 55, true)
		-- three growing ground pulses
		for n, pt in {.05, .55, 1.0} do
			K:burst(E(L.spikes[6], feet, width * (.45 + .15 * n), {Color = EARTH}), 8 + 4 * n, pt)
			K:burst(E(L.gcrack[5], feet, width * .06 * n, {Color = {{0, "d8f5a0"}, {1, "7bd77f"}}, Brightness = 3}), 1, pt)
			K:burst(E(L.slam[4], feet, width * .1 * n, {Color = LIME}), 1, pt)
			flip("ground", feet, width * (.8 + .3 * n), pt, {flat = true, color = Color3.fromRGB(160, 235, 130)})
		end
		K:burst(E(L.rocks[1], feet, width * .4, {Color = EARTH}), 5, .06)
		-- leaf storm around the crown while it spins up
		for _, ts_ in {.5, .8, 1.1} do flip("roar", crownH, R * 2.1, ts_, {color = Color3.fromRGB(170, 255, 120), z = -1}) end
	end

	-- ===== ATTACK: launch whoosh + sparkle trail on every leaf =====
	for i, o in leaves do
		local p0 = ringAt(i, phase(o.tl))
		flip("snap", p0, LS * (i == NL and 1.1 or .75), o.tl, {color = Color3.fromRGB(190, 255, 150), z = 1})
		K:burst(E(L.seeds[1], holderAt("Launch" .. i, p0), LS * .4, {Color = {{0, "eaffc0"}, {1, "5fe36a"}}, LightEmission = 1}), 10, o.tl)
		K:window(E(L.seeds[1], o.L.rib, LS * .3, {Color = {{0, "eaffc0"}, {1, "5fe36a"}}, LightEmission = 1}), o.tl, o.th, 90, true)
		K:window(E(L.absorb[2], o.L.rib, width * .012, {Color = NEON}), o.tl, o.th, 40, true)
	end

	-- ===== IMPACT: a stack on every hit =====
	for i, o in leaves do
		local last = i == NL
		local k = last and 1.7 or 1
		local fu = holderAt("FoeHit" .. i, o.aim)
		flip("crack", fu, tw * (last and 1.3 or .8), o.th, {rot = rng:NextNumber(-60, 60)})
		flip("crack", fu, tw * (last and .9 or .55), o.th + .02, {rot = rng:NextNumber(-60, 60) + 90})
		flip("burst", fu, tw * (last and 1.2 or .85), o.th + .01, {color = G3})
		flip("snap", fu, tw * (last and .6 or .45), o.th, {z = 1, color = Color3.fromRGB(170, 240, 150), tr = NumberSequence.new({NumberSequenceKeypoint.new(0, .25), NumberSequenceKeypoint.new(1, 1)})})
		K:burst(E(L.slam[11], fu, tw * .06 * k, {Color = {{0, "f0ffd0"}, {1, "6cf078"}}, Brightness = 1.4}), last and 30 or 12, o.th + .02)
		K:burst(E(L.gcrack[5], fu, tw * .1 * k, {Color = {{0, "e8ffb0"}, {1, "5fe36a"}}, Brightness = 2}), 1, o.th)
		K:burst(E(L.gcrack[9], fu, tw * .32 * k, {Color = {{0, "ffe27a"}, {1, "7bd77f"}}, Brightness = 2}), last and 18 or 9, o.th)
		K:burst(E(L.flowers[1], fu, tw * .9 * k, {Color = Color3.fromRGB(120, 235, 90)}), last and 12 or 4, o.th + .04)
		if last or i == 4 then K:burst(E(L.flowers[1], fu, tw * .9 * k, {Color = GOLD}), last and 6 or 2, o.th + .08) end
	end
	-- finisher on the last leaf: shockwave, ground spikes, debris, light pillar, leaf rain
	do
		local fh = floorH("FoeFeet", P)
		local fhu = holderAt("FoeBody", P + up * th * .5)
		local tF = lastHit
		K:burst(E(L.slam[4], fh, tw * .2, {Color = LIME}), 2, tF)
		K:burst(E(L.slam[6], fh, tw * .14, {Color = {{0, "cfff90"}, {1, "3fd060"}}, Brightness = 2}), 2, tF)
		K:burst(E(L.slam[9], fhu, width * .8, {Color = EARTH}), 18, tF)
		K:burst(E(L.slam[8], fhu, width * .8, {Color = EARTH}), 9, tF)
		K:burst(E(L.slam[3], fhu, width * .5, {Color = {{0, "c8a878"}, {1, "5a4630"}}, Brightness = 1}), 6, tF)
		K:burst(E(L.spikes[6], fh, tw * .7, {Color = EARTH}), 16, tF)
		K:burst(E(L.rocks[1], fh, tw * .3, {Color = EARTH}), 4, tF)
		K:burst(E(L.gcrack[1], fh, tw * .06, {Color = {{0, "dff7a0"}, {.25, "7bd77f"}, {.6, "3a281c"}, {1, "1c120a"}}}), 2, tF)
		flip("ground", fh, tw * 1.6, tF, {flat = true, color = Color3.fromRGB(160, 235, 130)})
		for n = 1, 5 do
			local a = n * 1.256 + .3
			local ph = floorH("Spike" .. n, P + Vector3.new(math.cos(a), 0, math.sin(a)) * tw * .55)
			K:burst(E(L.spikes[6], ph, tw * .3, {Color = EARTH}), 5, tF + .03 + n * .025)
		end
		K:window(E(L.seeds[1], fhu, tw * .6, {Color = {{0, "ffe27a"}, {1, "7bd77f"}}, LightEmission = 1}), tF, tF + 1.4, 45, true)
		K:window(E(L.flowers[1], holderAt("LeafRain", P + up * th * 1.5), tw * 1.2, {Color = Color3.fromRGB(120, 235, 90)}), tF, tF + 1.5, 14, true)
		local pil = cube("Pillar", LIME, Enum.Material.Neon)
		local core = cube("PillarCore", LIME, Enum.Material.Neon)
		upd[#upd + 1] = function(t)
			local u = (t - tF) / .6
			if u < 0 or u > 1 then HIDE(pil); HIDE(core) else
				local wd = tw * .5 * (1 - .6 * u)
				pil.Size = Vector3.new(wd, th * 3, wd); pil.CFrame = CFrame.new(P + up * th * 1.5); pil.Transparency = .62 + .38 * sm(u)
				core.Size = Vector3.new(wd * .38, th * 3.2, wd * .38); core.CFrame = CFrame.new(P + up * th * 1.6); core.Transparency = .5 + .5 * sm(u * 1.2)
			end
		end
	end

	-- ===== light: swells with the charge, flashes on every hit =====
	do
		local lightHold = holderAt("LeafLight", C)
		local pl = Instance.new("PointLight"); pl.Color = NEON; pl.Range = 0; pl.Brightness = 0; pl.Shadows = false; pl.Parent = lightHold
		upd[#upd + 1] = function(t)
			local br = 1.5 * sm((t - .2) / 1.0) * (1 - sm((t - 1.3) / .3))
			for i, o in leaves do br += Kit.after(t, o.th, i == NL and 1.4 or .6, .18) end
			br = math.min(br, 2.6)
			pl.Brightness = br; pl.Range = 8 + 10 * (br / 2.6)
			lightHold.CFrame = CFrame.new(t < TL0 + .1 and C or (P + up * th * .5))
		end
	end

	-- ===== GARDEN: flowers, trees, pines, bushes, mushrooms and grass grow wherever a leaf lands, along the path and under the caster =====
	do
		local MOSS, BARK, BARK2 = Color3.fromRGB(70, 150, 60), Color3.fromRGB(150, 110, 76), Color3.fromRGB(96, 66, 44)
		local PET = {Color3.fromRGB(255, 150, 190), Color3.fromRGB(255, 226, 122), Color3.fromRGB(255, 255, 255), Color3.fromRGB(190, 160, 255), Color3.fromRGB(255, 130, 120)}
		local CREAM, CAPS, GOLDP = Color3.fromRGB(240, 228, 200), {Color3.fromRGB(214, 70, 70), Color3.fromRGB(232, 150, 70), Color3.fromRGB(190, 120, 220)}, Color3.fromRGB(255, 205, 70)
		local list = {}
		local tEndS = lastHit + 1.0
		local PLACED = {}
		local function spawn(kind, base, ts, sc)
			if false and (kind == 2 or kind == 6) then kind = 1 end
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
				S.p.leafA = cube("GLeaf", G2); S.p.leafB = cube("GLeaf", G1)
			elseif kind == 2 then
				S.p.trunk = cube("GTrunk", BARK2); S.p.c1 = cube("GCrown", Color3.fromRGB(255, 140, 185)); S.p.c2 = cube("GCrown", Color3.fromRGB(255, 176, 208)); S.p.c3 = cube("GCrown", Color3.fromRGB(255, 214, 230))
			elseif kind == 3 then
				for k = 1, 4 do S.p["b" .. k] = cube("GBlade", (k % 2 == 0) and G2 or MOSS) end
			elseif kind == 4 then
				S.p.c1 = cube("GBush", MOSS); S.p.c2 = cube("GBush", G2); S.p.c3 = cube("GBush", G1)
				for k = 1, 3 do S.p["bb" .. k] = cube("GBerry", pc) end
			elseif kind == 5 then
				S.p.stem = cube("GMStem", CREAM); S.p.cap = cube("GCap", CAPS[rng:NextInteger(1, #CAPS)])
				for k = 1, 3 do S.p["dot" .. k] = cube("GDot", CREAM) end
			else
				S.p.trunk = cube("GTrunk", BARK2)
				S.p.t1 = cube("GPine", G1); S.p.t2 = cube("GPine", MOSS); S.p.t3 = cube("GPine", G2)
			end
			list[#list + 1] = S
		end
		local function ringPos(c, rmin, rmax)
			local a_ = rng:NextNumber(0, 6.283)
			local r_ = tw * rng:NextNumber(rmin, rmax)
			return Vector3.new(c.X + math.cos(a_) * r_, P.Y, c.Z + math.sin(a_) * r_)
		end
		-- around the foe: a few new plants with every leaf that lands
		local KINDS = {1, 3, 2, 1, 4, 5, 7, 3, 6, 1, 4, 3, 2, 1}
		local kc = 0
		for i, o in leaves do
			for j = 1, 4 do
				kc += 1
				local kind = KINDS[(kc - 1) % #KINDS + 1]
				local big = (kind == 2 or kind == 6) and 1.35 or 1
				spawn(kind, ringPos(P, big > 1 and 1.0 or .6, 1.8), o.th + .05 + j * .05, rng:NextNumber(.8, 1.25) * big * (i == NL and 1.2 or 1))
			end
		end
		-- along the path of the leaves: grass tufts and small flowers pop up as they fly over
		for n = 1, 9 do
			local u = (n - .5) / 9
			local base = G0:Lerp(P, .15 + .7 * u) + sideV * rng:NextNumber(-1, 1) * width * .9
			spawn((n % 3 == 0) and 1 or 3, Vector3.new(base.X, floorY, base.Z), TL0 + .05 + u * .55, rng:NextNumber(.55, .85) * (tw / math.max(width, .1)) ^ 0)
		end
		-- under the caster: the mandala sprouts grass and flowers while it charges
		for n = 1, 7 do
			local a_ = n / 7 * 6.283 + .4
			local r_ = width * rng:NextNumber(.55, 1.3)
			spawn((n % 2 == 0) and 1 or 3, Vector3.new(G0.X + math.cos(a_) * r_, floorY, G0.Z + math.sin(a_) * r_), .15 + n * .09, rng:NextNumber(.6, .9))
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
			local s_ = tw * .38 * S.sc * fade
			local b_ = S.base
			local k = S.kind
			local sway = math.sin(t * 2.6 + S.ph) * .08
			if k == 1 or k == 7 then
				local hgt = math.max(s_ * ((k == 7) and 2.1 or 1.15) * u, .05)
				S.p.stem.Size = Vector3.new(s_ * .09, hgt, s_ * .09); S.p.stem.CFrame = CFrame.new(b_ + up * hgt / 2)
				local top = b_ + up * hgt
				local n = (k == 7) and 6 or 5
				for q = 1, n do
					local ang = q * (6.283 / n) + S.ph
					local dir = Vector3.new(math.cos(ang), 0, math.sin(ang))
					local pp = S.p["pet" .. q]
					local pw = (k == 7) and .34 or .3
					pp.Size = Vector3.new(s_ * pw * u + .02, s_ * .05, s_ * .24 * u + .02)
					pp.CFrame = CFrame.lookAt(top + dir * s_ * .18 * u + up * s_ * .04, top + dir * s_ * .5 + up * (s_ * .2 + sway * s_))
				end
				S.p.core.Size = Vector3.one * (s_ * ((k == 7) and .2 or .13) * u + .02); S.p.core.CFrame = CFrame.new(top + up * s_ * .07)
				local mid = b_ + up * hgt * .4
				S.p.leafA.Size = Vector3.new(s_ * .28 * u + .02, s_ * .04, s_ * .5 * u + .02); S.p.leafA.CFrame = CFrame.lookAt(mid, mid + (Vector3.new(math.cos(S.ph), .5, math.sin(S.ph)))) 
				S.p.leafB.Size = Vector3.new(s_ * .24 * u + .02, s_ * .04, s_ * .42 * u + .02); S.p.leafB.CFrame = CFrame.lookAt(mid + up * hgt * .1, mid + up * hgt * .1 + Vector3.new(-math.cos(S.ph), .5, -math.sin(S.ph)))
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
				for q = 1, 3 do
					local ang = q * 2.1 + S.ph
					S.p["bb" .. q].Size = Vector3.one * (s_ * .1 * u + .01)
					S.p["bb" .. q].CFrame = CFrame.new(b_ + Vector3.new(math.cos(ang) * s_ * .4, s_ * (.35 + .1 * q) * u, math.sin(ang) * s_ * .4))
				end
			elseif k == 5 then
				local hgt = math.max(s_ * .5 * u, .04)
				S.p.stem.Size = Vector3.new(s_ * .16, hgt, s_ * .16); S.p.stem.CFrame = CFrame.new(b_ + up * hgt / 2)
				S.p.cap.Size = Vector3.new(s_ * .62 * u + .02, s_ * .3 * u + .02, s_ * .62 * u + .02); S.p.cap.CFrame = CFrame.new(b_ + up * (hgt + s_ * .06))
				for q = 1, 3 do
					local ang = q * 2.1 + S.ph
					S.p["dot" .. q].Size = Vector3.one * (s_ * .07 * u + .01)
					S.p["dot" .. q].CFrame = CFrame.new(b_ + up * (hgt + s_ * .15 * u) + Vector3.new(math.cos(ang) * s_ * .2, 0, math.sin(ang) * s_ * .2))
				end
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

	-- ===== camera: nudge on each hit, harder on the finisher =====
	if not ctx.manual then
		local RS = game:GetService("RunService")
		local bind = "LeafShake" .. tostring(math.random(1, 1e6))
		RS:BindToRenderStep(bind, Enum.RenderPriority.Camera.Value + 2, function()
			local cam = workspace.CurrentCamera
			if not cam or ctx.noShake then return end
			local a = 0
			for _, o in leaves do local u = (clock - o.th) / (o.i == NL and .45 or .18); if u > 0 and u < 1 then a += (o.i == NL and 1.5 or .3) * (1 - u) ^ 2 end end
			if a > .002 then local n = os.clock() * 40; cam.CFrame = cam.CFrame * CFrame.Angles(math.noise(n, 1.3) * a * .014, math.noise(2.7, n) * a * .014, math.noise(n, n + 9) * a * .008) end
		end)
		local fov0 = workspace.CurrentCamera and workspace.CurrentCamera.FieldOfView or 70
		local bindF = bind .. "F"
		RS:BindToRenderStep(bindF, Enum.RenderPriority.Camera.Value + 3, function()
			local cam = workspace.CurrentCamera
			if not cam or ctx.noShake then return end
			local u = (clock - lastHit) / .5
			if u > 0 and u < 1 then cam.FieldOfView = fov0 - 7 * (1 - u) ^ 2 end
		end)
		K.folder.Destroying:Connect(function() pcall(function() RS:UnbindFromRenderStep(bind); RS:UnbindFromRenderStep(bindF); local c = workspace.CurrentCamera; if c then c.FieldOfView = fov0 end end) end)
	end
	-- ===== SOUND: one cue per visible event (approved "one flowing sound" method) =====
	do
		local okS, V = pcall(function() return not ctx.manual and not ctx.mute and require(game:GetService("ReplicatedStorage"):WaitForChild("Presentation"):WaitForChild("SFX"):WaitForChild("VoxelMoveSFX", 2)) or nil end)
		V = (okS and V and V.Leafage) and V or nil
		local function sfx(t, name, pos) K:at(t - .07, function() if V then V.play(name, pos) end end) end
		if V then task.defer(function() pcall(V.preload, V.Leafage) end) end
		-- charge: mandala unfolds, three ground pulses, energy gathers, a few plants pop up under the stag
		sfx(.04, "LfMandala", G0); sfx(.05, "LfPulse", G0); sfx(.55, "LfPulse", G0); sfx(1.0, "LfPulse", G0)
		sfx(.15, "LfGather", G0); sfx(.3, "LfGrowA", G0)
		-- spin: leaves spiral out, satellites, the crown spins up, leaf storms
		sfx(.1, "LfSpinOut", src); sfx(.35, "LfSats", C); sfx(.5, "LfCrown", C)
		sfx(.5, "LfStorm", C); sfx(1.1, "LfStorm", C)
		-- attack + impact: three zip and three hit variants alternate so fast cues never run out of voices
		local ZIP = {"LfZipA", "LfZipB", "LfZipC"}
		local HIT = {"LfHitA", "LfHitB", "LfHitC"}
		local IMP = {"LfImpA", "LfImpB", "LfImpC"}
		for i, o in leaves do
			sfx(o.tl, ZIP[(i - 1) % 3 + 1], C)
			sfx(o.th, (i == NL) and "LfHitBig" or HIT[(i - 1) % 3 + 1], o.aim)
			-- second, punchier impact layer on every hit (slash + thud + leaf burst), the last leaf gets the big slam
			sfx(o.th, (i == NL) and "LfImpBig" or IMP[(i - 1) % 3 + 1], o.aim)
			if i % 2 == 0 then sfx(o.tl - .02, "LfSlice", C) end -- blade shing on every other launch
			if i == 1 or i == 4 or i == NL then sfx(o.tl + .03, "LfSeed", C) end -- seed trail behind the flying leaf
			if i == 2 or i == 5 then sfx(o.th + .05, "LfBits", o.aim) end -- scattering leaf bits and sparks
			if i == 3 or i == 6 then sfx(o.th + .04, "LfPetals", o.aim) end -- petals pop out of the hit
			if i % 3 == 2 then sfx(o.th, "LfCrack", o.aim) end -- ground crack under the foe
		end
		sfx(.62, "LfWhirl", C); sfx(1.0, "LfWhirl", C)
		sfx(leaves[1].th + .01, "LfFlinch", leaves[1].aim); sfx(leaves[4].th + .01, "LfFlinch", leaves[4].aim)
		sfx(leaves[4].th + .02, "LfSparkle", leaves[4].aim)
		-- garden grows along the path and around the foe
		sfx(TL0 + .05, "LfGrowB", G0:Lerp(P, .5)); sfx(leaves[1].th + .1, "LfGrowA", P); sfx(leaves[4].th + .1, "LfGrowB", P)
		-- finisher: shockwave + spikes, light pillar, sparks, foe flinch, more plants, leaf rain, then everything fades
		local tF = lastHit
		sfx(tF - .5, "LfRise", C); sfx(tF, "LfImpBig", P); sfx(tF + .02, "LfBoom", P); sfx(tF + .15, "LfTrees", P); sfx(tF + .05, "LfPops", P); sfx(leaves[3].th + .1, "LfPops", P)
		sfx(tF, "LfShock", P); sfx(tF + .03, "LfPillar", P); sfx(tF + .05, "LfSparkle", P); sfx(tF + .02, "LfFlinch", P)
		sfx(tF + .12, "LfGrowA", P); sfx(tF + .2, "LfRain", P); sfx(tF + 1.0, "LfFade", P)
	end

	K:every(function(t)
		clock = t
		for _, fn in upd do fn(t) end
	end)
	return K:run()
end
return M
