--!nonstrict
-- THORNWHIP v3 (leaf tier 3). 5-whip combo (3 high lashes + 2 low sweeps), per-hit impact stacks, foe reactions (green flash, stuck thorns, vine coil, ground spikes,
-- voxel shockwave rings, light pillar), leaf orbit, measured vault layers + ParticleFX flipbooks + custom snap sheet.
local Kit = require(script.Parent:WaitForChild("MoveKit"))
local L = require(script.Parent:WaitForChild("RootDrain"):WaitForChild("RootLayers"))
for _, g in L do Kit.expand(g) end
for _, r in L.gcrack do if r.n:find("Spec") then r.p.Lifetime = {.6, 1.2} elseif r.n:find("Smoke") then r.p.Lifetime = {.9, 1.5} elseif r.n:find("Shad") then r.p.Lifetime = {1.8, 2.2} end end
for _, r in L.seeds do r.p.Lifetime = {.6, 1.2} end
local M = {}
M.T = {wind = .45, crack = .62, hold = .95, ret = 1.4, life = 7.6}
local T = M.T
local TEX = {
	snap = {id = 0, grid = "Grid4x4", life = .9},
	burst = {id = 0, grid = "Grid4x4", life = 1.4},
	crack = {id = 0, grid = "Grid4x4", life = .7, add = true},
	mud = {id = 0, grid = "Grid4x4", life = 1.2},
	ground = {id = 0, grid = "Grid4x4", life = 2.2},
	thornwall = {id = 0, grid = "Grid4x4", life = 1.8},
	roots = {id = 0, grid = "Grid4x4", life = 2.4},
	growth = {id = 0, grid = "Grid4x4", life = 2.2},
	roar = {id = 0, grid = "Grid4x4", life = 1.6},
	bark = {id = 0, grid = "Grid4x4", life = 1.4},
	moon = {id = 0, grid = "Grid4x4", life = 4},
	slashhit = {id = 0, grid = "Grid4x4", life = .7, add = true},
	katana = {id = 0, grid = "Grid4x4", life = .6, add = true},
	crit = {id = 0, grid = "Grid4x4", life = .9},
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
local BARK, BARK2, MOSS = Color3.fromRGB(150, 110, 76), Color3.fromRGB(96, 66, 44), Color3.fromRGB(70, 150, 60)
local G2, G3, THORN = Color3.fromRGB(90, 220, 90), Color3.fromRGB(190, 255, 120), Color3.fromRGB(122, 82, 46)
local NEON, WHITEHOT, EARTH, GOLD = Color3.fromRGB(110, 255, 80), Color3.fromRGB(235, 255, 200), Color3.fromRGB(190, 150, 100), Color3.fromRGB(255, 226, 122)
local LIME = Color3.fromRGB(170, 255, 110)
local function HIDE(p) if p.Transparency ~= 1 then p.Transparency = 1 end end
local function SHOW(p) if p.Transparency ~= 0 then p.Transparency = 0 end end
local function sm(u) u = math.clamp(u, 0, 1); return u * u * (3 - 2 * u) end
local function bo(u) u = math.clamp(u, 0, 1); local c = 1.70158; return 1 + (c + 1) * (u - 1) ^ 3 + c * (u - 1) ^ 2 end

local HITS = {
	{tc = 1.4, k = 1, side = 0, hy = .5, w = 1, n = 30},
	{tc = 1.95, k = .7, side = 1, hy = .62, w = .78, n = 22},
	{tc = 2.45, k = .7, side = -1, hy = .4, w = .78, n = 22},
	{tc = 3.1, k = .5, side = .7, hy = .1, w = .62, n = 18, low = true},
	{tc = 3.6, k = .5, side = -.7, hy = .1, w = .62, n = 18, low = true},
	{tc = 4.6, k = 1.6, side = 0, hy = .55, w = 2.0, n = 34, big = true},
}

function M.play(parent, ctx)
	local K, keep = Kit.new(parent, ctx, {name = "Thornwhip", life = T.life})
	if not K then return keep end
	task.defer(M.preload)
	local DENS = .6
	local kb, kw = K.burst, K.window
	K.burst = function(self, e, n, t) return kb(self, e, math.max(1, math.floor(n * DENS + .5)), t) end
	K.window = function(self, e, t0, t1, rate, decay) return kw(self, e, t0, t1, rate * DENS, decay) end
	local f = K.f
	local up = Kit.up
	local h = f.h
	local ground = f.src
	local model = ctx.sourceModel
	local hit = f.hit
	local function E(r, holder, scale, over) return K:emitter(r, holder, scale, over or {}) end
	local okB, bcf, bsz = pcall(function() return model:GetBoundingBox() end)
	if not okB or not bcf then bcf, bsz = CFrame.new(ground + up * h * .5), Vector3.new(h * .8, h, h) end
	local width = math.max(bsz.X, bsz.Z) * 1.1
	local H = math.max(bsz.Y, h * .6)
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
	local dist = math.max(flat.Magnitude, 1)
	local dirF = flat.Magnitude > .01 and flat.Unit or Vector3.new(f.dir.X, 0, f.dir.Z).Unit
	local sideV = dirF:Cross(up)
	local clock = 0
	local rng = Random.new(33)
	local lastRet = HITS[#HITS].tc + .78
	local CH = HITS[1].tc - .1

	-- camera shake
	local shakes = {}
	for i, o in HITS do shakes[#shakes + 1] = {o.tc, 1.3 * o.k + (i == 1 and 0 or .2), .5} end
	shakes[#shakes + 1] = {HITS[1].tc + .12, .5, .3}
	if not ctx.manual then
		local RS = game:GetService("RunService")
		local bind = "ThornShake" .. tostring(math.random(1, 1e6))
		RS:BindToRenderStep(bind, Enum.RenderPriority.Camera.Value + 2, function()
			local cam = workspace.CurrentCamera
			if not cam or ctx.noShake then return end
			local a = 0
			for _, s in shakes do local u = (clock - s[1]) / s[3]; if u > 0 and u < 1 then a += s[2] * (1 - u) ^ 2 end end
			if a > .002 then local n = os.clock() * 40; cam.CFrame = cam.CFrame * CFrame.Angles(math.noise(n, 1.3) * a * .018, math.noise(2.7, n) * a * .018, math.noise(n, n + 9) * a * .01) end
		end)
		local fov0 = workspace.CurrentCamera and workspace.CurrentCamera.FieldOfView or 70
		local bindF = bind .. "F"
		RS:BindToRenderStep(bindF, Enum.RenderPriority.Camera.Value + 3, function()
			local cam = workspace.CurrentCamera
			if not cam or ctx.noShake then return end
			local u = (clock - HITS[#HITS].tc) / .55
			if u > 0 and u < 1 then cam.FieldOfView = fov0 - 10 * (1 - u) ^ 2 end
		end)
		K.folder.Destroying:Connect(function() pcall(function() RS:UnbindFromRenderStep(bind); RS:UnbindFromRenderStep(bindF); local c = workspace.CurrentCamera; if c then c.FieldOfView = fov0 end end) end)
	end

	-- v4: the blurry ParticleFX card flipbooks (mud, ground, burst, thornwall, growth, roar, roots, moon, bark) are dropped: the measured vault layers beside them carry those beats.
	-- the few small impact cards that stay are shrunk to a third of their old size.
	local SKIPFLIP = {mud = true, ground = true, burst = true, thornwall = true, growth = true, roar = true, roots = true, moon = true, bark = true}
	local FLIPSIZE = .34
	local function flip(key, holder, size, t0, opts)
		if SKIPFLIP[key] then return nil end
		size = size * FLIPSIZE
		local d = TEX[key]
		opts = opts or {}
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxassetid://" .. d.id
		e.FlipbookLayout = Enum.ParticleFlipbookLayout[d.grid]
		e.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
		e.Lifetime = NumberRange.new(opts.life or d.life)
		e.Rate = 0
		e.Speed = NumberRange.new(opts.flat and .01 or 0)
		e.Size = NumberSequence.new(size)
		e.Transparency = opts.tr or NumberSequence.new(0)
		e.LightEmission = d.add and (opts.le or 1) or (opts.le or .15)
		e.Brightness = opts.br or (d.add and 3 or 1.6)
		e.LightInfluence = 0
		e.Color = ColorSequence.new(opts.color or Color3.new(1, 1, 1))
		e.ZOffset = opts.z or 0
		e.Rotation = NumberRange.new(opts.rot or 0)
		e.RotSpeed = NumberRange.new(0)
		e.Drag = 0
		e.Acceleration = Vector3.zero
		e.Enabled = false
		if opts.flat then e.Orientation = Enum.ParticleOrientation.VelocityPerpendicular; e.EmissionDirection = Enum.NormalId.Top end
		e.Parent = holder
		K:at(t0, function() e:Emit(1) end)
		return e
	end
	local function holderAt(name, pos) return K:holder(name, CFrame.new(pos), Vector3.one * .3) end
	local function floorH(name, pos) return K:holder(name, CFrame.new(pos.X, floorY + .15, pos.Z), Vector3.one * .3) end
	local function cube(name, col, mat) local p = K:holder(name, CFrame.new(G0), Vector3.one * .2); p.Material = mat or Enum.Material.SmoothPlastic; p.Color = col; p.CastShadow = false; p.CanQuery = false; p.CanTouch = false; p.CanCollide = false; HIDE(p); return p end

	local upd = {}
	local whips = {}

	-- ===== WHIP CLASS =====
	local function makeWhip(o)
		local t0 = o.tc - (o.big and .9 or .62)
		local W = {wind = o.tc - (o.big and .3 or .17), crack = o.tc, hold = o.tc + .33, ret = o.tc + .78}
		local NSEG = o.n
		local segs, thorns, leavesL = {}, {}, {}
		for k = 1, NSEG do
			local u = (k - .5) / NSEG
			local col = (u > .8) and ((k % 2 == 0) and G2 or G3) or (((k % 5 == 0) and MOSS) or ((k % 3 == 0) and BARK2 or BARK))
			segs[k] = {p = cube("WhipSeg", col), u = u}
			if k % 3 == 0 and k < NSEG - 1 then
				for s = 1, 2 do thorns[#thorns + 1] = {p = cube("WhipThorn", THORN), u = u, phi = rng:NextNumber(0, 6.28) + s * 3.14} end
			end
			if k % 4 == 1 and k > 3 then leavesL[#leavesL + 1] = {p = cube("WhipLeaf", (k % 8 == 1) and G3 or G2), u = u, phi = rng:NextNumber(0, 6.28)} end
		end
		local tipCore = cube("WhipTip", WHITEHOT, Enum.Material.Neon)
		local tipLeaf = cube("WhipTipLeaf", G3, Enum.Material.Neon)
		local NB = (o.k >= .7) and 14 or 8
		local veinHold = K:holder("VeinCarrier", CFrame.new(G0), Vector3.one * .2)
		local vatts, vbeams = {}, {}
		for n = 1, NB do local a = Instance.new("Attachment"); a.Parent = veinHold; vatts[n] = a end
		for n = 1, NB - 1 do
			local b = Instance.new("Beam"); b.Attachment0 = vatts[n]; b.Attachment1 = vatts[n + 1]
			b.LightEmission = 1; b.LightInfluence = 0; b.Brightness = 3; b.FaceCamera = true; b.Segments = 1
			local u = (n - 1) / (NB - 1)
			b.Color = ColorSequence.new(NEON:Lerp(WHITEHOT, u), NEON:Lerp(WHITEHOT, u + 1 / (NB - 1)))
			b.Transparency = NumberSequence.new(1); b.Parent = veinHold; vbeams[n] = b
		end
		local vstate, gstate = {}, {}
		local gh = K:holder("GhostCarrier", CFrame.new(G0), Vector3.one * .2)
		local gatts, gbeams = {}, {}
		if o.k >= 1 then for n = 1, NB do local a = Instance.new("Attachment"); a.Parent = gh; gatts[n] = a end end
		if o.k >= 1 then for n = 1, NB - 1 do
			local b = Instance.new("Beam"); b.Attachment0 = gatts[n]; b.Attachment1 = gatts[n + 1]; b.LightEmission = 1; b.LightInfluence = 0; b.Brightness = 1.6; b.FaceCamera = true; b.Segments = 1
			b.Color = ColorSequence.new(G2, LIME); b.Transparency = NumberSequence.new(1); b.Parent = gh; gbeams[n] = b
		end end
		local ta0, ta1 = Instance.new("Attachment"), Instance.new("Attachment"); ta0.Parent = tipCore; ta1.Parent = tipCore
		local trail = Instance.new("Trail"); trail.Attachment0 = ta0; trail.Attachment1 = ta1; trail.Lifetime = .16; trail.LightEmission = 1; trail.LightInfluence = 0; trail.Brightness = 3
		trail.Color = ColorSequence.new(NEON, G2); trail.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1)})
		trail.WidthScale = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0)}); trail.FaceCamera = true; trail.Enabled = false; trail.Parent = tipCore

		local B = src + sideV * width * (.25 + .2 * o.side)
		local back = B - dirF * width * .7 + up * H * (o.big and 1.7 or (o.low and .5 or .95)) + sideV * width * (.3 + .7 * o.side)
		local hp
		if hit then hp = P + up * th * o.hy + sideV * tw * .3 * o.side
		else hp = G0 + dirF * dist * .65 + up * H * (.35 * (o.low and .3 or 1)) + sideV * width * .5 * o.side end
		local rest = B + dirF * width * .3 + up * H * .05
		local midLift = o.big and .9 or (o.low and .12 or .55)
		local function tipAt(t)
			if t < W.wind then return back:Lerp(B + up * H * .3 + sideV * width * .2, 1 - sm((t - t0) / (W.wind - t0))) end
			if t < W.crack then
				local u = sm((t - W.wind) / (W.crack - W.wind))
				local mid = (back + hp) / 2 + up * H * midLift
				return back:Lerp(mid, u):Lerp(mid:Lerp(hp, u), u)
			end
			if t < W.hold then return hp end
			return hp:Lerp(rest, sm((t - W.hold) / (W.ret - W.hold)))
		end
		local function growth(t) return sm((t - t0) / .3) * (1 - sm((t - (W.ret - .5)) / .5)) end
		local function whipPos(t, u)
			local tip = tipAt(t)
			local base = B + (tip - B) * u
			local windW = 1 - sm((t - W.wind + .05) / .12)
			local sag = H * (.3 * windW * (t < W.wind and 1 or windW) + .12 * (t >= W.hold and 1 or 0))
			local lashAmp = (t >= W.wind and t < W.hold + .2) and width * .35 * math.exp(-math.max(t - W.crack, 0) * 6) or width * .04
			local wave = math.sin(u * 5.2 - t * 16 + o.side) * lashAmp * math.sin(math.pi * u)
			return base + up * (math.sin(math.pi * u) * sag) + sideV * wave
		end
		local tipHold = holderAt("TipEmit", G0)
		local function draw(t)
			local g = growth(t)
			if g <= .01 then
				for _, s in segs do HIDE(s.p) end
				for _, x in thorns do HIDE(x.p) end
				for _, x in leavesL do HIDE(x.p) end
				HIDE(tipCore); HIDE(tipLeaf); trail.Enabled = false
				for n, b in vbeams do if vstate[n] ~= false then vstate[n] = false; b.Transparency = NumberSequence.new(1) end end
				for n, b in gbeams do if gstate[n] ~= false then gstate[n] = false; b.Transparency = NumberSequence.new(1) end end
				return
			end
			local w = width * .19 * o.w
			local memo = {}
			local function ptan(u) local m = memo[u]; if m then return m[1], m[2] end; local a = whipPos(t, math.max(u - .03, 0)); local b = whipPos(t, math.min(u + .03, 1)); local p = whipPos(t, u); memo[u] = {p, b - a}; return p, b - a end
			for _, s in segs do
				if s.u <= g + .02 then
					local pos, tg = ptan(math.min(s.u, g))
					local sz = w * (1.25 - .75 * s.u)
					s.p.Size = Vector3.new(sz, sz, sz * 1.5)
					s.p.CFrame = CFrame.lookAt(pos, pos + (tg.Magnitude > .001 and tg or up))
					SHOW(s.p)
				else HIDE(s.p) end
			end
			for _, x in thorns do
				if x.u <= g then
					local pos, tg = ptan(x.u)
					local dt = tg.Magnitude > .001 and tg.Unit or up
					local hv = Vector3.new(math.cos(x.phi + t * 2), 0, math.sin(x.phi + t * 2)); hv = hv - dt * hv:Dot(dt); hv = hv.Magnitude > .05 and hv.Unit or sideV
					local sz = w * (1.05 - .65 * x.u)
					local base = pos + hv * sz * .45
					x.p.Size = Vector3.new(sz * .3, sz * .3, sz * 1.15)
					x.p.CFrame = CFrame.lookAt(base, base + hv + dt * .6)
					SHOW(x.p)
				else HIDE(x.p) end
			end
			for _, x in leavesL do
				if x.u <= g then
					local pos, tg = ptan(x.u)
					local dt = tg.Magnitude > .001 and tg.Unit or up
					local hv = Vector3.new(math.cos(x.phi), 0, math.sin(x.phi)); hv = hv - dt * hv:Dot(dt); hv = hv.Magnitude > .05 and hv.Unit or sideV
					local sz = w * (1.0 - .5 * x.u) * 1.6
					local base = pos + hv * sz * .5
					x.p.Size = Vector3.new(sz * .9, sz * .14, sz * .7)
					x.p.CFrame = CFrame.lookAt(base, base + hv + up * .5) * CFrame.Angles(0, 0, x.phi)
					SHOW(x.p)
				else HIDE(x.p) end
			end
			for n = 1, NB do vatts[n].WorldPosition = whipPos(t, math.min((n - 1) / (NB - 1), g)) end
			for n, b in vbeams do
				local u = (n - 1) / (NB - 1)
				local wd = w * (.62 - .35 * u)
				b.Width0 = wd; b.Width1 = wd * .9
				local want = u <= g; if vstate[n] ~= want then vstate[n] = want; b.Transparency = NumberSequence.new(want and .05 or 1) end
			end
			local tg2 = t - .09
			local g2 = growth(tg2)
			if o.k >= 1 then for n = 1, NB do gatts[n].WorldPosition = whipPos(tg2, math.min((n - 1) / (NB - 1), math.max(g2, 0))) end end
			for n, b in gbeams do
				local u = (n - 1) / (NB - 1)
				local wd = w * (1.1 - .5 * u)
				b.Width0 = wd; b.Width1 = wd * .9
				local want = (o.k >= 1 and g2 > .05 and u <= g2); if gstate[n] ~= want then gstate[n] = want; b.Transparency = NumberSequence.new(want and .72 or 1) end
			end
			local tp, ttg = ptan(math.min(g, 1))
			tipCore.Size = Vector3.new(w * .8, w * .8, w * 1.2)
			tipCore.CFrame = CFrame.lookAt(tp, tp + (ttg.Magnitude > .001 and ttg or up))
			SHOW(tipCore)
			tipLeaf.Size = Vector3.new(w * 1.5, w * .16, w * 2.2)
			tipLeaf.CFrame = CFrame.lookAt(tp, tp + (ttg.Magnitude > .001 and ttg or up)) * CFrame.Angles(0, 0, t * 9)
			SHOW(tipLeaf)
			ta0.Position = Vector3.new(0, w * .18, 0); ta1.Position = Vector3.new(0, -w * .18, 0)
			trail.Enabled = t > W.wind - .15 and t < W.hold + .1
			tipHold.CFrame = CFrame.new(tp)
		end
		K:window(E(L.seeds[1], tipHold, width * .35 * o.w, {Color = {{0, "eaffc0"}, {1, "5fe36a"}}, LightEmission = 1}), W.wind - .1, W.hold, 70, true)
		K:window(E(L.absorb[2], tipHold, width * .02, {Color = NEON}), W.wind - .1, W.hold, 45, true)
		if not o.low then K:window(E(L.flowers[1], tipHold, width * .5, {Color = Color3.fromRGB(120, 235, 90)}), W.wind, W.crack + .2, 24, true) end
		local wh = {W = W, hp = hp, o = o, draw = draw}
		whips[#whips + 1] = wh
		upd[#upd + 1] = draw
		return wh
	end
	for _, o in HITS do makeWhip(o) end

	-- point light: gather glow, flash per hit
	local lightHold = holderAt("WhipLight", G0 + up * H)
	local pl = Instance.new("PointLight"); pl.Color = NEON; pl.Range = 0; pl.Brightness = 0; pl.Shadows = false; pl.Parent = lightHold
	upd[#upd + 1] = function(t)
		local br = 1.6 * sm(t / HITS[1].tc) * (t < HITS[1].tc and 1 or 0)
		for i, w in whips do br += Kit.after(t, w.W.crack, i == 1 and 2.6 or 1.5, .2) end
		br += Kit.after(t, HITS[#HITS].tc + 1.0, 1.6, .25); pl.Brightness = math.min(br, 4.5); pl.Range = 10 + 18 * (math.min(br, 4.5) / 3.5)
		lightHold.CFrame = CFrame.new(hit and whips[1].hp or G0 + up * H)
	end

	-- ===== GATHER (0..0.45) at the caster =====
	local feet = floorH("Feet", G0)
	local feetUp = K:holder("FeetUp", CFrame.new(G0 + up * .5), Vector3.one * .3)
	local baseSpot = G0 + dirF * width * .3
	local baseH = floorH("WhipBase", baseSpot)
	local baseU = K:holder("WhipBaseUp", CFrame.new(baseSpot + up * .4), Vector3.one * .3)
	do
		local sc = width * .02
		K:window(E(L.absorb[7], feetUp, sc, {Color = NEON}), 0, CH, 80, true)
		K:window(E(L.absorb[3], feetUp, sc, {Color = GOLD}), .05, CH, 70, true)
		K:window(E(L.absorb[1], feetUp, sc, {Color = LIME}), .1, CH, 16, true)
		K:window(E(L.seeds[1], feetUp, width * .6, {Color = {{0, "ffe27a"}, {1, "7bd77f"}}, LightEmission = 1}), 0, CH, 60, true)
		K:burst(E(L.spikes[6], baseH, width * .7, {Color = EARTH}), 20, .04)
		K:burst(E(L.spikes[1], baseH, width * .25, {Color = EARTH}), 8, .04)
		K:burst(E(L.rocks[1], baseH, width * .5, {Color = EARTH}), 6, .04)
		K:burst(E(L.gcrack[5], feet, width * .08, {Color = {{0, "d8f5a0"}, {1, "7bd77f"}}, Brightness = 3}), 1, .04)
		K:burst(E(L.slam[4], feet, width * .15, {Color = LIME}), 1, .04)
	end
	flip("mud", baseU, width * 1.5, .05)
	flip("ground", feet, width * .9, .05, {flat = true})
	-- orbiting leaf ring that gathers and lifts as the first whip strikes
	do
		local NL = 16
		local orb = {}
		for i = 1, NL do orb[i] = cube("OrbLeaf", (i % 2 == 0) and G2 or G3) end
		local tEnd = HITS[1].tc + .1
		upd[#upd + 1] = function(t)
			for i, p in orb do
				if t > tEnd then HIDE(p) else
					local u = t / HITS[1].tc
					local a = i * (6.283 / NL) + t * 6
					local r = width * (1.15 - .55 * sm(u))
					local c = G0 + up * (H * (.25 + .6 * sm(u)))
					local pos = c + Vector3.new(math.cos(a), 0, math.sin(a)) * r + up * math.sin(a * 2 + i) * H * .08
					local s = (1 - sm((t - (HITS[1].tc - .15)) / .25)) * width * .2
					p.Size = Vector3.new(s, s * .15, s * .7)
					p.CFrame = CFrame.lookAt(pos, pos + Vector3.new(-math.sin(a), .3, math.cos(a))) * CFrame.Angles(0, 0, a)
					p.Transparency = s > .01 and 0 or 1
				end
			end
		end
	end

	-- ===== CHARGE-UP: root nest cracks out, seed core swells, aura column, ground pulses, then the whip springs out =====
	do
		local tcg = HITS[1].tc
		local core = cube("ChargeCore", WHITEHOT, Enum.Material.Neon)
		local sh1 = cube("ChargeShell", LIME, Enum.Material.Neon)
		local sh2 = cube("ChargeShell2", NEON, Enum.Material.Neon)
		local col1 = cube("AuraCol", LIME, Enum.Material.Neon)
		local col2 = cube("AuraCol2", NEON, Enum.Material.Neon)
		local planes = {}
		for i = 1, 4 do planes[i] = cube("AuraPlane", (i % 2 == 0) and LIME or WHITEHOT, Enum.Material.Neon) end
		local NR, NSG = 8, 10
		local roots = {}
		for r = 1, NR do
			local a = r * (6.283 / NR)
			local rad = Vector3.new(math.cos(a), 0, math.sin(a))
			local R0 = {rad = rad, ts = .08 + r * .04, segs = {}, tip = cube("RootTip", NEON, Enum.Material.Neon), hgt = H * (.8 + .5 * rng:NextNumber()), ph = rng:NextNumber(0, 6.28)}
			for i = 1, NSG do R0.segs[i] = cube("NestSeg", (i % 3 == 0) and MOSS or ((i % 2 == 0) and BARK or BARK2)) end
			roots[r] = R0
			local rh = floorH("NestBase" .. r, G0 + rad * width * 1.3)
			K:burst(E(L.spikes[6], rh, width * .35, {Color = EARTH}), 8, R0.ts)
			K:burst(E(L.rocks[1], rh, width * .2, {Color = EARTH}), 2, R0.ts)
		end
		local function rp(R0, s, t)
			local p0 = G0 + R0.rad * width * 1.3
			local p2 = G0 + up * R0.hgt + R0.rad * width * (.95 - .3 * sm(t / tcg))
			local p1 = p0 + up * R0.hgt * 1.2 + R0.rad * width * .2
			local a = p0:Lerp(p1, s):Lerp(p1:Lerp(p2, s), s)
			local sway = math.sin(s * 5 + t * 6 + R0.ph) * width * .08 * math.sin(math.pi * s)
			return a + Vector3.new(-R0.rad.Z, 0, R0.rad.X) * sway
		end
		local pulses = {}
		for _, tp in {.45, .9, 1.3} do
			local cs = {}
			for i = 1, 16 do cs[i] = cube("PulseCube", (i % 2 == 0) and LIME or WHITEHOT, Enum.Material.Neon) end
			pulses[#pulses + 1] = {t0 = tp, cs = cs}
			K:burst(E(L.gcrack[5], feet, width * .09, {Color = {{0, "d8f5a0"}, {1, "7bd77f"}}, Brightness = 3}), 1, tp)
			K:burst(E(L.slam[4], feet, width * .16, {Color = LIME}), 1, tp)
			K:burst(E(L.spikes[6], baseH, width * .4, {Color = EARTH}), 8, tp)
		end
		flip("moon", K:holder("MoonCol", CFrame.new(G0 + up * H * 1.2), Vector3.one * .3), H * 3.6, .12, {life = tcg + .4, z = 1, br = 2.2, tr = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(.15, .2), NumberSequenceKeypoint.new(.7, .3), NumberSequenceKeypoint.new(1, 1)})})
		flip("bark", K:holder("BarkRing", CFrame.new(G0 + up * H * .55), Vector3.one * .3), width * 3.6, .2, {life = 1.1, z = 2, br = 1.4, tr = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(.2, 0), NumberSequenceKeypoint.new(.75, 0), NumberSequenceKeypoint.new(1, 1)})})
		flip("snap", holderAt("LaunchFlash", src), width * 2.2, tcg - .17, {z = 2, br = .9})
		K:burst(E(L.slam[11], feetUp, width * .06, {Color = {{0, "f0ffd0"}, {1, "6cf078"}}, Brightness = 2}), 40, tcg - .17)
		shakes[#shakes + 1] = {tcg - .17, .5, .3}
		upd[#upd + 1] = function(t)
			local u = sm(t / (tcg - .05))
			if t < .12 or t > tcg + .45 then HIDE(core); HIDE(sh1); HIDE(sh2) else
				local sz = width * (.12 + .5 * u) * (1 + .15 * math.sin(t * 26)) * (1 - sm((t - tcg) / .4))
				local cf = CFrame.new(src)
				core.Size = Vector3.one * sz * .6; core.CFrame = cf * CFrame.Angles(t * 5, t * 7, 0); core.Transparency = sm((t - tcg) / .4)
				sh1.Size = Vector3.one * sz * 1.3; sh1.CFrame = cf * CFrame.Angles(-t * 4, t * 3, t * 2); sh1.Transparency = .55 + .45 * sm((t - tcg) / .4)
				sh2.Size = Vector3.one * sz * 1.9; sh2.CFrame = cf * CFrame.Angles(t * 2, -t * 5, t); sh2.Transparency = .8 + .2 * sm((t - tcg) / .4)
			end
			local al = sm((t - .15) / .2) * (1 - sm((t - tcg) / .2))
			if al <= .01 then HIDE(col1); HIDE(col2); for _, p in planes do HIDE(p) end else
				for i, p in planes do
					local wp = width * (1.7 - .6 * u)
					p.Size = Vector3.new(wp, H * (2.6 + .5 * math.sin(t * 5 + i)), wp * .03)
					p.CFrame = CFrame.new(G0 + up * H * 1.3) * CFrame.Angles(0, t * (i % 2 == 0 and 1.5 or -1.1) + i * .785, 0)
					p.Transparency = 1 - al * (.05 + .07 * u) * (.7 + .3 * math.sin(t * 9 + i * 2))
				end
				local ww = width * (1.5 - .5 * u)
				col1.Size = Vector3.new(ww, H * 3, ww); col1.CFrame = CFrame.new(G0 + up * H * 1.4) * CFrame.Angles(0, t * 2, 0); col1.Transparency = 1 - al * (.05 + .07 * u)
				col2.Size = Vector3.new(ww * .62, H * 3.2, ww * .62); col2.CFrame = CFrame.new(G0 + up * H * 1.5) * CFrame.Angles(0, -t * 3 + .785, 0); col2.Transparency = 1 - al * (.08 + .1 * u)
			end
			for _, R0 in roots do
				local g = bo((t - R0.ts) / .4)
				local fade = 1 - sm((t - (tcg + .05)) / .5)
				local sz = width * .1 * fade
				for i, p in R0.segs do
					local s = (i - .5) / NSG
					if g <= .02 or s > g or fade <= .01 then HIDE(p) else
						local pos = rp(R0, s, t); local nx = rp(R0, math.min(s + .03, 1), t)
						local q = sz * (1.2 - .6 * s)
						p.Size = Vector3.new(q, q, q * 2.2); p.CFrame = CFrame.lookAt(pos, nx); SHOW(p)
					end
				end
				if g <= .02 or fade <= .01 then HIDE(R0.tip) else
					local pos = rp(R0, math.min(g, 1), t)
					local q = sz * .8
					R0.tip.Size = Vector3.new(q, q, q * 1.4); R0.tip.CFrame = CFrame.new(pos); SHOW(R0.tip)
				end
			end
			for _, pl in pulses do
				local pu = (t - pl.t0) / .5
				for i, p in pl.cs do
					if pu < 0 or pu > 1 then HIDE(p) else
						local a = i * (6.283 / 16)
						local r = width * (.4 + 1.8 * (1 - (1 - pu) ^ 2))
						local q = width * .1 * (1 - pu * .6)
						p.Size = Vector3.new(q, q * .8, q * 1.8)
						local pos = G0 + up * .35 + Vector3.new(math.cos(a), 0, math.sin(a)) * r
						p.CFrame = CFrame.lookAt(pos, pos + Vector3.new(-math.sin(a), 0, math.cos(a)))
						p.Transparency = .1 + .9 * pu * pu
					end
				end
			end
		end
	end

	-- ===== IMPACT STACKS =====
	local fh, fhu
	if hit then fh = floorH("FoeFloor", P); fhu = K:holder("FoeBaseUp", CFrame.new(P + up * .4), Vector3.one * .3) end
	local function slam(t0, k)
		local sc = tw * .05 * k
		K:burst(E(L.slam[4], fh, tw * .2 * k, {Color = LIME}), 2, t0)
		K:burst(E(L.slam[6], fh, tw * .14 * k, {Color = {{0, "cfff90"}, {1, "3fd060"}}, Brightness = 2}), 2, t0)
		K:burst(E(L.slam[1], fh, tw * .1 * k, {Color = EARTH}), 2, t0)
		K:burst(E(L.slam[10], fh, tw * .12 * k, {Color = {{0, "dfffb0"}, {1, "7bd77f"}}}), 5, t0)
		K:burst(E(L.slam[9], fhu, sc * .9, {Color = EARTH}), 24, t0)
		K:burst(E(L.slam[8], fhu, sc * .9, {Color = EARTH}), 12, t0)
		K:burst(E(L.slam[7], fhu, sc * .3, {Color = {{0, "c8a878"}, {1, "5a4630"}}}), 14, t0)
		K:burst(E(L.slam[3], fhu, sc * .55, {Color = {{0, "c8a878"}, {1, "5a4630"}}, Brightness = 1}), 8, t0)
	end
	for i, w in whips do
		local o, tcr, hp = w.o, w.W.crack, w.hp
		local first = i == 1
		local crackHolder = holderAt("CrackAir" .. i, hp)
		flip("crack", crackHolder, math.max(tw, width) * 2.6 * o.k, tcr, {z = 1, br = 1.4})
		flip("snap", crackHolder, math.max(tw, width) * 2.7 * o.k, tcr, {z = 2, br = 1.1, rot = i * 25})
		flip(o.low and "katana" or "slashhit", crackHolder, math.max(tw, width) * (o.low and 3.2 or 3.6) * math.max(o.k, .6), tcr - .04, {z = 5, br = 1.3, rot = o.low and 80 * o.side or (35 * o.side + 15 * i)})
		if first then flip("crit", crackHolder, math.max(tw, width) * 2.4, tcr + .01, {z = 6, br = 1.2}) end
		if first then flip("snap", crackHolder, math.max(tw, width) * 2.0, tcr + .05, {z = 3, rot = 40, br = .9}) end
		if hit then
			local fu = holderAt("FoeChest" .. i, hp)
			flip("burst", fu, tw * 3.0 * o.k, tcr + .02, {z = 4, br = 1.3})
			if first then
				flip("thornwall", fh, tw * 1.7, tcr + .04, {br = 1.1})
				flip("mud", fh, tw * 2.2, tcr + .02)
				flip("ground", fh, tw * 1.6, tcr, {flat = true})
				flip("growth", fhu, tw * 2.6, tcr + .05, {br = 1.1})
				flip("roar", holderAt("RoarA", P + up * th * .4), tw * 3.2, tcr + .05, {z = 3, br = 1.1})
			elseif not o.low then
				flip("thornwall", fh, tw * 1.2, tcr + .04, {br = 1.1})
			else
				flip("ground", fh, tw * 1.2, tcr, {flat = true})
			end
			slam(tcr, 1.15 * o.k)
			K:burst(E(L.slam[11], fhu, tw * .07 * o.k, {Color = {{0, "f0ffd0"}, {1, "6cf078"}}, Brightness = 2.2}), math.floor(60 * o.k), tcr + .04)
			K:burst(E(L.gcrack[1], fh, tw * .08 * o.k, {Color = {{0, "dff7a0"}, {.25, "7bd77f"}, {.6, "3a281c"}, {1, "1c120a"}}}), 3, tcr)
			K:burst(E(L.gcrack[5], fh, tw * .13 * o.k, {Color = {{0, "e8ffb0"}, {1, "5fe36a"}}, Brightness = 4}), 2, tcr)
			K:burst(E(L.gcrack[12], fh, tw * .12 * o.k, {Color = {{0, "c8a878"}, {1, "5a4630"}}}), 8, tcr)
			K:burst(E(L.gcrack[9], fu, tw * .4 * o.k, {Color = {{0, "ffe27a"}, {1, "7bd77f"}}, Brightness = 3}), math.floor(24 * o.k), tcr)
			K:burst(E(L.flowers[1], fu, tw * 1.2 * o.k, {Color = Color3.fromRGB(120, 235, 90)}), 12, tcr + .05)
			K:burst(E(L.flowers[1], fu, tw * 1.2 * o.k, {Color = Color3.fromRGB(255, 226, 122)}), 6, tcr + .1)
			if first then
				K:burst(E(L.gcrack[3], fh, tw * .08, {Color = {{0, "3a281c"}, {1, "1c120a"}}}), 2, tcr)
				for n = 1, 5 do local a = n * 1.256 + .3; local ph = floorH("Spike" .. n, P + Vector3.new(math.cos(a), 0, math.sin(a)) * tw * .55)
					K:burst(E(L.spikes[6], ph, tw * .35, {Color = EARTH}), 6, tcr + .03 + n * .02); K:burst(E(L.spikes[5], ph, tw * .1, {Color = EARTH}), 1, tcr + .03 + n * .02) end
			end
		else
			local mh = floorH("MissEnd" .. i, Vector3.new(hp.X, floorY, hp.Z))
			flip("mud", mh, width * 2 * o.k, tcr)
			if first then flip("ground", mh, width * 1.2, tcr, {flat = true}) end
			K:burst(E(L.spikes[6], mh, width * .8 * o.k, {Color = EARTH}), 20, tcr)
		end
	end
	if hit then
		K:window(E(L.seeds[1], fhu, tw * .7, {Color = {{0, "ffe27a"}, {1, "7bd77f"}}, LightEmission = 1}), HITS[1].tc, lastRet, 55, true)
		K:window(E(L.flowers[1], K:holder("LeafRain", CFrame.new(P + up * th * 1.6), Vector3.one * .3), tw * 1.4, {Color = Color3.fromRGB(120, 235, 90)}), HITS[1].tc, lastRet, 14, true)

		-- ===== FOE RECOIL: clone swap (same trick as Root), jolts back + twists on every hit =====
		local foeModel
		if okT and tModel then
			local foe = {parts = {}}
			local ok, c = pcall(function() local ar = tModel.Archivable; tModel.Archivable = true; local cl = tModel:Clone(); tModel.Archivable = ar; return cl end)
			if ok and c then
				for _, d in c:GetDescendants() do
					if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("Humanoid") or d:IsA("Sound") or d:IsA("Highlight") or d:IsA("ParticleEmitter") or d:IsA("Animator") then pcall(function() d:Destroy() end)
					elseif d:IsA("BasePart") then d.Anchored = true; d.CanCollide = false; d.CanTouch = false; d.CanQuery = false; d.Massless = true; foe.parts[#foe.parts + 1] = {p = d, tr = d.Transparency} end
				end
				c.Name = "FoeRecoil"; c.Parent = K.folder
				foe.model = c; foe.base = c:GetPivot(); foeModel = c
				for _, e in foe.parts do HIDE(e.p) end
				local swapped = false
				local function swap(on)
					if swapped == on then return end
					swapped = on
					for _, e in foe.parts do if e.p.Parent then e.p.Transparency = on and e.tr or 1 end end
					for _, d in tModel:GetDescendants() do if d:IsA("BasePart") then pcall(function() d.LocalTransparencyModifier = on and 1 or 0 end) end end
				end
				local tEnd = HITS[#HITS].tc + 1.0
				upd[#upd + 1] = function(t)
					if t < HITS[1].tc or t > tEnd then swap(false); return end
					local lean, yaw, drop = 0, 0, 0
					for _, w in whips do
						local dt = t - w.W.crack
						if dt > 0 then
							local r = w.o.k * math.exp(-dt * 7) * sm(dt / .04)
							lean -= .24 * r; yaw += w.o.side * .12 * r + (w.o.side == 0 and .06 or 0) * r; drop -= th * .045 * r
						end
					end
					swap(true)
					local pullv = sm((t - (HITS[#HITS].tc - .2)) / .2) * (1 - sm((t - (HITS[#HITS].tc + .55)) / .3)); drop -= th * .09 * pullv; yaw += math.sin(t * 34) * .035 * pullv
					local off = CFrame.new(P) * CFrame.new(0, drop, 0) * CFrame.Angles(0, yaw, 0) * CFrame.fromAxisAngle(sideV, lean) * CFrame.new(-P)
					foe.model:PivotTo(off * foe.base)
				end
				K.folder.Destroying:Connect(function() swapped = true; swap(false) end)
			end
		end
		-- ===== FOE REACTIONS =====
		-- green flash on the foe per hit
		if okT then
			local hl = Instance.new("Highlight")
			hl.Adornee = foeModel or tModel; hl.FillColor = NEON; hl.OutlineColor = WHITEHOT; hl.DepthMode = Enum.HighlightDepthMode.Occluded
			hl.FillTransparency = 1; hl.OutlineTransparency = 1; hl.Parent = K.folder
			upd[#upd + 1] = function(t)
				local e = 0
				for _, w in whips do e += Kit.after(t, w.W.crack, 1, .14) end
				hl.FillTransparency = 1 - math.clamp(e * .5, 0, .55)
				hl.OutlineTransparency = 1 - math.clamp(e, 0, 1)
			end
		end
		-- thorns stuck in the foe (pop in, hold, shrink away)
		do
			local aBase = math.atan2(-dirF.Z, -dirF.X)
			local list = {}
			for i, w in whips do
				for n = 1, 5 do
					local a = aBase + rng:NextNumber(-1.1, 1.1)
					list[#list + 1] = {p = cube("StuckThorn", THORN), ts = w.W.crack + .02 + n * .008, a = a, y = rng:NextNumber(.15, .85), L = rng:NextNumber(.9, 1.3)}
				end
			end
			upd[#upd + 1] = function(t)
				for _, s in list do
					local u = bo((t - s.ts) / .1)
					local fade = 1 - sm((t - (HITS[#HITS].tc + 1.6)) / .8)
					if t < s.ts or fade <= .01 then HIDE(s.p) else
						local rad = Vector3.new(math.cos(s.a), 0, math.sin(s.a))
						local base = P + up * th * s.y + rad * tw * .38
						local len = tw * .4 * s.L * u * fade
						local ax = (rad + up * .2).Unit
						s.p.Size = Vector3.new(tw * .07, tw * .07, math.max(len, .05))
						s.p.CFrame = CFrame.lookAt(base + ax * len / 2, base + ax * len)
						SHOW(s.p)
					end
				end
			end
		end
		-- living vine helix: 3 chunky thorned strands twist up the foe, tighten with a crunch, glowing sap pulses run up them
		do
			local NST, NS = 3, 30
			local strands = {}
			for st = 1, NST do
				local S = {segs = {}, th = {}, lv = {}, ph = st * 2.094}
				for i = 1, NS do
					S.segs[i] = cube("HelixSeg", (i % 4 == 0) and MOSS or ((i % 2 == 0) and BARK or BARK2))
					if i % 2 == 0 then S.th[#S.th + 1] = {p = cube("HelixThorn", THORN), i = i} end
					if i % 5 == 3 then S.lv[#S.lv + 1] = {p = cube("HelixLeaf", (i % 2 == 0) and G2 or G3), i = i} end
				end
				S.sap = cube("HelixSap", NEON, Enum.Material.Neon)
				strands[st] = S
			end
			local c0 = HITS[2].tc - .1
			flip("roots", K:holder("RootsDome", CFrame.new(P + up * th * .5), Vector3.one * .3), tw * 3.4, c0, {z = 2, br = 1.1, life = 2.2})
			local sqz = HITS[4].tc
			local function cpos(S, s, t)
				local sq = 1 - .22 * sm((t - sqz) / .12) * (1 - sm((t - sqz - .35) / .3))
				local r = tw * .55 * sq * (1 + .08 * math.sin(s * 14 + t * 6))
				local ang = S.ph + s * 6.283 * 1.8 + t * 1.1
				return P + up * (s * th * 1.0 + .3) + Vector3.new(math.cos(ang), 0, math.sin(ang)) * r, ang
			end
			K:burst(E(L.slam[11], fhu, tw * .07, {Color = {{0, "f0ffd0"}, {1, "6cf078"}}, Brightness = 2.2}), 40, sqz)
			K:burst(E(L.gcrack[9], fhu, tw * .4, {Color = {{0, "ffe27a"}, {1, "7bd77f"}}, Brightness = 3}), 24, sqz)
			upd[#upd + 1] = function(t)
				local g = sm((t - c0) / .55)
				local fade = 1 - sm((t - (lastRet - .1)) / .7)
				local sz = width * .22 * fade
				for _, S in strands do
					for i, p in S.segs do
						local s = (i - .5) / NS
						if g <= 0 or s > g or fade <= .01 then HIDE(p) else
							local pos = cpos(S, s, t)
							local nx = cpos(S, math.min(s + .02, 1), t)
							p.Size = Vector3.new(sz, sz, sz * 2.0)
							p.CFrame = CFrame.lookAt(pos, nx)
							SHOW(p)
						end
					end
					for _, x in S.th do
						local s = (x.i - .5) / NS
						if g <= 0 or s > g or fade <= .01 then HIDE(x.p) else
							local pos, ang = cpos(S, s, t)
							local rad = Vector3.new(math.cos(ang), 0, math.sin(ang))
							x.p.Size = Vector3.new(sz * .38, sz * .38, sz * 1.5)
							x.p.CFrame = CFrame.lookAt(pos + rad * sz * .6, pos + rad * sz * 2.4 + up * sz * .4)
							SHOW(x.p)
						end
					end
					for _, x in S.lv do
						local s = (x.i - .5) / NS
						if g <= 0 or s > g or fade <= .01 then HIDE(x.p) else
							local pos, ang = cpos(S, s, t)
							local rad = Vector3.new(math.cos(ang), 0, math.sin(ang))
							x.p.Size = Vector3.new(sz * 1.8, sz * .18, sz * 1.3)
							x.p.CFrame = CFrame.lookAt(pos + rad * sz * .9, pos + rad * sz * 2 + up * sz * 1.2) * CFrame.Angles(0, 0, ang)
							SHOW(x.p)
						end
					end
					local ss = ((t * .8 + S.ph) % 1) * g
					if g <= 0 or fade <= .01 then HIDE(S.sap) else
						local pos = cpos(S, ss, t)
						local q = sz * .85
						S.sap.Size = Vector3.new(q, q, q); S.sap.CFrame = CFrame.new(pos) * CFrame.Angles(t * 6, t * 4, 0); SHOW(S.sap)
					end
				end
			end
		end
		-- -- ground spikes erupting around the foe on the first hit
		do
			local list = {}
			for i = 1, 10 do
				local a = i * 0.628 + .2
				local r = tw * (.7 + .4 * (i % 2))
				local ht = th * ((i % 3 == 0) and .85 or .55)
				list[i] = {lo = cube("SpikeLo", BARK), hi = cube("SpikeHi", MOSS), tip = cube("SpikeTip", NEON, Enum.Material.Neon), a = a, r = r, ht = ht, ts = HITS[1].tc + .06 + i * .025}
			end
			upd[#upd + 1] = function(t)
				for _, s in list do
					local u = bo((t - s.ts) / .15) * (1 - sm((t - (HITS[3].tc + .5)) / .4))
					if t < s.ts or u <= .01 then HIDE(s.lo); HIDE(s.hi); HIDE(s.tip) else
						local rad = Vector3.new(math.cos(s.a), 0, math.sin(s.a))
						local base = P + rad * s.r
						local ax = (up + rad * .3).Unit
						local len = s.ht * u
						local w0 = tw * .16
						s.lo.Size = Vector3.new(w0, w0, len * .6); s.lo.CFrame = CFrame.lookAt(base + ax * len * .3, base + ax * len); SHOW(s.lo)
						s.hi.Size = Vector3.new(w0 * .55, w0 * .55, len * .4); s.hi.CFrame = CFrame.lookAt(base + ax * len * .8, base + ax * len); SHOW(s.hi)
						s.tip.Size = Vector3.new(w0 * .4, w0 * .4, w0 * .6); s.tip.CFrame = CFrame.lookAt(base + ax * len, base + ax * (len + 1)); SHOW(s.tip)
					end
				end
			end
		end
		-- voxel shockwave rings (2 on the first hit, 1 on hits 2-3)
		do
			local function ring(t0, rmax, n, col)
				local cs = {}
				for i = 1, n do cs[i] = cube("RingCube", col, Enum.Material.Neon) end
				upd[#upd + 1] = function(t)
					local u = (t - t0) / .55
					for i, p in cs do
						if u < 0 or u > 1 then HIDE(p) else
							local a = i * (6.283 / n)
							local r = tw * .3 + rmax * (1 - (1 - u) ^ 2)
							local s = width * .12 * (1 - u * .6)
							p.Size = Vector3.new(s, s * .8, s * 1.8)
							local pos = P + up * .35 + Vector3.new(math.cos(a), 0, math.sin(a)) * r
							p.CFrame = CFrame.lookAt(pos, pos + Vector3.new(-math.sin(a), 0, math.cos(a)))
							p.Transparency = .1 + .9 * u * u
						end
					end
				end
			end
			ring(HITS[1].tc, tw * 3.4, 22, LIME)
			ring(HITS[1].tc + .1, tw * 2.2, 18, WHITEHOT)
			ring(HITS[2].tc, tw * 2.4, 18, NEON)
			ring(HITS[3].tc, tw * 2.4, 18, NEON)
		end
		-- ===== CRAZY PASS: finisher ring, ground vines, thorn rain, carnivorous bloom =====
		local tF = HITS[#HITS].tc
		do
			local n = 30
			local cs = {}
			for i = 1, n do cs[i] = cube("BigRing", (i % 2 == 0) and LIME or WHITEHOT, Enum.Material.Neon) end
			upd[#upd + 1] = function(t)
				local u = (t - tF) / .7
				for i, p in cs do
					if u < 0 or u > 1 then HIDE(p) else
						local a = i * (6.283 / n)
						local r = tw * .3 + tw * 6 * (1 - (1 - u) ^ 2)
						local s = width * .2 * (1 - u * .6)
						p.Size = Vector3.new(s, s * .9, s * 2)
						local pos = P + up * .4 + Vector3.new(math.cos(a), 0, math.sin(a)) * r
						p.CFrame = CFrame.lookAt(pos, pos + Vector3.new(-math.sin(a), 0, math.cos(a)))
						p.Transparency = .1 + .9 * u * u
					end
				end
			end
		end
		K:burst(E(L.slam[4], fh, tw * .4, {Color = WHITEHOT}), 2, tF + .02)
		flip("growth", fhu, tw * 3.4, tF + .05, {br = 1.2})
		flip("roar", holderAt("RoarB", P + up * th * .4), tw * 4.2, tF + .02, {z = 3, br = 1.2})
		do
			local NV, NS2 = 8, 14
			local vines = {}
			for v = 1, NV do
				local a = v * (6.283 / NV) + .2
				local rad = Vector3.new(math.cos(a), 0, math.sin(a))
				local ts = tF - .3 + v * .03
				local vh = floorH("VineBase" .. v, P + rad * tw * 1.1)
				K:burst(E(L.spikes[6], vh, tw * .4, {Color = EARTH}), 10, ts)
				K:burst(E(L.rocks[1], vh, tw * .25, {Color = EARTH}), 3, ts)
				local segs2, th2 = {}, {}
				for i = 1, NS2 do
					segs2[i] = cube("VineSeg", (i % 3 == 0) and MOSS or ((i % 2 == 0) and BARK or BARK2))
					if i % 3 == 1 then th2[#th2 + 1] = {p = cube("VineThorn", THORN), i = i} end
				end
				vines[v] = {rad = rad, ts = ts, segs = segs2, th = th2, hgt = th * (.55 + .5 * rng:NextNumber()), ph = rng:NextNumber(0, 6.28)}
			end
			local function vp(V, s, t)
				local pull = sm((t - tF + .1) / .15) * (1 - sm((t - tF - .6) / .35))
				local p0 = P + V.rad * tw * 1.1
				local p2 = P + up * (V.hgt * (1 - .45 * pull)) + V.rad * tw * (.38 - .1 * pull)
				local p1 = p0 + up * V.hgt * 1.5 - V.rad * tw * .1
				local a = p0:Lerp(p1, s):Lerp(p1:Lerp(p2, s), s)
				local sway = math.sin(s * 6 + t * 7 + V.ph) * tw * .12 * (1 - pull) * math.sin(math.pi * s)
				return a + Vector3.new(-V.rad.Z, 0, V.rad.X) * sway
			end
			local tEndV = tF + 1.0
			upd[#upd + 1] = function(t)
				for _, V in vines do
					local g = bo((t - V.ts) / .35)
					local fade = 1 - sm((t - tEndV) / .7)
					local sz = tw * .17 * fade
					for i, p in V.segs do
						local s = (i - .5) / NS2
						if g <= .02 or s > g or fade <= .01 then HIDE(p) else
							local pos = vp(V, s, t); local nx = vp(V, math.min(s + .03, 1), t)
							local q = sz * (1.1 - .55 * s)
							p.Size = Vector3.new(q, q, q * 2.2)
							p.CFrame = CFrame.lookAt(pos, nx)
							SHOW(p)
						end
					end
					for _, x in V.th do
						local s = (x.i - .5) / NS2
						if g <= .02 or s > g or fade <= .01 then HIDE(x.p) else
							local pos = vp(V, s, t)
							local o2 = Vector3.new(pos.X - P.X, 0, pos.Z - P.Z); o2 = o2.Magnitude > .05 and o2.Unit or V.rad
							x.p.Size = Vector3.new(sz * .3, sz * .3, sz * 1.1)
							x.p.CFrame = CFrame.lookAt(pos + o2 * sz * .5, pos + o2 * sz * 2 + up * sz * .5)
							SHOW(x.p)
						end
					end
				end
			end
		end
		do
			local NT = 36
			local ths = {}
			local t0r = tF + .08
			for i = 1, NT do
				local a = rng:NextNumber(0, 6.283)
				local rr = tw * rng:NextNumber(.9, 2.3)
				local q = P + Vector3.new(math.cos(a), 0, math.sin(a)) * rr
				local nt = (i % 2 == 0) and cube("RainLeaf", G2) or cube("RainLeaf", MOSS)
				local r = {p = nt, q = q, ts = t0r + rng:NextNumber(0, .25), Tf = rng:NextNumber(.75, 1.0), pk = th * rng:NextNumber(2.2, 3.6), s0 = P + up * th * .5, a = a}
				ths[i] = r
				if i % 4 == 0 then
					local hh = floorH("RainDust" .. i, q)
					K:burst(E(L.spikes[6], hh, tw * .25, {Color = EARTH}), 6, r.ts + r.Tf)
					K:burst(E(L.spikes[5], hh, tw * .08, {Color = EARTH}), 1, r.ts + r.Tf)
				end
			end
			upd[#upd + 1] = function(t)
				for _, r in ths do
					local u = (t - r.ts) / r.Tf
					local fade = 1 - sm((t - (HITS[#HITS].tc + 1.9)) / .8)
					if u < 0 or fade <= .01 then HIDE(r.p) else
						local sz = tw * .09 * fade
						r.p.Size = Vector3.new(sz * 3, sz * .35, sz * 2)
						if u < 1 then
							local pos = r.s0 + (r.q - r.s0) * u + up * (4 * r.pk * u * (1 - u)) + Vector3.new(math.sin(u * 9 + r.a) * sz, 0, math.cos(u * 9 + r.a) * sz)
							r.p.CFrame = CFrame.new(pos) * CFrame.Angles(u * 11 + r.a, u * 7, u * 9)
						else
							r.p.CFrame = CFrame.new(r.q + up * sz * .2) * CFrame.Angles(0, r.a * 3, 0)
						end
						SHOW(r.p)
					end
				end
			end
		end
		do
			-- giant snapping flytrap: two toothed lobes rise behind the foe, swing wide, BITE shut over it, then burst apart
			local tB0, tOpen, tBite, tBurst = tF + .1, tF + .4, tF + .75, tF + 1.0
			local H0 = P + dirF * tw * .85
			local back = -dirF
			local LJ, HJ = tw * 2.1, th * 1.5
			local NU, NV = 6, 4
			local lobes = {}
			for sgn = -1, 1, 2 do
				local lb = {s = sgn, cells = {}, teeth = {}, veins = {}}
				for iu = 1, NU do
					for iv = 1, NV do
						lb.cells[#lb.cells + 1] = {p = cube("TrapCell", ((iu + iv) % 2 == 0) and Color3.fromRGB(50, 150, 70) or Color3.fromRGB(86, 196, 92)), u = (iu - .5) / NU, v = (iv - .5) / NV, vel = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(.2, 1.2), rng:NextNumber(-1, 1))}
					end
				end
				for k = 1, 9 do lb.teeth[k] = {p = cube("TrapTooth", THORN), v = (k - .5) / 9, vel = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(.2, 1.2), rng:NextNumber(-1, 1))} end
				for iu = 2, NU, 2 do lb.veins[#lb.veins + 1] = {p = cube("TrapVein", NEON, Enum.Material.Neon), u = (iu - .5) / NU} end
				lobes[#lobes + 1] = lb
			end
			local function hprof(u) return math.sin(math.pi * (.12 + .76 * u)) end
			local bh = K:holder("TrapBurst", CFrame.new(P + up * th * .6), Vector3.one * .3)
			flip("burst", bh, tw * 3.0, tBite + .05, {z = 4, br = 1.2})
			slam(tBite + .04, .9)
			K:burst(E(L.slam[11], bh, tw * .07, {Color = {{0, "f0ffd0"}, {1, "6cf078"}}, Brightness = 2.2}), 60, tBite + .05)
			shakes[#shakes + 1] = {tBite, 1.8, .4}
			flip("burst", bh, tw * 3.6, tBurst, {z = 4, br = 1.3, color = Color3.fromRGB(255, 226, 160)})
			K:burst(E(L.flowers[1], bh, tw * 1.7, {Color = Color3.fromRGB(255, 226, 122)}), 22, tBurst)
			K:burst(E(L.flowers[1], bh, tw * 1.5, {Color = Color3.fromRGB(120, 235, 90)}), 22, tBurst + .03)
			K:burst(E(L.gcrack[9], bh, tw * .5, {Color = {{0, "ffe27a"}, {1, "7bd77f"}}, Brightness = 3}), 36, tBurst)
			K:burst(E(L.slam[11], bh, tw * .08, {Color = {{0, "fff0d0"}, {1, "7bd77f"}}, Brightness = 2}), 60, tBurst)
			local function theta(t)
				if t < tBite then return 1.25 + .05 * math.sin(t * 9) end
				return 1.25 - 1.19 * sm((t - tBite) / .07)
			end
			upd[#upd + 1] = function(t)
				local lt = t - tB0
				local bursting = t >= tBurst
				local dt = t - tBurst
				if lt < 0 or dt > .65 then
					for _, lb in lobes do
						for _, c in lb.cells do HIDE(c.p) end
						for _, c in lb.teeth do HIDE(c.p) end
						for _, c in lb.veins do HIDE(c.p) end
					end
					return
				end
				local g = sm(lt / .3)
				local th_ = theta(t)
				local sc = bursting and (1 - sm(dt / .6)) or 1
				for _, lb in lobes do
					local a = CFrame.fromAxisAngle(up, lb.s * th_):VectorToWorldSpace(back)
					local out = up:Cross(a) * lb.s
					local function pt(u, v)
						local hp = hprof(u)
						return H0 + a * (LJ * u) + up * (HJ * g * v * hp) + out * (tw * .35 * math.sin(math.pi * u) + tw * .05)
					end
					for _, c in lb.cells do
						local pos = pt(c.u, c.v)
						local hp = hprof(c.u)
						local csz = Vector3.new(LJ / NU * 1.2, math.max(HJ * g / NV * hp * 1.2, .05), tw * .09)
						if bursting then
							pos = pos + c.vel * dt * tw * 4 + up * (dt * th * 2 - dt * dt * th * 8)
							c.p.Size = csz * math.max(sc, .02)
							c.p.CFrame = CFrame.new(pos) * CFrame.Angles(dt * 8 * c.vel.X, dt * 7 * c.vel.Z, dt * 5)
						else
							c.p.Size = csz
							c.p.CFrame = CFrame.lookAt(pos, pos + out)
						end
						c.p.Transparency = (bursting and sc <= .02) and 1 or 0
					end
					for _, c in lb.teeth do
						local pos = H0 + a * LJ + up * (HJ * g * hprof(1) * c.v) + out * tw * .05
						local tsz = Vector3.new(tw * .1, tw * .1, tw * .45)
						if bursting then
							pos = pos + c.vel * dt * tw * 4 + up * (dt * th * 2 - dt * dt * th * 8)
							c.p.Size = tsz * math.max(sc, .02)
							c.p.CFrame = CFrame.new(pos) * CFrame.Angles(dt * 8, dt * 6 * c.vel.Z, 0)
						else
							c.p.Size = tsz
							c.p.CFrame = CFrame.lookAt(pos - out * tw * .1, pos - out * tw * .4 + a * .15)
						end
						c.p.Transparency = (bursting and sc <= .02) and 1 or 0
					end
					for _, c in lb.veins do
						if bursting then HIDE(c.p) else
							local pos = pt(c.u, .5) + out * tw * .06
							local q = tw * .11
							c.p.Size = Vector3.new(q, q, q * 1.5); c.p.CFrame = CFrame.lookAt(pos, pos + a); SHOW(c.p)
						end
					end
				end
			end
		end
		-- ===== PLANTS, TREES AND FLOWERS GROW WHEREVER A HIT LANDS =====
		do
			local PET = {Color3.fromRGB(255, 150, 190), Color3.fromRGB(255, 226, 122), Color3.fromRGB(255, 255, 255), Color3.fromRGB(190, 160, 255)}
			local list = {}
			local tEndS = HITS[#HITS].tc + 2.6
			for i, w in whips do
				for j = 1, 3 do
					local a = rng:NextNumber(0, 6.283)
					local r = tw * rng:NextNumber(.75, 1.5)
					local S = {kind = j, ts = w.W.crack + .08 + j * .06, sc = math.max(w.o.k, .6), base = Vector3.new(P.X + math.cos(a) * r, P.Y, P.Z + math.sin(a) * r), ph = rng:NextNumber(0, 6.28), p = {}}
					if j == 1 then
						S.p.stem = cube("SStem", MOSS); S.p.core = cube("SCore", GOLD, Enum.Material.Neon)
						local pc = PET[rng:NextInteger(1, 4)]
						for k = 1, 4 do S.p["pet" .. k] = cube("SPetal", pc) end
					elseif j == 2 then
						S.p.trunk = cube("STrunk", BARK2); S.p.c1 = cube("SCrown", MOSS); S.p.c2 = cube("SCrown", G2); S.p.c3 = cube("SCrown", G3)
					else
						for k = 1, 3 do S.p["b" .. k] = cube("SBlade", (k % 2 == 0) and G2 or MOSS) end
					end
					list[#list + 1] = S
				end
			end
			local function drawS(S, t)
				local a = t - S.ts
				if a < 0 then return end
				local u = bo(a / .4)
				local fade = 1 - sm((t - tEndS) / .8)
				if fade <= .01 then
					if not S.gone then S.gone = true; for _, p in S.p do HIDE(p) end end
					return
				end
				if S.static and fade >= .99 then return end
				S.static = (u >= .999 and fade >= .99)
				local s = tw * .38 * S.sc * fade
				local b = S.base
				if S.kind == 1 then
					local h = math.max(s * 1.2 * u, .05)
					S.p.stem.Size = Vector3.new(s * .09, h, s * .09); S.p.stem.CFrame = CFrame.new(b + up * h / 2)
					local top = b + up * h
					for k = 1, 4 do
						local ang = k * 1.571 + S.ph
						local dir = Vector3.new(math.cos(ang), 0, math.sin(ang))
						local pp = S.p["pet" .. k]
						pp.Size = Vector3.new(s * .3 * u + .02, s * .05, s * .22 * u + .02)
						pp.CFrame = CFrame.lookAt(top + dir * s * .18 * u + up * s * .04, top + dir * s * .5 + up * s * .2)
					end
					S.p.core.Size = Vector3.one * (s * .13 * u + .02); S.p.core.CFrame = CFrame.new(top + up * s * .06)
				elseif S.kind == 2 then
					local h = math.max(s * 1.7 * u, .05)
					S.p.trunk.Size = Vector3.new(s * .14, h, s * .14); S.p.trunk.CFrame = CFrame.new(b + up * h / 2)
					S.p.c1.Size = Vector3.one * (s * .9 * u + .02); S.p.c1.CFrame = CFrame.new(b + up * (h + s * .15))
					S.p.c2.Size = Vector3.one * (s * .65 * u + .02); S.p.c2.CFrame = CFrame.new(b + up * (h + s * .6) + Vector3.new(s * .12, 0, 0))
					S.p.c3.Size = Vector3.one * (s * .4 * u + .02); S.p.c3.CFrame = CFrame.new(b + up * (h + s * 1.0) - Vector3.new(s * .08, 0, 0))
				else
					for k = 1, 3 do
						local ang = k * 2.094 + S.ph
						local lean = Vector3.new(math.cos(ang), 0, math.sin(ang)) * .4
						local ax = (up + lean).Unit
						local len = math.max(s * .7 * u, .05)
						S.p["b" .. k].Size = Vector3.new(s * .06, s * .06, len)
						S.p["b" .. k].CFrame = CFrame.lookAt(b + ax * len / 2, b + ax * len)
					end
				end
				for _, p in S.p do SHOW(p) end
			end
			upd[#upd + 1] = function(t) for _, S in list do drawS(S, t) end end
		end
		-- light pillar at the first hit
		do
			local pil = cube("Pillar", LIME, Enum.Material.Neon)
			local core = cube("PillarCore", WHITEHOT, Enum.Material.Neon)
			upd[#upd + 1] = function(t)
				local u = (t - HITS[1].tc) / .7
				if u < 0 or u > 1 then HIDE(pil); HIDE(core) else
					local wdt = tw * .55 * (1 - .6 * u)
					pil.Size = Vector3.new(wdt, th * 3.2, wdt); pil.CFrame = CFrame.new(P + up * th * 1.6); pil.Transparency = .45 + .55 * sm(u)
					core.Size = Vector3.new(wdt * .4, th * 3.4, wdt * .4); core.CFrame = CFrame.new(P + up * th * 1.7); core.Transparency = .2 + .8 * sm(u * 1.2)
				end
			end
		end
	end

	-- ===== SOUND: one cue per visible event (approved "one flowing sound" method) =====
	do
		local okS, V = pcall(function() return not ctx.manual and not ctx.mute and require(game:GetService("ReplicatedStorage"):WaitForChild("Presentation"):WaitForChild("SFX"):WaitForChild("VoxelMoveSFX", 2)) or nil end)
		V = (okS and V and V.Thornwhip) and V or nil
		local function sfx(t, name, pos) K:at(t - .07, function() if V then V.play(name, pos) end end) end
		if V then task.defer(function() pcall(V.preload, V.Thornwhip) end) end
		-- charge-up
		sfx(.05, "ThRoots", G0); sfx(.18, "ThCore", G0)
		for _, pt in {.45, .9, 1.3} do sfx(pt, "ThPulse", G0) end
		sfx(HITS[1].tc - .2, "ThLaunch", G0)
		-- every whip: wind-up, crack, thorns stick, foe flinch, leaf burst, little plants pop up
		for i, o in HITS do
			sfx(o.tc - (o.big and .45 or .22), o.big and "ThWindBig" or "ThWind", G0)
			sfx(o.tc, o.big and "ThCrackBig" or (o.low and "ThSweep" or "ThCrack"), P)
			sfx(o.tc + .02, "ThFlinch", P); sfx(o.tc + .03, "ThThornStick", P); sfx(o.tc + .04, "ThBurst", P)
			sfx(o.tc + .14, "ThSprout", P + sideV * (i % 2 == 0 and 1 or -1) * tw * .6)
		end
		sfx(HITS[1].tc, "ThPillar", P); sfx(HITS[1].tc + .08, "ThRing", P); sfx(HITS[1].tc + .1, "ThSpikes", P)
		-- vine helix, then the squeeze
		sfx(HITS[2].tc - .1, "ThHelix", P); sfx(HITS[4].tc, "ThSqueeze", P)
		-- finisher: ground vines, slam ring, leaf storm, leaf rain, foe pulled down, flytrap rise/open/bite/burst, plants fade
		local tFs = HITS[#HITS].tc
		sfx(tFs - .3, "ThVines", P); sfx(tFs + .05, "ThRoar", P); sfx(tFs + .06, "ThRing", P)
		sfx(tFs + .2, "ThPull", P); sfx(tFs + .1, "ThTrapOpen", P); sfx(tFs + .6, "ThRain", P)
		sfx(tFs + .75, "ThBite", P); sfx(tFs + 1.0, "ThTrapBurst", P); sfx(tFs + 2.4, "ThFade", P)
	end

	K:every(function(t)
		clock = t
		for _, fn in upd do fn(t) end
	end)
	return K:run()
end
return M
