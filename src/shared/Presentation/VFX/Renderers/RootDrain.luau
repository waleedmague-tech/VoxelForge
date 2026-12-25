--!nonstrict
-- ROOT "Thornbind" v2 (leaf tier 2 drain, element-shared). Cracks + thorned voxel roots erupt toward the foe, a root cage slams up round it, the foe's life flows back as ribbons, the caster blooms, roots sink away.
-- Sources: ATV Suna Spikes, VfxInstance rocks / flowers / seeds, VFX/Folder/HealAoe; SSV VFX Objects/Absorb; RVS groundcrack, WaterSlam (RootLayers).
local Kit = require(script.Parent:WaitForChild("MoveKit"))
local L = require(script:WaitForChild("RootLayers"))
for _, g in L do Kit.expand(g) end
for _, r in L.gcrack do if r.n:find("Spec") then r.p.Lifetime = {.6, 1.2} elseif r.n:find("Smoke") then r.p.Lifetime = {.9, 1.5} elseif r.n:find("Shad") then r.p.Lifetime = {1.8, 2.2} end end
for _, r in L.seeds do r.p.Lifetime = {.6, 1.2} end
local M = {}
M.T = {rel = .5, hit = 1.0, sq = 1.6, drain0 = 1.65, drain1 = 2.5, heal = 2.15, sink0 = 2.6, sink1 = 3.05, life = 3.4}
local T = M.T
do
	local base = Kit.preloader({L.spikes, L.spikes2, L.rocks, L.flowers, L.seeds, L.heal, L.absorb, L.gcrack, L.slam}, {0, 0})
	local primed = false
	M.preload = function()
		if not primed then
			primed = true
			pcall(function() local V = require(game:GetService("ReplicatedStorage"):WaitForChild("Presentation"):WaitForChild("SFX"):WaitForChild("VoxelMoveSFX", 2)); V.preload(V.Root or {}) end)
		end
		return base()
	end
end
local BARK, BARK2, MOSS = Color3.fromRGB(150, 110, 76), Color3.fromRGB(108, 78, 54), Color3.fromRGB(82, 150, 84)
local G2, G3, THORN = Color3.fromRGB(104, 198, 120), Color3.fromRGB(150, 226, 140), Color3.fromRGB(238, 226, 190)
local GOLD, LIME, EARTH, CREAM = Color3.fromRGB(255, 226, 122), Color3.fromRGB(170, 236, 120), Color3.fromRGB(190, 150, 100), Color3.fromRGB(255, 246, 220)
local PETALS = {Color3.fromRGB(255, 143, 192), Color3.fromRGB(255, 216, 74), Color3.fromRGB(255, 244, 248), Color3.fromRGB(201, 168, 255), Color3.fromRGB(255, 154, 74)}
local function sm(u) u = math.clamp(u, 0, 1); return u * u * (3 - 2 * u) end
local function backOut(u) u = math.clamp(u, 0, 1); local c1 = 2.2; return 1 + (c1 + 1) * (u - 1) ^ 3 + c1 * (u - 1) ^ 2 end
local function bell(t, a, b, c, d) return sm((t - a) / (b - a)) * (1 - sm((t - c) / (d - c))) end

