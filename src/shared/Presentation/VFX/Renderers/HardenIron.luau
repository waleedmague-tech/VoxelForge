--!nonstrict
-- HARDEN v4 (2026-12-02, shared support move). THE CREATURE ITSELF HARDENS: a silver shine ring sweeps up its body from the paws and everything it passes turns to
-- polished steel (metal sheen + steel highlight), a CLANG with guard-break rings and sparks when it is fully iron, glints twinkle over the metal while it holds,
-- then the steel melts back down. Sparks/rings/stars are measured vault layers (A Ton Of VFX, StoneLayers). Icon: a pixel-cube steel SHIELD with a gold cross
-- (turning gently) + one gold chevron per Defense level. Beats (AnimationCatalog Harden = {.55,.20,.95}): sweep .2-.65, clang .65, melt 1.75-2.3, life 2.75.
local Kit = require(script.Parent:WaitForChild("MoveKit"))
local L = require(script:WaitForChild("StoneLayers"))
for _, g in L do Kit.expand(g) end
local M = {}
M.T = {sweep0 = .2, sweep1 = .65, clang = .65, melt0 = 1.75, melt1 = 2.3, life = 2.75}
local T = M.T
do
	local base = Kit.preloader({L.aura, L.guard, L.tc}, {})
	local primed = false
	M.preload = function()
		if not primed then
			primed = true
			pcall(function() local V = require(game:GetService("ReplicatedStorage"):WaitForChild("Presentation"):WaitForChild("SFX"):WaitForChild("VoxelMoveSFX", 2)); V.preload(V.Harden or {}) end)
			pcall(function() require(game:GetService("ReplicatedStorage"):WaitForChild("VoxelHud"):WaitForChild("StatBanner")).preload() end)
		end
		return base()
	end
end
local function tintC(c)
	local _, s, v = c:ToHSV()
	if s < .18 then return c end
	return Color3.fromHSV(.12, math.clamp(s, .3, .55), math.clamp(v, .8, 1)) -- pale gold sparks
end
local function tintSpec(spec)
	if spec == nil then return nil end
	if type(spec) == "string" then return tintC(Color3.fromHex(spec)) end
	local out = {}
	for _, p in spec do table.insert(out, {p[1], tintC(Color3.fromHex(p[2]))}) end
	return out
end
local function backOut(u) u = math.clamp(u, 0, 1); local c1 = 2.2; return 1 + (c1 + 1) * (u - 1) ^ 3 + c1 * (u - 1) ^ 2 end
local function rec(list, name, k) local n = 0; for _, r in list do if r.n == name then n += 1; if n == (k or 1) then return r end end end error("StoneLayers: no " .. name) end
local STEEL, SHINE = Color3.fromRGB(128, 146, 178), Color3.fromRGB(245, 250, 255)

