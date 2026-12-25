--!nonstrict
-- SPORE "Lullaby" v2 (2026-12-02, shared leaf move, puts the foe to sleep). A glowing dream-orb swells at the crown and is shaken out; it drifts across to the foe leaving a trail of painted
-- leaves, pollen, wisps and mist, and is breathed in (wind rings shrink into its face, a hypnotic swirl spins). The foe gets drowsy, sways, nods, then TOPPLES ONTO ITS BACK (a copy of it plays
-- this, the real model is hidden meanwhile) and sleeps inside a big dream bubble; pixel mushrooms pop up around it, a low mist carpet spreads, a pixel moon and stars drift, and pixel Z's float
-- up one at a time and fade. Then the bubble pops in sparkles, the mushrooms shrink away, it rolls back up and everything fades out softly. Layers: SSV Weather (Leaves, Glow Dust, Stylized Fog),
-- SSV Smoke wisps, ATV Part/Moon, RVS Hand_Fx (sparkles + swirl flipbook). Particle lifetimes are shortened (below) so every layer dies out before the effect ends: nothing is cut off.
local Kit = require(script.Parent:WaitForChild("MoveKit"))
local L = require(script:WaitForChild("SporeLayers"))
for _, g in L do Kit.expand(g) end
-- short lifetimes so everything fades out on its own (the measured weather layers live 6-11 s)
for _, r in L.leaf do r.p.Lifetime = {1.8, 2.6} end
for _, r in L.dust do r.p.Lifetime = {1.3, 2.0} end
for _, r in L.fog do r.p.Lifetime = {1.8, 2.6} end
for _, r in L.wisp do r.p.Lifetime = {1.3, 1.9} end
local M = {}
M.T = {gather0 = .05 - .45, rel = .62, hit = 1.55, nod0 = 1.5, roll0 = 2.45, roll1 = 3.15, rise0 = 5.0, rise1 = 5.75, wake1 = 5.8, life = 6.7, z0 = 3.4}
local T = M.T
local STRIP, STRIP2 = "rbxassetid://0", "rbxassetid://0"
do
	local base = Kit.preloader({L.leaf, L.dust, L.fog, L.wisp, L.moon, L.hand}, {0, 0})
	local primed = false
	M.preload = function()
		if not primed then
			primed = true
			pcall(function() local V = require(game:GetService("ReplicatedStorage"):WaitForChild("Presentation"):WaitForChild("SFX"):WaitForChild("VoxelMoveSFX", 2)); V.preload(V.Spore or {}) end)
		end
		return base()
	end
end
local MINT, TEAL, WHITE, CREAM, DEEP = Color3.fromRGB(190, 255, 226), Color3.fromRGB(120, 220, 205), Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 240, 190), Color3.fromRGB(30, 44, 100)
local function sm(u) u = math.clamp(u, 0, 1); return u * u * (3 - 2 * u) end
local function backOut(u) u = math.clamp(u, 0, 1); local c1 = 2.2; return 1 + (c1 + 1) * (u - 1) ^ 3 + c1 * (u - 1) ^ 2 end
local function bell(t, a, b, c, d) return sm((t - a) / (b - a)) * (1 - sm((t - c) / (d - c))) end