function M.play(parent, ctx)
	local K, keep = Kit.new(parent, ctx, {name = "Root", life = T.life})
	if not K then return keep end
	task.defer(M.preload)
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
	local PF = Vector3.new(P.X, floorY, P.Z)
	local flat = PF - G0; flat = Vector3.new(flat.X, 0, flat.Z)
	local dist = math.max(flat.Magnitude, 1)
	local dirF = flat.Magnitude > .01 and flat.Unit or Vector3.new(f.dir.X, 0, f.dir.Z).Unit
	local sideV = dirF:Cross(up)
	local reach = hit and 1 or .6
	local function cube(name, col, mat) local p = K:holder(name, CFrame.new(G0), Vector3.one * .2); p.Material = mat or Enum.Material.SmoothPlastic; p.Color = col; p.Transparency = 1; return p end
	local function floorH(name, pos) return K:holder(name, CFrame.new(pos.X, floorY + .15, pos.Z), Vector3.one * .3) end
	local clock = 0
	local rng = Random.new(21)

	local shakes = {}
	local function addShake(t0, amp, dur) shakes[#shakes + 1] = {t0 = t0, amp = amp, dur = dur} end
	if not ctx.manual then
		local RS = game:GetService("RunService")
		local bind = "RootShake" .. tostring(math.random(1, 1e6))
		RS:BindToRenderStep(bind, Enum.RenderPriority.Camera.Value + 2, function()
			local cam = workspace.CurrentCamera
			if not cam then return end
			local a = 0
			for _, s in shakes do local u = (clock - s.t0) / s.dur; if u > 0 and u < 1 then a += s.amp * (1 - u) ^ 2 end end
			if a > .002 then local n = os.clock() * 38; cam.CFrame = cam.CFrame * CFrame.Angles(math.noise(n, 1.3) * a * .018, math.noise(2.7, n) * a * .018, math.noise(n, n + 9) * a * .01) end
		end)
		K.folder.Destroying:Connect(function() pcall(function() RS:UnbindFromRenderStep(bind) end) end)
	end
	addShake(T.hit, 1.0, .5); addShake(T.sq, .7, .4); addShake(T.heal, .35, .4); addShake(T.rel + .1, .25, .3)

	local function newChain(n, o)
		local ch = {n = n, segs = {}, thorns = {}, buds = {}}
		for k = 1, n do
			local u = (k - .5) / n
			local col = (u > (o.tip or .62)) and ((k % 2 == 0) and G2 or G3) or (((k % 4 == 0) and MOSS) or ((k % 3 == 0) and BARK2 or BARK))
			ch.segs[k] = {p = cube("RootSeg", col), u = u}
		end
		for k = 2, n - 1, o.thornEvery or 2 do ch.thorns[#ch.thorns + 1] = {p = cube("Thorn", THORN), u = (k - .5) / n, phi = rng:NextNumber(0, 6.28)} end
		for k = 3, n - 1, 3 do ch.buds[#ch.buds + 1] = {p = cube("Bud", (k % 2 == 0) and G2 or G3), u = (k - .5) / n, phi = rng:NextNumber(0, 6.28)} end
		return ch
	end
	local function drawChain(ch, posFn, g, w)
		if g <= .01 then
			for _, s in ch.segs do s.p.Transparency = 1 end
			for _, x in ch.thorns do x.p.Transparency = 1 end
			for _, x in ch.buds do x.p.Transparency = 1 end
			return
		end
		local function ptan(u) local a = posFn(math.max(u - .03, 0)); local b = posFn(math.min(u + .03, 1)); return posFn(u), b - a end
		for _, s in ch.segs do
			local k = math.clamp((g - s.u) * 7, 0, 1)
			if k > .01 then
				local pos, tg = ptan(s.u)
				local sz = w * (1.15 - .6 * s.u) * k
				s.p.Size = Vector3.new(sz, sz, sz * 2.1)
				s.p.CFrame = CFrame.lookAt(pos, pos + (tg.Magnitude > .001 and tg or up))
				s.p.Transparency = 0
			else s.p.Transparency = 1 end
		end
		for _, x in ch.thorns do
			local k = math.clamp((g - x.u) * 7 - .6, 0, 1)
			if k > .01 then
				local pos, tg = ptan(x.u)
				local dt = tg.Magnitude > .001 and tg.Unit or up
				local hv = Vector3.new(math.cos(x.phi), 0, math.sin(x.phi)); hv = hv - dt * hv:Dot(dt); hv = hv.Magnitude > .05 and hv.Unit or sideV
				local sz = w * (1.0 - .6 * x.u) * k
				local base = pos + hv * sz * .5
				x.p.Size = Vector3.new(sz * .34, sz * .34, sz * 1.0)
				x.p.CFrame = CFrame.lookAt(base, base + hv + dt * .5)
				x.p.Transparency = 0
			else x.p.Transparency = 1 end
		end
		for _, x in ch.buds do
			local k = math.clamp((g - x.u) * 7 - .8, 0, 1)
			if k > .01 then
				local pos, tg = ptan(x.u)
				local dt = tg.Magnitude > .001 and tg.Unit or up
				local hv = Vector3.new(math.cos(x.phi), 0, math.sin(x.phi)); hv = hv - dt * hv:Dot(dt); hv = hv.Magnitude > .05 and hv.Unit or sideV
				local sz = w * (.95 - .5 * x.u) * k
				local base = pos + hv * sz * .6
				x.p.Size = Vector3.new(sz * .95, sz * .16, sz * .7)
				x.p.CFrame = CFrame.lookAt(base, base + hv + up * .6) * CFrame.Angles(0, 0, x.phi)
				x.p.Transparency = 0
			else x.p.Transparency = 1 end
		end
	end

	local foe
	local function foeOff(t)
		if not hit or t < T.hit or t > T.sink0 + .2 then return nil end
		local rec = -.32 * math.exp(-(t - T.hit) * 6) * sm((t - T.hit) / .04)
		local jolt = bell(t, T.sq - .05, T.sq + .03, T.sq + .06, T.sq + .35)
		local caged = bell(t, T.hit + .2, T.hit + .5, T.drain1, T.sink0)
		local yaw = math.sin(t * 38) * .035 * caged + math.sin(t * 9) * .05 * caged
		local lean = rec + .12 * jolt
		local drop = -th * .07 * jolt
		return CFrame.new(P) * CFrame.new(0, drop, 0) * CFrame.Angles(0, yaw, 0) * CFrame.fromAxisAngle(sideV, lean) * CFrame.new(-P)
	end
	if hit and okT and tModel then
		foe = {parts = {}}
		local ok, c = pcall(function() local ar = tModel.Archivable; tModel.Archivable = true; local cl = tModel:Clone(); tModel.Archivable = ar; return cl end)
		if ok and c then
			for _, d in c:GetDescendants() do
				if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("Humanoid") or d:IsA("Sound") or d:IsA("Highlight") or d:IsA("ParticleEmitter") or d:IsA("Animator") then pcall(function() d:Destroy() end)
				elseif d:IsA("BasePart") then d.Anchored = true; d.CanCollide = false; d.CanTouch = false; d.CanQuery = false; d.Massless = true; foe.parts[#foe.parts + 1] = {p = d, tr = d.Transparency} end
			end
			c.Name = "FoeRooted"; c.Parent = K.folder
			foe.model = c; foe.base = c:GetPivot()
			for _, e in foe.parts do e.p.Transparency = 1 end
		end
		local swapped = false
		local function swap(on)
			if swapped == on then return end
			swapped = on
			for _, e in foe.parts do if e.p.Parent then e.p.Transparency = on and e.tr or 1 end end
			for _, d in tModel:GetDescendants() do if d:IsA("BasePart") then pcall(function() d.LocalTransparencyModifier = on and 1 or 0 end) end end
		end
		if foe.model then
			K:every(function(t) local off = foeOff(t); if off then swap(true); foe.model:PivotTo(off * foe.base) else swap(false) end end)
			K.folder.Destroying:Connect(function() swapped = true; swap(false) end)
		end
	end

	local okS, V = pcall(function() return not ctx.manual and not ctx.mute and require(game:GetService("ReplicatedStorage"):WaitForChild("Presentation"):WaitForChild("SFX"):WaitForChild("VoxelMoveSFX", 2)) or nil end)
	V = (okS and V and V.Root) and V or nil
	local function sfx(t, name, pos) K:at(t - .07, function() if V then V.play(name, pos) end end) end

	-- 1. WIND-UP
	local feet = floorH("Feet", G0)
	local feetUp = K:holder("FeetUp", CFrame.new(G0 + up * .5), Vector3.one * .3)
	do
		local sc = width * .018
		local e1 = E(L.absorb[7], feetUp, sc, {Color = LIME}); K:window(e1, 0, T.rel, 70, true)
		local e2 = E(L.absorb[3], feetUp, sc, {Color = GOLD}); K:window(e2, .05, T.rel, 70, true)
		local e3 = E(L.absorb[1], feetUp, sc, {Color = LIME}); K:window(e3, .1, T.rel, 14, true)
		local e4 = E(L.absorb[6], feet, sc, {Color = LIME}); K:window(e4, .05, T.rel, 20, true)
		local sd = E(L.seeds[1], feetUp, width * .5, {Color = {{0, "ffe27a"}, {1, "7bd77f"}}, LightEmission = .6}); K:window(sd, 0, T.rel, 50, true)
		local ring = E(L.gcrack[5], feet, width * .06, {Color = {{0, "d8f5a0"}, {1, "7bd77f"}}, Brightness = 2}); K:burst(ring, 1, .36)
		local ring2 = E(L.slam[4], feet, width * .14, {Color = EARTH}); K:burst(ring2, 1, .36)
		local dust = E(L.spikes[6], feet, width * .5, {Color = EARTH}); K:burst(dust, 18, .36)
	end

	-- 2. FISSURE
	local NS = 6
	local pathRoots = {}
	for i = 1, NS do
		local u = (i - .35) / NS * reach
		local tt = T.rel + (T.hit - T.rel) * (i - .35) / NS * reach
		local base = G0 + dirF * dist * u
		local hh = floorH("Station", base)
		local dc = E(L.spikes[6], hh, width * .6, {Color = EARTH}); K:burst(dc, 14, tt)
		local sh = E(L.spikes[1], hh, width * .22, {Color = EARTH}); K:burst(sh, 5, tt)
		local rk = E(L.rocks[1], hh, width * .5, {Color = EARTH}); K:burst(rk, 5, tt)
		local sg = E(L.spikes[5], hh, width * .12, {Color = EARTH}); K:burst(sg, 1, tt)
		if i % 2 == 1 then
			local cr = E(L.gcrack[1], hh, width * .07, {Color = {{0, "dff7a0"}, {.25, "7bd77f"}, {.6, "3a281c"}, {1, "1c120a"}}}); K:burst(cr, 1, tt)
			local fl = E(L.flowers[1], hh, width * 1.1, {Color = PETALS[(i % 5) + 1]}); K:burst(fl, 3, tt + .35); sfx(tt + .35, "RootFlowerPop", base)
		end
		for side = -1, 1, 2 do
			local ht = H * (.5 + .55 * math.abs(math.sin(i * 2.1 + side * 1.3))) * (.9 + .35 * u)
			local lean = (dirF * (.2 + .5 * math.abs(math.cos(i * 1.7))) + sideV * side * (.5 + .5 * math.abs(math.sin(i * 1.3))))
			local rp = {ch = newChain(16, {thornEvery = 3}), t0 = tt + (side == 1 and .02 or 0), t1 = T.sink0 + i * .015, base = base + sideV * side * width * (.3 + .25 * (i % 2)), ht = ht, lean = lean, w = width * .13, ph = i * 1.7 + side}
			rp.pos = function(uu) return rp.base + up * (rp.ht * uu) + rp.lean * (rp.ht * .6 * uu * uu) + sideV * math.sin(uu * 5 + rp.ph) * rp.ht * .14 end
			sfx(rp.t0 + .02, "RootSprout", rp.base)
			pathRoots[#pathRoots + 1] = rp
		end
	end
	local crackStart = E(L.gcrack[12], feet, width * .12, {Color = {{0, "c8a878"}, {1, "5a4630"}}}); K:burst(crackStart, 4, T.rel)

	-- 3. CAGE
	local cage = {}
	local flowers = {}
	if hit then
		local NC = 6
		for j = 1, NC do
			local a0 = j / NC * math.pi * 2 + .2
			local cg = {ch = newChain(13, {thornEvery = 2, tip = .7}), a0 = a0, t0 = T.hit + (j - 1) * .025, w = tw * .12, dir = (j % 2 == 0) and 1 or -1}
			cg.pos = function(uu, sq)
				local ang = cg.a0 + cg.dir * uu * .85
				local R = tw * 1.15 * (1 - .78 * uu ^ 2) * (1 - .2 * (sq or 0))
				local Hh = th * 1.0 * math.sin(uu * math.pi * .5)
				return P + Vector3.new(math.cos(ang) * R, Hh, math.sin(ang) * R)
			end
			cage[j] = cg; sfx(cg.t0 + .05, "RootSprout", P)
			flowers[#flowers + 1] = {cg = cg, u = .66 + .08 * (j % 3), t0 = T.sq + .1 + j * .07, col = PETALS[(j % 5) + 1], s = tw * .11}
		end
		for i = 2, #pathRoots, 3 do flowers[#flowers + 1] = {rp = pathRoots[i], u = 1.0, t0 = T.sq + .35 + i * .035, col = PETALS[(i % 5) + 1], s = width * .11} end
		local fh = floorH("FoeBase", P)
		local fhu = K:holder("FoeBaseUp", CFrame.new(P + up * .4), Vector3.one * .3)
		local function slam(t0, k)
			local sc = tw * .05 * k
			K:burst(E(L.slam[4], fh, tw * .17 * k, {Color = LIME}), 2, t0)
			K:burst(E(L.slam[6], fh, tw * .12 * k, {Color = {{0, "e8ffb0"}, {1, "5fc06a"}}, Brightness = 3}), 2, t0)
			K:burst(E(L.slam[1], fh, tw * .09 * k, {Color = EARTH}), 2, t0)
			K:burst(E(L.slam[10], fh, tw * .1 * k, {Color = {{0, "dfffb0"}, {1, "7bd77f"}}}), 5, t0)
			K:burst(E(L.slam[9], fhu, sc * .8, {Color = EARTH}), 20, t0)
			K:burst(E(L.slam[8], fhu, sc * .8, {Color = EARTH}), 10, t0)
			K:burst(E(L.slam[7], fhu, sc * .25, {Color = {{0, "c8a878"}, {1, "5a4630"}}}), 10, t0)
			K:burst(E(L.slam[3], fhu, sc * .5, {Color = {{0, "c8a878"}, {1, "5a4630"}}, Brightness = 1}), 6, t0)
		end
		slam(T.hit, 1)
		slam(T.sq, .6)
		K:burst(E(L.slam[11], fhu, tw * .06, {Color = {{0, "e8ffc8"}, {1, "7bd77f"}}}), 40, T.hit + .05)
		K:burst(E(L.gcrack[1], fh, tw * .06, {Color = {{0, "dff7a0"}, {.25, "7bd77f"}, {.6, "3a281c"}, {1, "1c120a"}}}), 3, T.hit)
		K:burst(E(L.gcrack[3], fh, tw * .07, {Color = {{0, "3a281c"}, {1, "1c120a"}}}), 2, T.hit)
		K:burst(E(L.gcrack[5], fh, tw * .1, {Color = {{0, "e8ffb0"}, {1, "7bd77f"}}, Brightness = 3}), 2, T.hit)
		K:burst(E(L.gcrack[12], fh, tw * .1, {Color = {{0, "c8a878"}, {1, "5a4630"}}}), 8, T.hit)
		K:burst(E(L.gcrack[9], fhu, tw * .35, {Color = {{0, "ffe27a"}, {1, "7bd77f"}}, Brightness = 2}), 18, T.hit)
		K:burst(E(L.flowers[1], fhu, tw * 1.3, {Color = PETALS[1]}), 10, T.sq + .1)
		K:burst(E(L.flowers[1], fhu, tw * 1.3, {Color = PETALS[2]}), 10, T.sq + .2)
		K:burst(E(L.flowers[1], fhu, tw * 1.3, {Color = PETALS[3]}), 8, T.sq + .3)
		K:window(E(L.seeds[1], fhu, tw * .6, {Color = {{0, "ffe27a"}, {1, "7bd77f"}}, LightEmission = .6}), T.sq, T.drain1, 40, true)
	else
		local hh = floorH("MissEnd", G0 + dirF * dist * reach)
		K:burst(E(L.spikes[6], hh, width * .7, {Color = EARTH}), 24, T.hit)
		K:burst(E(L.flowers[1], hh, width * 1.1, {Color = PETALS[2]}), 8, T.hit)
	end
	for _, fw in flowers do
		fw.parts = {}
		for n = 1, 6 do fw.parts[n] = cube("Petal", fw.col) end
		fw.center = cube("FlowerCentre", GOLD)
	end

	-- 4. DRAIN ribbons
	local streams = {}
	local NK = 9
	if hit then
		local carrier = K:holder("RibbonCarrier", CFrame.new(P), Vector3.one * .3)
		for k = 1, 3 do
			local st = {atts = {}, beams = {}, cores = {}, side = (k - 2), off = (k - 1) * .13, hld = K:holder("DrainP", CFrame.new(P), Vector3.one * .3), acc = {0, 0}}
			for n = 1, NK do local a = Instance.new("Attachment"); a.Parent = carrier; st.atts[n] = a end
			for n = 1, NK - 1 do
				local b = Instance.new("Beam"); b.Attachment0 = st.atts[n]; b.Attachment1 = st.atts[n + 1]
				b.Texture = (k % 2 == 0) and "rbxassetid://0" or "rbxassetid://0"; b.TextureMode = Enum.TextureMode.Wrap; b.TextureLength = th * .5; b.TextureSpeed = -3
				b.LightEmission = 1; b.LightInfluence = 0; b.FaceCamera = true; b.Segments = 1
				local u = (n - 1) / (NK - 1)
				b.Color = ColorSequence.new(GOLD:Lerp(LIME, u), GOLD:Lerp(LIME, u + 1 / (NK - 1)))
				b.Transparency = NumberSequence.new(1); b.Parent = carrier
				st.beams[n] = b
				local c = Instance.new("Beam"); c.Attachment0 = st.atts[n]; c.Attachment1 = st.atts[n + 1]; c.LightEmission = 0.15; c.LightInfluence = 0; c.FaceCamera = true; c.Segments = 1
				c.Color = ColorSequence.new(Color3.fromRGB(70, 170, 70):Lerp(Color3.fromRGB(255, 200, 60), 1 - u), Color3.fromRGB(70, 170, 70):Lerp(Color3.fromRGB(255, 200, 60), 1 - u - 1 / (NK - 1)))
				c.Transparency = NumberSequence.new(1); c.Parent = carrier; st.cores[n] = c
			end
			st.e1 = E(L.absorb[3], st.hld, width * .012, {Color = GOLD})
			st.e2 = E(L.absorb[2], st.hld, width * .012, {Color = LIME})
			streams[k] = st
		end
		local fb = K:holder("DrainStart", CFrame.new(P + up * th * .55), Vector3.one * .3)
		K:window(E(L.absorb[7], fb, tw * .016, {Color = GOLD}), T.drain0 - .05, T.drain1, 50, true)
		K:window(E(L.absorb[1], fb, tw * .016, {Color = LIME}), T.drain0, T.drain1 - .2, 10, true)
	end
	do
		local ch = K:holder("CasterHeal", CFrame.new(src), Vector3.one * .3)
		local cf = floorH("CasterFloor", G0)
		local chu = K:holder("CasterUp", CFrame.new(G0 + up * H * .5), Vector3.one * .3)
		if hit then
			K:window(E(L.absorb[3], ch, width * .014, {Color = GOLD}), T.drain0 + .4, T.heal + .5, 60, true)
			K:burst(E(L.heal[2], ch, width * .55, {Color = {{0, "ffe27a"}, {1, "7bd77f"}}}), 1, T.heal)
			K:burst(E(L.heal[1], ch, width * .4, {Color = LIME}), 1, T.heal + .05)
			K:burst(E(L.heal[3], cf, width * .5, {Color = {{0, "ffe27a"}, {1, "7bd77f"}}}), 1, T.heal)
			K:burst(E(L.heal[4], cf, width * .21, {Color = {{0, "e8ffb0"}, {1, "7bd77f"}}}), 1, T.heal)
			K:burst(E(L.heal[5], cf, width * .17, {Color = {{0, "ffe27a"}, {1, "7bd77f"}}}), 1, T.heal + .1)
			for n = 1, 3 do K:burst(E(L.flowers[1], chu, width * 1.4, {Color = PETALS[n]}), 8, T.heal + .08 * n) end
			K:window(E(L.seeds[1], chu, width * .7, {Color = {{0, "ffe27a"}, {1, "7bd77f"}}, LightEmission = .6}), T.heal, T.heal + .6, 40, true)
			K:light("c8ffb0", 10, ch)
		end
	end

	K:every(function(t, dt)
		clock = t
		for _, rp in pathRoots do
			local g = backOut((t - rp.t0) / .3) * 1.1
			local gg = math.clamp(g, 0, 1.12) * (1 - sm((t - rp.t1) / (T.sink1 - T.sink0)))
			drawChain(rp.ch, rp.pos, gg, rp.w)
		end
		local sq = bell(t, T.sq - .08, T.sq + .08, T.sq + .35, T.sq + .6) * .5 + sm((t - T.sq) / .4) * .5
		for _, cg in cage do
			local g = backOut((t - cg.t0) / .42) * 1.1
			g = g * (1 - sm((t - T.sink0 - (cg.a0 % .3)) / (T.sink1 - T.sink0)))
			drawChain(cg.ch, function(uu) return cg.pos(uu, sq) end, g, cg.w * (1 + .25 * bell(t, T.sq - .05, T.sq + .05, T.sq + .12, T.sq + .35)))
		end
		for _, fw in flowers do
			local life = backOut((t - fw.t0) / .3) * (1 - sm((t - T.sink0 - .05) / (T.sink1 - T.sink0 - .05)))
			local par = fw.cg or fw.rp
			if life > .02 and par then
				local pos
				if fw.cg then pos = fw.cg.pos(fw.u, sq) else pos = fw.rp.pos(fw.u) end
				local ctr = (fw.cg and P + up * th * .45 or pos + up * 1)
				local outv = (pos - ctr); outv = outv.Magnitude > .01 and outv.Unit or up
				local base = CFrame.lookAt(pos + outv * fw.s * .6, pos + outv * 2)
				local s = fw.s * life
				fw.center.Size = Vector3.new(s * .55, s * .55, s * .45); fw.center.CFrame = base * CFrame.new(0, 0, -s * .05); fw.center.Transparency = 0
				for n, pt in fw.parts do
					local a = n / 6 * math.pi * 2 + t * .8
					pt.Size = Vector3.new(s * .6, s * .6, s * .3); pt.CFrame = base * CFrame.new(math.cos(a) * s * .62, math.sin(a) * s * .62, 0) * CFrame.Angles(0, 0, a); pt.Transparency = 0
				end
			else
				fw.center.Transparency = 1
				for _, pt in fw.parts do pt.Transparency = 1 end
			end
		end
		if hit then
			local a0 = P + up * th * .55
			local wipe = (t - T.drain0) / .5
			local env = bell(t, T.drain0, T.drain0 + .15, T.drain1 - .1, T.drain1 + .25)
			for k, st in streams do
				if env > .01 then
					local c1 = a0 + (src - a0) * .3 + up * th * 1.1 + sideV * st.side * th * 1.0
					local c2 = a0 + (src - a0) * .7 + up * th * .4 - sideV * st.side * th * .7
					for n = 1, NK do
						local u = (n - 1) / (NK - 1)
						local mt = 1 - u
						local p = a0 * mt ^ 3 + c1 * 3 * mt ^ 2 * u + c2 * 3 * mt * u ^ 2 + src * u ^ 3
						local wob = math.sin(u * 11 - t * 9 + k * 2) * th * .09 * math.sin(math.pi * u)
						p += sideV * wob + up * math.cos(u * 9 - t * 7 + k) * th * .06 * math.sin(math.pi * u)
						st.atts[n].Position = p - P
					end
					for n, b in st.beams do
						local u = (n - 1) / (NK - 1)
						local vis = (wipe - st.off * 2 > u + .12) and 1 or 0
						local w = th * .55 * (1 - .5 * u) * (.8 + .3 * math.sin(t * 12 + n + k))
						b.Width0 = w; b.Width1 = w * .9
						b.Transparency = NumberSequence.new(math.clamp(1 - env * vis * .95, 0, 1)); local cb = st.cores[n]; cb.Width0 = w * .5; cb.Width1 = w * .45; cb.Transparency = NumberSequence.new(math.clamp(1 - env * vis * .9, 0, 1))
					end
					local uu = ((t - T.drain0) * 1.7 + st.off * 3) % 1
					local mt = 1 - uu
					local p = a0 * mt ^ 3 + c1 * 3 * mt ^ 2 * uu + c2 * 3 * mt * uu ^ 2 + src * uu ^ 3
					st.hld.CFrame = CFrame.new(p)
					local function ems(i, em, rate) st.acc[i] += rate * dt; local nn = math.floor(st.acc[i]); if nn > 0 then em:Emit(nn); st.acc[i] -= nn end end
					ems(1, st.e1, 70); ems(2, st.e2, 12)
				else for _, b in st.beams do b.Transparency = NumberSequence.new(1) end for _, c in st.cores do c.Transparency = NumberSequence.new(1) end end
			end
		end
	end)

	-- SOUND SCHEDULE: one cue per visible / animated event
	if V then
		sfx(.05, "RootGather", G0); sfx(.25, "RootCoil", G0); sfx(T.rel, "RootStamp", G0); sfx(T.rel + .02, "RootCrackRun", G0)
		sfx(.95, "RootHeave", G0)
		if hit then
			sfx(T.hit, "RootCageSlam", P); sfx(T.hit + .03, "RootFlinch", P); sfx(1.2, "RootCreak", P); sfx(1.45, "RootCreak", P)
			sfx(T.sq, "RootSqueezeSlam", P); sfx(1.95, "RootHeave", G0)
			for _, ft in {1.72, 1.82, 1.92, 2.02, 2.12} do sfx(ft, "RootFlowerPop", P) end
			sfx(T.drain0, "RootSapStart", P); sfx(1.7, "RootDrainFlow", src)
			for _, at in {2.05, 2.2, 2.32, 2.44, 2.55} do sfx(at, "RootArrive", src) end
			sfx(T.heal, "RootBloomBurst", src)
			for _, ft in {2.25, 2.33, 2.41} do sfx(ft, "RootFlowerPop", src) end
		end
		sfx(T.sink0, "RootWilt", P); sfx(2.7, "RootSinkRumble", P); sfx(3.0, "RootSettle", src)
	end
	return K:run()
end
return M