function M.play(parent, ctx)
	local K, keep = Kit.new(parent, ctx, {name = "Harden", life = T.life})
	if not K then return keep end
	task.defer(M.preload)
	local f = K.f
	local up = Kit.up
	local h = f.h
	local ground = f.src
	local sc = f.s * .85
	local model = ctx.sourceModel
	local function emit(r, holder, scale, over) over = over or {}; if over.Color == nil then over.Color = tintSpec(r.p.Color) end; return K:emitter(r, holder, scale, over) end

	-- ===== the body turns to steel =====
	local okB, bcf, bsz = pcall(function() return model:GetBoundingBox() end)
	if not okB or not bcf then bcf, bsz = CFrame.new(ground + up * h * .5), Vector3.new(h * .8, h, h) end
	local minY, H = bcf.Position.Y - bsz.Y / 2, math.max(bsz.Y, .5)
	local width = math.max(bsz.X, bsz.Z) * 1.15
	local parts = {}
	if okB then
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") and p.Transparency < .9 then
				local hl
				if #parts < 26 then
					hl = Instance.new("Highlight"); hl.Adornee = p; hl.FillColor = STEEL; hl.FillTransparency = 1; hl.OutlineColor = SHINE; hl.OutlineTransparency = 1
					hl.DepthMode = Enum.HighlightDepthMode.Occluded; hl.Parent = K.folder
				end
				table.insert(parts, {p = p, hl = hl, y01 = math.clamp((p.Position.Y - minY) / H, 0, 1), mat = p.Material, refl = p.Reflectance, on = false})
			end
		end
	end
	local restored = false
	local function restore()
		if restored then return end
		restored = true
		for _, e in parts do if e.p and e.p.Parent then pcall(function() e.p.Material = e.mat; e.p.Reflectance = e.refl end) end end
	end
	K.folder.Destroying:Connect(restore)
	K:at(T.life - .02, restore)
	local function amtOf(e, t)
		local sw = (t - T.sweep0) / (T.sweep1 - T.sweep0) * 1.25
		local rv = (t - T.melt0) / (T.melt1 - T.melt0) * 1.25
		local a = math.clamp((sw - e.y01) * 5, 0, 1)
		return a * (1 - math.clamp((rv - (1 - e.y01)) * 5, 0, 1))
	end
	-- the shine ring that sweeps up (and back down while melting)
	local ringP = K:holder("ShineRing", CFrame.new(ground), Vector3.one); ringP.Shape = Enum.PartType.Cylinder; ringP.Material = Enum.Material.Neon; ringP.Color = SHINE; ringP.Transparency = 1
	local ringP2 = K:holder("ShineRing2", CFrame.new(ground), Vector3.one); ringP2.Shape = Enum.PartType.Cylinder; ringP2.Material = Enum.Material.Neon; ringP2.Color = Color3.fromRGB(190, 215, 255); ringP2.Transparency = 1
	local bodyC = Vector3.new(bcf.Position.X, 0, bcf.Position.Z)
	local light = K:light("cfe0ff", 10, K:holder("Light", CFrame.new(bcf.Position)))
	K:every(function(t)
		for _, e in parts do
			local a = amtOf(e, t)
			if e.hl then
				e.hl.FillTransparency = 1 - .6 * a
				e.hl.OutlineTransparency = 1 - .75 * a * (1 - math.clamp((t - T.clang - .3) / .4, 0, .6))
			end
			local on = a > .5
			if on ~= e.on then e.on = on; pcall(function() e.p.Material = on and Enum.Material.Metal or e.mat; e.p.Reflectance = on and .35 or e.refl end) end
		end
		-- ring position: up during the sweep, down during the melt
		local ry
		if t >= T.sweep0 and t <= T.sweep1 + .15 then ry = (t - T.sweep0) / (T.sweep1 - T.sweep0) * 1.1
		elseif t >= T.melt0 and t <= T.melt1 + .15 then ry = 1.1 - (t - T.melt0) / (T.melt1 - T.melt0) * 1.1 end
		if ry then
			local py = minY + H * ry
			local d = width * (1 + .1 * math.sin(t * 25))
			ringP.Size = Vector3.new(.12 * h * .2, d, d); ringP.CFrame = CFrame.new(Vector3.new(bodyC.X, py, bodyC.Z)) * CFrame.Angles(0, 0, math.pi / 2); ringP.Transparency = .25
			ringP2.Size = Vector3.new(.5 * h * .2, d * 1.08, d * 1.08); ringP2.CFrame = ringP.CFrame; ringP2.Transparency = .8
		else ringP.Transparency = 1; ringP2.Transparency = 1 end
		light.Brightness = Kit.after(t, T.clang, 2, .3) + (t > T.sweep0 and t < T.melt1 and .5 or 0)
		light.Range = h * 3
	end)

	-- ===== GROUND EFFECT + 3D steel pieces (no explosion) =====
	local STEELB = Color3.fromRGB(150, 188, 240)
	local sc2 = width * .15
	local floorH = K:holder("Floor", CFrame.new(ground + up * .15), Vector3.new(width * 1.5, .2, width * 1.5))
	local ringH = K:holder("RingFloor", CFrame.new(ground + up * .12))
	local bodyH = K:holder("Body", CFrame.new(bcf.Position), Vector3.new(width * .8, h * .8, width * .8))
	local chestH = K:holder("Chest", CFrame.new(bcf.Position))
	-- measured TargetCircle rings (A Ton Of VFX) under the creature: a steel field that stays while it is iron
	for _, nm in {"Circle53", "Simple Jagged Circle", "Circle18", "Prism Circle", "Noisy Ripple Overlay 2"} do
		local e = emit(rec(L.tc, nm), ringH, sc2, {Color = Color3.fromRGB(255, 255, 255), Brightness = 2.4}); K:window(e, T.sweep0, T.melt1 + .1, 9)
	end
	for _, nm in {"Star102", "Spec25"} do
		local e = emit(rec(L.tc, nm), floorH, sc2 * .8, {Color = Color3.fromRGB(255, 255, 255), Brightness = 2.6}); K:window(e, T.sweep0 + .05, T.melt1, 22)
	end
	local rise = emit(rec(L.aura, "Specs"), bodyH, sc * .35, {Color = Color3.fromRGB(225, 238, 255)}); K:window(rise, T.sweep0, T.sweep1 + .2, 36); K:window(rise, T.melt0, T.melt1, 36)
	-- extra detail: measured rotating rings wrap the body in white while it is steel; a rune ring orbits on the floor
	for _, nm in {"outer slash", "circle waves2"} do local e = emit(rec(L.aura, nm), bodyH, sc * .8, {Color = Color3.fromRGB(255, 255, 255)}); K:window(e, T.sweep0 + .1, T.melt1, 10) end
	do local e = emit(rec(L.aura, "slash"), bodyH, sc * .7, {Color = Color3.fromRGB(235, 244, 255)}); K:window(e, T.sweep0 + .15, T.melt0, 14) end
	do local e = emit(rec(L.tc, "Noisy Ripple Overlay 2"), ringH, sc2 * 1.5, {Color = Color3.fromRGB(255, 255, 255), Brightness = 2}); K:window(e, T.sweep0 + .1, T.melt1, 6) end
	local runes = {}
	for i = 1, 24 do
		local p = K:holder("Rune", CFrame.new(ground), Vector3.one); p.Material = Enum.Material.Neon; p.Color = Color3.fromRGB(255, 255, 255); p.Transparency = 1
		table.insert(runes, {p = p, a = i / 24 * math.pi * 2, big = i % 3 == 0})
	end
	-- 3D: a fence of steel pylons rises from the ground around it, joined by energy ribbons
	local pylons = {}
	local NP, PR = 12, width * .95
	for i = 1, NP do
		local ang = i / NP * math.pi * 2
		local pos = ground + Vector3.new(math.cos(ang), 0, math.sin(ang)) * PR
		local post = K:holder("Pylon", CFrame.new(pos), Vector3.one); post.Material = Enum.Material.Metal; post.Color = Color3.fromRGB(190, 200, 218); post.Transparency = 1
		local cap = K:holder("PylonCap", CFrame.new(pos), Vector3.one); cap.Material = Enum.Material.Neon; cap.Color = Color3.fromRGB(150, 220, 255); cap.Transparency = 1
		local att = Instance.new("Attachment"); att.Parent = cap
		local sp = emit(rec(L.aura, "Specs"), cap, sc * .22, {Color = Color3.fromRGB(255, 255, 255)}); K:window(sp, T.sweep1, T.melt0, 7)
		local lb = Instance.new("Beam"); local up2 = Instance.new("Attachment"); up2.Parent = cap; up2.Position = Vector3.new(0, h * .85, 0); lb.Attachment0 = att; lb.Attachment1 = up2; lb.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(170, 210, 255)); lb.LightEmission = 1; lb.LightInfluence = 0; lb.FaceCamera = true; lb.Width0 = h * .05; lb.Width1 = 0; lb.Transparency = NumberSequence.new(1); lb.Parent = cap
		table.insert(pylons, {lbm = lb, post = post, cap = cap, att = att, pos = pos, d = T.sweep0 + .05 + (i / NP) * .35, hgt = h * (.28 + .12 * ((i % 3) / 2))})
	end
	local ribbons = {}
	for i = 1, NP do
		local bm = Instance.new("Beam"); bm.Attachment0 = pylons[i].att; bm.Attachment1 = pylons[i % NP + 1].att
		bm.Color = ColorSequence.new(Color3.fromRGB(220, 240, 255), Color3.fromRGB(120, 190, 255)); bm.LightEmission = 1; bm.Brightness = 2; bm.LightInfluence = 0; bm.FaceCamera = true
		bm.Width0 = h * .035; bm.Width1 = h * .035; bm.Segments = 8; bm.CurveSize0 = h * .05; bm.CurveSize1 = -h * .05; bm.Transparency = NumberSequence.new(1); bm.Parent = pylons[i].cap
		table.insert(ribbons, bm)
	end
	-- 3D: steel armour plates orbit the body on two counter-rotating rings, with trails
	local plates = {}
	for r = 1, 2 do
		for i = 1, 3 do
			local p = K:holder("Plate", CFrame.new(bcf.Position), Vector3.one); p.Material = Enum.Material.Metal; p.Color = Color3.fromRGB(206 - r * 12, 214 - r * 10, 232); p.Transparency = 1
			local rim = K:holder("PlateRim", CFrame.new(bcf.Position), Vector3.one); rim.Material = Enum.Material.Neon; rim.Color = Color3.fromRGB(160, 224, 255); rim.Transparency = 1
			local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment"); a0.Parent = p; a1.Parent = p
			local tr = Instance.new("Trail"); tr.Attachment0 = a0; tr.Attachment1 = a1; tr.Lifetime = .4; tr.MinLength = 0; tr.LightEmission = .8; tr.LightInfluence = 0; tr.FaceCamera = true
			tr.Color = ColorSequence.new(Color3.fromRGB(240, 248, 255), Color3.fromRGB(120, 180, 255)); tr.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, .2), NumberSequenceKeypoint.new(1, 1)})
			tr.WidthScale = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0)}); tr.Enabled = false; tr.Parent = p
			table.insert(plates, {p = p, rim = rim, a0 = a0, a1 = a1, tr = tr, ring = r, a = i / 3 * math.pi * 2 + r * 1.1, d = T.sweep0 + .15 + (r - 1) * .12 + i * .06})
		end
	end
	K:every(function(t)
		local rk = math.clamp((t - T.sweep0) / .3, 0, 1) * (1 - math.clamp((t - T.melt0) / .35, 0, 1))
		for _, r in runes do
			if rk > .01 then
				local ang = r.a + (t - T.sweep0) * (r.big and .9 or -.6)
				local rr = width * (r.big and 1.35 or 1.2)
				local sz = h * (r.big and .045 or .025) * rk
				r.p.Size = Vector3.new(sz * (r.big and 2.2 or 1), sz * .5, sz); r.p.CFrame = CFrame.lookAt(ground + up * .2 + Vector3.new(math.cos(ang), 0, math.sin(ang)) * rr, ground + up * .2 + Vector3.new(math.cos(ang + .1), 0, math.sin(ang + .1)) * rr); r.p.Transparency = .1
			else r.p.Transparency = 1 end
		end
		for _, e in pylons do
			local up1 = backOut((t - e.d) / .3)
			local down = math.clamp((t - T.melt0 - (e.d - T.sweep0) * .5) / .35, 0, 1)
			local k = math.max(0, up1) * (1 - down)
			if k > .01 then
				local hh = e.hgt * k
				e.post.Size = Vector3.new(h * .07, math.max(hh, .05), h * .07); e.post.CFrame = CFrame.new(e.pos + up * (hh / 2)); e.post.Transparency = 0
				e.cap.Size = Vector3.new(h * .09, h * .05, h * .09); e.cap.CFrame = CFrame.new(e.pos + up * (hh + h * .02)); e.cap.Transparency = .1
			else e.post.Transparency = 1; e.cap.Transparency = 1 end
		end
		local fenceOn = math.clamp((t - T.sweep1) / .25, 0, 1) * (1 - math.clamp((t - T.melt0) / .3, 0, 1))
		for _, bm in ribbons do bm.Transparency = NumberSequence.new(1 - .75 * fenceOn) end
		for _, e in pylons do e.lbm.Transparency = NumberSequence.new(1 - .7 * fenceOn) end
		for _, pl in plates do
			local k = math.max(0, backOut((t - pl.d) / .25)) * (1 - math.clamp((t - T.melt0) / .4, 0, 1))
			if k > .01 then
				local w = pl.ring == 1 and 2.6 or -2.0
				local ang = pl.a + (t - T.sweep0) * w
				local rad = width * (pl.ring == 1 and .78 or .92)
				local yy = minY + H * (pl.ring == 1 and .36 or .68) + math.sin(t * 3 + pl.a) * H * .03
				local pos = Vector3.new(bodyC.X + math.cos(ang) * rad, yy, bodyC.Z + math.sin(ang) * rad)
				local radial = Vector3.new(math.cos(ang), 0, math.sin(ang))
				local cf = CFrame.lookAt(pos, pos + radial) * CFrame.Angles(math.sin(t * 5 + pl.a) * .25, 0, 0)
				local sz = Vector3.new(h * .22 * k, h * .3 * k, h * .045 * k)
				pl.p.Size = sz; pl.p.CFrame = cf; pl.p.Transparency = 0
				pl.rim.Size = Vector3.new(sz.X * 1.06, sz.Y * 1.06, sz.Z * .4); pl.rim.CFrame = cf * CFrame.new(0, 0, -sz.Z * .55); pl.rim.Transparency = .35
				pl.a0.Position = Vector3.new(0, sz.Y / 2, 0); pl.a1.Position = Vector3.new(0, -sz.Y / 2, 0); pl.tr.Enabled = true
			else pl.p.Transparency = 1; pl.rim.Transparency = 1; pl.tr.Enabled = false end
		end
	end)
	-- glints twinkle over the steel while it holds
	local gl = emit(rec(L.aura, "StarImp"), chestH, sc * .38, {Color = Color3.fromRGB(255, 255, 255)})
	local glt = T.clang + .1
	while glt < T.melt0 do
		K:at(glt, function()
			if #parts > 0 then
				local e = parts[(math.floor(glt * 977) % #parts) + 1]
				if e and e.p and e.p.Parent then chestH.CFrame = CFrame.new(e.p.Position + Vector3.new(0, (e.p.Size.Y * .2), 0)); gl:Emit(1) end
			end
		end)
		glt += .1
	end

	-- ===== STAT ICON: pixel-cube STEEL SHIELD with a gold cross (turns gently) + gold chevrons =====
	local before = tonumber(ctx.defenseFrom) or 0
	local after = math.min(3, before + 1)
	local TAG0, TAG1 = T.clang - .05, T.life - .15
	local tagH = K:holder("DefenseTag", CFrame.new(ground + up * (h * 1.55)))
	local es = h * .085
	local MAP = {
		"RRRRRRRRR",
		"RFFFFFFFR",
		"RFFFGFFFR",
		"RFFGGGFFR",
		"RFFFGFFFR",
		"RFFFGFFFR",
		"RFFFGFFFR",
		".RFFFFFR.",
		"..RFFFR..",
		"...RFR...",
		"....R....",
	}
	local rng = Random.new(5)
	local cubes = {}
	local ROWS = #MAP
	for r, line in MAP do
		for c = 1, #line do
			local ch = line:sub(c, c)
			if ch ~= "." then
				local p = K:holder("Cube", CFrame.new(tagH.Position)); p.Transparency = 1
				if ch == "R" then p.Material = Enum.Material.Metal; p.Color = Color3.fromRGB(214 - (r % 2) * 14, 220 - (r % 2) * 14, 232 - (r % 2) * 10)
				elseif ch == "G" then p.Material = Enum.Material.Neon; p.Color = Color3.fromRGB(255, 196, 64)
				else p.Material = Enum.Material.SmoothPlastic; p.Color = Color3.fromRGB(58 + (r * 3) % 9, 92 + (c * 5) % 9, 146 + (r * 4) % 9) end
				table.insert(cubes, {p = p, x = (c - 5) * es, y = (ROWS - r) * es, d = (r - 1) * .045 + rng:NextNumber(0, .05), from = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-.4, 1), rng:NextNumber(-1, 1)) * es * 7, deep = ch == "R" and 1.2 or .7})
			end
		end
	end
	local chev = {}
	for c = 1, after do
		local bars = {}
		for b = 1, 2 do local p = K:holder("Chevron", CFrame.new(tagH.Position)); p.Material = Enum.Material.Neon; p.Color = c <= before and Color3.fromRGB(255, 186, 80) or Color3.fromRGB(255, 240, 200); p.Transparency = 1; bars[b] = p end
		chev[c] = {bars = bars, d = ROWS * .045 + .18 + (c - 1) * .08, new = c > before}
	end
	local gold = emit(rec(L.aura, "Specs"), tagH, sc * .5, {Color = Color3.fromRGB(255, 205, 110)})
	K:burst(gold, 16, TAG0 + .35); K:window(gold, TAG0 + .35, TAG0 + .95, 25)
	tagH.Size = Vector3.new(es * 9, es * ROWS, .2)
	if not ctx.manual and not ctx.showcase and after > before then
		K:at(TAG0, function() pcall(function() require(game:GetService("ReplicatedStorage"):WaitForChild("VoxelHud"):WaitForChild("StatBanner")).show("defense", true) end) end)
	end
	local tag0Pos = tagH.Position
	K:every(function(t)
		local function hideAll() for _, c in cubes do c.p.Transparency = 1 end; for _, c in chev do for _, p in c.bars do p.Transparency = 1 end end end
		if t < TAG0 then hideAll(); return end
		local u = (t - TAG0) / (TAG1 - TAG0)
		if u >= 1 then hideAll(); return end
		local cam = workspace.CurrentCamera
		local pos = tag0Pos + up * (h * .16 * (1 - (1 - u) ^ 2))
		local base = cam and CFrame.lookAt(pos, cam.CFrame.Position) or CFrame.new(pos)
		local cf = base * CFrame.Angles(0, math.sin((t - TAG0) * 3.2) * .45, 0)
		local fade = math.clamp((u - .6) / .4, 0, 1)
		for _, cb in cubes do
			local k = backOut((t - TAG0 - cb.d) / .3)
			local pos0 = (cf * CFrame.new(cb.x, cb.y, 0)).Position
			local fly = cb.from * math.max(0, 1 - math.min(k, 1))
			if k > .01 then
				local a2 = es * .96 * math.min(math.max(k, .01), 1.15)
				cb.p.Size = Vector3.new(a2, a2, es * cb.deep); cb.p.CFrame = cf * CFrame.new(cb.x + fly.X, cb.y + fly.Y, fly.Z)
				cb.p.Transparency = math.clamp(fade, 0, 1)
			else cb.p.Transparency = 1 end
		end
		for c, ch in chev do
			local k = math.max(0, backOut((t - TAG0 - ch.d) / .25))
			local y = ROWS * es + es * 1.3 + (c - 1) * es * 1.2
			local w = es * 2.6 * k
			local cb2 = base * CFrame.new(0, y + (ch.new and .1 * math.sin(t * 12) * (1 - u) or 0), .05)
			for b, p in ch.bars do
				local sgn = b == 1 and 1 or -1
				if w > .01 then p.Size = Vector3.new(w, es * .6 * k, es * .25); p.CFrame = cb2 * CFrame.new(sgn * w * .35, 0, 0) * CFrame.Angles(0, 0, -sgn * math.rad(35)) end
				p.Transparency = w > .01 and math.clamp((ch.new and .05 or .3) + .95 * fade, 0, 1) or 1
			end
		end
	end)

	-- sounds (Harden set): sweep, pylons, plates, lock at the full steel, glints while it holds, icon, melt
	local okS, V = pcall(function() return not ctx.manual and not ctx.mute and require(game:GetService("ReplicatedStorage"):WaitForChild("Presentation"):WaitForChild("SFX"):WaitForChild("VoxelMoveSFX", 2)) or nil end)
	V = okS and V or nil
	local function sfx(t, name, pos) K:at(math.max(0, t - .07), function() if V then V.play(name, pos) end end) end
	sfx(T.sweep0, "HardenSweep", bcf.Position); sfx(.3, "HardenPylons", ground); sfx(T.sweep0 + .15, "HardenPlates", bcf.Position); sfx(T.clang, "HardenLock", bcf.Position); sfx(T.clang - .05, "HardenIcon", bcf.Position + up * h); sfx(1.0, "HardenGlints", bcf.Position); sfx(T.melt0, "HardenMelt", bcf.Position)
	return K:run()
end
return M
