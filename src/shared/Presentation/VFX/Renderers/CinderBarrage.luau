--!nonstrict
-- CINDER BARRAGE v2 (ember, tier 3, ~6.1 s). Fox rears and flicks its tail; six fireballs (the approved Ember fireball: layered core/swirl/glow emitters, STRIP trail,
-- orbiting flame-stream rings) flare into orbit, five are whipped at the foe one after another, then the big sixth is wound up and hurled: Ember-style explosion,
-- 3D beam dome + blast rings, ground blaze, embers. No cube geometry; every look comes from measured vault layers.
-- Poses: CinderPoses (THROWS, IMPACT, BIG, IMPACTB, foe()).
local Kit = require(script.Parent:WaitForChild("MoveKit"))
local EL = require(script.Parent:WaitForChild("EmberMove"):WaitForChild("EmberLayers"))
local FL = require(script:WaitForChild("FangLayers"))
local Path = require(script.Parent.Parent.Parent:WaitForChild("Animations"):WaitForChild("CinderPoses")).Path
Kit.expand(EL.ball); Kit.expand(EL.burst); Kit.expand(EL.ground); Kit.expand(FL.burst); Kit.expand(FL.fire); Kit.expand(FL.body)
local M = {}
M.T = {life = 7.2}
local T = M.T
local STRIP, STRIP2, FLAME = 0, 0, 0
-- v3: the custom low-res 8x8 flipbooks are gone; flashes, slashes, flame columns and ground marks are measured pro vault layers (Skill FireBall / Ember / Cinder fang layers)
local RFB = FL.fire[1] -- flame column
local RIMP = Kit.find(EL.burst, "Flare") -- hit flash (billboard)
local RFLAT = Kit.find(EL.burst, "Shockwave1") -- hit ring on the floor
local RSLASH = Kit.find(EL.burst, "Spec1") -- spark streak
M.preload = Kit.preloader({EL.ball, EL.burst, EL.ground, FL.burst, FL.fire, FL.body}, {STRIP, STRIP2, FLAME})
local HOT, MID, DEEP = Color3.fromHex("fff0a0"), Color3.fromHex("ff7a1e"), Color3.fromHex("c8200a")
local PUFF = {tex = 0, FlipbookLayout = "Grid4x4", FlipbookMode = "OneShot", Color = {{0, "5a3a2a"}, {1, "2a2a2a"}}, Transparency = {{0, 1}, {.15, .45}, {1, 1}}, LightEmission = 0, Brightness = 1, Orientation = "FacingCamera", LockedToPart = false, RotSpeed = {-40, 40}}
local function sm(u) u = math.clamp(u, 0, 1); return u * u * (3 - 2 * u) end
local ARC = {1, .55, .15, 0}

local function ring(holder, tex, color)
	local atts, beams = {}, {}
	for i = 1, 4 do local a = Instance.new("Attachment"); a.Parent = holder; atts[i] = a end
	for i = 1, 4 do
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = atts[i], atts[i % 4 + 1]
		b.Texture = "rbxassetid://" .. tex; b.TextureMode = Enum.TextureMode.Stretch; b.TextureSpeed = 1.6
		b.Color = ColorSequence.new({ColorSequenceKeypoint.new(0, HOT), ColorSequenceKeypoint.new(.5, color), ColorSequenceKeypoint.new(1, HOT)})
		b.LightEmission = .6; b.Brightness = 2.2; b.LightInfluence = 0; b.FaceCamera = false; b.Segments = 16
		b.Transparency = NumberSequence.new(1); b.Parent = holder; beams[i] = b
	end
	local R = {beams = beams}
	function R.set(r, w, alpha, spin, prof)
		local c = 4 / 3 * math.tan(math.pi / 8) * r
		for i = 1, 4 do
			local ang = (i - 1) * math.pi / 2 + spin
			atts[i].CFrame = CFrame.Angles(0, -ang, 0) * CFrame.new(r, 0, 0) * CFrame.Angles(0, math.pi / 2, 0)
			local b = beams[i]
			b.CurveSize0 = -c; b.CurveSize1 = c; b.Width0 = w; b.Width1 = w
			if prof then
				local o = 1 - math.clamp(alpha, 0, 1)
				b.Transparency = NumberSequence.new(1 - o * prof[i], 1 - o * prof[i % 4 + 1])
			else b.Transparency = NumberSequence.new(math.clamp(alpha, 0, 1)) end
		end
	end
	R.set(.1, .1, 1, 0)
	return R
end

