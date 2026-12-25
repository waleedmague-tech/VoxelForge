--!nonstrict
-- HASTEN v2 "SLIPSTREAM" (2026-12-02, shared air move, +1 Speed on self). The creature coils while 3D wind rings (curved strip beams) spiral up it and
-- crescents pull in; then it ZIPS: four sky-tinted afterimages sprint a circle around it, each dragging a ribbon trail, kicking dust along the floor; the wind rings
-- blast outward; the ghosts collapse back into the body with a small ring pop; wisps and rising rings keep a hasted aura. Winged-boot pixel icon + chevron.
-- Layers: RVS Dash/Effects (Shockwave2, Dust 3), ATV WindAwakening (arc/streak/dot textures), SSV Stylized Wind (crescents/puffs) in WindLayers.
local Kit = require(script.Parent:WaitForChild("MoveKit"))
local L = require(script:WaitForChild("WindLayers"))
for _, g in L do Kit.expand(g) end
local M = {}
M.T = {gather0 = .1, zip = .62, sprint1 = 1.55, pop = 1.85, life = 4.1, tag0 = 1.8}
local T = M.T
local STRIP, STRIP2 = "rbxassetid://0", "rbxassetid://0"
do
	local base = Kit.preloader({L.fx, L.blast, L.wake, L.sw}, {0, 0})
	local primed = false
	M.preload = function()
		if not primed then
			primed = true
			pcall(function() local V = require(game:GetService("ReplicatedStorage"):WaitForChild("Presentation"):WaitForChild("SFX"):WaitForChild("VoxelMoveSFX", 2)); V.preload(V.Hasten or {}) end)
			pcall(function() require(game:GetService("ReplicatedStorage"):WaitForChild("VoxelHud"):WaitForChild("StatBanner")).preload() end)
		end
		return base()
	end
end
local SKY, MINT, WHITE, DEEP = Color3.fromRGB(150, 212, 255), Color3.fromRGB(190, 255, 226), Color3.fromRGB(255, 255, 255), Color3.fromRGB(70, 150, 235)
local function tintC(c)
	local _, s, v = c:ToHSV()
	if s < .15 then return Color3.new(math.max(c.R, .9), math.max(c.G, .94), 1) end
	if v < .35 then return Color3.fromRGB(150, 200, 235) end
	return Color3.fromHSV(.52, .3, 1)
end
local function tintSpec(spec)
	if spec == nil then return nil end
	if type(spec) == "string" then return tintC(Color3.fromHex(spec)) end
	local out = {}
	for _, p in spec do table.insert(out, {p[1], tintC(Color3.fromHex(p[2]))}) end
	return out
end
local function backOut(u) u = math.clamp(u, 0, 1); local c1 = 2.2; return 1 + (c1 + 1) * (u - 1) ^ 3 + c1 * (u - 1) ^ 2 end
local function sm(u) u = math.clamp(u, 0, 1); return u * u * (3 - 2 * u) end

