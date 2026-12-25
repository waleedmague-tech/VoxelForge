--!nonstrict
-- RIPTIDE v3 "Riptide Pod" (tide tier 3, 2026-12-07). One picture: a LIVING WHIRLPOOL. The foe stands at the bottom of a funnel made of sea creatures (Blender voxel models, Pod folder, solved by PodRig):
--   Rip Eel = bursts out of the caster's slam, leaps over the floor, and climbs the funnel wall in a spiral; a second eel bursts out of the floor behind the foe and joins (double helix). Both swim with a body wave and lean into the turn.
--   Tide Minnows = orbit the caster while it charges, trail the eel, then three counter-rotating rings (the old "side currents") weave round the funnel and scatter at the finale.
--   Whirl Conch = the eye of the whirlpool above the funnel, spins faster as it tightens, pops at X.   Tide Manta = leaps out, circles the rim with wing trails, soars off.
--   Sea Stars = pop out of the mini whirlpools, hop-dance, bounce onto the ring geysers of the loved Ripple finale.
-- Water layers: Splash Jet + Ripple vault layers (kept light so the models read), vault Star pack Whispers / Swirl / Specs (RiptideLayers). Timings: Animations.RiptidePoses.Path.
local RS = game:GetService("ReplicatedStorage")
local CPS = game:GetService("ContentProvider")
local Kit = require(script.Parent:WaitForChild("MoveKit"))
local L = require(script.Parent:WaitForChild("Ripple"):WaitForChild("RippleLayers"))
local SJ = require(script.Parent:WaitForChild("SplashJet"):WaitForChild("SplashJetLayers"))
local RL = require(script:WaitForChild("RiptideLayers"))
local PodRig = require(script:WaitForChild("PodRig"))
local PodT = script:WaitForChild("Pod")
local P = require(RS:WaitForChild("Presentation"):WaitForChild("Animations"):WaitForChild("RiptidePoses")).Path
for _, l in {L.ring, L.burst, L.ball, SJ.punch, SJ.slam, SJ.geyser, SJ.orb, RL.star} do Kit.expand(l) end
local M = {}
M.T = {launch = P.SL, contact = P.X, life = P.LIFE}
local preP = Kit.preloader({L.ring, L.burst, L.ball, SJ.punch, SJ.slam, SJ.geyser, SJ.orb, RL.star})
function M.preload()
	preP()
	local l = {}
	for _, d in PodT:GetDescendants() do if d:IsA("MeshPart") then l[#l + 1] = d end end
	pcall(CPS.PreloadAsync, CPS, l)
end
local sin, cos, pi, clamp, exp, atan2, abs = math.sin, math.cos, math.pi, math.clamp, math.exp, math.atan2, math.abs
local UPF = CFrame.Angles(pi / 2, 0, 0) -- holder whose Front (look) points up
local LFU = CFrame.Angles(0, 0, -pi / 2) -- holder whose Left points up (the Swirl card lies flat on the floor)
local function sm(u) u = clamp(u, 0, 1); return u * u * (3 - 2 * u) end
local function frac(x) return x - math.floor(x) end
local function backOut(u) u = clamp(u, 0, 1) - 1; return 1 + 2.4 * u * u * u + 1.4 * u * u end
local function bump(t, t0, w) local a = (t - t0) / w; if a > 0 and a < 1 then local s = sin(pi * a); return s * s end return 0 end

function M.play(parent, ctx)
	local K, keep = Kit.new(parent, ctx, {name = "Riptide", life = P.LIFE})
	if not K then return keep end
	task.defer(M.preload)
	local f = K.f
	local s, h, th, up = f.s, f.h, f.th, Kit.up
	local ts = math.max(th / 4, s, .9)
	local right = f.dir:Cross(up).Unit
	local src = f.src + up * .14
	local fc = (f.hit and f.dst or (f.dst + right * ts * 3.5)) + up * .14 -- foe on the floor
	local fl = fc.Y
	local flat = (fc - src) * Vector3.new(1, 0, 1)
	local D = math.max(flat.Magnitude, 6)
	local fdir = flat.Magnitude > .01 and flat.Unit or f.dir
	local chest = fc + up * (th * .5)
	local chestF = fc + up * (th * .6)
	local low = K.low
	local rnd = Random.new()
	local SL, CT, RCH, WPK, IMP, X = P.SL, P.CT, P.RCH, P.WPK, P.IMP, P.X
	local mid = (src + fc) * .5
	local arenaR = math.max(math.min(D * .7, 11 * ts), 5)
	local u = clamp(th, 2.4, 9) -- the foe's height is the unit every creature is scaled by
	local Rw = clamp(th * .5 + 2, 3.8, 5.5)
	local rIn = clamp(th * .2 + .7, 1.2, 2)
	local END = X + 2.4
	local rg1 = clamp(th * .9 + 3.5, 6, 11)
	local rg2, rg3 = rg1 * 1.7, rg1 * 2.4
	-- the funnel: radius grows with height, the foe stands at the bottom
	local Hc = clamp(u * 1.55, 5, 10)
	local Rb, Rt = u * .5 + .7, u * .95 + 1.2

	-- ===== helpers =====
	local function pool(list, names, holder, sc, over, counts)
		local set = {}
		for _, n in names do
			local r = Kit.find(list, n)
			local o = {LockedToPart = false}
			for k, v in over or {} do o[k] = v end
			local e = K:emitter(r, holder, sc, o)
			set[#set + 1] = {e = e, n = (counts and counts[n]) or (r.a and r.a.EmitCount) or 1}
		end
		return set
	end
	local function emit(set, mult)
		for _, x in set do x.e:Emit(math.max(1, math.floor(x.n * (mult or 1) * (low and .6 or 1) + .5))) end
	end
	local function holderAt(name, pos, size, rot) return K:holder(name, CFrame.new(pos) * (rot or CFrame.identity), size) end
	local function mkFx(list, names, sc, over, counts, rot)
		local hd = holderAt("Fx", src, nil, rot)
		local set = pool(list, names, hd, sc, over, counts)
		return function(pos, mult) hd.CFrame = CFrame.new(pos) * (rot or CFrame.identity); emit(set, mult) end
	end
	local function mkRip(sc)
		local hd = holderAt("Rip", src)
		local set = pool(SJ.geyser, {"WaterRippleBlue", "WaterRippleWhite"}, hd, sc)
		local set2 = pool(SJ.slam, {"ShockwaveWater1"}, hd, sc * .8)
		return function(pos, mult) hd.CFrame = CFrame.new(pos + up * .05); emit(set, mult); emit(set2, mult) end
	end
	local function mkSplash(sc)
		local hu = holderAt("SplU", src, nil, UPF)
		local set = pool(SJ.punch, {"ShardSplash1", "BubbleSplash1", "StarsBurst1", "WaterCracklesTrail1"}, hu, sc)
		local hb = holderAt("SplB", src)
		local set2 = pool(L.ball, {"dots", "shards", "water", "B"}, hb, sc * .45)
		return function(pos, mult) hu.CFrame = CFrame.new(pos) * UPF; hb.CFrame = CFrame.new(pos + up * .5); emit(set, mult); emit(set2, mult) end
	end
	local function mkGeyser(sc, light)
		local hd = holderAt("Gey", src, Vector3.new(14, .4, 14) * sc)
		local set = pool(SJ.geyser, light and {"WaterStars", "WaterBubbles", "WaterCracklesGravity", "Waterburstfacecamera", "WaterSplash"} or {"WaterStars", "WaterBubbles", "WaterCracklesGravity", "Waterburstground", "Waterburstfacecamera", "WaterSplash"}, hd, sc)
		return function(pos, mult) hd.CFrame = CFrame.new(pos + up * .1); emit(set, mult) end
	end
	local function mkBurst(sc, noBlob)
		local hd = holderAt("Burst", chest)
		local counts = {["chris texture"] = 4, ["ToonLightning"] = 1, ["blue middle"] = 4, ["Wind Flip"] = 3, ["Spec"] = 28, ["Glow Line"] = 8, ["Charge"] = 1, ["LIGHT 1"] = 1}
		local names = {"blue middle", "LIGHT 1", "chris texture", "Wind Flip", "Spec", "Glow Line", "Flare", "mid light", "ToonLightning", "Specs"}
		if noBlob then names = {"blue middle", "LIGHT 1", "Wind Flip", "Spec", "Glow Line", "Flare", "mid light", "Specs"} end
		local set = pool(L.burst, names, hd, sc, nil, counts)
		return function(pos, mult) hd.CFrame = CFrame.new(pos); emit(set, mult) end
	end
	local function mkOrbX(sc)
		local hd = holderAt("OrbX", chest)
		local set = pool(SJ.orb, {"flash", "dots2", "rings"}, hd, sc)
		return function(pos, mult) hd.CFrame = CFrame.new(pos); emit(set, mult) end
	end
	local function colorFx(hex, sc) return mkFx(L.burst, {"Flare"}, sc, {Color = hex, Brightness = 1.4}) end
	local function cycle(make, n) local fns = {}; for i = 1, n do fns[i] = make() end; local i = 0; return function(pos, mult) i = i % n + 1; fns[i](pos, mult) end end -- pooled emitters need >= .04 s between uses: rotate through a few
	local function arenaPoint(rr) local a = rnd:NextNumber() * 2 * pi; return mid + (fdir * cos(a) + right * sin(a)) * (rr or arenaR) * math.sqrt(rnd:NextNumber()) end
	local function floorOf(p) return Vector3.new(p.X, fl, p.Z) end
	local function radial(a) return right * cos(a) + fdir * sin(a) end
	local function look(pos, fwd, upv)
		if fwd.Magnitude < 1e-4 then fwd = fdir end
		fwd = fwd.Unit
		if abs(fwd:Dot(upv)) > .985 then upv = right end
		return CFrame.lookAt(pos, pos + fwd, upv)
	end

	local lightF = K:light("7fb8ff", 22 * ts, holderAt("FoeLight", fc + up * th * .8))
	local lightC = K:light("7fb8ff", 16 * ts, holderAt("CastLight", src + up * h * .7))

	-- ===== shared pools (every one is a rotating cycle: no pool is emitted twice in one frame) =====
	local popC = cycle(function() return mkFx(SJ.punch, {"BubbleSplash1"}, .07 * ts, nil, nil, UPF) end, 8)
	local bigBub = mkFx(SJ.punch, {"BubbleSplash1"}, .32 * ts, nil, nil, UPF)
	local mouthB = cycle(function() return mkFx(SJ.punch, {"BubbleSplash1"}, .12 * ts, nil, nil, UPF) end, 3)
	local shSplash = mkSplash(.12 * ts)
	local baseGey = cycle(function() return mkGeyser(.2 * ts, true) end, 6)
	local floorRip = cycle(function() return mkRip(.26 * ts) end, 6)
	local fountain = cycle(function() return mkFx(SJ.slam, {"BubbleCrash1"}, .2 * ts, nil, nil, UPF) end, 4)
	local fountain2 = cycle(function() return mkFx(SJ.geyser, {"WaterBubbles"}, .22 * ts) end, 3)
	local rainSpl = cycle(function() return mkSplash(.13 * ts) end, 4)
	local rainRip = cycle(function() return mkRip(.22 * ts) end, 4)
	local whispFx = cycle(function() return mkFx(RL.star, {"Whispers"}, .3 * ts, {Color = "b4e4ff", Brightness = 3, Drag = 2}, nil, UPF) end, 5)
	local sparkFx = cycle(function() return mkFx(RL.star, {"Specs2", "Specs"}, .16 * ts, {Brightness = 4}) end, 5)
	local swirlBig = cycle(function() return mkFx(RL.star, {"Swirl"}, Rw * .25, {Speed = .6, Color = "7fc8ff", Brightness = 3}, nil, LFU) end, 2)
	local swirlSm = cycle(function() return mkFx(RL.star, {"Swirl"}, .5 * ts, {Speed = .6, Color = "7fc8ff", Brightness = 3}, nil, LFU) end, 3)
	local mouthP = src + up * h * .95 + fdir * h * .35
	local foamC = cycle(function()
		local hd = holderAt("Foam", src, Vector3.new(13.5, .25, 13.5))
		local set = pool(L.ring, {"Suds22", "Suds11"}, hd, 1)
		return function(pos, k) hd.CFrame = CFrame.new(pos + up * .15); hd.Size = Vector3.new(13.5, .25, 13.5) * .16 * ts * (k or 1); emit(set, .3) end
	end, 5)

	-- ===== water ribbons behind the creatures =====
	local trF = Instance.new("Folder"); trF.Name = "Trails"; trF.Parent = K.folder
	local function mkTrail(width, life, c0, c1, tr0)
		local part = Instance.new("Part"); part.Anchored = true; part.CanCollide = false; part.CanQuery = false; part.CanTouch = false; part.CastShadow = false; part.Transparency = 1; part.Size = Vector3.one * .1
		part.CFrame = CFrame.new(fc + up * -50); part.Parent = trF
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position = Vector3.new(0, width / 2, 0); a1.Position = Vector3.new(0, -width / 2, 0); a0.Parent = part; a1.Parent = part
		local tr = Instance.new("Trail"); tr.Attachment0 = a0; tr.Attachment1 = a1; tr.Lifetime = life; tr.FaceCamera = true; tr.LightEmission = .5; tr.MinLength = .05; tr.Enabled = false
		tr.Color = ColorSequence.new(c0 or Color3.fromHex("a8e4ff"), c1 or Color3.fromHex("2b92ff"))
		tr.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, tr0 or .3), NumberSequenceKeypoint.new(1, 1)})
		tr.WidthScale = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, .1)})
		tr.Parent = part
		local T = {part = part, tr = tr, on = false}
		function T.move(pos) if not T.on then T.on = true; part.CFrame = CFrame.new(pos); tr:Clear(); tr.Enabled = true else part.CFrame = CFrame.new(pos) end end
		function T.off() if T.on then T.on = false; tr.Enabled = false end end
		return T
	end

	-- ===== the cast (Blender voxel models, anchored, solved by PodRig); all sized from the foe's height =====
	local podF = Instance.new("Folder"); podF.Name = "Pod"; podF.Parent = K.folder
	local function mk(name, k, glow) return PodRig.new(PodT[name], podF, k, glow) end
	local KE, KMin, KM, KC, KS = u * 3.2 / 45, u * .085, u * .1, u * .065, u * .075
	local eel1 = mk("RipEel", KE, Color3.fromHex("a8f4ff"))
	local eel2 = mk("RipEel", KE * .8, Color3.fromHex("ffd0ec")); eel2:tint(Color3.fromHex("ffc4e6"))
	local manta = mk("TideManta", KM, Color3.fromHex("8fe8ff"))
	local conch = mk("WhirlConch", KC, Color3.fromHex("ffe6f4"))

	-- ===== the funnel and the eels' head paths (analytic, so the school can follow) =====
	local function omega(t)
		local g, im, lo = sm((t - RCH) / (WPK - RCH)), sm((t - WPK) / (IMP - WPK)), sm((t - X) / .5)
		return (2.5 + 1.5 * g + 1.5 * im + 5 * lo) * (1 + .45 * (bump(t, P.SURGE[1], .7) + bump(t, P.SURGE[2], .7)))
	end
	local OT, OD = {}, 1 / 90
	do
		local a = -pi / 2
		OT[0] = a
		for i = 1, math.ceil((X + 1.6 - RCH) / OD) do a += omega(RCH + (i - 1) * OD) * OD; OT[i] = a end
	end
	local function orbA(t)
		local x = clamp((t - RCH) / OD, 0, #OT)
		local i = math.floor(x)
		local a0, a1 = OT[i], OT[math.min(i + 1, #OT)]
		return a0 + (a1 - a0) * (x - i)
	end
	local function squeeze(t) return (1 - .5 * sm((t - IMP) / (X - IMP))) * (1 - .55 * sm((t - X) / .5)) end -- the funnel tightens at the implosion, then everything spirals up and out
	local function conePt(a, y01, t, yAdd, rAdd)
		local r = (Rb + (Rt - Rb) * clamp(y01, 0, 1) ^ 1.15 + (rAdd or 0)) * squeeze(t)
		local rv = radial(a) * r
		local lo = sm((t - X) / .8)
		return Vector3.new(fc.X + rv.X, fl + (yAdd or 0) + Hc * y01 + u * 4.2 * lo * lo, fc.Z + rv.Z)
	end
	local yJ1, yJ2 = 4.6 * KE, 4.6 * KE * .8
	-- eel 1: bursts out of the slam, leaps in an arc, swoops into the funnel's foot and climbs the wall
	local EP = conePt(-pi / 2, 0, 0, yJ1)
	local bz0 = Vector3.new(src.X + fdir.X * .5 * ts, fl - 1.3 * ts, src.Z + fdir.Z * .5 * ts)
	local bz1 = Vector3.new(src.X + fdir.X * D * .3 + right.X * ts * .9, fl + yJ1 + 3.4 * u, src.Z + fdir.Z * D * .3 + right.Z * ts * .9)
	local bz2 = Vector3.new(EP.X - right.X * D * .28, fl + yJ1 + 1.1 * u, EP.Z - right.Z * D * .28)
	local function bez(w) local v = 1 - w; return bz0 * (v * v * v) + bz1 * (3 * v * v * w) + bz2 * (3 * v * w * w) + EP * (w * w * w) end
	local function head1(t)
		if t < RCH then
			local w = clamp((t - SL) / CT, 0, 1)
			return bez(w) + right * (sin(w * pi * 3) * ts * .5 * sin(w * pi))
		end
		local y01 = .93 * sm((t - RCH) / (WPK - RCH) * .92) + .05 * sin(t * 1.3) * sm((t - WPK) / .4)
		return conePt(orbA(t), y01, t, yJ1)
	end
	-- eel 2: bursts out of the floor on the far side at the first surge and climbs the opposite side of the wall
	local E2 = P.SURGE[1] - .1
	local function head2(t)
		local y01 = -.36 + 1.12 * sm((t - E2) / 1.7)
		return conePt(orbA(t) + pi, y01, t, yJ2)
	end

	-- ===== an eel: spine joints follow the head's trail, a body wave runs down it, it leans into the turn =====
	local cum = {[0] = 0}
	local rj = {}
	for i = 0, 20 do rj[i] = eel1:restJoint("sp_" .. i) end
	for i = 1, 20 do cum[i] = cum[i - 1] + (rj[i] - rj[i - 1]).Magnitude end
	local function makeEel(cfg)
		local pod, headF = cfg.pod, cfg.head
		local E = {EJ = {}}
		local trail = {}
		do local p0 = headF(cfg.t0); for m = 80, 1, -1 do trail[#trail + 1] = p0 - up * (m * .45) end end
		local acc = {m = 0, r = 0, w = 0, f = 0, s = 0}
		local trH = mkTrail(u * .5, .55, Color3.fromHex("e6f8ff"), Color3.fromHex("2b92ff"), .25)
		local trT = mkTrail(u * .3, .5, Color3.fromHex("a8e4ff"), Color3.fromHex("2b92ff"), .4)
		local EJ = E.EJ
		function E.update(t, dt)
			if t < cfg.t0 or t > X + .95 then pod:hide(); trH.off(); trT.off(); return end
			pod:show()
			local hp = headF(t)
			trail[#trail + 1] = hp
			if #trail > 400 then table.remove(trail, 1) end
			pod.f = math.max(1 - sm((t - (X + .25)) / .6), .02)
			local Kc = pod.base * pod.f
			local walkI, p0, ac = #trail, trail[#trail], 0
			local B = {[0] = hp}
			for i = 1, 20 do
				local want = cum[i] * Kc
				while walkI > 1 do
					local p1 = trail[walkI - 1]
					local seg = (p0 - p1).Magnitude
					if ac + seg >= want then B[i] = p0:Lerp(p1, (want - ac) / math.max(seg, 1e-4)); break end
					ac += seg; p0 = p1; walkI -= 1
				end
				if not B[i] then B[i] = trail[1] end
			end
			-- body wave: sideways offsets that grow toward the tail and travel down the body
			local amp = cfg.wave * Kc * 2.6 * (1 - .5 * sm((t - RCH) / .5)) + 0
			for i = 0, 20 do
				local a = B[i - 1] or B[i]; local b = B[i + 1] or B[i]
				local d = a - b
				local side = d:Cross(Vector3.yAxis)
				side = side.Magnitude > .05 and side.Unit or right
				local w = sin(t * 7.5 - i * .55 + cfg.ph) * amp * (.12 + .88 * i / 20) * (1 + .4 * bump(t, P.SURGE[1], .8) + .4 * bump(t, P.SURGE[2], .8))
				EJ[i] = B[i] + side * w
			end
			local coil = sm((t - RCH) / .5)
			for i = 0, 20 do
				local d
				if i == 0 then d = EJ[0] - EJ[1] elseif i == 20 then d = EJ[19] - EJ[20] else d = EJ[i - 1] - EJ[i + 1] end
				local inward = (fc - EJ[i]) * Vector3.new(1, 0, 1)
				local upv = Vector3.yAxis
				if inward.Magnitude > .1 then upv = (Vector3.yAxis * cos(.5 * coil) + inward.Unit * sin(.5 * coil)) end
				pod:setJoint("sp_" .. i, look(EJ[i], d, upv))
			end
			local open = .1 + .18 * (.5 + .5 * sin(t * 6 + cfg.ph)) + .5 * bump(t, cfg.t0 + .05, .6) + .45 * bump(t, X - .1, .5) + .3 * bump(t, P.SURGE[1], .5) + .3 * bump(t, P.SURGE[2], .5)
			pod:setT("jaw", CFrame.Angles(-open, 0, 0))
			pod:setT("head", CFrame.Angles(.12 * sin(t * 5 + cfg.ph), .16 * sin(t * 3.3 + cfg.ph), .1 * sin(t * 4 + cfg.ph)))
			for k = 0, 1 do
				local sg = k == 0 and 1 or -1
				pod:setT("barb" .. k .. "_1", CFrame.Angles(.3 * sin(t * 6 + k * 2), 0, sg * (.25 + .2 * sin(t * 5 + k))))
				pod:setT("barb" .. k .. "_2", CFrame.Angles(.4 * sin(t * 7 + k * 2 + 1), 0, sg * .3 * sin(t * 6 + k)))
			end
			pod:setT("finL", CFrame.Angles(0, 0, .55 * sin(t * 8.5 + cfg.ph)))
			pod:setT("finR", CFrame.Angles(0, 0, -.55 * sin(t * 8.5 + cfg.ph)))
			pod:setT("tailfin", CFrame.Angles(0, .6 * sin(t * 7.5 - 20 * .55 + cfg.ph), 0))
			pod:update(CFrame.new(hp))
			local fwd = (EJ[0] - EJ[3]); fwd = fwd.Magnitude > .01 and fwd.Unit or fdir
			trH.move(EJ[0] + fwd * 2.5 * Kc * 4 + up * 1.2 * Kc * 4); trT.move(EJ[18] + up * 1.5 * Kc * 4)
			if cfg.fx then
				for k, v in acc do acc[k] = v + dt end
				local lk = low and 1.8 or 1
				if acc.m > .08 * lk then acc.m = 0; mouthB(hp + fwd * 1.6 * Kc * 4 + up * .6, .35) end
				if hp.Y < fl + yJ1 + 1.4 * u and acc.r > .1 * lk then acc.r = 0; floorRip(floorOf(hp), .45) end
				if acc.f > .2 * lk then acc.f = 0; if t < RCH + .2 then baseGey(floorOf(EJ[10]), .7) end end
				if acc.w > .11 * lk then acc.w = 0; whispFx(EJ[16] + up * .4, .8) end
				if acc.s > .2 * lk then acc.s = 0; sparkFx(EJ[19] + up * .3, .6) end
			end
		end
		return E
	end
	local E1 = makeEel({pod = eel1, head = head1, t0 = SL, wave = 1, ph = 0, fx = true})
	local E2o = makeEel({pod = eel2, head = head2, t0 = E2, wave = .9, ph = 2.1, fx = false})
	local EJ = E1.EJ

	-- ===== the school of Tide Minnows: escorts follow eel 1, three counter-rotating rings weave round the funnel =====
	local fish = {}
	local NE, NSd = low and 3 or 5, low and 3 or 4
	local ringY = {.2, .5, .8}
	local function escPos(m, t)
		local an = m.ph + m.sp * t
		return src + up * (m.hh * (1 + .1 * t) + .15 * ts * sin(t * 5 + m.ph)) + radial(an) * (m.rad * (1 - .25 * sm(t / SL)))
	end
	local function chasePos(m, t)
		local hp = head1(math.max(t - m.lag, SL))
		local rv = (hp - fc) * Vector3.new(1, 0, 1)
		local out = rv.Magnitude > .5 and rv.Unit or right
		local w = sm((t - RCH) / .4)
		local lat = right * m.lat * (1 - w) + out * (m.lat * w)
		return hp + lat + up * (m.dy + .2 * u * sin(t * 4 + m.ph))
	end
	local function ringPos(m, t)
		local a = m.dir * (orbA(t) + pi / 2) * m.spd + m.ao
		local y01 = clamp(ringY[m.j] + .05 * sin(t * 2.3 + m.ph) + m.yo, .05, .98)
		return conePt(a, y01, t, 1.4 * KMin * 4, m.ro + .25 * u * sin(t * 1.7 + m.ph))
	end
	local function addFish(kind, j, i, t0, lag)
		local m = {pod = mk("TideMinnow", KMin), kind = kind, t0 = t0, lag = lag, j = j, ph = rnd:NextNumber() * 6.28, sp = rnd:NextNumber(2.4, 4.2) * (rnd:NextNumber() < .5 and 1 or -1),
			rad = ts * rnd:NextNumber(1.1, 1.9), hh = h * rnd:NextNumber(.3, .95), dur = rnd:NextNumber(.9, 1.2), tv = X + .9 + rnd:NextNumber() * .5,
			lat = (i % 2 == 0 and 1 or -1) * u * (.35 + .22 * math.floor((i - 1) / 2) + rnd:NextNumber() * .15), dy = u * (rnd:NextNumber() * .6 - .05), lastDir = fdir, popped = false,
			dir = (j % 2 == 1) and -1 or 1, spd = 1 + .07 * (j - 2), ao = (i - 1) / NSd * 2 * pi + j * 1.3 + rnd:NextNumber() * .4, yo = (rnd:NextNumber() - .5) * .1, ro = (rnd:NextNumber() - .3) * .35 * u}
		m.tr = (not low) and mkTrail(u * .1, .3, Color3.fromHex("e6f8ff"), Color3.fromHex("6cc4ff"), .45) or nil
		if kind == "side" then
			local ang = ({1.0, -1.0, 2.4})[j]
			m.S = fc + (-fdir * cos(ang) + right * sin(ang)) * Rt * 1.9 * (1 + .08 * i) + up * (.5 * u + .25 * u * i)
		end
		fish[#fish + 1] = m
	end
	for i = 1, NE do addFish("esc", 0, i, .2 + (i - 1) * .18, .2 + (i - 1) * .12) end
	for j = 1, 3 do for i = 1, NSd do addFish("side", j, i, P.SIDE[j] + (i - 1) * .07, 0) end end
	local function fishPos(m, t)
		if m.burst then local tt = t - X; return m.bp + m.bv * tt + Vector3.new(0, -9 * tt * tt, 0) end
		if m.kind == "esc" then
			local ch = chasePos(m, t)
			local w = sm((t - SL) / .35)
			if w < 1 then return escPos(m, t):Lerp(ch, w) end
			return ch
		end
		local w = clamp((t - m.t0) / m.dur, 0, 1)
		return m.S:Lerp(ringPos(m, t), sm(w)) + up * (sin(pi * w) * u * .8)
	end
	local function fishUpdate(m, t, dt)
		if t < m.t0 or t > m.tv + .4 then m.pod:hide(); if m.tr then m.tr.off() end; return end
		if t >= X and not m.burst then
			local bp = fishPos(m, X)
			local out = (bp - fc) * Vector3.new(1, 0, 1); out = out.Magnitude > .1 and out.Unit or radial(rnd:NextNumber() * 6.28)
			m.bp = bp; m.bv = out * rnd:NextNumber(8, 15) + up * rnd:NextNumber(7, 14); m.burst = true
		end
		m.pod:show()
		local pos = fishPos(m, t)
		local d = fishPos(m, t + .05) - pos
		if d.Magnitude < .01 then d = m.lastDir else m.lastDir = d end
		local sp = clamp(d.Magnitude / .05 / 14, .5, 1.8)
		local fs = backOut((t - m.t0) / .3) * (1 - sm((t - m.tv) / .35))
		m.pod.f = math.max(fs, .02)
		local wag = sin(t * 17 * sp + m.ph)
		local inward = (fc - pos) * Vector3.new(1, 0, 1)
		local bank = (m.kind == "side" and -m.dir * .45 or .25 * sin(t * 3 + m.ph)) * sm((t - RCH) / .5)
		local cf = look(pos, d, up) * CFrame.Angles(0, 0, bank)
		m.pod:setT("tail", CFrame.Angles(0, .7 * wag, 0))
		m.pod:setT("finL", CFrame.Angles(0, 0, .5 * sin(t * 12 + m.ph)))
		m.pod:setT("finR", CFrame.Angles(0, 0, -.5 * sin(t * 12 + m.ph)))
		m.pod:setT("dorsal", CFrame.Angles(0, .2 * wag, 0))
		m.pod:setT("body", CFrame.Angles(0, .12 * sin(t * 17 * sp + m.ph - 1), 0))
		m.pod:update(cf * CFrame.new(-m.pod:restPos("body") * (m.pod.base * m.pod.f)))
		if m.tr then m.tr.move(pos) end
		if not m.vanished and t >= m.tv then m.vanished = true; if m.tr then m.tr.off() end; popC(pos, .7); sparkFx(pos, .6) end
	end

	-- ===== the Tide Manta: leaps out of the water, circles the rim of the funnel with water ribbons off its wingtips, soars off at the finale =====
	local MT0 = 2.55
	local Rm = Rt * 1.5 + 2.5
	local Hm = Hc * 1.05 + 2
	local yM0 = 3 * KM * 4
	local function mantaPos(t)
		local w = sm((t - MT0) / .9)
		local a = -2.3 + 1.2 * (t - MT0)
		local r = Rm * (1 + .3 * sm((t - X) / 1.2))
		local y = fl + yM0 + (Hm - yM0) * w + .9 * sin(t * 1.9) * w + u * 2.2 * sm((t - X) / 1.4)
		local rv = radial(a) * r
		return Vector3.new(fc.X + rv.X, y, fc.Z + rv.Z)
	end
	local mAcc = {w = 0, s = 0}
	local trWL, trWR, trMT = mkTrail(u * .28, .7, Color3.fromHex("e6f8ff"), Color3.fromHex("4fb0f4"), .3), mkTrail(u * .28, .7, Color3.fromHex("e6f8ff"), Color3.fromHex("4fb0f4"), .3), mkTrail(u * .14, .8, Color3.fromHex("8fe8ff"), Color3.fromHex("4fb0f4"), .3)
	local function mantaUpdate(t, dt)
		if t < MT0 or t > X + 2.4 then manta:hide(); trWL.off(); trWR.off(); trMT.off(); return end
		manta:show()
		manta.f = math.max((.45 + .55 * sm((t - MT0) / .6)) * (1 - sm((t - (X + 1.3)) / 1.0)), .02)
		local pos = mantaPos(t)
		local d = mantaPos(t + .05) - pos
		local cf = look(pos, d, up) * CFrame.Angles(0, 0, .35 * sm((t - MT0) / .9))
		local fl1 = sin(t * 3.4)
		for i = 1, 3 do
			local ph = sin(t * 3.4 - i * .6)
			manta:setT("wL" .. i, CFrame.Angles(0, 0, .3 * ph)); manta:setT("wR" .. i, CFrame.Angles(0, 0, -.3 * ph))
			manta:setT("tail" .. i, CFrame.Angles(0, .25 * sin(t * 3.4 - i * .9), 0))
		end
		manta:setT("body", CFrame.Angles(.06 * fl1, 0, 0))
		for _, nm in {"hornL", "hornR"} do
			manta:setT(nm .. "1", CFrame.Angles(.14 * sin(t * 3), 0, 0)); manta:setT(nm .. "2", CFrame.Angles(.22 * sin(t * 3.4 + 1), 0, 0))
		end
		manta:update(cf * CFrame.new(-manta:restPos("body") * (manta.base * manta.f)))
		local Kc = manta.base * manta.f
		local wl, wr = manta.world["wL3"], manta.world["wR3"]
		if wl and wr then trWL.move(wl.Position + wl.RightVector * -3 * Kc * 4); trWR.move(wr.Position + wr.RightVector * 3 * Kc * 4) end
		local mt3 = manta.world["tail3"]; if mt3 then trMT.move(mt3.Position + up * .4) end
		for k, v in mAcc do mAcc[k] = v + dt end
		if mAcc.w > .14 * (low and 1.8 or 1) then
			mAcc.w = 0
			local sd = cf.RightVector * (10 * Kc)
			whispFx(pos + sd - cf.LookVector * 2 * ts, .7); whispFx(pos - sd - cf.LookVector * 2 * ts, .7)
			if pos.Y < fl + 4 * ts then floorRip(floorOf(pos), .6) end
		end
		if mAcc.s > .2 * (low and 1.8 or 1) then mAcc.s = 0; sparkFx(pos + cf.LookVector * 12 * Kc - up * 1, .6) end
	end

	-- ===== the Whirl Conch: the eye of the whirlpool, hovering over the funnel =====
	local CT0 = RCH + .2
	local conchAng = 0
	local function conchPos(t) return fc + up * (Hc * .95 + .4 * sin(t * 2.6) + u * 4.2 * sm((t - X) / .8) ^ 2) end
	local cAcc = 0
	local function conchUpdate(t, dt)
		if t < CT0 or t > X + .7 then conch:hide(); return end
		conch:show()
		local im = sm((t - IMP) / (X - IMP))
		local w = 3 + 10 * sm((t - CT0) / (IMP - CT0)) + 8 * im
		conchAng += w * dt
		conch.f = math.max(backOut((t - CT0) / .35) * (1 - .12 * im) * (1 + .4 * sm((t - X) / .1)) * (1 - sm((t - (X + .15)) / .45)), .02)
		local pos = conchPos(t) + Vector3.new(sin(t * 55), sin(t * 47), cos(t * 61)) * .05 * u * im
		conch:setT("shell", CFrame.Angles(0, conchAng, 0))
		conch:setT("eyeL", CFrame.Angles(.15 * sin(t * 3), 0, -.15 + .1 * sin(t * 4)))
		conch:setT("eyeR", CFrame.Angles(.15 * sin(t * 3 + 1), 0, .15 + .1 * sin(t * 4.3)))
		conch:setT("base", CFrame.Angles(.06 * sin(t * 2.2), .1 * sin(t * 1.7), 0))
		conch:update(look(pos, -fdir, up))
		cAcc += dt
		if cAcc > .12 * (low and 1.8 or 1) then cAcc = 0; sparkFx(pos + up * (7 * KC * 4) + radial(rnd:NextNumber() * 6.28) * 2.5 * KC * 4, .6); if rnd:NextNumber() < .5 then mouthB(pos + up * 3 * KC * 4, .3) end end
	end

	-- ===== the Sea Stars: pop out of the mini whirlpools, hop-dance, then bounce out onto the finale's ring geysers =====
	local NSt = low and 6 or 9
	local stars = {}
	local satAng = {1.3, -1.3, 2.35, -2.35}
	for k = 1, NSt do
		local sa = P.SAT[k]
		local st = {pod = mk("SeaStar", KS), mode = "wait", pos = Vector3.zero, vel = Vector3.zero, ph = rnd:NextNumber() * 6.28, yaw = rnd:NextNumber() * 6.28, spinv = 0, born = 0, cool = 0, rt = 0, tv = X + 1.7 + k * .1, t0 = sa and sa + 1.3 or math.huge}
		if sa then st.home = fc + (-fdir * cos(satAng[k]) + right * sin(satAng[k])) * Rw * 1.8; st.home = floorOf(st.home) end
		stars[k] = st
	end
	local function starUpdate(st, t, dt)
		st.cool -= dt
		if st.mode == "wait" then
			if st.home and t >= st.t0 and t < X then st.mode = "air"; st.pos = st.home; st.vel = Vector3.new(0, 21, 0); st.born = t; st.spinv = 9
			else return end
		end
		if t > st.tv + .5 then st.pod:hide(); return end
		st.pod:show()
		if st.mode == "air" then
			st.vel += Vector3.new(0, -62, 0) * dt; st.pos += st.vel * dt
			st.yaw += st.spinv * dt
			if st.pos.Y <= fl and st.vel.Y < 0 then
				st.pos = Vector3.new(st.pos.X, fl, st.pos.Z)
				if st.vel.Y < -7 then
					st.vel = Vector3.new(st.vel.X * .5, -st.vel.Y * .42, st.vel.Z * .5); st.spinv *= .6
					if st.cool <= 0 then st.cool = .15; rainSpl(st.pos, .6); rainRip(st.pos, .8) end
				else st.vel = Vector3.zero; st.mode = "rest"; st.rt = t end
			end
		end
		local hop = 0
		if st.mode == "rest" then
			hop = abs(sin((t - st.rt) * 5 + st.ph)) * .5 * ts
			st.yaw += sin(t * 4 + st.ph) * 1.4 * dt
		end
		st.pod.f = math.max(backOut((t - st.born) / .28) * (1 - sm((t - st.tv) / .4)), .02)
		local air = st.mode == "air" and 1 or 0
		for a = 0, 4 do
			local ang = a * 2 * pi / 5
			local axis = Vector3.new(cos(ang), 0, sin(ang))
			local bend = .45 * sin(t * 9 + a * 1.3 + st.ph) - .5 * air
			st.pod:setT("arm" .. a .. "_1", CFrame.fromAxisAngle(axis, bend))
			st.pod:setT("arm" .. a .. "_2", CFrame.fromAxisAngle(axis, bend * .6))
		end
		st.pod:update(CFrame.new(st.pos + up * hop) * CFrame.Angles(0, st.yaw, 0))
		if not st.vanished and t >= st.tv then st.vanished = true; sparkFx(st.pos + up * ts, 1.2); popC(st.pos + up * ts, .8); rainSpl(st.pos, .5) end
	end

	-- ===== bubbles: orbit the caster, ride the current, spin into the whirlpool, rise off the floor, burst at the finale =====
	local Wm = math.max(2.6 * ts, th * .6)
	local riverA = src + fdir * math.min(2.2 * ts, D * .2)
	local function riverPt(w, t)
		local bend = sin(w * pi) * Wm * .9 * sin(t * 1.6 + 1.7)
		local p = riverA:Lerp(EP, w)
		return Vector3.new(p.X, fl, p.Z) + right * bend
	end
	local bubF = Instance.new("Folder"); bubF.Name = "Bubbles"; bubF.Parent = K.folder
	local function ball(mat, col, tr, refl)
		local b = Instance.new("Part"); b.Shape = Enum.PartType.Ball; b.Anchored = true; b.CanCollide = false; b.CanQuery = false; b.CanTouch = false; b.CastShadow = false
		b.Material = mat; b.Color = col; b.Transparency = tr; b.Reflectance = refl or 0; b.Size = Vector3.one * .1; b.Parent = bubF
		return b
	end
	local bubs = {}
	for i = 1, (low and 16 or 30) do
		bubs[i] = {p = ball(Enum.Material.Glass, Color3.fromHex("a8e4ff"), 1, .12), hl = ball(Enum.Material.Neon, Color3.new(1, 1, 1), 1), mode = "off", t0 = 0, life = 0, sz = .3, ph = 0, pos = Vector3.zero, vel = Vector3.zero}
	end
	local curT, popBudget, riseAcc, fountAcc, orbAcc = 0, 0, 0, 0, 0
	local function spawnOrbit(b, t)
		b.mode = "orbit"; b.t0 = t; b.sz = ts * rnd:NextNumber(.2, .4); b.rad = ts * rnd:NextNumber(.9, 1.7); b.hh = h * rnd:NextNumber(.25, .9)
		b.sp = rnd:NextNumber(2.5, 4.5) * (rnd:NextNumber() < .5 and 1 or -1); b.ph = rnd:NextNumber() * 6.28
	end
	local function spawnRise(b, t, pos, big)
		b.mode = "free"; b.t0 = t; b.life = rnd:NextNumber(1.2, 2.4); b.sz = ts * rnd:NextNumber(.26, .62) * (big and 1.6 or 1); b.pos = pos; b.ph = rnd:NextNumber() * 6.28
		b.vel = Vector3.new(rnd:NextNumber(-.6, .6), rnd:NextNumber(2.5, 5), rnd:NextNumber(-.6, .6))
	end
	local function popB(b)
		b.mode = "off"; b.p.Transparency = 1; b.hl.Transparency = 1
		if popBudget > 0 then popBudget -= 1; popC(b.pos, .25) end
	end
	local function bubBlast(center, n, speed)
		for _, b in bubs do
			if n <= 0 then break end
			if b.mode == "off" or b.mode == "ride" or b.mode == "spin" then
				if b.mode == "off" then spawnRise(b, curT, center) end
				b.mode = "free"; b.t0 = curT; b.life = rnd:NextNumber(1.0, 2.2)
				b.vel = Vector3.new(rnd:NextNumber(-1, 1), rnd:NextNumber(.1, 1), rnd:NextNumber(-1, 1)).Unit * rnd:NextNumber(.5, 1) * (speed or 12)
				n -= 1
			end
		end
	end
	local function bubUpdate(t, dt)
		curT = t; popBudget = 1
		local cam = workspace.CurrentCamera
		local cr = cam and cam.CFrame.RightVector or Vector3.xAxis
		local cu = cam and cam.CFrame.UpVector or up
		if t >= .1 and t < SL - .15 then
			orbAcc += dt
			if orbAcc > .08 then orbAcc = 0; for _, b in bubs do if b.mode == "off" then spawnOrbit(b, t); break end end end
		end
		if t >= .1 and t < END then
			riseAcc += dt
			local gap = .22 - .1 * clamp(t / X, 0, 1)
			if riseAcc > gap then riseAcc = 0; for _, b in bubs do if b.mode == "off" then spawnRise(b, t, arenaPoint() + up * .3, rnd:NextNumber() < .2); break end end end
		end
		for _, b in bubs do
			if b.mode ~= "off" then
				local a = t - b.t0
				if b.mode == "orbit" then
					if t >= SL then b.mode = "ride"; b.u = 0; b.lane = rnd:NextNumber(-.5, .5); b.spd = rnd:NextNumber(.45, .8); b.t0 = t
					else
						local an = b.ph + b.sp * t
						b.pos = src + up * (b.hh * (1 + .25 * a)) + radial(an) * b.rad * (1 - .2 * sm(t / SL))
					end
				end
				if b.mode == "ride" then
					b.u += dt * b.spd
					if b.u >= 1 then
						b.mode = "spin"; b.t0 = t
						local rel = riverPt(1, t) - fc
						b.sa = atan2(rel:Dot(fdir), rel:Dot(right)); b.sr = math.max(rel.Magnitude, rIn); b.sy = .3
					else
						local w = math.min(b.u, .999)
						b.pos = riverPt(w, t) + right * b.lane * Wm * .35 + up * (.45 * ts + b.sz * .5 + .2)
					end
				elseif b.mode == "spin" then
					b.sa += (2.5 + 3 * (1 - clamp(b.sr / Rw, 0, 1))) * dt; b.sr = math.max(rIn * .8, b.sr - dt * .9); b.sy += dt * (1 + .6 * clamp((t - RCH) / (WPK - RCH), 0, 1))
					b.pos = fc + (right * cos(b.sa) + fdir * sin(b.sa)) * b.sr + up * b.sy
					if t >= IMP + b.ph * .04 then popB(b); continue end
				elseif b.mode == "free" then
					b.vel = Vector3.new(b.vel.X * (1 - dt * .6), b.vel.Y + .5 * dt, b.vel.Z * (1 - dt * .6))
					b.pos += b.vel * dt + Vector3.new(sin(t * 3 + b.ph), 0, cos(t * 2.6 + b.ph)) * .8 * dt
					if a >= b.life then popB(b); continue end
				end
				local sz = b.sz * sm(a / .2)
				if b.mode == "free" then sz *= 1 + .3 * sm((a - b.life + .12) / .12) end
				b.p.Size = Vector3.one * sz; b.p.CFrame = CFrame.new(b.pos); b.p.Transparency = .38
				b.hl.Size = Vector3.one * sz * .3; b.hl.CFrame = CFrame.new(b.pos + (-cr * .22 + cu * .26) * sz); b.hl.Transparency = .1
			end
		end
		fountAcc += dt
		local fg = .36 - .18 * clamp(t / X, 0, 1)
		if t >= .1 and t < END and fountAcc > fg then
			fountAcc = 0
			fountain(arenaPoint(), .7)
			if rnd:NextNumber() < .5 then fountain2(arenaPoint(), .6) end
		end
	end

	-- ===== events: the charge, the slam, the arrival, the surges, the schools, mini whirlpools, the implosion, the finale =====
	local ripA = {mkRip(.3 * s), mkRip(.5 * s), mkRip(.75 * s), mkRip(1.0 * s), mkRip(1.25 * s)}
	for i, t in {.1, .35, .6, .85, 1.1} do K:at(t, function() ripA[i](src + fdir * h * .3, 1); lightC.Brightness = .8 + i * .15 end) end
	for _, t in {.15, .55, .95} do K:at(t, function() swirlSm(src, 1); foamC(src, 1 + t * .5); sparkFx(src + up * h * .5, 1) end) end
	for _, m in fish do -- each minnow pops out of a bubble when it appears
		K:at(m.t0, function() local p = m.kind == "esc" and escPos(m, m.t0) or m.S; popC(p, .8); sparkFx(p, .7) end)
	end
	-- the ground rumbles where the eel will burst out (anticipation)
	for i = 0, 3 do K:at(SL - .5 + i * .12, function() local p = src + fdir * (.5 * ts + i * .15 * ts); floorRip(p, .8); swirlSm(p, .8); sparkFx(p + up * .3, 1) end) end
	local splHead, burstB, flareC = cycle(function() return mkSplash(.3 * ts) end, 2), cycle(function() return mkBurst(.28 * ts, true) end, 2), colorFx("00e5ff", .3 * ts)
	local hitGey, hitSpl, hitOrb, hitRip = cycle(function() return mkGeyser(.6 * ts, true) end, 3), cycle(function() return mkSplash(.4 * ts) end, 3), cycle(function() return mkOrbX(.55 * ts) end, 3), cycle(function() return mkRip(.8 * ts) end, 3)
	local ripW = cycle(function() return mkRip(.5 * ts) end, 4)
	K:at(SL, function() -- the slam: the eel bursts out of the floor
		splHead(src + fdir * h * .4, 1); burstB(src + up * h * .5, 1); flareC(src + up * h * .5, 1); bigBub(src + up * h * .4, 1); foamC(src, 1.4); ripW(src + fdir * h * .3, 1.1)
		hitGey(src + fdir * .5 * ts, 1); hitSpl(src + fdir * .5 * ts, .8); lightF.Brightness = 3; lightC.Brightness = 3
	end)
	K:at(SL + .1, function() hitGey(src + fdir * 1.2 * ts, .7); sparkFx(src + up * 2 * ts, 1.5) end)
	K:at(RCH, function() -- the eel reaches the foe and starts to climb; the conch blooms above the funnel
		hitGey(fc, .8); hitSpl(fc + up * th * .3, .8); hitRip(fc, .9); hitOrb(chestF, .6); bigBub(chestF, .9); foamC(fc, 1.4); lightF.Brightness = 5
		bubBlast(chestF, 6, 9)
		for k = 0, 5 do local a = k / 6 * 2 * pi; local p = fc + radial(a) * rIn * 1.3; K:at(RCH + .05 + k * .06, function() baseGey(p, 1); sparkFx(p + up * .5, 1) end) end
	end)
	K:at(CT0, function() local p = conchPos(CT0) + up * 3 * KC * 4; bigBub(p, .9); hitOrb(p, .5); sparkFx(p, 1.6) end)
	K:at(MT0, function() local p = floorOf(mantaPos(MT0)); hitGey(p, .8); hitRip(p, .8); bigBub(p + up * ts, .9); foamC(p, 1); sparkFx(p + up * 1.5, 1.4) end)
	K:at(E2, function() -- the second eel bursts out of the floor behind the foe
		local p = floorOf(head2(E2 + .25))
		hitGey(p, 1); hitSpl(p + up * .3, .8); hitRip(p, .8); bigBub(p + up * ts, .9); sparkFx(p + up * 1, 1.5); lightF.Brightness = 4
	end)
	for _, st in P.SURGE do
		K:at(st, function() -- another push: the caster's ripples, and geysers pop along the first eel's body
			ripW(src + fdir * h * .3, 1.2); burstB(src + up * h * .5, .8); bigBub(mouthP, .8); lightC.Brightness = 3; lightF.Brightness = 4
			bubBlast(src + up * h * .5, 3, 8)
		end)
		for k = 0, 9 do K:at(st + k * .035, function() local p = EJ[k * 2]; if p then baseGey(floorOf(p), 1); if k % 3 == 0 then floorRip(floorOf(p), .7) end end end) end
	end
	for j, t0 in P.SIDE do
		K:at(t0 + .35, function() local ang = ({1.0, -1.0, 2.4})[j]; local p = floorOf(fc + (-fdir * cos(ang) + right * sin(ang)) * Rt * 1.9); ripW(p, .9); foamC(p, 1); sparkFx(p + up * .6, 1) end)
		K:at(t0 + .95, function() hitRip(fc, .4); lightF.Brightness = 3; sparkFx(fc + up * th * .8, 1) end)
	end
	local sats = {}
	for j, st in P.SAT do
		local ang = satAng[j]
		local pos = fc + (-fdir * cos(ang) + right * sin(ang)) * Rw * 1.8
		sats[j] = {t0 = st, pos = pos, acc = 0}
		K:at(st, function() swirlSm(pos, 1.2); ripW(pos, .8); foamC(pos, 1); sparkFx(pos + up * .5, 1); bigBub(pos + up * .6, .6) end)
		K:at(st + .35, function() ripW(pos, .7); whispFx(pos + up * .3, 1) end)
		K:at(st + .7, function() ripW(pos, .6); swirlSm(pos, .8) end)
		K:at(st + 1.3, function() -- the mini whirlpool pops and a Sea Star hops out
			hitGey(pos, .6); hitSpl(pos + up * .5, .7); hitRip(pos, .7); bigBub(pos + up * ts, .9); sparkFx(pos + up * 1, 1.3); bubBlast(pos + up * ts, 3, 7)
		end)
	end
	for i = 0, 6 do K:at(RCH + .2 + i * .35, function() swirlBig(fc, 1) end) end -- the whirlpool floor swirl, re-emitted
	for i = 0, 7 do K:at(.5 + i * .55, function() ripW(src + radial(i * 2.1) * 1.4 * ts, .5) end) end -- the caster conducts: small rings around it
	K:at(IMP, function() -- the implosion: everything is pulled in
		lightF.Brightness = 6; hitOrb(chestF, .5); foamC(fc, 1.6)
		for k = 0, 9 do local a = k / 10 * 2 * pi; local p = fc + radial(a) * rIn * 2.2; K:at(IMP + k * .02, function() sparkFx(p + up * 1, 1); whispFx(p, 1) end) end
	end)

	-- the loved ring-geyser finale (Ripple v3) with the pod bursting out of it: conch pops, stars rain onto the ring, school scatters, eels spiral up
	local geyF, burstF, orbF = mkGeyser(.85 * ts), mkBurst(.5 * ts), mkOrbX(.95 * ts)
	local ripFin = {mkRip(1.5 * ts), mkRip(1.9 * ts), mkRip(2.3 * ts)}
	local splF, ripCF = mkSplash(.5 * ts), mkRip(.8 * s)
	K:at(X, function()
		geyF(fc, 1); burstF(chest + up * th * .2); orbF(chestF, 1); splF(fc); ripFin[1](fc); ripCF(src); lightF.Brightness = 10
		bubBlast(chestF, 20, 14)
		for k = 0, 5 do whispFx(fc + radial(k / 6 * 2 * pi) * rIn, 1.4) end
		sparkFx(chestF, 2)
		local cp = conchPos(X) + up * 3 * KC * 4
		hitOrb(cp, .9); sparkFx(cp, 2.2); bigBub(cp, 1.2); hitSpl(cp, .7)
		local a0 = rnd:NextNumber() * 2 * pi
		for k, st in stars do
			local a = a0 + (k - 1) / #stars * 2 * pi
			local tgt = floorOf(fc + (fdir * cos(a) + right * sin(a)) * rg1 * (.65 + .5 * rnd:NextNumber()))
			local tau = .6 + .09 * k
			if st.mode == "wait" then st.pos = st.home or (cp - up * 3 * KC * 4); st.born = X end
			st.mode = "air"; st.t0 = math.huge; st.vel = (tgt - st.pos) / tau + Vector3.new(0, .5 * 62 * tau, 0)
			st.spinv = rnd:NextNumber(8, 14) * (rnd:NextNumber() < .5 and 1 or -1)
		end
	end)
	K:at(X + .14, function() geyF(fc, .8); ripFin[2](fc) end)
	K:at(X + .3, function() geyF(fc, .6); ripFin[3](fc) end)
	K:at(X + .5, function() geyF(fc, .4); splF(fc, .6) end)
	local function ringPops(n, r, t0, gap, gey, rip)
		local a0 = rnd:NextNumber() * 2 * pi
		for k = 0, n - 1 do
			local a = a0 + k / n * 2 * pi
			local pos = fc + (fdir * cos(a) + right * sin(a)) * r
			K:at(t0 + k * gap, function() gey(pos); rip(pos, .7); lightF.Brightness = 3 end)
		end
	end
	ringPops(7, rg1, X + .05, .05, mkGeyser(.4 * ts), mkRip(.5 * ts))
	ringPops(11, rg2, X + .3, .04, mkGeyser(.34 * ts), mkRip(.45 * ts))
	ringPops(15, rg3, X + .6, .035, mkGeyser(.3 * ts), mkRip(.4 * ts))
	local gsR, rsR = mkGeyser(.3 * ts), mkRip(.4 * ts)
	for k = 0, 9 do
		local a, r = rnd:NextNumber() * 2 * pi, rg3 * math.sqrt(rnd:NextNumber())
		local pos = fc + (fdir * cos(a) + right * sin(a)) * r
		K:at(X + 1.0 + k * .09, function() gsR(pos, .8); rsR(pos, .6) end)
	end
	for k = 0, 8 do K:at(X + .5 + k * .22, function() whispFx(arenaPoint(arenaR), 1); if k % 2 == 0 then sparkFx(arenaPoint(arenaR) + up * 1.5, .8) end end) end
	local rainAcc, spAcc, whAcc, cmAcc = 0, 0, 0, 0
	local spiralPop = cycle(function() return mkFx(SJ.punch, {"BubbleSplash1"}, .08 * ts, nil, nil, UPF) end, 5)

	-- ===== per frame =====
	K:every(function(t, dt)
		lightF.Brightness = lightF.Brightness * exp(-dt * 4.5)
		lightC.Brightness = lightC.Brightness * exp(-dt * 4)
		E1.update(t, dt); E2o.update(t, dt)
		for _, m in fish do fishUpdate(m, t, dt) end
		mantaUpdate(t, dt)
		conchUpdate(t, dt)
		for _, st in stars do starUpdate(st, t, dt) end
		-- the charge: bubbles from the mouth and mist around the caster
		if t >= .1 and t < SL + .1 then
			cmAcc += dt
			if cmAcc > .07 then cmAcc = 0; mouthB(mouthP, .35); if rnd:NextNumber() < .5 then whispFx(src + radial(rnd:NextNumber() * 2 * pi) * ts * 1.3, .8) end end
		end
		-- the whirlpool floor: three spiral arms of tiny splashes, ripples, mist and sparks
		if t >= RCH + .15 and t < IMP + .25 then
			spAcc += dt
			if spAcc > .06 * (low and 2 or 1) then
				spAcc = 0
				local g = sm((t - RCH) / (WPK - RCH))
				for arm = 0, 2 do
					local w = frac(t * .8 + arm / 3)
					local r = Rw * 1.1 * (1 - w) + rIn * .6
					local a = arm * 2 * pi / 3 + t * 3.4 + (1 - w) * 2.6
					local p = fc + radial(a) * r
					spiralPop(p + up * .1, .25 + .25 * g)
					local rr = rnd:NextNumber()
					if rr < .15 then foamC(p, .3 + .2 * g) elseif rr < .4 then floorRip(p, .25 + .2 * g) elseif rr < .65 then whispFx(p + up * .2, .6) elseif rr < .8 then sparkFx(p + up * (.4 + rnd:NextNumber() * Hc * .4 * g), .5) end
				end
			end
		end
		-- mist rising around the funnel
		if t >= RCH + .3 and t < IMP then
			whAcc += dt
			if whAcc > .14 then whAcc = 0; local a = rnd:NextNumber() * 2 * pi; local y01 = rnd:NextNumber() * .9; whispFx(conePt(a, y01, t, 0, .5), .8) end
		end
		-- mini whirlpools spin their foam
		for _, sa in sats do
			local w = (t - sa.t0) / 1.3
			if w >= 0 and w <= 1 then
				sa.acc += dt
				if sa.acc > .06 then
					sa.acc = 0
					for arm = 0, 1 do
						local r = (1 - w) * 1.9 * ts + .2
						local a2 = t * 7 + arm * pi
						local p = sa.pos + radial(a2) * r
						spiralPop(p + up * .1, .22)
						if rnd:NextNumber() < .25 then foamC(p, .25) end
					end
				end
			end
		end
		-- the rain after the finale: little splashes and rings all over the arena
		if t >= X + .5 and t < END then
			rainAcc += dt
			if rainAcc > .1 then rainAcc = 0; local p = arenaPoint(arenaR * 1.2); rainSpl(p, .6); if rnd:NextNumber() < .7 then rainRip(p, .7) end end
		end
		bubUpdate(t, dt)
	end)

	for _, e in K.all do e.Brightness = math.min(e.Brightness, 30) end
	warn(string.format("RIPTIDE th=%.2f ts=%.2f h=%.2f s=%.2f D=%.1f Hc=%.1f Rb=%.1f Rt=%.1f KE=%.3f", th, ts, h, s, D, Hc, Rb, Rt, KE))
	return K:run()
end

return M