function M.play(parent, ctx)
	local K, keep = Kit.new(parent, ctx, {name = "CinderBarrage", life = T.life})
	if not K then return keep end
	task.defer(M.preload)
	local f = K.f
	local up = Kit.up
	local s = f.s
	local model = ctx.sourceModel
	local okB, bcf, bsz = pcall(function() return model:GetBoundingBox() end)
	if not okB or not bcf then bcf, bsz = CFrame.new(f.src + up * f.h * .5), Vector3.new(f.h * .8, f.h, f.h) end
	local H = math.max(bsz.Y, f.h * .6)
	local foeH = math.max(f.th, H * .6)
	local ts = math.max(foeH / 4, s, .9)
	local P = Vector3.new(f.dst.X, f.dst.Y, f.dst.Z)
	local G0 = Vector3.new(f.src.X, f.src.Y, f.src.Z)
	local flat = Vector3.new(P.X - G0.X, 0, P.Z - G0.Z)
	local dirF = flat.Magnitude > .01 and flat.Unit or Vector3.new(f.dir.X, 0, f.dir.Z).Unit
	local sideV = dirF:Cross(up)
	local function hz(a, r) return (sideV * math.cos(a) + dirF * math.sin(a)) * r end
	local function foeC(t)
		local q = Path.foe(t - Path.S0)
		return P + (dirF * q.a + sideV * q.b + up * q.z) * foeH + up * foeH * .5
	end
	local function foxC()
		local ok, cf = pcall(function() return model:GetBoundingBox() end)
		return ok and cf.Position or (G0 + up * H * .5)
	end
	local FoeC = K:holder("FoeC", CFrame.new(P + up * foeH * .5), Vector3.one * .3)
	local FoeF = K:holder("FoeF", CFrame.new(P + up * .2), Vector3.one * .3)
	local FoxC = K:holder("FoxC", CFrame.new(G0 + up * H * .5), Vector3.one * .3)
	local FoxF = K:holder("FoxF", CFrame.new(G0 + up * .2), Vector3.one * .3)

	local function bursts(list, holder, floor, sc, t, skip, mult)
		for _, r in list do
			if (skip and skip[r.n]) or r.n == "Shards" or r.n == "Mist2" or r.n == "Smoke" or r.n == "Spec1" or r.n == "Spec3" or r.n == "Specs" then continue end
			local flatL = r.p.Orientation == "VelocityPerpendicular"
			local e = K:emitter(r, flatL and floor or holder, sc)
			K:burst(e, math.ceil(((r.a and r.a.EmitCount) or 1) * (mult or 1)), t + ((r.a and r.a.EmitDelay) or 0))
		end
	end
	local function groundSet(pos, sc, t, skip)
		local base = CFrame.new(pos + up * .15)
		local h1 = K:holder("Ground", base)
		local h2 = K:holder("Ground2", base * CFrame.new(0, .224 * sc, 0) * CFrame.Angles(0, 0, math.rad(90)))
		for _, r in EL.ground do
			if not (skip and skip[r.n]) then
				local e = K:emitter(r, r.at == "down2" and h2 or h1, sc)
				K:burst(e, r.a.EmitCount or 1, t + (r.a.EmitDelay or 0))
			end
		end
	end
	local SKIPG = {ash = true, ["-.3"] = true, flare = true, rocs = true}
	local function loop(rec, holder, sc, t0, t1, rate, over)
		local e = K:emitter(rec, holder, sc, over)
		K:window(e, t0, t1, rate or rec.p.Rate or 30)
		return e
	end
	local function emberBoom(hold, floorH, hs, t)
		for _, r in EL.burst do
			if r.n == "Spec2" or r.n == "Spec1" or r.n == "Spec3" then continue end
			local big = r.n == "Glow" or r.n == "Flare"
			local flatL = r.p.Orientation == "VelocityPerpendicular"
			local e = K:emitter(r, flatL and floorH or hold, big and hs * .45 or hs, r.n == "Smoke2" and PUFF or big and {Brightness = math.min(r.p.Brightness or 1, 4)} or nil)
			local n = (r.a and r.a.EmitCount) or 1
			if r.n == "Smoke2" then n = 8 end
			K:burst(e, n, t)
			if r.n == "Spec1" or r.n == "Spec3" or r.n == "Glow" then K:burst(e, math.ceil(n * .6), t + .1) end
		end
	end

	local VP = {Orientation = "VelocityPerpendicular", Speed = {.05, .05}}
	local function fx(rec, holder, size, t, over)
		if over == VP then rec = RFLAT end
		if rec == RSLASH then rec = RIMP; size = size * .5 end -- Spec1 reads as a flat square when facing the camera: use the soft flare
		local o = {Size = size}
		if rec == RIMP or rec == RSLASH then o.Brightness = math.min(rec.p.Brightness or 1, 3) end
		for k, v in over or {} do o[k] = v end
		local e = K:emitter(rec, holder, 1, o)
		K:burst(e, 1, t)
		return e
	end
	for _, r in FL.body do loop(r, FoxC, .4 * s, .3, 4.4, r.p.Rate * .7) end
	groundSet(G0, .5 * s, .35, SKIPG)
	local suck = K:holder("Suck", CFrame.new(G0 + up * H * .6), Vector3.one * 3 * s)
	local inw = K:emitter(Kit.find(EL.ball, "ParticleEmitter#3"), suck, .45 * s, {Shape = "Sphere", ShapeInOut = "Inward", ShapeStyle = "Surface", Speed = {4, 7}, Lifetime = {.35, .5}, LockedToPart = false, Color = "ffb040"})
	K:window(inw, .3, 1.5, 55)
	local chH = K:holder("ChargeRing", CFrame.new(G0 + up * H * .5))
	local cr1, cr2 = ring(chH, STRIP, MID), ring(chH, STRIP2, DEEP)

	local coreR, core2R, swirlR, glowR = Kit.find(EL.ball, "circle"), Kit.find(EL.ball, "circle#4"), Kit.find(EL.ball, "swirls"), Kit.find(EL.ball, "circle#3")
	local sparkR, streakR, smokeR = Kit.find(EL.ball, "ParticleEmitter#3"), Kit.find(EL.ball, "new"), Kit.find(EL.burst, "Smoke2")
	local balls = {}
	local THR = Path.THROWS
	for i = 1, 6 do
		local big = i == 6
		local spawn = .75 + (i - 1) * .13
		local tThrow = big and Path.BIG or THR[i]
		local tHit = big and Path.IMPACTB or Path.IMPACT[i]
		local part = K:holder("Fireball", CFrame.new(P), Vector3.one * .1)
		local b = {part = part, big = big, spawn = spawn, tThrow = tThrow, tHit = tHit, ang = (i - 1) / 6 * math.pi * 2}
		b.k = big and .17 or .12
		b.paw = (not big) and ((i % 2 == 1) and 1 or -1) or nil
		b.core = K:emitter(coreR, part, .04 * s)
		b.core2 = K:emitter(core2R, part, .04 * s)
		b.hot = K:emitter(core2R, part, .03 * s, {Color = "fff0a0", LightEmission = 1, ZOffset = 1})
		b.swirl = K:emitter(swirlR, part, .03 * s)
		local sp = K:emitter(sparkR, part, (big and .5 or .28) * s, {LockedToPart = false})
		local st = K:emitter(streakR, part, (big and .55 or .3) * s, {LockedToPart = false})
		local sk = K:emitter(smokeR, part, (big and .05 or .025) * s, PUFF)
		K:window(b.core, spawn, tHit, big and 22 or 18); K:window(b.core2, spawn, tHit, 20); K:window(b.hot, spawn, tHit, 20); K:window(b.swirl, spawn, tHit, 36)
		K:window(sp, spawn + .1, tHit, big and 80 or 45); K:window(st, spawn + .1, tHit, big and 55 or 30); K:window(sk, spawn + .15, tHit, big and 40 or 24)
		local glow = K:emitter(glowR, part, (big and .22 or .1) * s)
		K:burst(glow, 1, spawn + .02); K:burst(glow, 1, tThrow)
		K:burst(K:emitter(RIMP, part, 1, {Size = (big and 3.2 or 2) * s}), 1, spawn + .04)
		K:burst(K:emitter(RIMP, part, 1, {Size = (big and 4.5 or 2.4) * s}), 1, tThrow + .02)
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position = Vector3.new(0, (big and .8 or .4) * s, 0); a1.Position = Vector3.new(0, -(big and .8 or .4) * s, 0); a0.Parent = part; a1.Parent = part
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.Texture = "rbxassetid://" .. STRIP; tr.TextureMode = Enum.TextureMode.Stretch
		tr.Color = ColorSequence.new({ColorSequenceKeypoint.new(0, HOT), ColorSequenceKeypoint.new(.35, MID), ColorSequenceKeypoint.new(1, DEEP)})
		tr.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, .1), NumberSequenceKeypoint.new(1, 1)})
		tr.WidthScale = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, .2)})
		tr.Lifetime = big and .55 or .4; tr.LightEmission = .7; tr.Brightness = 2.5; tr.FaceCamera = true; tr.Enabled = false
		tr.Parent = part
		b.tr = tr
		local rh = K:holder("BallRing", CFrame.new(P))
		b.rh = rh; b.r1 = ring(rh, FLAME, i % 2 == 0 and MID or Color3.fromHex("ffd23c"))
		b.tilt = CFrame.Angles(math.rad(20 + i * 17), 0, math.rad(i * 41))
		local fl = K:emitter(Kit.find(EL.ball, "circle#4"), part, (big and .4 or .16) * s, {Lifetime = .25})
		K:burst(fl, 2, tThrow)
		balls[i] = b
	end
	local function phase(t) return 4.2 * t + .55 * t * t end
	local function orbitPos(b, t)
		local fc = foxC()
		local a = b.ang + phase(t)
		local grow = sm((t - b.spawn) / .35)
		local r = H * (.55 + .5 * grow) * (b.big and 1.15 or 1)
		local pos = fc + hz(a, r) + up * (H * (.1 + .3 * grow) + math.sin(a * 2 + t * 3) * .1 * H)
		if b.big then pos = pos:Lerp(fc + up * H * 1.35 + dirF * H * .15, sm((t - 3.1) / .45)) end
		return pos
	end
	local flight = {}
	local function ballPos(b, t)
		if t < b.tThrow then
			local pos = orbitPos(b, t)
			if b.paw then
				local w = sm((t - (b.tThrow - .42)) / .34)
				if w > 0 then pos = pos:Lerp(foxC() + dirF * H * .62 + sideV * b.paw * H * .3 + up * H * .5, w) end
			end
			return pos, nil
		end
		if not flight[b] then flight[b] = {S = (ballPos(b, b.tThrow - .001)), T = foeC(b.tHit) + sideV * (b.big and 0 or (math.random() - .5) * foeH * .4) + up * (math.random() - .5) * foeH * .2} end
		local fl = flight[b]
		local u = math.clamp((t - b.tThrow) / (b.tHit - b.tThrow), 0, 1)
		local ue = u ^ 1.25
		return fl.S:Lerp(fl.T, ue) + up * (H * (b.big and 1.7 or 1.1)) * math.sin(math.pi * u) * (1 - ue * .3), fl.T
	end

	-- ===== v3 extra beats =====
	local muzzle = K:holder("Muzzle", CFrame.new(G0 + up * H * .8), Vector3.one * .3)
	local function sigAt(pos, size, t) groundSet(pos, size * .06, t, SKIPG) end
	sigAt(G0, 7.5 * s, .3); sigAt(G0, 8.5 * s, 2.1); sigAt(G0, 10.5 * s, 3.2)
	fx(RIMP, FoxF, 9 * s, .95, VP)
	K:burst(K:emitter(smokeR, FoxF, .08 * s, PUFF), 10, .95)
	for i = 1, 6 do
		local big = i == 6
		local tt = big and Path.BIG or Path.THROWS[i]
		fx(RSLASH, muzzle, (big and 9 or 5) * s, tt - .02)
		fx(RIMP, muzzle, (big and 7 or 3.2) * s, tt)
	end
	local b6 = balls[6]
	local suck2 = K:holder("Suck2", CFrame.new(P), Vector3.one * 3 * s)
	local inw2 = K:emitter(sparkR, suck2, .5 * s, {Shape = "Sphere", ShapeInOut = "Inward", ShapeStyle = "Surface", Speed = {7, 12}, Lifetime = {.3, .45}, LockedToPart = false, Color = "ffb040"})
	K:window(inw2, 3.0, 3.72, 90)
	K:burst(K:emitter(RIMP, b6.part, 1, {Size = 7 * s}), 1, 3.74)
	for i = 1, 5 do
		local ti = Path.IMPACT[i]
		fx(RIMP, FoeC, 6.5 * ts, ti)
		fx(RIMP, FoeF, 8 * ts, ti + .02, VP)
		fx(RSLASH, FoeC, 7 * ts, ti + .02)
		K:burst(K:emitter(sparkR, FoeC, .04 * ts, {LockedToPart = false, Speed = {6, 14}}), 14, ti)
	end
	-- the foe keeps burning from the first hit until it is blasted away, then again while it lies dazed
	local burnA = K:emitter(FL.fire[1], FoeC, .26 * ts); K:window(burnA, Path.IMPACT[1], Path.IMPACTB, 26)
	local burnB = K:emitter(FL.fire[2], FoeC, .26 * ts); K:window(burnB, Path.IMPACT[2], Path.IMPACTB, 14)
	local burnS = K:emitter(smokeR, FoeC, .06 * ts, PUFF); K:window(burnS, Path.IMPACT[1], Path.IMPACTB, 9)
	local burnL = K:emitter(FL.fire[1], FoeC, .3 * ts); K:window(burnL, Path.EV.land, 5.6, 22, true)
	local burnLS = K:emitter(smokeR, FoeC, .07 * ts, PUFF); K:window(burnLS, Path.EV.land, 5.8, 10, true)
	-- finale: flash, double starburst, floor starburst, burning sigil, fire pillar, ring of fires
	local tB2 = Path.IMPACTB
	fx(RIMP, FoeC, 10 * ts, tB2); fx(RIMP, FoeC, 16 * ts, tB2 + .09)
	fx(RIMP, FoeF, 16 * ts, tB2, VP); fx(RIMP, FoeF, 24 * ts, tB2 + .14, VP)
	fx(RSLASH, FoeC, 12 * ts, tB2 + .04); fx(RSLASH, FoeC, 15 * ts, tB2 + .1)
	sigAt(P, 15 * ts, tB2 + .05)
	local pil = K:emitter(RFB, FoeF, 1, {Size = {{0, 2.6 * ts}, {.4, 4 * ts}, {1, 1.8 * ts}}, Speed = {14 * ts, 24 * ts}, Lifetime = {.55, .85}, LockedToPart = false, SpreadAngle = {0, 10}})
	K:window(pil, tB2 + .04, tB2 + .95, 45, true)
	for i = 1, 8 do
		local pos = P + hz(i / 8 * math.pi * 2, 3.2 * ts)
		local d0 = tB2 + .15 + i * .035
		fx(RIMP, K:holder("RingF" .. i, CFrame.new(pos + up * .2)), 7 * ts, d0, VP)
		local fe = K:emitter(FL.fire[1], K:holder("RingH" .. i, CFrame.new(pos + up * .3)), .3 * ts)
		K:window(fe, d0, tB2 + 2.2, 16, true)
	end

	-- ===== v5 more VFX =====
	local tailH = K:holder("TailH", CFrame.new(G0), Vector3.one * .3)
	local tf1 = K:emitter(FL.fire[1], tailH, .22 * s); K:window(tf1, .6, 4.3, 20)
	local tf2 = K:emitter(FL.fire[2], tailH, .18 * s); K:window(tf2, .8, 4.2, 10)
	local tsp = K:emitter(sparkR, tailH, .3 * s, {LockedToPart = false, Speed = {2, 6}, Acceleration = {0, 5, 0}}); K:window(tsp, .6, 4.4, 22)
	for i = 1, 5 do
		local tt = Path.THROWS[i]
		K:burst(K:emitter(sparkR, muzzle, .4 * s, {LockedToPart = false, Speed = {5, 12}}), 14, tt)
		fx(RIMP, FoxF, 5 * s, tt, VP)
		K:burst(K:emitter(smokeR, FoxF, .05 * s, PUFF), 4, tt)
		-- scorched path: small fires left on the floor along the flight line
		for k = 1, 3 do
			local f2 = .3 + k * .17
			local pos = G0 + (P - G0) * f2 + sideV * ((i % 2 == 1) and 1 or -1) * foeH * .3
			local d0 = tt + .1 + k * .06
			local fe = K:emitter(FL.fire[1], K:holder("Path" .. i .. k, CFrame.new(pos + up * .25)), .14 * ts)
			K:window(fe, d0, d0 + 1.2, 12, true)
			fx(RIMP, K:holder("PathF" .. i .. k, CFrame.new(pos + up * .18)), 3.2 * ts, d0, VP)
		end
	end
	-- the big jump: flame column while the fox coils, take-off and landing shock rings and dust
	local col = K:emitter(RFB, FoxF, 1, {Size = {{0, 1.6 * s}, {.4, 2.6 * s}, {1, 1 * s}}, Speed = {8 * s, 14 * s}, Lifetime = {.45, .7}, LockedToPart = false, SpreadAngle = {0, 8}})
	K:window(col, 3.2, 3.7, 36)
	fx(RIMP, FoxF, 13 * s, 3.52, VP); fx(RIMP, FoxF, 16 * s, 3.98, VP); fx(RIMP, FoxF, 9 * s, 3.82, VP)
	K:burst(K:emitter(smokeR, FoxF, .1 * s, PUFF), 14, 3.52); K:burst(K:emitter(smokeR, FoxF, .1 * s, PUFF), 14, 3.98)
	K:burst(K:emitter(sparkR, FoxF, .5 * s, {LockedToPart = false, Speed = {6, 14}}), 26, 3.52)
	K:burst(K:emitter(sparkR, FoxF, .5 * s, {LockedToPart = false, Speed = {6, 14}}), 26, 3.98)
	-- proud hop at the end
	fx(RIMP, FoxC, 6 * s, 4.78); fx(RSLASH, FoxC, 7 * s, 4.74)
	K:burst(K:emitter(sparkR, FoxC, .45 * s, {LockedToPart = false, Speed = {4, 9}}), 22, 4.78)
	-- the dazed foe walks back: little embers falling off it
	local dz = K:emitter(sparkR, FoeC, .02 * ts, {LockedToPart = false, Speed = {1, 3}, Acceleration = {0, -6, 0}})
	K:window(dz, 5.7, 6.5, 8)

	-- ===== SFX (voxel-move-sfx method, 2026-12-03): one take per visible beat =====
	local okS, V = pcall(function() return not ctx.manual and not ctx.mute and require(game:GetService("ReplicatedStorage"):WaitForChild("Presentation"):WaitForChild("SFX"):WaitForChild("VoxelMoveSFX", 2)) or nil end)
	V = okS and V or nil
	local AUDIO_LATENCY = .07
	local function sfx(t, name, pos) K:at(math.max(0, t - AUDIO_LATENCY), function() if V then V.play(name, pos and pos() or foxC()) end end) end
	if V then task.defer(function() pcall(V.preload, V.CinderBarrage) end) end
	local function atFoe() return P + up * foeH * .5 end
	sfx(.3, "CbCoil"); sfx(.34, "CbSigil"); sfx(.6, "CbTailFire"); sfx(.82, "CbJump"); sfx(1.1, "CbLand")
	for i = 1, 6 do sfx(.75 + (i - 1) * .13, "CbOrbFlare") end
	sfx(1.2, "CbOrbit"); sfx(2.1, "CbSigil"); sfx(3.2, "CbSigil")
	local TH, HI = {"CbThrowA", "CbThrowB", "CbThrowC"}, {"CbHitA", "CbHitB", "CbHitC"}
	for i = 1, 5 do
		sfx(Path.THROWS[i], TH[(i - 1) % 3 + 1]); sfx(Path.THROWS[i] + .15, "CbPathFire")
		sfx(Path.IMPACT[i], HI[(i - 1) % 3 + 1], atFoe)
	end
	sfx(3.0, "CbCharge"); sfx(3.5, "CbDeepCoil"); sfx(3.56, "CbBigJump"); sfx(Path.BIG + .03, "CbBigThrow"); sfx(3.85, "CbComet"); sfx(3.98, "CbLand")
	sfx(Path.IMPACTB, "CbBoom", atFoe); sfx(Path.IMPACTB + .05, "CbShock", atFoe); sfx(Path.IMPACTB + .05, "CbPillar", atFoe)
	sfx(4.35, "CbFly", atFoe); sfx(4.45, "CbRingFire", atFoe); sfx(4.78, "CbHop"); sfx(Path.EV.land, "CbCrash", atFoe); sfx(5.0, "CbEmbers", atFoe); sfx(Path.EV.up, "CbGetUp", atFoe)

	local light = K:light("ff7a2e", 11 * s, FoeC)
	for i = 1, 5 do
		local ti = Path.IMPACT[i]
		emberBoom(FoeC, FoeF, .1 * ts, ti)
		groundSet(P + hz(i * 1.3, foeH * .25), (.28 + .03 * i) * ts, ti + .03, SKIPG)
		loop(FL.fire[1], FoeC, .3 * ts, ti, ti + .3, 60)
	end
	local tB = Path.IMPACTB
	emberBoom(FoeC, FoeF, .3 * ts, tB)
	bursts(FL.burst, FoeC, FoeF, .3 * ts, tB, {Impact = true, Spread1 = true}, 1)
	bursts(FL.burst, FoeC, FoeF, .2 * ts, tB + .12, {Smoke = true, Mist2 = true, Impact = true, Spread1 = true}, .7)
	groundSet(P, 1.2 * ts, tB + .02, {ash = true, ["-.3"] = true})
	groundSet(P, 1.6 * ts, tB + .2, {ash = true, ["-.3"] = true})
	loop(FL.fire[1], FoeC, .8 * ts, tB, Path.EV.land, 100)
	loop(FL.fire[3], FoeC, .6 * ts, tB, Path.EV.land, 30)
	local embers = K:emitter(sparkR, FoeC, .05 * ts, {LockedToPart = false, Speed = {6, 16}, Acceleration = {0, 6, 0}})
	K:burst(embers, 30, tB); K:window(embers, tB, tB + 1.3, 20, true)
	local linger = K:emitter(smokeR, FoeC, .1 * ts, PUFF)
	K:window(linger, tB + .3, tB + 1.6, 12, true)
	bursts(FL.burst, FoeC, FoeF, .2 * ts, Path.EV.land, {Mist2 = true, Whirls2 = true, Impact = true, Spread1 = true}, .8)
	groundSet(P + dirF * foeH * 1.1, .8 * ts, Path.EV.land, SKIPG)
	local toB = P + up * foeH * .5
	local domeBase = P + up * .2
	local dome = {}
	for i, lat in {0, 30, 58} do
		local h = K:holder("DomeLat" .. i, CFrame.new(toB))
		dome[#dome + 1] = {h = h, r = ring(h, STRIP, i == 1 and HOT or MID), lat = math.rad(lat), kind = "lat"}
	end
	for i, yaw in {0, 60, 120} do
		local h = K:holder("DomeMer" .. i, CFrame.new(toB))
		dome[#dome + 1] = {h = h, r = ring(h, STRIP, i == 2 and HOT or MID), yaw = math.rad(yaw), kind = "mer"}
	end
	for _, d in dome do for _, bm in d.r.beams do bm.LightEmission = 1; bm.Brightness = 5 end end
	local blastH = K:holder("BlastRing", CFrame.new(toB))
	local br1, br2 = ring(blastH, STRIP, MID), ring(blastH, STRIP2, HOT)
	local blastH2 = K:holder("BlastRing2", CFrame.new(toB) * CFrame.Angles(math.rad(70), 0, math.rad(20)))
	local br3 = ring(blastH2, STRIP, MID)
	local rainH = K:holder("Rain", CFrame.new(P + up * foeH * 3), Vector3.one * .3)
	loop(sparkR, rainH, .035 * ts, tB + .4, 5.8, 35, {LockedToPart = false, Acceleration = {0, -14, 0}, Speed = {1, 5}})

	local cam = not ctx.manual and not ctx.noShake and workspace.CurrentCamera
	local RunS = game:GetService("RunService")
	local shakes = {}
	local sname = "CinderShake" .. game:GetService("HttpService"):GenerateGUID(false)
	local function shake(t0, amp, dur)
		K:at(t0, function()
			if not cam then return end
			table.insert(shakes, {t0 = os.clock(), amp = amp, dur = dur})
			if #shakes == 1 then
				RunS:BindToRenderStep(sname, Enum.RenderPriority.Camera.Value + 1, function()
					local now, a = os.clock(), 0
					for i = #shakes, 1, -1 do
						local u = now - shakes[i].t0
						if u > shakes[i].dur then table.remove(shakes, i) else a = math.max(a, (1 - u / shakes[i].dur) ^ 2 * shakes[i].amp) end
					end
					if #shakes == 0 or not K.folder.Parent then RunS:UnbindFromRenderStep(sname); return end
					cam.CFrame = cam.CFrame * CFrame.Angles(math.rad(math.noise(now * 25, 1) * a), math.rad(math.noise(now * 25, 2) * a), 0)
				end)
			end
		end)
	end
	shake(.9, .3, .5)
	for i = 1, 5 do shake(Path.IMPACT[i], .35 + .05 * i, .25) end
	shake(Path.BIG, .5, .3); shake(3.74, .6, .3); shake(tB, 2.4, .8); shake(Path.EV.land, 1.0, .4)
	K.folder.Destroying:Connect(function() pcall(function() RunS:UnbindFromRenderStep(sname) end) end)

	K:every(function(t)
		local foe = foeC(t)
		local fc = foxC()
		FoeC.CFrame = CFrame.new(foe); FoeF.CFrame = CFrame.new(P.X, P.Y + .2, P.Z)
		FoxC.CFrame = CFrame.new(fc); FoxF.CFrame = CFrame.new(fc.X, G0.Y + .2, fc.Z)
		suck.CFrame = CFrame.new(fc + up * H * .15)
		local sg = 0
		for i = 1, 5 do if math.abs(t - THR[i]) < .3 then sg = (i % 2 == 1) and 1 or -1 end end
		muzzle.CFrame = CFrame.new(fc + dirF * H * .62 + sideV * sg * H * .3 + up * H * .5)
		tailH.CFrame = CFrame.new(fc - dirF * H * .5 + up * H * .2)
		suck2.CFrame = CFrame.new((ballPos(b6, math.min(t, b6.tThrow - .01))))
		do
			local g = sm((t - .3) / .7) * (1 - sm((t - 1.4) / .3))
			chH.CFrame = CFrame.new(fc) * CFrame.Angles(math.rad(90), 0, math.sin(t * 3) * .3)
			cr1.set((2.0 - .9 * g) * s, (.2 + .3 * g) * s, 1 - .75 * g, t * 9, ARC)
			cr2.set((1.7 - .8 * g) * s, (.18 + .25 * g) * s, 1 - .65 * g, -t * 12, ARC)
			if g < .02 then cr1.set(1, .1, 1, 0); cr2.set(1, .1, 1, 0) end
		end
		for _, b in balls do
			local live = t >= b.spawn and t < b.tHit + .05
			if not live then b.tr.Enabled = false; b.r1.set(.1, .1, 1, 0)
			else
				local pos, tgt = ballPos(b, t)
				local grow = sm((t - b.spawn) / .3)
				local fly = t >= b.tThrow
				local k = b.k * (b.big and (1 + .5 * sm((t - 3.1) / .6)) or 1)
				if fly and tgt then b.part.CFrame = CFrame.lookAt(pos, tgt) * CFrame.Angles(0, math.rad(90), 0)
				else b.part.CFrame = CFrame.new(pos) * (CFrame.lookAt(Vector3.zero, dirF)) end
				local pulse = 1 + .12 * math.sin(t * 30 + b.ang)
				local g = math.max(grow, .05)
				b.core.Size = Kit.nseq(coreR.p.Size, k * .65 * s * g * pulse)
				b.core2.Size = Kit.nseq(core2R.p.Size, k * .5 * s * g * pulse)
				b.hot.Size = Kit.nseq(core2R.p.Size, k * (b.big and .14 or .3) * s * g)
				b.swirl.Size = Kit.nseq(swirlR.p.Size, k * .8 * s * g)
				b.tr.Enabled = grow > .5
				local rr = (b.big and 1.0 or .5) * s * (1 + .5 * (fly and 1 or 0)) * g * (1 + (b.big and .5 * sm((t - 3.1) / .6) or 0))
				b.rh.CFrame = CFrame.new(pos) * b.tilt * CFrame.Angles(0, t * 2, 0)
				b.r1.set(rr, (b.big and .5 or .22) * s * g, .3 + .1 * math.sin(t * 9), t * 8, ARC)
			end
		end
		if t >= tB then
			local u = math.clamp((t - tB) / .55, 0, 1)
			local e = 1 - (1 - u) ^ 3
			br1.set((.5 + 5 * e) * ts, (1.6 - 1 * u) * ts, u, t * 4)
			br2.set((.4 + 3.6 * e) * ts, (1.2 - .8 * u) * ts, .1 + .9 * u, -t * 6)
			br3.set((.4 + 4.2 * e) * ts, (1 - .6 * u) * ts, .15 + .85 * u, t * 5)
			local du = math.clamp((t - tB) / .45, 0, 1)
			local R = (.6 + 3.4 * (1 - (1 - du) ^ 3)) * ts
			local alpha = du < .25 and .05 or .05 + .95 * (du - .25) / .75
			local w = (1.1 - .9 * du) * ts
			local c = domeBase + up * (.3 + .6 * du) * ts
			for _, d in dome do
				if d.kind == "lat" then
					d.h.CFrame = CFrame.new(c + up * R * math.sin(d.lat)); d.r.set(R * math.cos(d.lat), w, alpha, t * 3 + d.lat)
				else
					d.h.CFrame = CFrame.new(c) * CFrame.Angles(0, d.yaw + t * .8, 0) * CFrame.Angles(0, 0, math.rad(90)); d.r.set(R, w * .8, math.min(1, alpha + .1), -t * 4, {1, .7, .7, 1})
				end
			end
		end
		rainH.CFrame = CFrame.new(foe.X, P.Y + foeH * 3, foe.Z)
		local lt = .5 + (t > .6 and t < tB and .8 or 0) + Kit.after(t, tB, 8, .35) + Kit.after(t, Path.EV.land, 3, .2)
		for i = 1, 5 do lt += Kit.after(t, Path.IMPACT[i], 2.2, .12) end
		light.Brightness = lt
		light.Range = 11 * ts * (1 + Kit.after(t, tB, 1.2, .4))
	end)
	return K:run()
end

return M