function M.play(parent, ctx)
	local K, keep = Kit.new(parent, ctx, {name = "Hasten", life = T.life})
	if not K then return keep end
	task.defer(M.preload)
	local f = K.f
	local up = Kit.up
	local h = f.h
	local ground = f.src
	local model = ctx.sourceModel
	local function emit(r, holder, scale, over) over = over or {}; if over.Color == nil then over.Color = tintSpec(r.p.Color) end; return K:emitter(r, holder, scale, over) end

	local okB, bcf, bsz = pcall(function() return model:GetBoundingBox() end)
	if not okB or not bcf then bcf, bsz = CFrame.new(ground + up * h * .5), Vector3.new(h * .8, h, h) end
	local width = math.max(bsz.X, bsz.Z) * 1.1
	local H = math.max(bsz.Y, h * .6)
	local center = bcf.Position
	local baseY = ground.Y
	local cx, cz = center.X, center.Z
	local fwd = Vector3.new(0, 0, -1)
	pcall(function() local pp = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart"); local lv = pp.CFrame.LookVector; lv = Vector3.new(lv.X, 0, lv.Z); if lv.Magnitude > .1 then fwd = lv.Unit end end)
	local floorH = K:holder("Floor", CFrame.new(ground + up * .15), Vector3.new(width * 1.4, .2, width * 1.4))
	local bodyH = K:holder("Body", CFrame.new(center), Vector3.new(width * .8, h * .8, width * .8))
	local light = K:light("d8efff", 10, K:holder("Light", CFrame.new(center)))
	K:every(function(t) light.Brightness = (t > T.gather0 and t < T.zip and .4 or 0) + (t >= T.zip and t < T.pop and .8 or 0) + Kit.after(t, T.pop, 1.1, .3); light.Range = h * 3 end)

	-- ===== 3D WIND RINGS =====
	local NS = 12
	local rings = {}
	local function makeRing(tex, speed, bandH)
		local part = K:holder("WindRing", CFrame.new(center), Vector3.one * .2)
		local atts, beams = {}, {}
		for i = 1, NS do local a = Instance.new("Attachment"); a.Parent = part; atts[i] = a end
		for i = 1, NS do
			local b = Instance.new("Beam"); b.Attachment0 = atts[i]; b.Attachment1 = atts[i % NS + 1]
			b.Texture = tex; b.TextureMode = Enum.TextureMode.Wrap; b.TextureLength = width * .6; b.TextureSpeed = speed
			b.LightEmission = 1; b.LightInfluence = 0; b.FaceCamera = false; b.Width0 = bandH; b.Width1 = bandH; b.Segments = 1
			b.Color = ColorSequence.new(WHITE, SKY); b.Transparency = NumberSequence.new(1); b.Parent = part
			beams[i] = b
		end
		return {part = part, atts = atts, beams = beams}
	end
	local function setRing(r, y, rad, rot, alpha, band, ox, oz)
		if alpha <= .01 then for _, b in r.beams do b.Transparency = NumberSequence.new(1) end; return end
		r.part.CFrame = CFrame.new(ox or cx, y, oz or cz) * CFrame.Angles(0, rot, 0)
		for i, a in r.atts do local th = (i - 1) / NS * math.pi * 2; a.Position = Vector3.new(math.cos(th) * rad, 0, math.sin(th) * rad) end
		local tr = NumberSequence.new(1 - alpha)
		for _, b in r.beams do b.Transparency = tr; b.Width0 = band; b.Width1 = band end
	end
	for i = 1, 3 do rings[i] = makeRing(i == 2 and STRIP2 or STRIP, i % 2 == 0 and -6 or 6, H * .09) end
	for i = 4, 5 do rings[i] = makeRing(STRIP, i == 4 and 9 or -9, H * .12) end
	K:every(function(t)
		for i = 1, 3 do
			local u1 = sm((t - (T.gather0 + (i - 1) * .06)) / (T.zip - T.gather0))
			local u2 = sm((t - T.zip) / .55)
			local rad = width * (1.5 - .55 * u1) + width * (1.4 + .4 * i) * u2
			local y = baseY + H * (.1 + .28 * (i - 1)) + H * .35 * u1 * (i / 3) + H * .25 * u2
			local alpha = (t < T.zip and .62 * sm((t - T.gather0) / .25) or .62 * (1 - u2) ^ 1.5) * ((t > T.gather0 and t < T.zip + .6) and 1 or 0)
			setRing(rings[i], y, rad, t * (i % 2 == 0 and -7 or 7), alpha, H * (.12 + .04 * u2))
		end
		for i = 4, 5 do
			local a0, a1 = T.zip + .15 + (i - 4) * .1, T.life - .7
			local u = (t - a0) / (a1 - a0)
			local alpha = (u > 0 and u < 1) and .7 * sm(u * 6) * (1 - sm((u - .7) / .3)) or 0
			local y = baseY + H * (.15 + .75 * (.5 + .5 * math.sin(t * 2.2 + i)))
			setRing(rings[i], y, width * (.62 + .08 * math.sin(t * 5 + i)), t * (i == 4 and 12 or -12), alpha, H * .1)
		end
	end)

	-- ===== WIND-UP particles =====
	for i = 1, 2 do local e = emit(L.sw[i], bodyH, width * (i == 1 and .10 or .18), {Color = WHITE, Brightness = 2}); K:window(e, T.gather0, T.zip, i == 1 and 24 or 16) end
	do local e = emit(L.sw[4], bodyH, width * .2, {Color = WHITE}); K:window(e, T.gather0 + .05, T.zip, 14) end
	for _, i in {1, 2} do local e = emit(L.wake[i], bodyH, width * (i == 1 and .15 or .12), {Color = i == 1 and WHITE or MINT}); K:window(e, T.gather0, T.zip + .05, i == 1 and 50 or 34) end
	do local e = emit(L.blast[1], floorH, width * .12, {Color = Color3.fromRGB(240, 246, 252)}); K:burst(e, 10, T.gather0 + .15); K:burst(e, 10, T.zip - .05) end

	-- ===== SPRINT: afterimage ghosts run a circle =====
	local F0 = CFrame.lookAt(center, center + fwd)
	local ghosts = {}
	local function makeGhost(k)
		local ok, c = pcall(function() local a = model.Archivable; model.Archivable = true; local cl = model:Clone(); model.Archivable = a; return cl end)
		if not ok or not c then return nil end
		for _, d in c:GetDescendants() do
			if d:IsA("BasePart") then d.Anchored = true; d.CanCollide = false; d.CanTouch = false; d.CanQuery = false; d.CastShadow = false; d.Material = Enum.Material.ForceField; d.Color = Color3.fromRGB(110, 190, 255); d.Transparency = 1; d.Massless = true; if d:IsA("MeshPart") then pcall(function() d.TextureID = "" end) end
			elseif d:IsA("Script") or d:IsA("LocalScript") or d:IsA("Humanoid") or d:IsA("Sound") or d:IsA("Highlight") or d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") or d:IsA("Light") or d:IsA("Animator") or d:IsA("Decal") or d:IsA("Texture") or d:IsA("SurfaceAppearance") then pcall(function() d:Destroy() end) end
		end
		c.Name = "Ghost"; c.Parent = K.folder
		local g = {parts = {}, k = k}
		for _, d in c:GetDescendants() do if d:IsA("BasePart") then table.insert(g.parts, {p = d, rel = F0:Inverse() * d.CFrame}) end end
		g.hold = K:holder("GhostTrail", CFrame.new(center), Vector3.one * .2)
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment"); a0.Parent = g.hold; a1.Parent = g.hold
		a0.Position = Vector3.new(0, H * .12, 0); a1.Position = Vector3.new(0, -H * .1, 0)
		local tr = Instance.new("Trail"); tr.Attachment0 = a0; tr.Attachment1 = a1; tr.Lifetime = .32; tr.MinLength = 0; tr.FaceCamera = true; tr.LightEmission = .7; tr.LightInfluence = 0
		tr.Color = ColorSequence.new(WHITE, SKY); tr.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, .5), NumberSequenceKeypoint.new(1, 1)}); tr.Enabled = false; tr.Parent = g.hold
		g.tr = tr
		g.dust = emit(L.blast[1], g.hold, width * .06, {Color = Color3.fromRGB(240, 246, 252)})
		g.puff = emit(L.sw[3], g.hold, width * .09, {Color = WHITE})
		return g
	end
	for k = 1, 4 do local g = makeGhost(k); if g then table.insert(ghosts, g) end end
	local OM = 7.2
	local dustAcc = 0
	K:every(function(t, dt)
		local uIn = sm((t - T.zip) / .22)
		local uOut = sm((t - T.sprint1) / (T.pop - T.sprint1))
		dustAcc += dt
		for _, g in ghosts do
			local on = t > T.zip - .02 and t < T.pop + .05
			local ang = (g.k - 1) * math.pi / 2 + (t - T.zip) * OM * (1 - .35 * uOut)
			local R = width * 1.08 * (1 - .96 * uOut) * (.55 + .45 * uIn)
			local pos = Vector3.new(cx + math.cos(ang) * R, 0, cz + math.sin(ang) * R)
			local tang = Vector3.new(-math.sin(ang), 0, math.cos(ang))
			local G = CFrame.lookAt(Vector3.new(pos.X, center.Y, pos.Z), Vector3.new(pos.X, center.Y, pos.Z) + tang)
			local alpha = on and (.62 * uIn * (1 - .6 * uOut)) or 0
			for _, e in g.parts do
				if e.p.Parent then
					if alpha > .01 then e.p.CFrame = G * e.rel; e.p.Transparency = 1 - math.min(alpha * 1.25, .85); e.p.Color = Color3.fromRGB(110, 190, 255):Lerp(WHITE, (g.k % 2) * .35) else e.p.Transparency = 1 end
				end
			end
			g.hold.CFrame = CFrame.new(pos.X, center.Y, pos.Z)
			g.tr.Enabled = on and uOut < .9
			if on and alpha > .05 and dustAcc > .03 then g.dust:Emit(1); if g.k % 2 == 0 then g.puff:Emit(1) end end
		end
		if dustAcc > .03 then dustAcc = 0 end
	end)

	-- ===== THE FOE GETS DIZZY: clones of the caster run circles around the opponent, dizzy rings spin over its head and pixel stars orbit it =====
	do
		local tModel = ctx.targetModel
		local okT, tcf, tsz = false, nil, nil
		if tModel and tModel ~= model and tModel:IsDescendantOf(workspace) then okT, tcf, tsz = pcall(function() return tModel:GetBoundingBox() end) end
		if okT and tcf then
			local tc = tcf.Position
			local tw, th = math.max(tsz.X, tsz.Z) * 1.1, math.max(tsz.Y, h * .5)
			local tBase = tc.Y - tsz.Y / 2
			local P = Vector3.new(tc.X, tBase, tc.Z)
			local fF = Vector3.new(0, 0, -1)
			pcall(function() local pp = tModel.PrimaryPart or tModel:FindFirstChildWhichIsA("BasePart"); local lv = pp.CFrame.LookVector; lv = Vector3.new(lv.X, 0, lv.Z); if lv.Magnitude > .1 then fF = lv.Unit end end)
			local sD = fF:Cross(up)
			local lat = math.abs(sD:Dot(tcf.RightVector)) * tsz.X + math.abs(sD:Dot(tcf.UpVector)) * tsz.Y + math.abs(sD:Dot(tcf.LookVector)) * tsz.Z
			local E = P + sD * (lat / 2)
			local AMAX = 0 -- no side fall: it stays on its feet
			local TF0, TF1, TL1, TU1, TS1 = 1.2, 1.78, 2.7, 3.0, 3.55
			-- foe body motion: stagger (growing sway) -> topples over its side -> lies there dizzy -> wobbles up -> shakes its head -> normal. One continuous, smooth function of time.
			local function foeOff(t)
				if t < .75 or t > TS1 then return nil end
				local stag = sm((t - .8) / .5) * (1 - sm((t - 2.35) / .6))
				local roll = math.sin(t * 3.4) * .2 * stag
				local yaw = math.sin(t * 2.1 + .5) * .55 * stag + math.sin(t * 1.3) * .25 * stag
				local fu = sm((t - TF0) / (TF1 - TF0))
				local fall = fu ^ 1.6
				local rise = 1 - sm((t - TL1) / (TU1 - TL1))
				local ang = AMAX * fall * rise
				if t > TF1 then ang += AMAX * .045 * math.exp(-(t - TF1) * 7) * math.sin((t - TF1) * 17) * rise end
				ang += sm((t - TF1) / .35) * (1 - sm((t - TL1) / .4)) * (.035 * math.sin(t * 3.3) + .015 * math.sin(t * 7.1))
				local lu = (t - TL1) / (TU1 - TL1)
				if lu > 0 and lu < 1 then ang += math.sin(lu * math.pi) * (math.sin(lu * 28) * .07) end
				if t > TU1 then ang += .09 * math.exp(-(t - TU1) * 6) * math.sin((t - TU1) * 11) end
				local sa = t - (TU1 - .05)
				local env = sa > 0 and math.exp(-sa * 4) * sm(sa / .07) * (1 - sm((t - (TS1 - .3)) / .3)) or 0
				local yawS = .55 * math.sin(sa * 20) * env
				local rollS = .07 * math.sin(sa * 20 + 1.3) * env
				local drift = sD * math.sin(t * 3.1) * lat * .16 * stag
				local tip = CFrame.new(E) * CFrame.fromAxisAngle(fF, ang) * CFrame.new(-E)
				local spin = CFrame.new(P + drift) * CFrame.Angles(0, yaw + yawS, 0) * CFrame.fromAxisAngle(fF, roll + rollS) * CFrame.new(-P)
				return spin * tip
			end
			-- the real model is re-posed by the game every frame, so we hand the performance to a copy of it: hide the original, animate the copy, swap back at the end
			local foe = {parts = {}}
			do
				local ok, c = pcall(function() local ar = tModel.Archivable; tModel.Archivable = true; local cl = tModel:Clone(); tModel.Archivable = ar; return cl end)
				if ok and c then
					for _, d in c:GetDescendants() do
						if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("Humanoid") or d:IsA("Sound") or d:IsA("Highlight") or d:IsA("ParticleEmitter") or d:IsA("Animator") then pcall(function() d:Destroy() end)
						elseif d:IsA("BasePart") then d.Anchored = true; d.CanCollide = false; d.CanTouch = false; d.CanQuery = false; d.Massless = true; foe.parts[#foe.parts + 1] = {p = d, tr = d.Transparency} end
					end
					c.Name = "FoeDizzy"; c.Parent = K.folder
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
			-- where its head area is right now (follows the body as it topples)
			local function headPoint(t)
				local o = foeOff(t)
				local p = Vector3.new(tc.X, tBase + th * .5, tc.Z)
				if o then p = o * p end
				return p
			end
			-- landing + getting up + shaking: dust, a soft ring and sparkles
			local fg = K:holder("FoeGround", CFrame.new(E + up * .15), Vector3.new(tw, .2, tw))
			
			
			local hh = K:holder("FoeHead", CFrame.new(tc), Vector3.new(tw * .5, .2, tw * .5))
			K:every(function(t) hh.CFrame = CFrame.new(headPoint(t) + up * th * .35) end)
			do local e = emit(L.wake[4], hh, width * .5, {Color = Color3.fromRGB(255, 240, 170)}); K:window(e, T.zip + .5, TU1, 22); K:burst(e, 12, TU1 + .05); K:burst(e, 10, TU1 + .3); K:burst(e, 8, TU1 + .55) end
			do local e2 = emit(L.sw[3], hh, width * .07, {Color = WHITE}); K:window(e2, T.zip + .5, TL1, 8); K:burst(e2, 6, TU1 + .1); K:burst(e2, 5, TU1 + .4) end
			-- two wind rings spin over the head, then unwind as it recovers
			local dr = {makeRing(STRIP, 8, th * .1), makeRing(STRIP2, -8, th * .09)}
			K:every(function(t)
				local a0, a1 = T.zip + .5, TU1 + .1
				local u = (t - a0) / (a1 - a0)
				local alpha = (u > 0 and u < 1) and .85 * sm(u * 5) * (1 - sm((u - .78) / .22)) or 0
				local c0 = headPoint(t)
				for i, ring in dr do
					local rad = math.max(tsz.X, tsz.Z) * (.62 + .14 * i) * (1 + .08 * math.sin(t * 9 + i))
					setRing(ring, c0.Y + th * (.38 + .12 * i) + math.sin(t * 6 + i) * th * .03, rad, t * (i == 1 and 9 or -11), alpha, th * .1, c0.X, c0.Z)
				end
			end)
			-- pixel stars orbit it (cube "+" stars facing the camera)
			local stars = {}
			for k = 1, 5 do
				local parts = {}
				for i = 1, 5 do
					local p = K:holder("DizzyStar", CFrame.new(tc), Vector3.one * .1); p.Material = Enum.Material.Neon; p.Color = (k % 2 == 0) and Color3.fromRGB(255, 232, 110) or Color3.fromRGB(255, 255, 255); p.Transparency = 1
					parts[i] = p
				end
				stars[k] = {parts = parts, ph = k / 5 * math.pi * 2}
			end
			local ss = th * .11
			local OFF = {Vector3.new(0, 0, 0), Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0), Vector3.new(0, 1, 0), Vector3.new(0, -1, 0)}
			K:every(function(t)
				local a0, a1 = T.zip + .55, TU1 + .15
				local u = (t - a0) / (a1 - a0)
				local vis = (u > 0 and u < 1) and sm(u * 6) * (1 - sm((u - .82) / .18)) or 0
				local cam = workspace.CurrentCamera
				local c0 = headPoint(t)
				for _, st in stars do
					local ang = st.ph + t * 5.2
					local pos = Vector3.new(c0.X + math.cos(ang) * tw * .5, c0.Y + th * .75 + math.sin(t * 7 + st.ph) * th * .05, c0.Z + math.sin(ang) * tw * .5)
					local base = cam and CFrame.lookAt(pos, cam.CFrame.Position) or CFrame.new(pos)
					for i, p in st.parts do
						if vis > .02 then
							local sz = ss * vis * (i == 1 and 1.1 or .8)
							p.Size = Vector3.new(sz, sz, sz * .6); p.CFrame = base * CFrame.new(OFF[i] * ss * vis * .95 * (1 + .15 * math.sin(t * 14 + st.ph))) * CFrame.Angles(0, 0, t * 3)
							p.Transparency = .05
						else p.Transparency = 1 end
					end
				end
			end)
		end
	end
	-- measured vault floor rings (A Ton Of VFX TargetCircle set) as a sky speed-ring on the floor
	do
		local ok, SL = pcall(function() return require(script.Parent:WaitForChild("HardenIron"):WaitForChild("StoneLayers")) end)
		if ok and SL and SL.tc then
			Kit.expand(SL.tc)
			for _, nm in {"Prism Circle", "Simple Jagged Circle"} do
				local rc = Kit.find(SL.tc, nm)
				local e = emit(rc, floorH, width * .13, {Color = SKY, Brightness = 1.6}); K:window(e, T.zip, T.pop + .2, 7)
			end
		end
	end
	-- ===== ZIP + POP =====
	do local e = emit(L.fx[2], bodyH, width * .03, {Color = WHITE, Brightness = 1.2}); K:burst(e, 1, T.zip) end
	do local e = emit(L.fx[3], floorH, width * .05, {Color = WHITE}); K:burst(e, 1, T.zip + .02); K:burst(e, 1, T.pop) end
	do local e = emit(L.fx[4], bodyH, width * .04, {Color = SKY}); K:burst(e, 10, T.zip + .02); K:burst(e, 8, T.pop) end
	do local e = emit(L.sw[1], bodyH, width * .09, {Color = WHITE, Brightness = 1.4}); K:burst(e, 6, T.pop); K:window(e, T.zip + .1, T.sprint1, 8) end
	do local e = emit(L.sw[2], bodyH, width * .16, {Color = WHITE, Brightness = 1.2}); K:burst(e, 5, T.pop) end
	do local e = emit(L.blast[1], floorH, width * .2, {Color = Color3.fromRGB(240, 246, 252)}); K:burst(e, 12, T.pop) end
	for _, i in {1, 2} do local e = emit(L.wake[i], bodyH, width * (i == 1 and .12 or .1), {Color = i == 1 and WHITE or MINT}); K:window(e, T.pop, T.life - .7, i == 1 and 30 or 20) end
	do local e = emit(L.wake[4], bodyH, width * .4, {Color = SKY}); K:window(e, T.zip, T.sprint1, 40); K:window(e, T.pop, T.life - .8, 22) end

	-- ===== ICON =====
	local before = tonumber(ctx.speedFrom) or 0
	local after = math.min(3, before + 1)
	local TAG0, TAG1 = T.tag0, 3.6
	local tagH = K:holder("SpeedTag", CFrame.new(ground + up * (h * 1.55)))
	local es = h * .085
	local MAP = {
		"..WW.......",
		".WWWW......",
		"WWWWWBB....",
		".WWWBBBB...",
		"..WWBBBB...",
		"....GGGG...",
		"....BBBB...",
		"....BBBBBB.",
		"...BBBBBBB.",
		"...SSSSSSS.",
	}
	do
		local filled = {}
		for rr, line in MAP do for cc = 1, #line do if line:sub(cc, cc) ~= "." then filled[rr * 100 + cc] = true end end end
		local out = {}
		for rr = 0, #MAP + 1 do
			local row = {}
			for cc = 0, 12 do
				local ch = MAP[rr] and cc >= 1 and cc <= #MAP[rr] and MAP[rr]:sub(cc, cc) or "."
				if ch == "." and (filled[(rr - 1) * 100 + cc] or filled[(rr + 1) * 100 + cc] or filled[rr * 100 + cc - 1] or filled[rr * 100 + cc + 1]) then ch = "O" end
				row[#row + 1] = ch
			end
			out[#out + 1] = table.concat(row)
		end
		MAP = out
	end
	local rng = Random.new(7)
	local cubes = {}
	local ROWS = #MAP
	for r, line in MAP do
		for c = 1, #line do
			local ch = line:sub(c, c)
			if ch ~= "." then
				local p = K:holder("Cube", CFrame.new(tagH.Position)); p.Transparency = 1
				if ch == "W" then p.Material = Enum.Material.Neon; p.Color = Color3.fromRGB(255, 255 - (r % 2) * 14, 255 - (r % 2) * 26)
				elseif ch == "G" then p.Material = Enum.Material.Neon; p.Color = Color3.fromRGB(255, 190, 40)
				elseif ch == "S" then p.Material = Enum.Material.SmoothPlastic; p.Color = Color3.fromRGB(22, 44, 120)
				elseif ch == "O" then p.Material = Enum.Material.SmoothPlastic; p.Color = Color3.fromRGB(16, 28, 78)
				else p.Material = Enum.Material.SmoothPlastic; p.Color = Color3.fromRGB(40 + (r % 2) * 22, 112 + (r % 2) * 22, 232) end
				table.insert(cubes, {p = p, x = (c - 6) * es, y = (ROWS - r) * es, d = (r - 1) * .045 + rng:NextNumber(0, .05), from = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-.4, 1), rng:NextNumber(-1, 1)) * es * 7, deep = ch == "W" and .6 or 1.1})
			end
		end
	end
	local chev = {}
	for c = 1, after do
		local bars = {}
		for b = 1, 2 do local p = K:holder("Chevron", CFrame.new(tagH.Position)); p.Material = Enum.Material.Neon; p.Color = c <= before and Color3.fromRGB(255, 196, 80) or Color3.fromRGB(255, 244, 205); p.Transparency = 1; bars[b] = p end
		chev[c] = {bars = bars, d = ROWS * .045 + .18 + (c - 1) * .08, new = c > before}
	end
	local gold = emit(L.wake[4], tagH, width * .4, {Color = Color3.fromRGB(255, 232, 160)})
	K:burst(gold, 14, TAG0 + .3)
	tagH.Size = Vector3.new(es * 9, es * ROWS, .2)
	if not ctx.manual and not ctx.showcase and after > before then
		K:at(TAG0, function() pcall(function() require(game:GetService("ReplicatedStorage"):WaitForChild("VoxelHud"):WaitForChild("StatBanner")).show("speed", true) end) end)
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

	-- sounds (Hasten set): gather, zip, run, foe dizzy, pop, icon, head shake
	local okS, V = pcall(function() return not ctx.manual and not ctx.mute and require(game:GetService("ReplicatedStorage"):WaitForChild("Presentation"):WaitForChild("SFX"):WaitForChild("VoxelMoveSFX", 2)) or nil end)
	V = okS and V or nil
	local function sfx(t, name, pos) K:at(math.max(0, t - .07), function() if V then V.play(name, pos) end end) end
	local foePos = center
	pcall(function() if ctx.targetModel and ctx.targetModel ~= model then foePos = ctx.targetModel:GetBoundingBox().Position end end)
	sfx(T.gather0, "HastenGather", center); sfx(T.zip, "HastenZip", center); sfx(T.zip + .13, "HastenRun", center); sfx(1.25, "HastenDizzy", foePos)
	sfx(T.pop, "HastenPop", center); sfx(T.tag0 - .05, "HastenIcon", center + up * h); sfx(2.9, "HastenShake", foePos)
	return K:run()
end
return M