function M.play(parent, ctx)
	-- the charge is longer (0.45 s): the effect's own clock starts at -0.45, so the charge happens first and everything after the release keeps its timing
	ctx = setmetatable({age = (ctx.age or 0) - .45}, {__index = ctx})
	local K, keep = Kit.new(parent, ctx, {name = "Spore", life = T.life})
	if not K then return keep end
	task.defer(M.preload)
	local f = K.f
	local up = Kit.up
	local h = f.h
	local ground = f.src
	local model = ctx.sourceModel
	local hit = f.hit
	local function emit(r, holder, scale, over) return K:emitter(r, holder, scale, over or {}) end

	-- ===== geometry =====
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
	local hy = (okT and tsz) and tsz.Y / 2 or th / 2
	local tBase = (okT and tsz) and (tc.Y - tsz.Y / 2) or f.dst.Y
	local P = Vector3.new(tc.X, tBase, tc.Z)
	local C0 = P + up * hy
	local headBase = Vector3.new(tc.X, tBase + th * .6, tc.Z)
	local fF = f.dir
	pcall(function() local pp = tModel.PrimaryPart or tModel:FindFirstChildWhichIsA("BasePart"); local lv = pp.CFrame.LookVector; fF = Vector3.new(lv.X, 0, lv.Z) end)
	fF = Vector3.new(fF.X, 0, fF.Z); fF = fF.Magnitude > .1 and fF.Unit or Vector3.new(0, 0, -1)
	local sD = fF:Cross(up)
	local hx = (okT and tsz and tcf) and (math.abs(sD:Dot(tcf.RightVector)) * tsz.X + math.abs(sD:Dot(tcf.UpVector)) * tsz.Y + math.abs(sD:Dot(tcf.LookVector)) * tsz.Z) / 2 or tw / 2
	local crownH = K:holder("Crown", CFrame.new(src), Vector3.new(.5, .5, .5))
	local light = K:light("c8ffe8", 10, K:holder("Light", CFrame.new(src)))
	local foeLight = K:light("9fc4ff", 12, K:holder("FoeLight", CFrame.new(tc)))

	-- ===== foe body motion: sway -> nod -> topple onto its back -> sleep -> roll back up =====
	local function foeOff(t)
		if t < T.nod0 or t > T.wake1 then return nil end
		local on = sm((t - T.nod0) / .9)
		local early = (1 - sm((t - 2.3) / .5)) * on
		local lean = .3 * sm((t - 1.6) / .8) * (1 - sm((t - 2.5) / .5)) - .12 * math.exp(-((t - 2.05) / .14) ^ 2)
		local yaw = math.sin(t * 1.9) * .35 * early
		local sway = .12 * math.sin(t * 2.6) * early
		local A = math.rad(172)
		local down = sm((t - T.roll0) / (T.roll1 - T.roll0))
		local up2 = 1 - sm((t - T.rise0) / (T.rise1 - T.rise0))
		local ang = A * down * up2
		if t > T.roll1 then ang += A * .05 * math.exp(-(t - T.roll1) * 6) * math.sin((t - T.roll1) * 15) * up2 end
		local lying = sm((t - T.roll1) / .35) * (1 - sm((t - T.rise0) / .3))
		ang += lying * (.02 * math.sin(t * 2.4) + .008 * math.sin(t * 5.1))
		local ru = (t - T.rise0) / (T.rise1 - T.rise0)
		if ru > 0 and ru < 1 then ang += math.sin(ru * math.pi) * math.sin(ru * 22) * .07 end
		local lift = math.max(0, hy * math.abs(math.cos(ang)) + hx * math.abs(math.sin(ang)) - hy) + lying * .03 * math.abs(math.sin(t * 2.4))
		local nod = CFrame.new(P) * CFrame.fromAxisAngle(sD, -lean) * CFrame.new(-P)
		local spin = CFrame.new(P) * CFrame.Angles(0, yaw, 0) * CFrame.fromAxisAngle(fF, sway) * CFrame.new(-P)
		local tip = CFrame.new(0, lift, 0) * CFrame.new(C0) * CFrame.fromAxisAngle(fF, ang) * CFrame.new(-C0)
		return spin * nod * tip
	end
	local function pointAt(t, p0) local o = hit and foeOff(t) or nil; return o and (o * p0) or p0 end
	local function headPoint(t) return pointAt(t, headBase) end
	local function bodyPoint(t) return pointAt(t, Vector3.new(tc.X, tBase + hy, tc.Z)) end

	-- ===== 3D wind rings (strip beams) =====
	local NS = 12
	local function makeRing(tex, speed, bandH)
		local part = K:holder("WindRing", CFrame.new(center), Vector3.one * .2)
		local atts, beams = {}, {}
		for i = 1, NS do local a = Instance.new("Attachment"); a.Parent = part; atts[i] = a end
		for i = 1, NS do
			local b = Instance.new("Beam"); b.Attachment0 = atts[i]; b.Attachment1 = atts[i % NS + 1]
			b.Texture = tex; b.TextureMode = Enum.TextureMode.Wrap; b.TextureLength = width * .6; b.TextureSpeed = speed
			b.LightEmission = 1; b.LightInfluence = 0; b.FaceCamera = false; b.Width0 = bandH; b.Width1 = bandH; b.Segments = 1
			b.Color = ColorSequence.new(WHITE, TEAL); b.Transparency = NumberSequence.new(1); b.Parent = part
			beams[i] = b
		end
		return {part = part, atts = atts, beams = beams}
	end
	local function setRing(r, pos, rad, rot, alpha, band)
		if alpha <= .01 then for _, b in r.beams do b.Transparency = NumberSequence.new(1) end; return end
		r.part.CFrame = CFrame.new(pos) * CFrame.Angles(0, rot, 0)
		for i, a in r.atts do local q = (i - 1) / NS * math.pi * 2; a.Position = Vector3.new(math.cos(q) * rad, 0, math.sin(q) * rad) end
		local tr = NumberSequence.new(1 - alpha)
		for _, b in r.beams do b.Transparency = tr; b.Width0 = band; b.Width1 = band end
	end
	local gatherRing = makeRing(STRIP2, 6, H * .1)
	local inhaleRings = {makeRing(STRIP, 8, th * .09), makeRing(STRIP2, -8, th * .08)}

	-- ===== pixel-cube helper (moon, Z's): MAP -> cubes with a navy outline =====
	local function pix(MAP, es, name, colorFn)
		local filled = {}
		for rr, line in MAP do for cc = 1, #line do if line:sub(cc, cc) ~= "." then filled[rr * 100 + cc] = true end end end
		local w = 0; for _, line in MAP do w = math.max(w, #line) end
		local out = {}
		for rr = 0, #MAP + 1 do
			local row = {}
			for cc = 0, w + 1 do
				local ch = MAP[rr] and cc >= 1 and cc <= #MAP[rr] and MAP[rr]:sub(cc, cc) or "."
				if ch == "." and (filled[(rr - 1) * 100 + cc] or filled[(rr + 1) * 100 + cc] or filled[rr * 100 + cc - 1] or filled[rr * 100 + cc + 1]) then ch = "O" end
				row[#row + 1] = ch
			end
			out[#out + 1] = table.concat(row)
		end
		local cubes, rng, R = {}, Random.new(5), #out
		for r, line in out do
			for c = 1, #line do
				local ch = line:sub(c, c)
				if ch ~= "." then
					local p = K:holder(name, CFrame.new(tc)); p.Transparency = 1
					local mat, col = colorFn(ch, r)
					p.Material = mat; p.Color = col
					table.insert(cubes, {p = p, x = (c - (w + 2) / 2) * es, y = (R / 2 - r) * es, d = (r - 1) * .035 + rng:NextNumber(0, .05), from = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(0, 1.2), rng:NextNumber(-1, 1)) * es * 5, deep = ch == "O" and .7 or 1})
				end
			end
		end
		return cubes
	end
	local function drawPix(cubes, base, es, t, t0, alpha, scale)
		for _, cb in cubes do
			local k = backOut((t - t0 - cb.d) / .3)
			local fly = cb.from * math.max(0, 1 - math.min(k, 1))
			if alpha > .01 and k > .01 then
				local a2 = es * scale * .96 * math.min(math.max(k, .01), 1.12)
				cb.p.Size = Vector3.new(a2, a2, es * scale * cb.deep); cb.p.CFrame = base * CFrame.new((cb.x + fly.X) * scale, (cb.y + fly.Y) * scale, fly.Z)
				cb.p.Transparency = math.clamp(1 - alpha, 0, 1)
			else cb.p.Transparency = 1 end
		end
	end

	-- ===== A: the dream orb swells at the crown (gather), B: it is shaken out and drifts to the foe =====
	-- gather at the crown (glowing pollen, a leaf, a wisp), then the antlers shake and a wide GUST of leaves and pollen streams out
	for i = 1, 3 do local e = emit(L.dust[1], crownH, width * .03, {Color = MINT, Brightness = 2}); K:window(e, T.gather0, T.rel, 45 + i * 10) end
	do local e = emit(L.leaf[3], crownH, width * .08, {}); K:window(e, T.gather0 + .15, T.rel, 12) end
	do local e = emit(L.wisp[1], crownH, width * .05, {Color = TEAL}); K:window(e, T.gather0, T.rel, 10) end
	do local e = emit(L.hand[1], crownH, width * .06, {Color = MINT, LightEmission = 1, Brightness = 2}); K:window(e, T.gather0 + .1, T.rel, 26) end
	do local e = emit(L.dust[1], crownH, width * .06, {Color = MINT, Brightness = 2}); K:burst(e, 45, T.rel) end
	do local e = emit(L.leaf[1], crownH, width * .1, {}); K:burst(e, 11, T.rel) end
	do local e = emit(L.leaf[2], crownH, width * .1, {}); K:burst(e, 11, T.rel + .05) end
	do local e = emit(L.leaf[5], crownH, width * .1, {}); K:burst(e, 9, T.rel + .08) end
	do local e = emit(L.leaf[4], crownH, width * .1, {}); K:burst(e, 5, T.rel + .1) end
	do local e = emit(L.hand[1], crownH, width * .08, {Color = MINT, LightEmission = 1, Brightness = 2}); K:burst(e, 16, T.rel) end
	do local e = emit(L.wisp[1], crownH, width * .06, {Color = MINT}); K:burst(e, 8, T.rel) end
	-- voxel TREES (leafy, pink blossom, pine) grow up round the caster while it charges. Canopies are clusters of tilted cubes so they read like soft voxel foliage; leaves (pink petals on the
	-- blossom trees) are drawn out of the canopies and spiral to the crown, then the trees shrink away. No glowing parts, no beams.
	do
		local NT = 9
		local trees = {}
		local front = {}
		do
			local ds = {}
			for i = 1, NT do local an = i / NT * math.pi * 2 + .35; ds[i] = {i = i, d = math.cos(an) * f.dir.X + math.sin(an) * f.dir.Z} end
			table.sort(ds, function(x, y) return x.d > y.d end)
			for k = 1, 3 do front[ds[k].i] = true end
		end
		local function part(name, col) local p = K:holder(name, CFrame.new(ground), Vector3.one * .2); p.Material = Enum.Material.SmoothPlastic; p.Color = col; p.Transparency = 1; return p end
		local PUFFS = {{0, .74, 0, .62}, {.3, .62, .12, .42}, {-.28, .6, -.1, .44}, {.05, .62, -.3, .4}, {-.1, .64, .3, .38}, {.02, 1.02, 0, .4}, {.24, .9, -.18, .3}, {-.22, .92, .16, .32}}
		local rngT = Random.new(11)
		for i = 1, NT do
			if front[i] then continue end
			local kind = (i - 1) % 3 + 1
			local ang = i / NT * math.pi * 2 + .35
			local r = width * (.85 + (i % 3) * .25)
			local ht = H * (.46 + ((i * 37) % 5) * .07) * (kind == 3 and 1.15 or 1)
			local items = {}
			local function add(def, col) table.insert(items, {p = part("TreeFoliage", col), ox = def[1], oy = def[2], oz = def[3], sx = def[4], sy = def[5] or def[4], sz = def[4], rot = rngT:NextNumber(0, math.pi)}) end
			-- foliage: ~26 small tilted cubes scattered in a rounded shape, lighter towards the top, so it reads like soft voxel leaves
			local function foliage(pal, extra)
				-- stepped voxel crown (no round clumps): wide base block, two narrower blocks above, four side blocks
				add({0, .66, 0, .66, .22}, pal[1]); add({0, .86, 0, .5, .22}, pal[2]); add({0, 1.05, 0, .32, .2}, pal[3])
				add({.4, .68, 0, .26, .26}, pal[2]); add({-.4, .68, 0, .26, .26}, pal[1]); add({0, .68, .4, .26, .26}, pal[1]); add({0, .68, -.4, .26, .26}, pal[2])
				if extra then for _, d in extra do add(d[1], d[2]) end end
			end
			local pc
			if kind == 1 then
				local pal = {Color3.fromRGB(74, 170, 106), Color3.fromRGB(104, 198, 120), Color3.fromRGB(146, 222, 140)}
				foliage(pal)
				pc = MINT
			elseif kind == 2 then
				local pal = {Color3.fromRGB(243, 142, 186), Color3.fromRGB(255, 180, 210), Color3.fromRGB(255, 214, 232)}
				foliage(pal, {{{.3, .98, .12, .12}, Color3.fromRGB(255, 244, 248)}, {{-.2, 1.0, -.2, .11}, Color3.fromRGB(255, 244, 248)}, {{.1, .62, .34, .12}, Color3.fromRGB(255, 244, 248)}})
				pc = Color3.fromRGB(255, 190, 225)
			else
				local pal = {Color3.fromRGB(46, 140, 100), Color3.fromRGB(64, 166, 116), Color3.fromRGB(96, 196, 132)}
				local T5 = {{.5, .62, .18, 1}, {.66, .5, .18, 1}, {.82, .38, .18, 2}, {.97, .26, .18, 2}, {1.1, .14, .16, 3}}
				for _, d in T5 do add({0, d[1], 0, d[2], d[3]}, pal[d[4]]) end
				pc = Color3.fromRGB(170, 255, 225)
			end
			local tr = {kind = kind, trunk = part("TreeTrunk", Color3.fromRGB(126, 96, 72)), trunk2 = part("TreeTrunk2", Color3.fromRGB(104, 78, 58)), root = part("TreeRoot", Color3.fromRGB(96, 72, 54)), items = items, pc = pc,
				pos = ground + Vector3.new(math.cos(ang) * r, 0, math.sin(ang) * r), ht = ht, t0 = T.gather0 + (i - 1) * .03, t1 = 1.75 + (i % 3) * .12, ph = i * 1.1, acc = {0, 0, 0}}
			-- the flow of leaves from this tree to the crown rides on an invisible holder
			tr.flowH = K:holder("TreeFlow", CFrame.new(ground), Vector3.one * .3)
			tr.leafE = (kind == 2) and emit(L.dust[1], tr.flowH, width * .04, {Color = Color3.fromRGB(255, 190, 225), Brightness = 1.2}) or emit(L.leaf[(i % 5) + 1], tr.flowH, width * .07, {})
			tr.wispE = emit(L.wisp[1], tr.flowH, width * .04, {Color = (kind == 2) and Color3.fromRGB(255, 210, 232) or MINT})
			trees[i] = tr
			do local e = emit(L.dust[1], tr.trunk, width * .05, {Color = Color3.fromRGB(235, 245, 235), Brightness = 1}); K:burst(e, 12, tr.t0 + .08) end
			if kind == 2 then
				local e = emit(L.dust[1], tr.trunk2, width * .05, {Color = Color3.fromRGB(255, 190, 225), Brightness = 1.2}); K:burst(e, 14, tr.t0 + .3)
			else
				local e = emit(L.leaf[(i % 5) + 1], tr.trunk2, width * .07, {}); K:burst(e, 3, tr.t0 + .3)
			end
		end
		K:every(function(t, dt)
			for _, tr in trees do
				local grow = backOut((t - tr.t0) / .38) * (1 - sm((t - tr.t1) / .55))
				local topPos
				if grow > .02 then
					local sc = tr.ht * grow
					local sway = math.sin(t * 1.4 + tr.ph) * .035
					local base = CFrame.new(tr.pos) * CFrame.Angles(sway, tr.ph, sway * .6)
					local w0 = sc * .15
					tr.root.Size = Vector3.new(w0 * 1.7, sc * .1, w0 * 1.7); tr.root.CFrame = base * CFrame.new(0, sc * .05, 0); tr.root.Transparency = 0
					tr.trunk.Size = Vector3.new(w0, sc * .5, w0); tr.trunk.CFrame = base * CFrame.new(0, sc * .25, 0); tr.trunk.Transparency = 0
					tr.trunk2.Size = Vector3.new(w0 * .72, sc * .32, w0 * .72); tr.trunk2.CFrame = base * CFrame.new(0, sc * .62, 0); tr.trunk2.Transparency = 0
					for _, it in tr.items do
						it.p.Size = Vector3.new(it.sx * sc, it.sy * sc, it.sz * sc)
						it.p.CFrame = base * CFrame.new(it.ox * sc, it.oy * sc, it.oz * sc) * CFrame.Angles(0, it.rot, 0); it.p.Transparency = 0
					end
					topPos = (base * CFrame.new(0, sc * .95, 0)).Position
				else
					tr.root.Transparency = 1; tr.trunk.Transparency = 1; tr.trunk2.Transparency = 1
					for _, it in tr.items do it.p.Transparency = 1 end
				end
				-- leaves spiral from the canopy into the stag's crown (repeating waves while it charges)
				local ts = tr.t0 + .3
				if topPos and t > ts and t < T.rel + .05 then
					local u = ((t - ts) % .5) / .5
					local e = sm(u)
					local perp = (src - topPos):Cross(up); perp = perp.Magnitude > .01 and perp.Unit or Vector3.xAxis
					local pos = topPos:Lerp(src, e) + up * math.sin(math.pi * u) * h * .22 + perp * math.sin(math.pi * u) * math.cos(u * 9 + tr.ph) * h * .14
					tr.flowH.CFrame = CFrame.new(pos)
					local function ems(k, em, rate) tr.acc[k] += rate * dt; local nn = math.floor(tr.acc[k]); if nn > 0 then em:Emit(nn); tr.acc[k] -= nn end end
					ems(1, tr.leafE, 30); ems(2, tr.wispE, 8)
				end
			end
		end)
	end
	local endU = hit and 1 or .72
	local dstPt = headBase
	local side = f.dir:Cross(up)
	local NSTR = 6
	local LAT = {-1, 1, -.5, .5, -1.5, 1.5}
	local VER = {.35, .55, .12, .75, .45, .22}
	local streams = {}
	for i = 1, NSTR do
		local hd = K:holder("GustStream", CFrame.new(src), Vector3.new(.5, .5, .5))
		streams[i] = {h = hd, d = T.rel + (i - 1) * .045, dur = .88 + ((i * 3) % 4) * .06, lat = LAT[i] * h * .3, ver = VER[i] * h, ph = i * 1.3,
			dust = emit(L.dust[1], hd, width * .035, {Color = MINT, Brightness = 2}),
			leaf = emit(L.leaf[(i - 1) % 5 + 1], hd, width * .085, {}),
			wisp = emit(L.wisp[1], hd, width * .05, {Color = MINT}),
			fog = emit(L.fog[1], hd, width * .06, {Color = TEAL, Transparency = {{0, 1}, {.3, .75}, {1, 1}}}),
			spark = emit(L.hand[1], hd, width * .05, {Color = WHITE, LightEmission = 1, Brightness = 2}),
			acc = {0, 0, 0, 0, 0}}
	end
	local function streamAt(st, u)
		local e = sm(u) * .5 + u * .5
		local base = src:Lerp(dstPt, e)
		local bow = math.sin(math.pi * u)
		return base + up * (bow * st.ver + math.sin(u * 9 + st.ph) * h * .035) + side * (bow * st.lat + math.sin(u * 7 + st.ph) * h * .04)
	end
	local function cloudAt(u) return streamAt(streams[1], u) end
	K:every(function(t, dt)
		light.Brightness = bell(t, T.gather0, T.gather0 + .5, T.rel, T.rel + .45) * .9 + (t > T.hit and .3 * bell(t, T.hit, T.hit + .5, 4.6, T.wake1) or 0); light.Range = h * 3
		foeLight.Brightness = hit and 1.1 * bell(t, T.hit + .3, T.roll1, T.rise0, T.rise1) or 0; foeLight.Range = th * 5
		-- a wind ring gathers round the caster, then flicks outward as the gust is released
		local g = sm((t - T.gather0) / (T.rel - T.gather0)) * (1 - sm((t - T.rel) / .1))
		local fl = bell(t, T.rel, T.rel + .08, T.rel + .15, T.rel + .5)
		setRing(gatherRing, center, width * (1.5 - .8 * g) + width * 1.6 * sm((t - T.rel) / .5), t * 6, .5 * g + .55 * fl, H * .12)
		for _, st in streams do
			local u = (t - st.d) / st.dur
			if u >= 0 and u <= endU + .001 then
				st.h.CFrame = CFrame.new(streamAt(st, u))
				local function ems(k, em, rate) st.acc[k] += rate * dt; local n = math.floor(st.acc[k]); if n > 0 then em:Emit(n); st.acc[k] -= n end end
				ems(1, st.dust, 70); ems(2, st.leaf, 13); ems(3, st.wisp, 9); ems(4, st.fog, 7); ems(5, st.spark, 16)
			end
		end
	end)

	if hit and okT and tcf then
		-- ===== the foe: a copy performs the sleep (the game re-poses the real model every frame) =====
		local foe = {parts = {}}
		do
			local ok, c = pcall(function() local ar = tModel.Archivable; tModel.Archivable = true; local cl = tModel:Clone(); tModel.Archivable = ar; return cl end)
			if ok and c then
				for _, d in c:GetDescendants() do
					if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("Humanoid") or d:IsA("Sound") or d:IsA("Highlight") or d:IsA("ParticleEmitter") or d:IsA("Animator") then pcall(function() d:Destroy() end)
					elseif d:IsA("BasePart") then d.Anchored = true; d.CanCollide = false; d.CanTouch = false; d.CanQuery = false; d.Massless = true; foe.parts[#foe.parts + 1] = {p = d, tr = d.Transparency} end
				end
				c.Name = "FoeSleep"; c.Parent = K.folder
				foe.model = c; foe.base = c:GetPivot()
				for _, e in foe.parts do e.p.Transparency = 1 end
			end
		end
		local swapped = false
		local function swap(on)
			if swapped == on then return end
			swapped = on
			for _, e in foe.parts do if e.p.Parent then e.p.Transparency = on and e.tr or 1 end end
			for _, d in tModel:GetDescendants() do if d:IsA("BasePart") then pcall(function() d.LocalTransparencyModifier = on and 1 or 0 end) end end
		end
		if foe.model then
			K:every(function(t)
				local off = foeOff(t)
				if off then swap(true); foe.model:PivotTo(off * foe.base) else swap(false) end
			end)
			K.folder.Destroying:Connect(function() swapped = true; swap(false) end)
		end
		local hh = K:holder("FoeHead", CFrame.new(headBase), Vector3.new(tw * .5, .2, tw * .5))
		local bh = K:holder("FoeBody", CFrame.new(tc), Vector3.new(tw * .5, .2, tw * .5))
		K:every(function(t) hh.CFrame = CFrame.new(headPoint(t)); bh.CFrame = CFrame.new(bodyPoint(t)) end)
		-- arrival: the orb bursts around its face and is breathed in
		do local e = emit(L.dust[1], hh, width * .05, {Color = MINT, Brightness = 2}); K:burst(e, 50, T.hit); K:window(e, T.hit, 4.2, 28, true) end
		do local e = emit(L.leaf[3], hh, width * .1, {}); K:burst(e, 6, T.hit); K:window(e, T.hit + .1, 3.0, 6, true) end
		do local e = emit(L.leaf[1], hh, width * .1, {}); K:burst(e, 5, T.hit + .05); K:window(e, T.hit + .3, 2.8, 5, true) end
		do local e = emit(L.leaf[5], hh, width * .1, {}); K:burst(e, 5, T.hit + .1); K:window(e, T.hit + .5, 2.6, 5, true) end
		do local e = emit(L.wisp[1], hh, width * .08, {Color = MINT}); K:burst(e, 8, T.hit); K:window(e, T.hit, 3.6, 9, true) end
		do local e = emit(L.hand[2], hh, width * .3, {Color = MINT, LightEmission = 1, Brightness = 2}); K:window(e, T.hit, 2.5, 7, true); K:burst(e, 3, T.hit) end
		do local e = emit(L.hand[1], hh, width * .09, {Color = WHITE, LightEmission = 1, Brightness = 2}); K:burst(e, 14, T.hit); K:window(e, T.hit + .2, 4.4, 8, true) end
		-- leaves spiral round the head until it drops off
		local swirlH = K:holder("LeafSwirl", CFrame.new(headBase), Vector3.new(.3, .3, .3))
		local sw = {emit(L.leaf[2], swirlH, width * .08, {}), emit(L.leaf[4], swirlH, width * .08, {}), emit(L.leaf[1], swirlH, width * .08, {})}
		local sacc = 0
		K:every(function(t, dt)
			if t < T.hit + .1 or t > 3.2 then return end
			local a = (t - T.hit) * 4.2
			local r = tw * (.55 + .15 * math.sin(t * 2))
			swirlH.CFrame = CFrame.new(headPoint(t) + Vector3.new(math.cos(a) * r, th * (.1 + .25 * math.sin(a * .5)), math.sin(a) * r))
			sacc += dt * 10 * (1 - sm((t - 2.4) / .8)); local k = math.floor(sacc); if k > 0 then sw[(math.floor(t * 7) % 3) + 1]:Emit(k); sacc -= k end
		end)
		-- the breath: two wind rings shrink into the face
		K:every(function(t)
			local hp = headPoint(t)
			for i, ring in inhaleRings do
				local u = sm((t - (T.hit + .05 + i * .08)) / .6)
				local out = (t > T.hit and t < T.hit + 1.0) and (1 - sm((t - T.hit - .7) / .3)) or 0
				setRing(ring, hp + up * th * (.05 + .12 * i), tw * (1.5 - 1.05 * u), t * (i == 1 and 7 or -9), .62 * out, th * .1)
			end
		end)
		-- low spore mist carpet on the floor while it sleeps (fades with a decaying rate)
		local carpet = K:holder("MistCarpet", CFrame.new(tc.X, tBase + .25, tc.Z), Vector3.new(tw, .2, tw))
		do local e = emit(L.fog[1], carpet, width * .1, {Color = TEAL, Orientation = "FacingCameraWorldUp", Transparency = {{0, 1}, {.35, .8}, {1, 1}}}); K:window(e, 1.7, 4.8, 16, true) end
		do local e = emit(L.dust[1], carpet, width * .05, {Color = MINT, Brightness = 2}); K:window(e, 1.7, 4.8, 18, true) end
		-- voxel MUSHROOMS pop up around it, sway, then shrink away
		local NM = 8
		local shrooms = {}
		for i = 1, NM do
			local ang = i / NM * math.pi * 2 + (i % 2) * .35
			local r = tw * (.85 + (i % 3) * .22)
			local sc = th * (.16 + ((i * 37) % 5) * .035)
			local stem = K:holder("ShroomStem", CFrame.new(P), Vector3.one * .2); stem.Material = Enum.Material.SmoothPlastic; stem.Color = Color3.fromRGB(246, 238, 216); stem.Transparency = 1
			local cap = K:holder("ShroomCap", CFrame.new(P), Vector3.one * .2); cap.Material = Enum.Material.SmoothPlastic; cap.Color = (i % 2 == 0) and Color3.fromRGB(110, 205, 190) or Color3.fromRGB(190, 160, 235); cap.Transparency = 1
			local cap2 = K:holder("ShroomCap2", CFrame.new(P), Vector3.one * .2); cap2.Material = Enum.Material.SmoothPlastic; cap2.Color = (i % 2 == 0) and Color3.fromRGB(150, 232, 215) or Color3.fromRGB(215, 190, 250); cap2.Transparency = 1
			local rim = K:holder("ShroomRim", CFrame.new(P), Vector3.one * .2); rim.Material = Enum.Material.Neon; rim.Color = (i % 2 == 0) and Color3.fromRGB(200, 255, 240) or Color3.fromRGB(235, 220, 255); rim.Transparency = 1
			local dots = {}
			for k = 1, 2 do local d = K:holder("ShroomDot", CFrame.new(P), Vector3.one * .2); d.Material = Enum.Material.SmoothPlastic; d.Color = WHITE; d.Transparency = 1; dots[k] = d end
			shrooms[i] = {stem = stem, cap = cap, cap2 = cap2, rim = rim, dots = dots, pos = P + Vector3.new(math.cos(ang) * r, 0, math.sin(ang) * r), sc = sc, t0 = 1.8 + i * .1, t1 = 5.0 + i * .08, ph = i * .9}
		end
		K:every(function(t)
			for _, s in shrooms do
				local grow = backOut((t - s.t0) / .45) * (1 - sm((t - s.t1) / .5))
				if grow > .02 then
					local sc = s.sc * grow
					local sway = math.sin(t * 1.6 + s.ph) * .06
					local base = CFrame.new(s.pos) * CFrame.Angles(sway, s.ph, sway * .7)
					s.stem.Size = Vector3.new(sc * .5, sc * 1.0, sc * .5); s.stem.CFrame = base * CFrame.new(0, sc * .5, 0); s.stem.Transparency = 0
					s.cap.Size = Vector3.new(sc * 1.5, sc * .6, sc * 1.5); s.cap.CFrame = base * CFrame.new(0, sc * 1.25, 0); s.cap.Transparency = 0
					s.cap2.Size = Vector3.new(sc * .95, sc * .34, sc * .95); s.cap2.CFrame = base * CFrame.new(0, sc * 1.68, 0); s.cap2.Transparency = 0
					s.rim.Size = Vector3.new(sc * 1.56, sc * .14, sc * 1.56); s.rim.CFrame = base * CFrame.new(0, sc * .98, 0); s.rim.Transparency = .15 + .15 * math.sin(t * 3 + s.ph)
					s.dots[1].Size = Vector3.one * sc * .26; s.dots[1].CFrame = base * CFrame.new(sc * .38, sc * 1.55, sc * .3); s.dots[1].Transparency = 0
					s.dots[2].Size = Vector3.one * sc * .2; s.dots[2].CFrame = base * CFrame.new(-sc * .38, sc * 1.52, -sc * .3); s.dots[2].Transparency = 0
				else s.stem.Transparency = 1; s.cap.Transparency = 1; s.cap2.Transparency = 1; s.rim.Transparency = 1; s.dots[1].Transparency = 1; s.dots[2].Transparency = 1 end
			end
		end)
		-- a soft sparkle puff as it wakes (no bubble)
		local TPOP = 5.1
		do local e = emit(L.hand[1], bh, width * .12, {Color = WHITE, LightEmission = 1, Brightness = 2}); K:burst(e, 22, TPOP) end
		do local e = emit(L.dust[1], bh, width * .06, {Color = MINT, Brightness = 2}); K:burst(e, 34, TPOP) end
		do local e = emit(L.leaf[4], bh, width * .09, {}); K:burst(e, 5, TPOP) end
		-- pixel HALF moon + twinkling stars over the sleeper
		local MOON = {
			"......deee....",
			"....cdeee.....",
			"..bbcdede.....",
			"..bcdeed......",
			".bacdffe......",
			".bacefgf......",
			"bbbdefgf......",
			"bbccefgf......",
			"bbcdefde......",
			"bcbcefedf.....",
			"bcaadfggg.....",
			".cbacefggf....",
			".ccbddefgde...",
			"..cccddeedce..",
			"..bcbbcdeeeeee",
			"....baacddeee.",
			"......bbccc...",
		}
		local MPAL = {a = Color3.fromRGB(176, 184, 209), b = Color3.fromRGB(193, 199, 220), c = Color3.fromRGB(213, 217, 232), d = Color3.fromRGB(227, 231, 240), e = Color3.fromRGB(238, 242, 247), f = Color3.fromRGB(245, 248, 251), g = Color3.fromRGB(250, 251, 253)}
		local ess = th * .045
		local moon = pix(MOON, ess, "MoonCube", function(ch) if MPAL[ch] then if ch >= "e" then return Enum.Material.Neon, MPAL[ch]:Lerp(Color3.new(.4, .46, .66), .6) end return Enum.Material.SmoothPlastic, MPAL[ch]:Lerp(Color3.new(.4, .46, .66), .3) end return Enum.Material.SmoothPlastic, Color3.fromRGB(86, 100, 160) end)
		local stars = {}
		for k = 1, 5 do
			local parts = {}
			for i = 1, 5 do local p = K:holder("SleepStar", CFrame.new(tc), Vector3.one * .1); p.Material = Enum.Material.Neon; p.Color = (k % 2 == 0) and CREAM or WHITE; p.Transparency = 1; parts[i] = p end
			stars[k] = {parts = parts, ph = k / 5 * math.pi * 2}
		end
		local OFF = {Vector3.new(0, 0, 0), Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0), Vector3.new(0, 1, 0), Vector3.new(0, -1, 0)}
		local ss = th * .06
		-- pixel Z's float up one at a time and fade
		local ZMAP = {"ZZZZZ", "...Z.", "..Z..", ".Z...", "ZZZZZ"}
		local zs = {}
		for i = 1, 9 do
			local zsz = .3 + ((i * 37) % 4) * .05
			zs[i] = {cubes = pix(ZMAP, th * .085, "ZCube", function(ch) if ch == "Z" then return Enum.Material.Neon, CREAM end return Enum.Material.SmoothPlastic, DEEP end), t0 = 3.2 + (i - 1) * .27, sc = zsz, side = ((i * 7) % 3 == 0) and -1 or ((i % 2 == 0) and -.4 or 1)}
		end
		K:every(function(t)
			local cam = workspace.CurrentCamera
			local vis = bell(t, 2.0, 2.5, 5.0, 5.6)
			local hp = headPoint(t)
			local bp = bodyPoint(t)
			local mpos = bp + up * th * 1.45 + Vector3.new(0, math.sin(t * 1.6) * th * .04, 0)
			local base = cam and CFrame.lookAt(mpos, cam.CFrame.Position) or CFrame.new(mpos)
			drawPix(moon, base * CFrame.Angles(0, 0, .25), ess, t, 2.0, vis, 1)
			for _, st in stars do
				local ang = st.ph + t * 1.3
				local pos = bp + Vector3.new(math.cos(ang) * tw * .8, th * (.75 + .12 * math.sin(t * 2.2 + st.ph)), math.sin(ang) * tw * .8)
				local sb = cam and CFrame.lookAt(pos, cam.CFrame.Position) or CFrame.new(pos)
				for i, p in st.parts do
					if vis > .02 then
						local sz = ss * vis * (i == 1 and 1.1 or .8) * (.7 + .4 * math.sin(t * 5 + st.ph))
						p.Size = Vector3.new(sz, sz, sz * .6); p.CFrame = sb * CFrame.new(OFF[i] * ss * vis * .95) * CFrame.Angles(0, 0, t * 1.4); p.Transparency = .05
					else p.Transparency = 1 end
				end
			end
			-- Z's: appear at the sleeper's head one after another, drift up and to the side, grow, fade
			for _, z in zs do
				local u = (t - z.t0) / 1.3
				if u > 0 and u < 1 then
					local alpha = sm(u / .12) * (1 - sm((u - .5) / .5))
					local zb = cam and CFrame.lookAt(hp + up * th * (.35 + u * .95), cam.CFrame.Position) or CFrame.new(hp)
					local sc = z.sc * (.55 + .5 * sm(u * 1.6))
					drawPix(z.cubes, zb * CFrame.new(z.side * u * th * .5 + math.sin(u * 7) * th * .05, 0, 0) * CFrame.Angles(0, 0, z.side * -.15), th * .085, t, z.t0, alpha, sc)
				else for _, cb in z.cubes do cb.p.Transparency = 1 end end
			end
		end)
	else
		local e = emit(L.dust[1], K:holder("Miss", CFrame.new(cloudAt(.72))), width * .05, {Color = MINT, Brightness = 2}); K:burst(e, 30, T.rel + (T.hit - T.rel) * .72)
	end

	-- sounds (Spore set): trees grow, energy flows in, head shake, gust, foe inhales, mushrooms pop, moon icon, foe flops onto its back, Z's, wake sparkle (bed starts with the first cue)
	local okS, V = pcall(function() return not ctx.manual and not ctx.mute and require(game:GetService("ReplicatedStorage"):WaitForChild("Presentation"):WaitForChild("SFX"):WaitForChild("VoxelMoveSFX", 2)) or nil end)
	V = okS and V or nil
	local function sfx(t, name, pos) K:at(t - .07, function() if V then V.play(name, pos) end end) end
	sfx(T.gather0 + .05, "SporeGrow", ground); sfx(-.1, "SporeEnergy", src); sfx(T.rel, "SporeShake", src); sfx(T.rel + .1, "SporeGust", src)
	if hit then
		sfx(T.hit, "SporeInhale", tc); sfx(1.85, "SporeShrooms", tc); sfx(2.0, "SporeMoon", tc + up * th * 1.4); sfx(2.5, "SporeFlop", tc); sfx(3.2, "SporeZzz", tc); sfx(4.3, "SporeZzz", tc); sfx(5.1, "SporeWake", tc)
	end
	return K:run()
end
return M
