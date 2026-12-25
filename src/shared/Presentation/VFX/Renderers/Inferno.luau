--!nonstrict
-- INFERNO = RING OF FIRE RUSH (ember tier 4, 8.6 s). The fox charges, dashes in a spiral and runs blazing circles around the foe (a light ring of fire builds
-- where it runs), the ring tightens into a spinning fire vortex that lifts the foe and spins him, then lets him drop: one clean shockwave and a scorch mark. The fox trots home.
-- Measured layers only: EmberLayers (ball/burst/ground), InfernoLayers (AoE33 cracks), CinderBarrage FangLayers (fire billboards). One fire palette, no custom textures, no camera work.
-- Caster path (Path.cast) is shared with Animations.InfernoPoses, so every effect follows where the fox really runs. Works on any species.
local Kit = require(script.Parent:WaitForChild("MoveKit"))
local EL = require(script.Parent:WaitForChild("EmberMove"):WaitForChild("EmberLayers"))
local IL = require(script:WaitForChild("InfernoLayers"))
local FL = require(script.Parent:WaitForChild("CinderBarrage"):WaitForChild("FangLayers"))
local Path = require(script.Parent.Parent.Parent:WaitForChild("Animations"):WaitForChild("InfernoPoses")).Path
local PL = require(script:WaitForChild("PillarLayers"))
local BL = require(script:WaitForChild("BurstLayers"))
local SL = require(script:WaitForChild("SpiritLayers"))
local TL = require(script:WaitForChild("TornadoLayers"))
local DL = require(script:WaitForChild("DetailLayers"))
local IM = require(script:WaitForChild("ImpactLayers"))
local DM = require(script:WaitForChild("DomeLayers"))
Kit.expand(EL.ball); Kit.expand(EL.burst); Kit.expand(EL.ground); Kit.expand(IL); Kit.expand(FL.fire); Kit.expand(PL); Kit.expand(BL); Kit.expand(SL); Kit.expand(TL); Kit.expand(DL); Kit.expand(IM); Kit.expand(DM)
local M = {}
M.T = {life = 14.8}
local STRIP, STRIP2 = 0, 0
M.preload = Kit.preloader({EL.ball, EL.burst, EL.ground, IL, FL.fire, PL, BL, SL, TL, DL, IM, DM}, {STRIP, STRIP2})
local HOT, MID, DEEP, GOLD = Color3.fromHex("ffc060"), Color3.fromHex("ff6a14"), Color3.fromHex("b81a08"), Color3.fromHex("ffd040")
local WCOL = {"ffb030", "ff7a1c", "ff4a14", "ffd860", "ff8a28", "ff5a10"}
local PUFF = {tex = 0, FlipbookLayout = "Grid4x4", FlipbookMode = "OneShot", Color = {{0, "5a3a2a"}, {1, "2a2a2a"}}, Transparency = {{0, 1}, {.15, .45}, {1, 1}}, LightEmission = 0, Brightness = 1, Orientation = "FacingCamera", LockedToPart = false, RotSpeed = {-40, 40}}
local function sm(u) u = math.clamp(u, 0, 1); return u * u * (3 - 2 * u) end
local function sm5(u) u = math.clamp(u, 0, 1); return u * u * u * (u * (u * 6 - 15) + 10) end
local GO, SP1, CL0, HIT, APEXT, DROP0, LAND, HOME0, HOME1, S0 = Path.GO, Path.SP1, Path.CL0, Path.HIT, Path.APEXT, Path.DROP0, Path.LAND, Path.HOME0, Path.HOME1, Path.S0
local FIN = Path.EV.fin
local HUSH = LAND - .32 -- the ~0.3 s hush before the landing: most details are off and the light dips
local CRACKSET = {Shad2 = 1, Shad3 = 1, Shad4 = 1, [".87"] = 1, Spec1 = 1, Spec3 = 1, Smoke2 = 1}
local NOSKY = {["Smoke Dust"] = 1, ["Smoke Dust#2"] = 1, ["Air Wave#2"] = 1}
local LIGHT_ONLY_SMALL = {Shad2 = 1, Shockwave1 = 1, ShWave1 = 1, Wave2 = 1, Spec1 = 1, Spec3 = 1, Flare = 1, Glow = 1, Smoke2 = 1, [".87"] = 1, Shad3 = 1}

-- closed ring of 4 curved textured beams (the approved Tornado#2 / Cinder dome method)
local function ring(holder, tex, color, edge)
	local atts, beams = {}, {}
	for i = 1, 4 do local a = Instance.new("Attachment"); a.Parent = holder; atts[i] = a end
	for i = 1, 4 do
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = atts[i], atts[i % 4 + 1]
		b.Texture = "rbxassetid://" .. tex; b.TextureMode = Enum.TextureMode.Stretch; b.TextureSpeed = 1.6
		b.Color = ColorSequence.new({ColorSequenceKeypoint.new(0, edge or HOT), ColorSequenceKeypoint.new(.5, color), ColorSequenceKeypoint.new(1, edge or HOT)})
		b.LightEmission = .5; b.Brightness = 1.6; b.LightInfluence = 0; b.FaceCamera = false; b.Segments = 16
		b.Transparency = NumberSequence.new(1); b.Parent = holder; beams[i] = b
	end
	local R = {beams = beams}
	function R.set(r, w, tr, spin)
		local c = 4 / 3 * math.tan(math.pi / 8) * r
		for i = 1, 4 do
			local ang = (i - 1) * math.pi / 2 + spin
			atts[i].CFrame = CFrame.Angles(0, -ang, 0) * CFrame.new(r, 0, 0) * CFrame.Angles(0, math.pi / 2, 0)
			local b = beams[i]
			b.CurveSize0 = -c; b.CurveSize1 = c; b.Width0 = w; b.Width1 = w
			b.Transparency = NumberSequence.new(math.clamp(tr, 0, 1))
		end
	end
	R.set(.1, .1, 1, 0)
	return R
end

function M.play(parent, ctx)
	local K, keep = Kit.new(parent, ctx, {name = "Inferno", life = M.T.life})
	if not K then return keep end
	task.defer(M.preload)
	math.randomseed(math.floor(os.clock() * 1000))
	local f = K.f
	local up = Kit.up
	local model = ctx.sourceModel
	local okB, bcf, bsz = pcall(function() return model:GetBoundingBox() end)
	if not okB or not bcf then bcf, bsz = CFrame.new(f.src + up * f.h * .5), Vector3.new(f.h * .8, f.h, f.h) end
	local H = math.max(bsz.Y, f.h * .6, 1.5)
	local s = math.max(f.h, 2) / 4
	local foeH = math.max(f.th, H * .6)
	local ts = math.max(foeH / 4, s, .9)
	local P = Vector3.new(f.dst.X, f.dst.Y, f.dst.Z)
	local G0 = Vector3.new(f.src.X, f.src.Y, f.src.Z)
	local flat = Vector3.new(P.X - G0.X, 0, P.Z - G0.Z)
	local dirF = flat.Magnitude > .01 and flat.Unit or Vector3.new(f.dir.X, 0, f.dir.Z).Unit
	local sideV = dirF:Cross(up)
	local r0 = math.max(flat.Magnitude, 4)
	-- hand the pose driver the real distance and actor size (it moves the body by side*width and forward*height)
	Path.geo = {d = r0, h = math.max(ctx.sourceHeight or bsz.Y, .5), w = math.max(bsz.X, .5)}
	K.folder.Destroying:Connect(function() Path.geo = nil end)
	local function foeC(t)
		local q = Path.foe(t - S0)
		return P + (dirF * q.a + sideV * q.b + up * q.z) * foeH + up * foeH * .5
	end
	local function foxPos(t)
		local fw, sd = Path.cast(t)
		return G0 + dirF * (r0 * fw) + sideV * (r0 * sd)
	end

	-- ---------- helpers (same conventions as the approved Ember / Cinder builds) ----------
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
	local function erupt(pos, sc, t, cm, small)
		local fl = K:holder("Er", CFrame.new(pos + up * .15), Vector3.one * .1)
		local mid = K:holder("ErM", CFrame.new(pos + up * .5 * sc), Vector3.new(9.042 * sc, .5, 7.577 * sc))
		local top = K:holder("ErT", CFrame.new(pos + up * 5.25 * sc), Vector3.one * .1)
		for _, r in IL do
			if NOSKY[r.n] or (small == 2 and not CRACKSET[r.n]) or (small == true and not LIGHT_ONLY_SMALL[r.n]) then continue end
			local par = r.g == "floor" and fl or r.g == "mid" and mid or top
			local e = K:emitter(r, par, sc, r.n == "Smoke2" and PUFF or nil)
			K:burst(e, math.max(1, math.floor((r.a.EmitCount or 1) * cm + .5)), t)
		end
	end
	local function blast(pos, sc, t, cm)
		local hit = K:holder("Bl", CFrame.new(pos), Vector3.one * .1)
		local fl = K:holder("BlF", CFrame.new(Vector3.new(pos.X, P.Y + .2, pos.Z)), Vector3.one * .1)
		for _, r in EL.burst do
			if r.n == "Spec2" or r.n == "Spec1" or r.n == "Spec3" then continue end
			local big = r.n == "Glow" or r.n == "Flare"
			local flatc = r.p.Orientation == "VelocityPerpendicular"
			local e = K:emitter(r, flatc and fl or hit, big and sc * .45 or sc, r.n == "Smoke2" and PUFF or big and {Brightness = math.min(r.p.Brightness or 1, 3)} or nil)
			K:burst(e, math.max(1, math.floor(((r.a and r.a.EmitCount) or 1) * (r.n == "Smoke2" and .5 or cm) + .5)), t)
		end
	end
	local RIMP, RFLAT, RFB = Kit.find(EL.burst, "Flare"), Kit.find(EL.burst, "Shockwave1"), FL.fire[1]
	local VP = {Orientation = "VelocityPerpendicular", Speed = {.05, .05}}
	local function fx(rec, holder, size, t, over)
		if over == VP then rec = RFLAT; over = {Orientation = "VelocityPerpendicular", Speed = {.05, .05}, Color = "ff8a28", Brightness = 1.1, LightEmission = .3} end
		local o = {Size = size}
		if rec == RIMP then o.Brightness = math.min(rec.p.Brightness or 1, size > 20 and 1.6 or 2.6); o.Color = size > 20 and "ff8a28" or "ffb050" end
		for k, v in over or {} do o[k] = v end
		local e = K:emitter(rec, holder, 1, o)
		K:burst(e, 1, t)
		return e
	end
	local flameR, emberR, smokeR = Kit.find(EL.ground, ".5"), Kit.find(EL.ball, "ParticleEmitter#3"), Kit.find(EL.burst, "Smoke2")
	local FoeC = K:holder("FoeC", CFrame.new(P + up * foeH * .5), Vector3.one * .3)
	local FoeF = K:holder("FoeF", CFrame.new(P + up * .15), Vector3.new(H * 1.4, .1, H * 1.4))
	local FoxC = K:holder("FoxC", CFrame.new(G0 + up * H * .5), Vector3.one * .3)
	local Feet = K:holder("Feet", CFrame.new(G0 + up * .2), Vector3.new(H * .6, .1, H * .6))
	local SEV = {paw = {}, col = {}, roll = {}, rise = {}, lock = {}, land = {}} -- exact visual event times, read by the SFX block
	local function ringFx(size, t, col)
		local e = K:emitter(RFLAT, FoeF, 1, {Size = size, Color = col, Brightness = 1.1, LightEmission = .3, Orientation = "VelocityPerpendicular", Speed = {.05, .05}})
		K:burst(e, 1, t)
	end

	-- the fox burns: a fire coat while it charges and runs
	local hl = Instance.new("Highlight")
	hl.Adornee = model; hl.FillColor = Color3.fromHex("ff6a14"); hl.FillTransparency = 1; hl.OutlineColor = Color3.fromHex("ffd070"); hl.OutlineTransparency = 1
	hl.DepthMode = Enum.HighlightDepthMode.Occluded; hl.Parent = K.folder

	-- ---------- DETAILS: small touches on every phase, all from vault layers (RVS FireBall + Inferno Breath, ATV SSJCharge) ----------
	local DT = {}
	for _, r in DL do DT[r.n] = r end
	local function over2(a, b) local o = table.clone(a); for k, v in b do o[k] = v end; return o end
	-- fire shades: every detail emitter gets a gradient that cools as it ages (white-gold -> amber -> orange -> crimson), picked from rotating families
	local FAM = {{"fff2c0", "ffc040", "ff7a1c"}, {"ffd860", "ff9a28", "e8401a"}, {"ffb030", "ff6a14", "a81808"}, {"ff9a60", "ff5a14", "c82010"}, {"ffe890", "ff8a28", "d03010"}, {"ffc860", "ff4a10", "8a1006"}, {"ffa040", "ff7a1c", "7a1208"}, {"ff9a40", "c82010", "4a0a06"}, {"e8601a", "8a1006", "2a0604"}, {"ffa040", "a81808", "3a0a08"}, {"d84a14", "7a1208", "1a0402"}, {"ffb040", "b81a08", "3a0806"}}
	local famN = 0
	local function fam() famN += 1; local f = FAM[(famN * 3) % #FAM + 1]; return {{0, f[1]}, {.45, f[2]}, {1, f[3]}} end
	local SHADES = {"ffb030", "ff8a1c", "ff6a14", "ff4a10", "e8401a", "ffd060", "ff9a40", "c83010", "b81a08", "8a1006"}
	local shN = 0
	local function shade() shN += 1; return SHADES[(shN * 3) % #SHADES + 1] end
	local FUNC = {"8a1006", "b81a08", "e8401a", "ff5a14", "ff6a14", "ff8a1c", "ffb030", "ffc860"}
	local function dE(nm, h, sc, over)
		local o = {LockedToPart = false}
		for k, v in over or {} do o[k] = v end
		if type(o.Color) == "string" then o.Color = fam() end
		if o.spd then o.Speed = {o.spd[1] / sc, o.spd[2] / sc}; o.spd = nil end -- spd / acc are final studs per second
		if o.acc then o.Acceleration = {o.acc[1] / sc, o.acc[2] / sc, o.acc[3] / sc}; o.acc = nil end
		return K:emitter(DT[nm], h, sc, o)
	end
	local function dB(nm, h, sc, n, t, over) K:burst(dE(nm, h, sc, over), n, t) end
	-- every detail window eases in (3 steps) and eases out (linear tail), so nothing starts or stops with a bang
	local function win(e, t0, t1, rate, decay)
		local span = t1 - t0
		local ri = math.min(.3, span * .25)
		local ro = decay and 0 or math.min(.6, span * .4)
		for i = 1, 3 do K:window(e, t0 + ri * (i - 1) / 3, t0 + ri * i / 3, rate * i / 4) end
		K:window(e, t0 + ri, t1 - ro, rate, decay)
		if ro > 0 then K:window(e, t1 - ro, t1, rate, true) end
	end
	local function dW(nm, h, sc, t0, t1, rate, decay, over) win(dE(nm, h, sc, over), t0, t1, rate, decay) end
	local SPK = {LightEmission = .45, Brightness = 4}
	local WINDT = {Color = "ff8a28", LightEmission = .4, Brightness = 2, Transparency = {{0, 1}, {.25, .55}, {.7, .5}, {1, 1}}}
	local INW = {Shape = "Sphere", ShapeInOut = "Inward", ShapeStyle = "Surface", acc = {0, 0, 0}, Color = "ff8a1c", LightEmission = .4, Brightness = 3, Transparency = {{0, 1}, {.3, .3}, {.7, .3}, {1, 1}}}
	local LINES = {"SJ:Lines", "SJ:Lines2", "SJ:Lines3", "SJ:Lines4"}
	local function sparks(h, rr, n, t, hot) -- gold spark spray plus a few flare sparks
		dB("IB:Specs", h, .4, n, t, over2(SPK, {Color = hot and "ffb030" or "ff8a1c", spd = {rr * 1.2, rr * 3.6}}))
		dB("IB:Specs#2", h, .18, math.ceil(n / 3), t, over2(SPK, {Color = "ff9a28", spd = {rr, rr * 3}}))
	end
	local function embers(h, rr, n, t, rise, size) -- embers that fall (or rise) and dark soot cinders
		local sc = (size or .3) * ts * 1.5
		dB("FB:Ember#2", h, sc, n, t, {Color = "ff7a1c", LightEmission = .4, Brightness = 3, spd = {rr * .3, rr}, acc = {0, rise and 5 or -7, 0}})
		dB("FB:Ember", h, sc * .5, math.ceil(n / 6), t, {spd = {rr * .3, rr}, acc = {0, rise and 3 or -6, 0}})
	end
	local function pop(h, rr, t) -- a heat flash with a radial fire puff
		dB("FB:ParticleEmitter#9", h, rr / 22, 1, t, {Brightness = .8, LightEmission = .3, Color = "ff4a10"})
		dB("FB:Main Fire", h, rr / 4, 4, t, {spd = {rr * 1.2, rr * 2.4}, Color = "ff6a1c"})
	end
	local function rings() end -- v6.7: bubble rings are off except where ringsK is called
	
	local function streaks(h, rr, n, t) dB("FB:Light", h, rr / 30, n, t, {LightEmission = .5, Brightness = 6, Color = "ff7a20"}) end
	local function shock() end -- v6.7: flat floor rings are off except where shockK is called
	local function shockK(h, rr, t, n) -- flat floor ring (the proven Shockwave1 layer)
		for i = 1, n or 1 do
			local e = K:emitter(RFLAT, h, 1, {Size = rr * 2 * (1 + .35 * (i - 1)), Color = shade(), Brightness = 1.1, LightEmission = .3, Orientation = "VelocityPerpendicular", Speed = {.05, .05}})
			K:burst(e, 1, t + .07 * (i - 1))
		end
	end
	local LICK = {EmissionDirection = "Top", SpreadAngle = {30, 30}, Color = "ff8a1c", LightEmission = .4, Brightness = 3}
	local lickN = 0
	local function lick(h, sc, t0, t1, rate, decay, rise) -- little flame licks that streak upward
		lickN += 1
		dW(({"IB:Flame", "IB:Flame#3", "IB:Flame#2", "IB:Flame#4"})[lickN % 4 + 1], h, sc * 1.4, t0, t1, rate, decay, over2(LICK, {spd = {rise * .5, rise}}))
	end
	local function rainE(h, sc, t0, t1, rate, decay, rr, rise) -- drifting embers
		dW("FB:Ember#2", h, sc * 1.5, t0, t1, rate, decay, {Color = "ff7a1c", LightEmission = .4, Brightness = 3, spd = {rr * .2, rr}, acc = {0, rise and 4 or -5, 0}})
	end

	local function spikes(h, rr, n, t) -- radial energy spikes (ATV SSJCharge Boost)
		dB("SJ:Boost", h, rr / 9, n, t, {Color = "ffa030", LightEmission = 1, Brightness = 2, Drag = 0, spd = {rr * 1.5, rr * 4}})
	end
	local function arcs(h, rr, n, t) -- fire arcs (RVS Inferno Breath Lighting)
		dB("IB:Lighting", h, rr / 7, n, t, {Color = "ff8a28", LightEmission = 1, Brightness = 2, spd = {rr * 1.5, rr * 3}, Transparency = {{0, 1}, {.15, .1}, {.7, .3}, {1, 1}}})
	end
	local function specs2(h, rr, n, t) -- FireBall disc specs, recoloured from dark red to orange
		dB("FB:Specs", h, .6, n, t, {Color = "ff6a14", LightEmission = .4, Brightness = 4, spd = {rr, rr * 3}})
		dB("FB:Specs#3", h, .5, math.ceil(n / 2), t, {Color = "ffa030", LightEmission = .5, Brightness = 4, spd = {rr * 1.2, rr * 3.4}})
	end
	local function smoke(h, sc, t0, t1, rate, decay) -- soft warm smoke, kept faint
		K:window(K:emitter(smokeR, h, sc, over2(PUFF, {Color = {{0, "8a5a3a"}, {1, "3a2c2c"}}, Transparency = {{0, 1}, {.2, .6}, {1, 1}}})), t0, t1, rate, decay)
	end
	local function fall(h, rr, n, t) -- sparks that arc up and drop under gravity
		dB("IB:Specs", h, .3, n, t, {Color = "ffb030", LightEmission = .45, Brightness = 4, Lifetime = {.6, 1.2}, spd = {rr * 1.2, rr * 3}, acc = {0, -18, 0}})
	end
	local DKC = {{0, "b81a08"}, {.5, "7a1208"}, {1, "2a0604"}}
	local function dark(h, sc, t0, t1, rate, decay, rise) -- deep crimson-to-charcoal flame bases that give the bright fire depth
		win(dE("IB:Flame", h, sc * 1.5, {Color = DKC, LightEmission = .1, Brightness = 2, EmissionDirection = "Top", SpreadAngle = {30, 30}, spd = {rise * .5, rise}, Transparency = {{0, 1}, {.2, .35}, {.7, .4}, {1, 1}}}), t0, t1, rate, decay)
	end
	local trails = {}
	local function trail(h, w, life, col, t0, t1) -- vault wind-strip ribbon that follows a holder
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position = Vector3.new(0, w / 2, 0); a1.Position = Vector3.new(0, -w / 2, 0)
		a0.Parent = h; a1.Parent = h
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.Texture = "rbxassetid://" .. STRIP; tr.TextureMode = Enum.TextureMode.Stretch
		tr.Lifetime = life; tr.LightEmission = .6; tr.Brightness = 2; tr.FaceCamera = true
		tr.Color = ColorSequence.new({ColorSequenceKeypoint.new(0, HOT), ColorSequenceKeypoint.new(.5, Color3.fromHex(shade())), ColorSequenceKeypoint.new(1, DEEP)})
		tr.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, .2), NumberSequenceKeypoint.new(1, 1)})
		tr.WidthScale = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0)})
		tr.Enabled = false; tr.Parent = h
		trails[#trails + 1] = {tr = tr, t0 = t0, t1 = t1}
	end

	-- ---------- 1. CHARGE (0 -> 1.0): the fox crouches, fire gathers and swirls in ----------
	groundSet(G0, .35 * s, .2, {rocs = true})
	groundSet(G0, .5 * s, .75, {rocs = true, flare = true})
	local BodyH = K:holder("BodyH", CFrame.new(G0 + up * H * .5), Vector3.new(H * .6, H * .7, H * .6))
	local gFl = K:emitter(flameR, BodyH, .3 * s, {LockedToPart = false, Acceleration = {0, 14, 0}, Speed = {0, 3}, Lifetime = {.5, .9}, SpreadAngle = {10, 10}})
	local gEm = K:emitter(emberR, BodyH, .5 * s, {LockedToPart = false, Acceleration = {0, 7, 0}})
	K:window(gFl, .2, GO, 22); K:window(gEm, .2, GO, 28)
	local suck = K:holder("Suck", CFrame.new(G0 + up * H * .5), Vector3.one * 4 * s)
	local inw = K:emitter(emberR, suck, .5 * s, {Shape = "Sphere", ShapeInOut = "Inward", ShapeStyle = "Surface", Speed = {5, 9}, Lifetime = {.35, .5}, LockedToPart = false, Color = "ffb040"})
	K:window(inw, .3, GO - .05, 70)
	
	
	-- details (v6.7): the heart knot. Embers spiral in and merge into one bright ball at the chest; it grows, holds, then pops into the launch
	do
		local cs = K:holder("ChSph", CFrame.new(G0 + up * H * .5), Vector3.one * 5 * s)
		for _, nm in {"SJ:Lines", "SJ:Lines3"} do dW(nm, cs, .08 * s, .3, GO - .05, 10, false, over2(INW, {spd = {4 * s, 7 * s}})) end
		local ChC = K:holder("ChC", CFrame.new(G0 + dirF * H * .6 + up * H * .6), Vector3.one * .1)
		dW("FB:Aura", BodyH, .22 * s, .3, GO, 4, false, {Brightness = 3})
		for i = 1, 5 do fx(RIMP, ChC, s * (1.2 + .7 * i), .25 + .14 * i, {Lifetime = {.2, .2}, Color = i < 4 and "ff9a30" or "ffc860", Brightness = 1.6 + .2 * i}) end
		fx(RIMP, ChC, s * 4.5, GO - .1, {Lifetime = {.2, .2}, Color = "ffc860", Brightness = 2})
		lick(BodyH, .06 * s, .35, GO, 8, false, 2.5)
	end

	-- ---------- 2. LAUNCH (1.0): burst at the feet, then the fox runs trailing fire ----------
	blast(G0 + up * H * .5, .16 * ts, GO, 1)
	groundSet(G0, .5 * s, GO, {rocs = true, flare = true})
	fx(RIMP, FoxC, 7 * s, GO + .02)
	fx(RIMP, K:holder("LaunchF", CFrame.new(G0 + up * .2)), 12 * s, GO, VP)
	local rf1 = K:emitter(RFB, Feet, .3 * s, {Color = "ffc040"}); K:window(rf1, GO, 4.8, 22, true)
	local rf2 = K:emitter(FL.fire[2], Feet, .24 * s, {Color = "ff6a14"}); K:window(rf2, GO + .05, 4.8, 10, true)
	local rfl = K:emitter(flameR, Feet, .26 * s, {LockedToPart = false, Acceleration = {0, 8, 0}, Speed = {0, 3}, Lifetime = {.4, .8}}); K:window(rfl, GO, 4.8, 24, true)
	local rem = K:emitter(emberR, Feet, .4 * s, {LockedToPart = false, Acceleration = {0, 6, 0}}); K:window(rem, GO, 4.9, 30, true)
	local rsm = K:emitter(smokeR, Feet, .05 * s, PUFF); K:window(rsm, GO, 4.8, 8, true)
	-- details: launch flash (streaks, sparks, rings, shock discs), then flame licks, embers and an aura follow the fox
	do
		local lc = K:holder("LaunchC", CFrame.new(G0 + up * H * .5), Vector3.one * .1)
		local lf = K:holder("LaunchG", CFrame.new(G0 + up * .2), Vector3.one * .1)
		streaks(lc, 6 * s, 22, GO); sparks(lf, 4 * s, 40, GO, true); pop(lc, 3 * s, GO); rings(lc, 3 * s, GO + .03)
		shock(lf, 8 * s, GO, 2); shock(lf, 5 * s, GO + .1, 1); embers(lf, 5 * s, 18, GO, true, .25)
		lick(Feet, .1 * s, GO, GO + 1.2, 40, true, 4)
	end
	lick(Feet, .09 * s, GO + .3, CL0, 26, true, 3.5)
	rainE(Feet, .18 * s, GO, CL0, 14, true, H, true)
	dW("FB:Aura", FoxC, .2 * s, GO, CL0, 5, true, {Brightness = 4})
	dW("IB:Specs", Feet, .2, GO, CL0, 22, true, over2(SPK, {Color = "ff8a1c", spd = {H * .5, H * 2.4}}))

	-- ---------- 3. THE RING OF FIRE (1.2 -> 4.0): real pro flame columns (FirePillarByRealis) stand where the fox ran ----------
	local PIL = {}
	for _, r in PL do PIL[r.n] = r end
	local COL = {"a", "a#2", "b", "Fire", "DarkFire"}
	local function column(holder, sc, t0, t1, rm, t2)
		for _, nm in COL do
			local r = PIL[nm]
			local e = K:emitter(r, holder, sc)
			local rt = r.p.Rate * rm
			K:window(e, t0, t0 + .12, rt * .3); K:window(e, t0 + .12, t0 + .26, rt * .65) -- ease in
			K:window(e, t0 + .26, t1, rt)
			if t2 then K:window(e, t1, t2, r.p.Rate * rm * .7, true) end
		end
	end
	-- Old Fireball (A Ton Of VFX): the fire spirits' body (Moving) and their strike (Impact)
	local SMOV, SIMP = {}, {}
	for _, r in SL do if r.at == "Moving" then SMOV[#SMOV + 1] = r else SIMP[#SIMP + 1] = r end end
	local function impactSet(pos, sc, t, cm)
		local h = K:holder("Imp", CFrame.new(pos), Vector3.one * .1)
		for _, r in SIMP do
			local e = K:emitter(r, h, sc)
			K:burst(e, math.max(1, math.floor((r.a.EmitCount or 1) * cm + .5)), t)
		end
	end
	-- small detail: a puff of flame and sparks at every paw step while the fox runs
	do
		local tt = GO + .12
		while tt < CL0 do
			local pp = foxPos(tt)
			local ph = K:holder("Paw", CFrame.new(pp + up * .15), Vector3.one * .1)
			SEV.paw[#SEV.paw + 1] = tt
			K:burst(K:emitter(SIMP[3], ph, .14 * s), 5, tt)
			K:burst(K:emitter(SIMP[9], ph, .12 * s), 4, tt)
			sparks(ph, .6 * s, 5, tt); embers(ph, 1.4 * s, 2, tt, true, .12); shock(ph, 1.4 * s, tt, 1)
			tt += .16
		end
	end
	local wall = {}
	local ws = math.clamp(ts, 1.4, 1.8)
	local wsc = .042 * math.clamp(ts, 1.2, 1.8)
	-- an even ring: 24 columns on ONE circle round the foe, each lit as the fox passes it, so the circle closes exactly as its first lap ends (RING_W = the fox's angular speed in InfernoPoses)
	local RING_N = 24
	-- the fox's angle round the foe is sampled once; slot j of the ring lights the first time the fox passes it, starting at launch, so the ring grows with the run and closes when lap 1 ends
	local SAMP = {}
	do
		local prev, cum, tt = nil, 0, GO
		while tt <= CL0 do
			local pp = foxPos(tt)
			local th = math.atan2(pp.Z - P.Z, pp.X - P.X)
			if prev then cum += ((th - prev + math.pi) % (2 * math.pi)) - math.pi end
			prev = th
			SAMP[#SAMP + 1] = {t = tt, c = cum, th = th}
			tt += .01
		end
	end
	local RING_DIR = SAMP[math.floor(1.0 / .01) + 1].c >= 0 and 1 or -1
	local RI0 = math.floor(.25 / .01) + 1
	local function ringT(target) -- time the fox has run `target` radians round the ring since the first column
		for i = RI0, #SAMP do
			if RING_DIR * (SAMP[i].c - SAMP[RI0].c) >= target then return SAMP[i].t end
		end
		return nil
	end
	local ringR, ringY = r0 * Path.KC, foxPos(GO).Y
	local ti, n = GO + .25, 0
	local ROLLS = {}
	while n < RING_N do
		n += 1
		local slot = (n - 1) * 2 * math.pi / RING_N
		ti = ringT(slot)
		if not ti then break end
		local ang = SAMP[RI0].th + RING_DIR * slot
		local pos = Vector3.new(P.X + math.cos(ang) * ringR, ringY, P.Z + math.sin(ang) * ringR)
		local rel = Vector3.new(pos.X - P.X, 0, pos.Z - P.Z)
		local h = K:holder("Wall" .. n, CFrame.new(P + rel + up * .25), Vector3.new(.5, .1, .5))
		wall[#wall + 1] = {h = h, rel = rel}
		-- B1 rolling flame: every third column is lit by a flame that peels off the fox's paw, rolls ahead along the ring and lands .4 s before the fox gets there
		local keystone = n % 3 == 0 and n >= 6
		local tc = keystone and math.max(ti - .4, GO + .1) or ti
		SEV.col[#SEV.col + 1] = {tc, keystone}
		if keystone then
			local t0 = math.max(GO, ti - .8)
			local rh = K:holder("Roll" .. n, CFrame.new(foxPos(t0) + up * .3), Vector3.one * .1)
			ROLLS[#ROLLS + 1] = {h = rh, t0 = t0, t1 = tc}
			SEV.roll[#SEV.roll + 1] = tc
			dW("FB:Main Fire", rh, .16 * ts, t0, tc, 12, false, {Color = "ff8a28", LightEmission = .4, Brightness = 3, spd = {.2, 1}})
			dW("FB:ParticleEmitter#9", rh, .1 * ts, t0, tc, 16, false, {Brightness = 1.6, LightEmission = .6, Color = "ffb040"})
			dW("IB:Flame", rh, .26 * ts, t0, tc, 46, false, {EmissionDirection = "Top", SpreadAngle = {22, 22}, Color = "ffb030", LightEmission = .45, Brightness = 3, spd = {.5, 2}})
			dW("IB:Flame#3", rh, .1 * ts, t0 + .05, tc, 24, false, {EmissionDirection = "Top", SpreadAngle = {30, 30}, Color = "ff7a1c", LightEmission = .4, Brightness = 3, spd = {.3, 1.6}})
			dW("IB:Specs", rh, .16, t0, tc, 26, false, over2(SPK, {Color = "ffb030", spd = {.4 * ts, 1.6 * ts}}))
			sparks(rh, .8 * s, 6, t0 + .02) -- born at the paw
			sparks(rh, 1.4 * ts, 8, tc) -- lands and lights the column
		end
		column(h, wsc * (keystone and 1.12 or 1), tc, HIT - .02, keystone and 2.0 or 1.6)
		K:burst(K:emitter(PIL["Specs1#2"], h, wsc), keystone and 12 or 7, tc + .05)
		K:window(K:emitter(PIL["Specs1#2"], h, wsc * .7), tc + .2, CL0 + .3, 6, true) -- sparks drift off the flames
		
		if n % 5 == 1 then groundSet(pos, .2 * ws, tc + .05, SKIPG) end
		lick(h, .09 * ts, tc, HIT - .1, 7, true, 3 * ts)
		rainE(h, .2 * ts, tc + .1, HIT - .2, 3, true, 2 * ts, true)
		sparks(h, 1.2 * ts, 3, tc + .05)
		-- second lap: the fox passes again and the column surges
		local t2 = ringT(slot + 2 * math.pi)
		if t2 and t2 < CL0 - .1 then
			K:burst(K:emitter(PIL["Specs1#2"], h, wsc), 8, t2)
			sparks(h, 1.2 * ts, 4, t2)
			dW("IB:Flame#3", h, .11 * ts, t2, t2 + .45, 22, true, {EmissionDirection = "Top", SpreadAngle = {16, 16}, Color = "ffb030", LightEmission = .45, Brightness = 3, spd = {1.6 * ts, 3.4 * ts}})
		end
	end

	-- ---------- 4. TIGHTEN (3.65 -> 4.4): the ring spirals in and the flames lean into the vortex ----------
	local pull = K:holder("Pull", CFrame.new(P + up * foeH * .5), Vector3.one * r0 * 1.1)
	local pullIn = K:emitter(emberR, pull, .5 * ts, {Shape = "Sphere", ShapeInOut = "Inward", ShapeStyle = "Surface", Speed = {8, 14}, Lifetime = {.35, .5}, LockedToPart = false, Color = "ffb040"})
	win(pullIn, CL0 - .75, HIT, 70, false)
	for _, nm in LINES do dW(nm, pull, .25 * ts, CL0 - .75, HIT, 9, false, over2(INW, {spd = {r0 * 1.2, r0 * 2.2}})) end
	dW("IB:Specs", pull, .2, CL0 - .75, HIT, 60, false, over2(SPK, {Shape = "Sphere", ShapeInOut = "Inward", ShapeStyle = "Surface", spd = {r0 * 1.4, r0 * 3}}))

	-- ---------- 5. THE LAVA GEYSER (4.4 -> 8.6): the floor cracks open under the foe and molten jets lift and hold him; they surge as the spirits leave and strike ----------
	local STR, ORB0, SPW = Path.STR, Path.ORB0, Path.SPW
	local TORN1 = ORB0 - .1
	fx(RIMP, FoeC, 14 * ts, HIT)
	fx(RIMP, FoeF, 18 * ts, HIT, VP)
	groundSet(P, 1.2 * ts, HIT, SKIPG)
	erupt(P, .26 * ts, HIT, 1, 2)
	streaks(FoeC, 5 * ts, 14, HIT); sparks(FoeC, 5 * ts, 30, HIT, true); pop(FoeC, 3 * ts, HIT); rings(FoeC, 5 * ts, HIT)
	shockK(FoeF, 9 * ts, HIT, 1); embers(FoeC, 5 * ts, 12, HIT)
	local VH = K:holder("Vortex", CFrame.new(P + up * .2), Vector3.one * .1)
	local funnel, TR = {}, {} -- (the old tornado funnel / wind rings are gone; the drive loops over these stay empty)
	local TopH = K:holder("TornTop", CFrame.new(P + up * foeH * 4.6), Vector3.one * .1)
	-- LAVA GEYSER: pro flame columns (FirePillarByRealis) as molten jets under and round the foe, dark crimson flame bases, thrown lava blobs, flung rocks, cracks that re-open on every surge
	local GEY1 = DROP0 - .15
	local LAVA = {{0, "ffb030"}, {.35, "e8401a"}, {.7, "8a1006"}, {1, "2a0604"}}
	local ROC = Kit.find(EL.ground, "rocs")
	local function jet(pos, lean, sc, t0, rm, surge)
		local yd = (up + lean).Unit
		local xd = yd:Cross(Vector3.zAxis)
		if xd.Magnitude < .05 then xd = yd:Cross(Vector3.xAxis) end
		local h = K:holder("Jet", CFrame.fromMatrix(pos, xd.Unit, yd), Vector3.one * .1)
		column(h, sc * ts, t0, GEY1, rm, GEY1 + .6)
		dark(h, sc * 2 * ts, t0 + .1, GEY1, 7, true, foeH * 1.8)
		lick(h, sc * 1.6 * ts, t0 + .1, GEY1, 8, true, foeH * 2)
		K:window(K:emitter(PIL["Specs1#2"], h, sc * ts * .6), t0, GEY1, 8, true)
		if surge then
			for _, st in surge do column(h, sc * ts * .9, st - .05, st + .3, 1.0, st + .55) end
		end
		return h
	end
	local STRL = {}
	for _, st in STR do STRL[#STRL + 1] = st end
	local SURGES = {ORB0, table.unpack(STRL)}
	jet(P + up * .2, Vector3.zero, .12, HIT + .05, .8, SURGES)
	for k = 0, 3 do
		local a = k * math.pi / 2 + .5
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		jet(P + out * foeH * .75 + up * .2, out * .5, .055, HIT + .1 + k * .1, .4, nil)
	end
	for k = 0, 4 do -- the second ring of jets opens when the spirits leave
		local a = k * math.pi * 2 / 5 + .2
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		jet(P + out * foeH * 1.4 + up * .2, out * .7, .045, ORB0 + k * .08, .35, nil)
	end
	local function lavaBlobs(t, n)
		dB("FB:Main Fire", VH, .6 * ts, n, t, {EmissionDirection = "Top", SpreadAngle = {30, 30}, spd = {foeH * 2.6, foeH * 5}, acc = {0, -14 * ts, 0}, Color = LAVA, LightEmission = .5, Brightness = 3, Lifetime = {1.2, 1.8}})
		fall(VH, 5 * ts, n * 2, t)
		K:burst(K:emitter(ROC, VH, .3 * ts), math.max(2, n // 3), t)
	end
	do
		local tt = HIT + .15
		while tt < GEY1 - .3 do lavaBlobs(tt, 4); tt += .4 end
		for _, st in SURGES do
			lavaBlobs(st, 9)
			erupt(P, .1 * ts, st, 1, 2)
			sparks(FoeC, 3 * ts, 14, st, true)
		end
	end
	smoke(VH, .08 * ts, HIT + .3, GEY1, 3, true)
	local v3 = K:emitter(emberR, VH, .6 * ts, {LockedToPart = false, Acceleration = {0, 10, 0}, Speed = {6, 14}, Lifetime = {.9, 1.5}, SpreadAngle = {0, 14}})
	K:window(v3, HIT, GEY1, 40, true)
	local trailE = K:emitter(flameR, FoeC, .25 * ts, {LockedToPart = false, Speed = {0, 3}, Acceleration = {0, -4, 0}, Lifetime = {.4, .7}})
	local trailS = K:emitter(smokeR, FoeC, .06 * ts, PUFF)
	K:window(trailE, HIT, HUSH, 9, true); K:window(trailS, HIT, HUSH, 3, true)
	-- the foe burns while he hangs there: Old Fireball flames and a cloud of drifting embers
	for _, r in SMOV do
		local ember = r.n == "Fire728" or r.n == "Spec7"
		if not ember then win(K:emitter(r, FoeC, .5 * ts), HIT + .2, HUSH, r.p.Rate * .03, false) end
	end

	rainE(FoeC, .22 * ts, HIT, HUSH, 9, true, 3 * ts, false)
	dW("IB:Specs", FoeC, .18, HIT, HUSH, 10, true, over2(SPK, {Color = "ff8a1c", spd = {1.5 * ts, 4 * ts}}))

	-- ---------- 5b. THE FIRE SPIRITS (5.3 -> 7.8): six spirits leave the tornado, circle the foe, then strike him one at a time ----------
	local rS = foeH * 2.6
	local sdir = {}
	local spirits = {}
	for k = 1, 6 do
		local h = K:holder("Spirit" .. k, CFrame.new(P + up * foeH * 4.6), Vector3.one * .1)
		local t0 = ORB0 + (k - 1) * .1 - .15
		local tS = STR[k]
		for _, r in SMOV do
			local big = r.n == "Fire2"
			local smk = r.n == "Smoke27"
			K:window(K:emitter(r, h, (big and 2.4 or smk and .6 or 2.8) * ts), t0, tS, r.p.Rate * (smk and .3 or .8))
		end
		K:window(K:emitter(SIMP[1], h, .14 * ts, {Color = "ffd878"}), t0, tS, 30) -- a bright hot core
		for _, nm in {"Fire", "a#2"} do K:window(K:emitter(PIL[nm], h, .022 * ts), t0, tS, PIL[nm].p.Rate * 1.2) end -- a pro flame head and tail
		K:burst(K:emitter(SIMP[1], h, .22 * ts), 3, t0) -- each spirit lights up as it is born
		spirits[k] = {h = h, t0 = t0, tS = tS, a0 = (k - 1) * math.pi / 3}
		-- details: each spirit leaves licks, embers and sparks, flares at its birth and pings now and then
		lick(h, .09 * ts, t0, tS, 24, false, 2.5 * ts)
		rainE(h, .2 * ts, t0, tS, 14, false, 1.6 * ts, false)
		dW("IB:Specs", h, .16, t0, tS, 30, false, over2(SPK, {spd = {.6 * ts, 2.4 * ts}}))
		rings(h, 1.2 * ts, t0 + .05); sparks(h, 2 * ts, 10, t0, true)
		local tp = t0 + .45
		while tp < tS - .3 do sparks(h, 1.2 * ts, 5, tp); tp += .7 end
		-- the strike: Old Fireball impact on the foe, a ring on the floor, a halo ring round him
		local fcS = foeC(tS)
		impactSet(fcS, (k == 6 and 2.2 or 1.4) * ts, tS, .7)
		local fl = K:holder("SFl", CFrame.new(P.X, P.Y + .25, P.Z), Vector3.one * .1)
		for _, gi in {7, 8} do K:burst(K:emitter(SIMP[gi], fl, (k == 6 and .45 or .3) * ts), 1, tS + .02) end
		K:burst(K:emitter(PIL["Specs1#2"], K:holder("SSp", CFrame.new(fcS), Vector3.one * .1), .08 * ts), 7, tS)
		-- details: every strike is a flare of streaks, sparks, rings, a shock disc on the floor, embers and licks
		local hs = K:holder("SHit" .. k, CFrame.new(fcS), Vector3.one * .1)
		local bg = k == 6 and 1.5 or .8
		streaks(hs, 5 * ts * bg, 8, tS); sparks(hs, 4 * ts * bg, 14, tS, true)
		if k == 6 then pop(hs, 3 * ts, tS) end
		rings(hs, 3 * ts * bg, tS); if k == 6 then shockK(fl, 6 * ts * bg, tS + .02, 1) end
		embers(hs, 5 * ts * bg, 7, tS)
		
		rainE(hs, .22 * ts, tS, tS + .4, 5, true, 2.5 * ts, true)
	end
	local function spiritPos(sp, t)
		local fc = foeC(t)
		local ang = sp.a0 + SPW * (t - ORB0)
		local tilt = foeH * .6 * math.sin(ang + sp.a0 * 1.7) + foeH * .1 * math.sin(t * 3 + sp.a0)
		local orbit = fc + (dirF * math.cos(ang) + sideV * math.sin(ang)) * rS + up * tilt
		local spawn = sm((t - sp.t0) / .6)
		local top = P + up * foeH * 4.6
		local pos = top:Lerp(orbit, spawn)
		local u = math.clamp((t - (sp.tS - .25)) / .25, 0, 1)
		return pos:Lerp(fc, u * u)
	end

	-- ---------- 6. THE DROP (8.1 -> 8.5): the pillar roars back, Flame Burst rings, flame columns race out ----------
	-- the dome keeps hurting: six damage ticks while it spins (each one pulses the dome, the foe's glow, the light and sends sparks)
	-- the magma cubes: rise out of the floor, lock into a cage, squeeze in three slow compressions (each SQ long, CS = their starts) and burst at TB into the big finale; a damage tick lands as every squeeze ends
	local SQ = .42
	local CS = {LAND + 1.15, LAND + 1.7, LAND + 2.25}
	local TB = LAND + 3.0
	local TICKT = {LAND + .3, CS[1] + SQ, CS[2] + SQ, CS[3] + SQ}
	column(VH, .19 * ts, TB - .05, TB + .8, 1.4, TB + 1.8)
	local BFH = K:holder("BurstF", CFrame.new(P + up * .25), Vector3.one * .1)
	for _, r in BL do
		if r.n:find("Waves") or r.n == "Shockwave#2" or r.n == "Shockwave#4" then continue end
		local sc = r.n:find("Shockwave") and .9 * ts or .22 * ts
		local e = K:emitter(r, BFH, sc, r.n:find("Waves") and {Brightness = 2, LightEmission = .3, Color = "ff4a14"} or r.n:find("Shockwave") and {Brightness = 3, LightEmission = .45, Color = "ff3a0c"} or {Brightness = math.min(r.p.Brightness or 1, 8)})
		K:window(e, TB, TB + 1.0, r.p.Rate, true)
	end
	local rcol = {}
	for i = 1, 10 do
		local h = K:holder("Rc" .. i, CFrame.new(P), Vector3.one * .1)
		rcol[i] = {h = h, a0 = i * math.pi / 5 + .3}
		column(h, .09 * ts, TB, TB + .6, 1.4, TB + 1.4)
	end
	local PHL = K:holder("LandP", CFrame.new(P + up * .2), Vector3.one * .1)
	for _, nm in {"droplets", "shards", "specszx", "15", "Specs1", "Specs1#2", "squiggl"} do
		local r = PIL[nm]
		K:burst(K:emitter(r, PHL, .07 * ts), r.a.EmitCount or 1, TB + (r.a.EmitDelay or 0))
	end
	column(PHL, .17 * ts, TB, TB + .8, 1.6, TB + 1.9)
	
	groundSet(P, 1.4 * ts, LAND, {ash = true, rocs = true, flare = true, ["-.3"] = true})
	erupt(P, .34 * ts, LAND, 1, 2)
	impactSet(P + up * foeH * .4, 1.3 * ts, LAND, .8)
	-- details on the drop: a flame trail while he falls, then the landing flare, rings, speed lines, ember rain, burning patches
	lick(FoeC, .1 * ts, DROP0, HUSH, 16, true, 3 * ts)
	rainE(FoeC, .22 * ts, DROP0, HUSH, 8, true, 3 * ts, true)
	dW("IB:Specs", FoeC, .2, DROP0, HUSH, 14, true, over2(SPK, {spd = {2 * ts, 6 * ts}}))
	do
		local lh = K:holder("LandD", CFrame.new(P + up * .3), Vector3.one * .1)
		local lc = K:holder("LandC", CFrame.new(P + up * foeH * .4), Vector3.one * .1)
		streaks(lc, 10 * ts, 14, LAND); sparks(lh, 9 * ts, 40, LAND, true)
		
		
		embers(lh, 9 * ts, 30, LAND, true, .35)
		local rainH = K:holder("EmberRain", CFrame.new(P + up * foeH * 3), Vector3.new(foeH * 5, .5, foeH * 5))
		rainE(rainH, .22 * ts, LAND + .1, LAND + 3, 26, true, 1.2 * ts, false)
		for i = 1, 6 do
			local a = i * math.pi / 3 + .4
			local fh = K:holder("Patch" .. i, CFrame.new(P + Vector3.new(math.cos(a), 0, math.sin(a)) * foeH * 1.9 + up * .2), Vector3.one * .1)
			column(fh, .04 * ts, LAND + .3 + i * .05, LAND + 1.8, .5, LAND + 2.4)
			
		end
		dW("FB:Aura", lh, 1.6 * ts / 9.4, LAND + .1, LAND + 1.4, 6, true, {Brightness = 4})
	end
	local dust = K:emitter(smokeR, FoeF, .08 * ts, PUFF); K:window(dust, LAND, LAND + .5, 24, true)
	local lembers = K:emitter(emberR, FoeF, .8 * ts, {LockedToPart = false, Speed = {8, 18}, SpreadAngle = {0, 35}, Acceleration = {0, -8, 0}, Color = "ffb030", Lifetime = {.8, 1.4}})
	K:window(lembers, LAND, LAND + .35, 90, true)
	local linger = K:emitter(smokeR, FoeF, .08 * ts, PUFF); K:window(linger, LAND + .5, FIN - .8, 8, true)
	local lingerEm = K:emitter(emberR, FoeF, .45 * ts, {LockedToPart = false, Acceleration = {0, 6, 0}}); K:window(lingerEm, LAND, FIN - .6, 14, true)
	-- the foe glows hot while he burns and flashes with every strike
	local hl2 = Instance.new("Highlight")
	local tm = ctx.targetModel
	if tm and tm ~= model and tm:IsDescendantOf(workspace) then hl2.Adornee = tm end
	hl2.FillColor = Color3.fromHex("ff5a14"); hl2.FillTransparency = 1; hl2.OutlineColor = Color3.fromHex("ffb050"); hl2.OutlineTransparency = 1
	hl2.DepthMode = Enum.HighlightDepthMode.Occluded; hl2.Parent = K.folder
	-- the foe is hidden while the magma cube squeezes it (local transparency, restored on cleanup)
	local FH = {v = 0, parts = {}, orig = {}}
	if hl2.Adornee then
		for _, d in hl2.Adornee:GetDescendants() do
			if d:IsA("BasePart") then FH.parts[#FH.parts + 1] = d; FH.orig[d] = d.LocalTransparencyModifier end
		end
	end
	K.folder.Destroying:Connect(function() for _, p in FH.parts do if p.Parent then p.LocalTransparencyModifier = FH.orig[p] end end end)

	-- ---------- 7. THE FOX TROTS HOME (5.9 -> 7.0) and settles with a proud flare ----------
	local homeEm = K:emitter(emberR, Feet, .4 * s, {LockedToPart = false, Acceleration = {0, 6, 0}}); K:window(homeEm, HOME0, HOME1, 24, true)
	local homeFl = K:emitter(RFB, Feet, .16 * s); K:window(homeFl, HOME0, HOME1, 12, true)
	fx(RIMP, FoxC, 6 * s, HOME1 + .05)
	groundSet(G0, .4 * s, HOME1 + .05, {rocs = true, flare = true})
	K:burst(K:emitter(emberR, FoxC, .45 * s, {LockedToPart = false, Speed = {4, 9}}), 22, HOME1 + .05)
	-- details: sparks and licks while the fox trots home, then a proud flare when it settles
	lick(Feet, .08 * s, HOME0, HOME1, 20, true, 3)
	rainE(Feet, .16 * s, HOME0, HOME1, 12, true, H, true)
	dW("IB:Specs", Feet, .2, HOME0, HOME1, 20, true, over2(SPK, {Color = "ff8a1c", spd = {H * .5, H * 2}}))
	dW("FB:Aura", FoxC, .2 * s, HOME0, HOME1, 4, true, {Brightness = 4})
	do
		local hc = K:holder("HomeC", CFrame.new(G0 + up * H * .5), Vector3.one * .1)
		local hf = K:holder("HomeG", CFrame.new(G0 + up * .2), Vector3.one * .1)
		local t = HOME1 + .05
		streaks(hc, 5 * s, 12, t); sparks(hf, 4 * s, 24, t, true); pop(hc, 3 * s, t); rings(hc, 3 * s, t); rings(hc, 4.5 * s, t + .12)
		shock(hf, 8 * s, t, 2); embers(hf, 5 * s, 20, t, true, .25)
		rainE(hc, .16 * s, t, t + 1.2, 10, true, 3 * s, true)
	end

	-- ---------- MORE DETAILS (v6.2): ribbons, fireflies, a standing ring of fire, burning footprints, jets, arcs, spikes, scorch, smoke, spirit lights ----------
	do
		local ROC = Kit.find(EL.ground, "rocs")
		local OFFS = {{.35, 0, .35}, {-.35, 0, -.35}, {0, .4, 0}, {0, -.4, .15}, {.25, .2, -.35}, {-.2, -.25, .45}}
		-- (a) the foe is engulfed: six fire holders ride his body while he hangs and falls
		local FA = {}
		for i, o in OFFS do
			if i > 4 then break end
			local h = K:holder("FoeA" .. i, CFrame.new(P), Vector3.one * .1)
			FA[i] = {h = h, o = o}
			lick(h, .1 * ts, HIT + .2, HUSH, 12, false, 3 * ts)
			rainE(h, .2 * ts, HIT + .2, HUSH, 6, false, 2 * ts, true)
			dW("IB:Specs", h, .16, HIT + .2, HUSH, 10, false, over2(SPK, {spd = {ts, 3 * ts}}))
			if i % 2 == 1 then dW("FB:Aura", h, 1.2 * ts / 9.4, HIT + .3, DROP0, 2, false, {Brightness = 3}) end
		end
		local FF = {}
		local DEB = {}
		-- (e) ribbons on the fox, the spirits; heartbeat rings and speed lines while it runs
		trail(FoxC, H * .5, .55, MID, GO, CL0); trail(FoxC, H * .5, .55, MID, HOME0, HOME1)
		trail(Feet, H * .2, .8, GOLD, GO, CL0); trail(Feet, H * .2, .8, GOLD, HOME0, HOME1)
		for k, sp in spirits do
			trail(sp.h, .5 * ts, .8, MID, sp.t0 + .05, sp.tS + .05)
			spikes(sp.h, 2 * ts, 12, sp.t0 + .02)
		end
		-- (f) burning footprints: a lick, embers, a little smoke and scorch at every step, while running out and trotting home
		local function prints(t0, t1, dt)
			local tt, n = t0, 0
			while tt < t1 do
				n += 1
				local pp = foxPos(tt)
				local ph = K:holder("Prn", CFrame.new(pp + up * .2), Vector3.one * .1)
				lick(ph, .07 * s, tt, tt + .9, 9, true, 2.2)
				rainE(ph, .12 * s, tt, tt + 1, 5, true, .8 * s, true)
				specs2(ph, .6 * s, 3, tt)
				if n % 3 == 0 then smoke(ph, .03 * s, tt, tt + 1.2, 4, true) end
				if n % 4 == 0 then groundSet(pp, .12 * s, tt, SKIPG) end
				tt += dt
			end
		end
		prints(HOME0 + .1, HOME1, .2)
		-- (g) v6.7: the heart knot replaces the charge halo; one spike burst sends the launch off
		local ChX = K:holder("ChX", CFrame.new(G0 + up * H * .5), Vector3.one * .1)
		spikes(ChX, H * 2.4, 20, GO); arcs(ChX, H * 2, 5, GO); specs2(ChX, H * 2, 14, GO)

		-- (h) the funnel: spikes and arcs pulse at the crown and along every level
		local tc = HIT + .3
		while tc < TORN1 do spikes(TopH, 3 * ts, 10, tc); arcs(TopH, 3 * ts, 4, tc + .1); tc += .9 end
		-- (i) every spirit strike: radial spikes, fire arcs, disc specs, pebbles and a scorch mark that builds on the floor
		for k = 1, 6 do
			local tS = STR[k]
			local bg = k == 6 and 1.6 or 1
			local hx = K:holder("SX" .. k, CFrame.new(foeC(tS)), Vector3.one * .1)
			if k == 6 then spikes(hx, 6 * ts, 16, tS); arcs(hx, 4 * ts, 5, tS) else spikes(hx, 3 * ts, 6, tS) end
			K:burst(K:emitter(ROC, K:holder("SXg" .. k, CFrame.new(P + up * .2), Vector3.one * .1), .25 * ts), 3, tS)
			groundSet(P, (.45 + .07 * k) * ts, tS + .03, SKIPG)
		end
		-- (j) the landing: spikes, arcs, specs, a second ring wave, ember jets, smoke over the burning patches
		local LX = K:holder("LandX", CFrame.new(P + up * foeH * .4), Vector3.one * .1)
		spikes(LX, 10 * ts, 30, LAND); arcs(LX, 8 * ts, 6, LAND)
		rings(LX, 8 * ts, LAND + .5)
		-- (k) the home settle: spikes and arcs
		local HX = K:holder("HomeX", CFrame.new(G0 + up * H * .5), Vector3.one * .1)
		spikes(HX, H * 2.2, 26, HOME1 + .05); arcs(HX, H * 1.8, 8, HOME1 + .05); specs2(HX, H * 1.8, 20, HOME1 + .05)
		-- per frame: foe fire holders, fireflies, debris, ribbons on/off, spirit lights
		local lights = {}
		for k, sp in spirits do lights[k] = K:light(SHADES[(k * 2) % #SHADES + 1], 7 * ts, sp.h) end
		K:every(function(t)
			local fc = foeC(t)
			for _, f in FA do f.h.CFrame = CFrame.new(fc + (dirF * f.o[1] + sideV * f.o[2] + up * f.o[3]) * foeH) end
			local grow = sm((t - HIT) / .6)
			local tight = 1 - .3 * sm((t - TORN1) / .8)
			for _, f in FF do
				local a = f.ph + t * f.sp
				local rad = foeH * f.rf * (.6 + .5 * f.yf / 3.6) * (.4 + .6 * grow) * tight
				f.h.CFrame = CFrame.new(P.X + math.cos(a) * rad, P.Y + .3 + foeH * (f.yf * grow + .15 * math.sin(t * 2 + f.ph)) , P.Z + math.sin(a) * rad)
			end
			for _, d in DEB do
				local a = d.ph + t * d.sp
				local rad = foeH * d.rf * (.5 + .5 * grow)
				d.h.CFrame = CFrame.new(P.X + math.cos(a) * rad, P.Y + .3 + foeH * .25 * grow * (1 + math.sin(t * 3 + d.ph)), P.Z + math.sin(a) * rad)
			end
			for _, q in trails do q.tr.Enabled = t >= q.t0 and t <= q.t1 end
			for k, sp in spirits do
				local L = lights[k]
				local env = sm((t - sp.t0) / .35) * (1 - sm((t - (sp.tS + .05)) / .55))
				L.Brightness = env * (1.6 + .6 * math.sin(t * 26 + k * 2)) + Kit.after(t, sp.tS, 3, .12)
			end
		end)
	end

	-- ---------- MORE DETAILS (v6.3): ambient embers, collapse sparks, outer wisps, plume, landing spark ring ----------
	do
		-- (d) the plume above the funnel and a second, offset set of floor pulses
		lick(TopH, .15 * ts, HIT + .4, TORN1, 10, false, 5 * ts)
		rainE(TopH, .3 * ts, HIT + .4, TORN1, 8, false, 3 * ts, true)
	end

	-- ---------- MORE DETAILS (v6.4): fox sprites, foe halo, falling sparks, small fireworks ----------
	do
		-- (a) four fire sprites hug the fox's body while it runs and trots home
		local FO = {}
		for i = 1, 2 do
			local h = K:holder("FoxO" .. i, CFrame.new(G0), Vector3.one * .1)
			FO[i] = {h = h, ph = i * math.pi}
			for _, w in {{GO + .1, CL0}, {HOME0, HOME1}} do
				lick(h, .07 * s, w[1], w[2], 14, false, 2.5)
				dW("IB:Specs", h, .14, w[1], w[2], 16, false, over2(SPK, {spd = {H * .4, H * 1.4}}))
				rainE(h, .12 * s, w[1], w[2], 8, false, H, true)
			end
		end
		local FH = {}
		K:every(function(t)
			local fp = foxPos(t)
			for _, f in FO do
				local a = f.ph + t * 9
				f.h.CFrame = CFrame.new(fp + Vector3.new(math.cos(a) * H * .6, H * (.35 + .25 * math.sin(t * 5 + f.ph)), math.sin(a) * H * .6))
			end
			local fc = foeC(t)
			local gr = sm((t - HIT) / .6)
			for _, f in FH do
				local a = f.ph - t * 7
				f.h.CFrame = CFrame.new(fc + Vector3.new(math.cos(a), .25 * math.sin(t * 3 + f.ph), math.sin(a)) * foeH * .75 * gr)
			end
		end)
		-- (c) sparks that arc and drop, at the strikes, the crown pulses and the landing
		for k = 1, 6 do fall(K:holder("FallS" .. k, CFrame.new(foeC(STR[k])), Vector3.one * .1), 4 * ts, 12, STR[k]) end
		local tq = HIT + .4
		while tq < TORN1 do fall(TopH, 3 * ts, 10, tq); tq += .9 end
		fall(K:holder("FallL", CFrame.new(P + up * foeH * .4), Vector3.one * .1), 9 * ts, 40, LAND)
	end

	-- ---------- v6.7: the small characters ----------
	do
		-- dark flame bases under the funnel and the foe only (they give the bright fire depth)
		for _, f in funnel do dark(f.h, .09 * ts, HIT + .15, TORN1, 5, true, 2.5 * ts) end
		dark(FoeC, .1 * ts, HIT + .2, HUSH, 10, true, 3 * ts)
		-- E1 climbing tongue: every spirit strike sends one flame tongue spiralling up the foe's body; it curls off at his head
		local TONG = {}
		for k = 1, 6 do
			local h = K:holder("Tongue" .. k, CFrame.new(P), Vector3.one * .1)
			local t0, dur = STR[k] + .03, (k == 6 and .55 or .4)
			local big = k == 6 and 1.4 or 1
			TONG[k] = {h = h, t0 = t0, dur = dur, dir = (k % 2 == 0) and 1 or -1, a0 = k * 1.9}
			dW("IB:Flame#3", h, .5 * ts * big, t0, t0 + dur, 22, true, {Color = {{0, "ffb848"}, {.4, "ff7a1c"}, {1, "b81a08"}}, LightEmission = .25, Brightness = 2, EmissionDirection = "Top", SpreadAngle = {20, 20}, spd = {.3, 1.2}})
			dW("IB:Flame", h, .38 * ts * big, t0 + .04, t0 + dur, 16, true, {Color = {{0, "ff9a30"}, {.5, "ff5a14"}, {1, "7a1208"}}, LightEmission = .2, Brightness = 2, EmissionDirection = "Top", SpreadAngle = {26, 26}, spd = {.3, 1.4}})
			dW("IB:Specs", h, .14, t0, t0 + dur, 24, true, over2(SPK, {Color = "ffb030", spd = {.4 * ts, 1.6 * ts}}))
		end
		K:every(function(t)
			local fc = foeC(t)
			for _, tg in TONG do
				local u = (t - tg.t0) / tg.dur
				if u >= 0 and u <= 1 then
					local a = tg.a0 + tg.dir * u * 5.5
					local cu = sm((u - .75) / .25)
					local rad = foeH * (.36 + .3 * cu)
					local hgt = -.5 + 1.1 * sm(u) + .12 * math.sin(math.pi * cu)
					tg.h.CFrame = CFrame.new(fc + (dirF * math.cos(a) + sideV * math.sin(a)) * rad + up * foeH * hgt)
				end
			end
			for _, r in ROLLS do
				if t >= r.t0 - .05 and t <= r.t1 + .05 then
					local u = math.clamp((t - r.t0) / (r.t1 - r.t0), 0, 1)
					local pp = foxPos(r.t0 + 2 * (r.t1 - r.t0) * u)
					r.h.CFrame = CFrame.new(pp + up * (.25 + H * .2 * math.sin(math.pi * u)))
				end
			end
		end)
		-- F1 held breath: one big slow cinder drifts down beside the foe while the arena goes quiet
		do
			local ch = K:holder("Cinder", CFrame.new(P + sideV * foeH * .55 + up * foeH * 1.7), Vector3.one * .1)
			K:burst(dE("FB:Ember#2", ch, 1.6 * ts, {Color = {{0, "ffd070"}, {.6, "ff7a1c"}, {1, "7a1208"}}, LightEmission = .5, Brightness = 5, Lifetime = {.6, .6}, EmissionDirection = "Bottom", SpreadAngle = {0, 0}, spd = {foeH * 1.3, foeH * 1.3}}), 1, HUSH - .03)
		end
		-- G1 impact flare: one X-shaped flash with flying chips on the landing frame (RVS bigslash Part#2: Flare1, SlashFlash, SpecFlare)
		do
			local IMR = {}
			for _, r in IM do IMR[r.n] = r end
			local gh = K:holder("ImpactG", CFrame.new(P + up * foeH * .3), Vector3.one * .1)
			local function im(nm, sc, cnt, over) K:burst(K:emitter(IMR[nm], gh, sc, over), cnt, LAND) end
			im("IM:Flare", .2 * ts, 1, {Lifetime = {.26, .26}, Color = "ffa840", Brightness = 3})
			im("IM:Flare", .11 * ts, 1, {Lifetime = {.2, .2}, Color = "fff0c0", Brightness = 2.5})
			im("IM:Streak", .1 * ts, 6, {Color = "ffa030", LightEmission = 1, Brightness = 3})
			im("IM:Chip", .1 * ts, 8, {Color = "ff6a14", LightEmission = .4, Brightness = 3})
			im("IM:Spec", .1 * ts, 5, {Color = "ffd060", LightEmission = 1, Brightness = 3})
		end
		-- G2 MAGMA CUBES: dark basalt blocks with a glowing lava core (the original spinning magma cubes) rise out of the floor round the foe, orbit, lock into a cage from the bottom up, squeeze it in three slow twisting compressions and burst into a big finale
		do
			local rnd = Random.new(7)
			local Lc0 = foeH * 3.6
			local N = 4
			local CF = {1, .68, .46, .26}
			local SLOTD = .86
			local C0, C1, C2, C3 = Color3.fromHex("3a0c04"), Color3.fromHex("ff4a10"), Color3.fromHex("ffb030"), Color3.fromHex("fff4d0")
			local function heatCol(h)
				h = math.clamp(h, 0, 1)
				if h < .35 then return C0:Lerp(C1, h / .35) end
				if h < .7 then return C1:Lerp(C2, (h - .35) / .35) end
				return C2:Lerp(C3, (h - .7) / .3)
			end
			local BASE, BASEHOT = Color3.fromHex("2a1812"), Color3.fromHex("6a2a14")
			local LAVA_ROT = CFrame.Angles(.78, .78, 0)
			local function ang(t)
				local a = .6 * (t - LAND)
				for _, c in CS do a += 2.2 * sm((t - c) / SQ) end
				return a
			end
			local function fac(t)
				local f = CF[1]
				for k = 1, 3 do f += (CF[k + 1] - CF[k]) * sm((t - CS[k]) / SQ) end
				return f
			end
			local cubes = {}
			for ix = 0, N - 1 do for iy = 0, N - 1 do for iz = 0, N - 1 do
				if ix == 0 or ix == N - 1 or iy == 0 or iy == N - 1 or iz == 0 or iz == N - 1 then
					cubes[#cubes + 1] = {off = Vector3.new((ix + .5) / N - .5, (iy + .5) / N - .5, (iz + .5) / N - .5)}
				end
			end end end
			for _, c in cubes do c.key = c.off.Y + (rnd:NextNumber() - .5) * .18 end
			table.sort(cubes, function(a, b) return a.key < b.key end)
			local NC = #cubes
			local function mkPart(mat, color)
				local p = Instance.new("Part")
				p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false
				p.Material = mat; p.Color = color; p.Transparency = 1; p.Size = Vector3.one * .1
				p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
				p.Parent = K.folder
				return p
			end
			local function mkTrail(p, w)
				local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
				a0.Position = Vector3.new(0, w / 2, 0); a1.Position = Vector3.new(0, -w / 2, 0)
				a0.Parent = p; a1.Parent = p
				local tr = Instance.new("Trail")
				tr.Attachment0, tr.Attachment1 = a0, a1
				tr.Texture = "rbxassetid://" .. STRIP; tr.TextureMode = Enum.TextureMode.Stretch
				tr.Lifetime = .45; tr.LightEmission = .6; tr.Brightness = 2; tr.FaceCamera = true
				tr.Color = ColorSequence.new({ColorSequenceKeypoint.new(0, HOT), ColorSequenceKeypoint.new(.5, MID), ColorSequenceKeypoint.new(1, DEEP)})
				tr.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, .25), NumberSequenceKeypoint.new(1, 1)})
				tr.WidthScale = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0)})
				tr.Enabled = false; tr.Parent = p
				return tr
			end
			local tR = LAND - .85
			local slotS = Lc0 / N * SLOTD
			local function orbit(c, t)
				local u = t - c.te
				local e = sm5(u / .5)
				local s = slotS * c.k0 * sm(u / .22)
				local a = c.a0 + c.w * u
				local r = c.rr * (.75 + .25 * e)
				local pos = Vector3.new(P.X + math.cos(a) * r, P.Y + .1 + s * .5 + c.hg * e + .2 * foeH * math.sin(u * 3 + c.ph) * e, P.Z + math.sin(a) * r)
				return CFrame.new(pos) * CFrame.Angles(c.spin.X * u + c.ph, c.spin.Y * u, c.spin.Z * u), s
			end
			-- the burst: where each block flies, and where it lands (all known now)
			local Lb = Lc0 * CF[4]
			local Rb = CFrame.new(P + up * (Lb * .5 + .05)) * CFrame.Angles(0, ang(TB), 0)
			local sb = slotS * .42
			local G = 26 * ts
			local ER = function(a, b) return a + (b - a) * rnd:NextNumber() end
			for i, c in cubes do
				c.p = mkPart(Enum.Material.Basalt, BASE)
				c.lv = mkPart(Enum.Material.Neon, C1)
				c.hid = true
				c.te = tR + rnd:NextNumber() * .5
				c.tf = LAND - .1 + (i - 1) / NC * .7
				c.tl = c.tf + .42
				c.a0 = rnd:NextNumber() * math.pi * 2
				c.rr = foeH * ER(1.7, 2.8)
				c.hg = foeH * ER(.8, 3.2)
				c.w = ER(.7, 1.9) * (i % 2 == 0 and 1 or -1)
				c.spin = Vector3.new(ER(-4, 4), ER(-4, 4), ER(-4, 4))
				c.k0 = ER(.9, 1.4)
				c.ph = rnd:NextNumber() * 6.28
				c.cf0 = orbit(c, c.tf)
				if i % 3 == 0 then c.tr = mkTrail(c.p, slotS * .9) end
				-- burst launch
				local wp = Rb * CFrame.new(c.off * Lb)
				c.bp0 = wp.Position
				local dh = Vector3.new(wp.Position.X - P.X, 0, wp.Position.Z - P.Z)
				if dh.Magnitude < .05 then local aa = rnd:NextNumber() * 6.28; dh = Vector3.new(math.cos(aa), 0, math.sin(aa)) end
				local vh = dh.Unit * ts * ER(9, 18)
				local vy = ts * ER(18, 32) * (1 + (c.off.Y + .5) * .3)
				c.bv = vh + up * vy
				local yf = P.Y + sb * .5
				c.bu = (vy + math.sqrt(vy * vy + 2 * G * math.max(c.bp0.Y - yf, 0))) / G
				c.bl = Vector3.new(c.bp0.X + vh.X * c.bu, yf, c.bp0.Z + vh.Z * c.bu)
				SEV.rise[#SEV.rise + 1] = c.te; SEV.lock[#SEV.lock + 1] = c.tl; SEV.land[#SEV.land + 1] = TB + c.bu
				c.bax = Vector3.new(rnd:NextNumber() - .5, rnd:NextNumber() - .5, rnd:NextNumber() - .5).Unit
				c.brt = ER(4, 9)
				c.bq = Rb.Rotation
				-- effects
				local gp = Vector3.new(P.X + math.cos(c.a0) * c.rr, P.Y + .15, P.Z + math.sin(c.a0) * c.rr)
				if i % 2 == 1 then
					local hh = K:holder("CRise", CFrame.new(gp), Vector3.one * .1)
					sparks(hh, 1.3 * ts, 5, c.te, true); embers(hh, 1.6 * ts, 3, c.te, true, .15)
					if i % 4 == 1 then erupt(gp, .05 * ts, c.te, 1, 2) end
				end
				if i % 2 == 0 then
					local sp = Rb.Position -- placeholder, replaced below
					local R0 = CFrame.new(P + up * (Lc0 * .5 + .05)) * CFrame.Angles(0, ang(c.tl), 0)
					local hh = K:holder("CLock", CFrame.new((R0 * CFrame.new(c.off * Lc0)).Position), Vector3.one * .1)
					sparks(hh, 1.2 * ts, 5, c.tl, true)
					if i % 6 == 0 then pop(hh, 1.4 * ts, c.tl) end
				end
				if i % 3 == 0 then lick(c.p, .055 * ts, c.te + .15, TB - .1, 6, false, 2 * ts) end
				if i % 2 == 0 then
					local hh = K:holder("CLand", CFrame.new(c.bl + up * .2), Vector3.one * .1)
					local tl = TB + c.bu
					sparks(hh, 1.6 * ts, 7, tl, true); embers(hh, 2 * ts, 4, tl, true, .2)
					lick(hh, .06 * ts, tl, tl + .9, 9, true, 2.4 * ts)
					if i % 4 == 0 then shockK(hh, foeH * .35, tl, 1) end
				end
			end
			-- the squeezes: every compression ends with a hit on the floor, a spark spray and a widening crack
			for k = 1, 3 do
				local tk, t0k = CS[k] + SQ, CS[k]
				sparks(FoeC, 3 * ts, 8, t0k)
				shockK(FoeF, foeH * (2.2 + .15 * k), tk, 1)
				sparks(FoeC, 5 * ts, 16, tk, true); streaks(FoeC, 6 * ts, 10, tk); embers(FoeC, 4 * ts, 10, tk, true, .25)
				erupt(P, (.08 + .03 * k) * ts, tk, 1, 2)
				spikes(FoeC, 3.5 * ts, 8, tk)
			end
			rainE(FoeC, 2 * ts, LAND + .9, TB, 16, true, 3 * ts, true)
			-- the last charge: the cage goes white-hot
			sparks(FoeC, 7 * ts, 20, TB - .25, true); spikes(FoeC, 5 * ts, 12, TB - .2)
			-- THE FINALE at TB
			fx(RIMP, FoeC, 26 * ts, TB); fx(RIMP, FoeC, 12 * ts, TB + .04)
			impactSet(P + up * foeH * .5, 2.6 * ts, TB, 1)
			blast(P + up * foeH * .4, 1.4 * ts, TB, 1)
			erupt(P, .55 * ts, TB, 1.3)
			shockK(FoeF, foeH * 3, TB, 3); shockK(FoeF, foeH * 6, TB + .15, 2)
			streaks(FoeC, 12 * ts, 28, TB); sparks(FoeC, 12 * ts, 60, TB, true); embers(FoeC, 9 * ts, 36, TB, true, .35)
			spikes(FoeC, 8 * ts, 22, TB); arcs(FoeC, 8 * ts, 10, TB)
			local SK = K:holder("Sky", CFrame.new(P + up * foeH * 4.5), Vector3.one * .3)
			fall(SK, 6 * ts, 26, TB + .2); fall(SK, 7 * ts, 26, TB + .5); fall(SK, 5 * ts, 20, TB + .8)
			rainE(SK, 2.5 * ts, TB + .3, TB + 2.4, 26, true, 9 * ts, false)

			K:every(function(t)
				local v = sm((t - (LAND + .45)) / .5) * (1 - sm((t - (TB + .02)) / .15))
				if math.abs(v - FH.v) > .002 or (v == 0 and FH.v ~= 0) then
					FH.v = v
					for _, p in FH.parts do if p.Parent then p.LocalTransparencyModifier = FH.orig[p] + (1 - FH.orig[p]) * v end end
				end
			end)
			local live = false
			local function hideAll()
				for _, c in cubes do
					if not c.hid then c.hid = true; c.p.Transparency = 1; c.lv.Transparency = 1; if c.tr then c.tr.Enabled = false end end
				end
			end
			K:every(function(t, dt)
				if t < tR - .05 or t > TB + 3.4 then
					if live then live = false; hideAll() end
					return
				end
				live = true
				local f = fac(t)
				local L = Lc0 * f
				local pulse = 0
				for _, tk in TICKT do pulse += Kit.after(t, tk, 1, .22) end
				local sq = (1 - f) / .8
				local build = sm((t - (TB - .5)) / .45)
				local heat = .16 + .26 * sq + .2 * pulse + .42 * build
				local jit = 0
				for _, ck in CS do jit += .012 * Kit.after(t, ck + SQ, 1, .14) end
				jit += .02 * build
				local C = P + up * (L * .5 + .05) + Vector3.new(math.sin(t * 61), 0, math.cos(t * 53)) * jit * L
				local R = CFrame.new(C) * CFrame.Angles(0, ang(t), 0)
				local sCage = L / N * SLOTD
				local bk = sm((t - (TB - .7)) / .6)
				local baseCol = BASE:Lerp(BASEHOT, bk * bk)
				for _, c in cubes do
					local cf, sz, h = nil, 0, heat
					local u = t - TB
					if t < TB then
						if t < c.te then
							if not c.hid then c.hid = true; c.p.Transparency = 1; c.lv.Transparency = 1; if c.tr then c.tr.Enabled = false end end
						else
							if t < c.tf then
								cf, sz = orbit(c, t)
								h = .26 + .1 * math.sin(t * 7 + c.ph)
							elseif t < c.tl then
								local e = sm5((t - c.tf) / .42)
								local tg = R * CFrame.new(c.off * L)
								cf = c.cf0:Lerp(tg, e) + up * (math.sin(math.pi * e) * foeH * .35)
								local s0 = slotS * c.k0
								sz = s0 + (sCage - s0) * e
								h = .26 + (.16 - .26 + .26) * e * 0
							else
								cf = R * CFrame.new(c.off * L)
								sz = sCage * (1 + .14 * Kit.after(t, c.tl, 1, .12))
								h = heat + .3 * Kit.after(t, c.tl, 1, .22)
							end
							if c.tr then c.tr.Enabled = t < c.tl end
						end
					else
						if c.tr then c.tr.Enabled = u < c.bu end
						local uu = math.min(u, c.bu)
						local pos = c.bp0 + c.bv * uu - up * (.5 * G * uu * uu)
						if u > c.bu then
							local w = u - c.bu
							pos = c.bl + up * (sb * .45 * math.max(0, 1 - w / .5) * math.abs(math.sin(w * 9)))
						end
						cf = CFrame.new(pos) * CFrame.fromAxisAngle(c.bax, c.brt * math.min(u, c.bu + .4)) * c.bq
						sz = sb * (1 + .6 * sm(u / .12)) * (1 - sm((u - (c.bu + .4)) / .8))
						h = .7 * (1 - sm(u / (c.bu + .6))) + .06
						if u > c.bu + 1.3 then sz = 0 end
					end
					if cf then
						if sz < .02 then
							if not c.hid then c.hid = true; c.p.Transparency = 1; c.lv.Transparency = 1 end
						else
							if c.hid then c.hid = false; c.p.Transparency = 0; c.lv.Transparency = 0 end
							c.p.Size = Vector3.one * sz; c.p.CFrame = cf; c.p.Color = baseCol
							c.lv.Size = Vector3.one * sz * .88; c.lv.CFrame = cf * LAVA_ROT; c.lv.Color = heatCol(h)
						end
					end
				end
			end)
		end
		-- H1 settle flame: one flame curl lights on the fox's tail as it settles, then goes out
		do
			local th = K:holder("TailF", CFrame.new(G0 - dirF * H * .55 + up * H * .5), Vector3.one * .1)
			dW("IB:Flame#2", th, .1 * s, HOME1 - .5, HOME1 + .9, 22, true, {EmissionDirection = "Top", SpreadAngle = {18, 18}, Color = "ffb030", LightEmission = .45, Brightness = 3, spd = {H * .3, H * .9}})
		end
	end

	-- ---------- light ----------
	local light = K:light("ff7a2e", 8 * s, Feet)

	-- ---------- per-frame drive ----------
	K:every(function(t, dt)
		local fc = foeC(t)
		FoeC.CFrame = CFrame.new(fc)
		FoeF.CFrame = CFrame.new(P.X, P.Y + .15, P.Z)
		local fp = foxPos(t)
		Feet.CFrame = CFrame.new(fp + up * .2)
		FoxC.CFrame = CFrame.new(fp + up * H * .5)
		-- fire coat
		local coat = sm((t - .4) / .6) * (1 - sm((t - (HOME1 - .2)) / .6))
		if t > 4.2 and t < HOME0 then coat = math.max(coat, .8 * (1 - sm((t - 5.2) / 1.0))) end
		hl.FillTransparency = 1 - .22 * coat; hl.OutlineTransparency = 1 - .65 * coat
		-- the ring spirals in: columns slide round and lean into the vortex
		local col = sm((t - (CL0 - .75)) / (HIT - CL0 + .75))
		local phi = RING_DIR * col * 2.2
		local cph, sph = math.cos(phi), math.sin(phi)
		for _, w in wall do
			local rx, rz = w.rel.X * cph - w.rel.Z * sph, w.rel.X * sph + w.rel.Z * cph
			local rad = 1 - .86 * col
			local wp = Vector3.new(P.X + rx * rad, P.Y + .25, P.Z + rz * rad)
			local inw, tg = Vector3.new(-rx, 0, -rz), Vector3.new(-rz, 0, rx)
			local lean = (inw.Magnitude > .01 and inw.Unit or Vector3.zero) * .9 * col + (tg.Magnitude > .01 and tg.Unit or Vector3.zero) * .6 * col
			local yd = (up + lean).Unit
			local xd = yd:Cross(Vector3.zAxis)
			if xd.Magnitude < .05 then xd = yd:Cross(Vector3.xAxis) end
			w.h.CFrame = CFrame.fromMatrix(wp, xd.Unit, yd)
		end
		-- the shockwave of flame columns at the landing
		local rk = sm((t - TB) / .8)
		for _, o in rcol do
			local rad = foeH * (.5 + 4.4 * rk)
			o.h.CFrame = CFrame.new(P.X + math.cos(o.a0) * rad, P.Y + .2, P.Z + math.sin(o.a0) * rad)
		end
		-- the tornado funnel: levels of columns spiral round the pillar, wider towards the top
		for _, f in funnel do
			local L = f.L
			local grow = sm((t - HIT) / .6)
			local a = f.a0 + t * L.sp
			local rad = foeH * L.r * (.5 + .5 * grow)
			local fp_ = Vector3.new(P.X + math.cos(a) * rad, P.Y + .2 + foeH * L.y * grow, P.Z + math.sin(a) * rad)
			local sg = L.sp > 0 and 1 or -1
			local yd = (up + Vector3.new(-math.sin(a), 0, math.cos(a)) * .75 * sg * grow + Vector3.new(math.cos(a), 0, math.sin(a)) * .35 * grow).Unit
			local xd = yd:Cross(Vector3.zAxis)
			f.h.CFrame = CFrame.fromMatrix(fp_, xd.Unit, yd)
		end
		-- vault wind-strip rings give the funnel its shape and its spin
		local tg = sm((t - HIT) / .6) * (1 - sm((t - (TORN1 - .1)) / .5))
		for _, q in TR do
			local i = q.i
			local gr = sm((t - HIT) / .6)
			local rr = foeH * (.3 + .2 * i) * (.5 + .5 * gr)
			local wd = foeH * .6
			local sp_ = (i % 2 == 0 and 1 or -1) * (6.5 - .4 * i)
			q.h.CFrame = CFrame.new(P.X, P.Y + .2 + foeH * .5 * i * gr, P.Z)
			q.a.set(rr, wd * tg, 1 - tg * .72, t * sp_ + i)
			q.b.set(rr * .86, wd * .8 * tg, math.min(1, 1 - tg * .6 + .08), -t * (sp_ + 1.5) + i * 2)
		end
		-- fire spirits
		for _, sp in spirits do sp.h.CFrame = CFrame.new(spiritPos(sp, t)) end
		-- the foe glows
		local burn = sm((t - HIT) / .5) * (1 - sm((t - (TB + .1)) / .8)) * (1 - .8 * sm((t - (HUSH - .05)) / .12) * (1 - sm((t - LAND) / .05)))
		local flash = 0
		for _, ts_ in STR do flash += Kit.after(t, ts_, .5, .12) end
		for _, tk in TICKT do flash += Kit.after(t, tk, .35, .1) end
		hl2.FillTransparency = 1 - math.clamp(.18 * burn + flash, 0, .75)
		hl2.OutlineTransparency = 1 - math.clamp(.5 * burn + flash, 0, .9)
		if FH.v > .02 then hl2.FillTransparency = 1; hl2.OutlineTransparency = 1 end
		pull.CFrame = CFrame.new(fc)
		-- light
		local b = .6 + (t > .3 and t < GO and 1.1 or 0)
		if t >= GO and t < DROP0 then b = 1.4 + .4 * math.sin(t * 9) + 1.4 * sm((t - CL0) / (HIT - CL0)) end
		for _, ts_ in STR do b += Kit.after(t, ts_, 5, .15) end
		for _, tk in TICKT do b += Kit.after(t, tk, 2.5, .12) end
		b += Kit.after(t, GO, 6, .6) + Kit.after(t, HIT, 6, 1.4) + Kit.after(t, LAND, 4, 1.6) + Kit.after(t, HOME1 + .05, 6, .5) + Kit.after(t, TB, 14, 1.8)
		if t >= HIT and t < DROP0 then b += .9 * sm((t - HIT) / (TORN1 - HIT)) * (1 - sm((t - TORN1) / .6)) end -- the tornado builds
		if t > HUSH and t < LAND then b *= 1 - .75 * sm((t - HUSH) / .1) end -- the hush: the light dips
		if t > TB + 1.2 then b *= math.clamp(1 - (t - TB - 1.2) / 1.4, 0, 1) end
		light.Parent = (t < CL0 - .6) and Feet or FoeC
		light.Brightness = b
		light.Range = 11 * ts
	end)
	-- ===== DIZZY (animation v2): the foe is flung out of the burst, lands dazed (InfernoPoses.infernoHit) and pixel-cube stars circle its head, the approved Rush/Hasten dizzy stars =====
	local DZ0, DZ1 = TB + 1.15, TB + 2.5
	do
		local hh = K:holder("DizzyHead", CFrame.new(P + up * foeH * 1.1), Vector3.new(foeH * .4, .2, foeH * .4))
		local stars = {}
		local OFFS = {Vector3.new(0, 0, 0), Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0), Vector3.new(0, 1, 0), Vector3.new(0, -1, 0)}
		for k = 1, 5 do
			local parts = {}
			for i = 1, 5 do
				local pt = K:holder("DizzyStar", CFrame.new(P), Vector3.one * .1)
				pt.Material = Enum.Material.Neon
				pt.Color = (k % 2 == 0) and Color3.fromRGB(255, 232, 110) or Color3.fromRGB(255, 255, 255)
				pt.Transparency = 1
				parts[i] = pt
			end
			stars[k] = {parts = parts, ph = k / 5 * math.pi * 2}
		end
		local ss = math.max(foeH * .16, .5)
		local RAD = math.max(foeH * .55, .9)
		K:every(function(t)
			local u = (t - DZ0) / (DZ1 - DZ0)
			local hc = FoeC.Position + up * foeH * .55 -- follows the dazed foe's head
			hh.CFrame = CFrame.new(hc)
			local vis = (u > 0 and u < 1) and sm(u * 6) * (1 - sm((u - .8) / .2)) or 0
			local cam = workspace.CurrentCamera
			for _, st in stars do
				local ang = st.ph + t * 5.2
				local pos = hc + up * (math.sin(t * 7 + st.ph) * foeH * .05) + Vector3.new(math.cos(ang), 0, math.sin(ang)) * RAD
				local base = cam and CFrame.lookAt(pos, cam.CFrame.Position) or CFrame.new(pos)
				for i, pt in st.parts do
					if vis > .02 then
						local sz = ss * vis * (i == 1 and 1.1 or .8)
						pt.Size = Vector3.new(sz, sz, sz * .6)
						pt.CFrame = base * CFrame.new(OFFS[i] * ss * vis * .95 * (1 + .15 * math.sin(t * 14 + st.ph))) * CFrame.Angles(0, 0, t * 3)
						pt.Transparency = .05
					else pt.Transparency = 1 end
				end
			end
		end)
		sparks(hh, 2.4 * ts, 16, DZ0, true)
		sparks(hh, 1.6 * ts, 10, DZ0 + .5, true)
	end
	-- ===== SFX v2 (voxel-move-sfx method, 2026-12-05): every visible beat has its own take, cued from the SAME event times the visuals use =====
	local okS, V = pcall(function() return not ctx.manual and not ctx.mute and require(game:GetService("ReplicatedStorage"):WaitForChild("Presentation"):WaitForChild("SFX"):WaitForChild("VoxelMoveSFX", 2)) or nil end)
	V = okS and V or nil
	local AUDIO_LATENCY = .17 -- v3: was .11 (v2) / .07; measured engine delay Play()->audible is 35-55 ms (up to 100 on a busy frame), plus the output device, so every take starts ~170 ms before its beat
	local function foxP() return FoxC.Position end
	local function foeP() return FoeC.Position end
	-- V.lead(name) = extra head start for takes whose main knock lands after their first sample, so the knock hits the beat
	local function sfx(t, name, pos) K:at(math.max(0, t - AUDIO_LATENCY - (V and V.lead(name) or 0)), function() if V then V.play(name, pos and pos() or foxP()) end end) end
	if V then task.defer(function() pcall(V.preload, V.Inferno) end) end
	local function cyc(list, i) return list[(i - 1) % #list + 1] end
	local PAW, COL, BLB, STN = {"IfPawA", "IfPawB", "IfPawC"}, {"IfColA", "IfColB", "IfColC"}, {"IfBlob", "IfBlobB", "IfBlobC"}, {"IfStoneA", "IfStoneB", "IfStoneC"}
	local STRK, LCK, SQZ, BLK = {"IfStrikeA", "IfStrikeB", "IfStrikeC"}, {"IfLockA", "IfLockB", "IfLockC"}, {"IfSqzA", "IfSqzB", "IfSqzC"}, {"IfBlockA", "IfBlockB", "IfBlockC"}
	-- 1. charge + launch
	sfx(.2, "IfCrouch"); sfx(.35, "IfGather"); sfx(.85, "IfKnot"); sfx(GO, "IfLaunch")
	-- 2. the run: a paw puff every other step, a flame column lights where the fox passes (every third also gets the rolling flame)
	sfx(GO + .25, "IfRun")
	for i, tp in SEV.paw do if i % 2 == 1 then sfx(tp, cyc(PAW, i // 2 + 1)) end end
	for i, c in SEV.col do
		sfx(c[1], cyc(COL, i), foeP)
		if c[2] then sfx(c[1], "IfColumn", foeP) end
	end
	for _, tr in SEV.roll do sfx(tr, "IfRoll", foeP) end
	sfx(CL0 - .75, "IfTighten", foeP)
	-- 3. the hit and the lava geyser: floor cracks open, the centre jet, four outer jets, blobs every .4 s
	sfx(HIT, "IfHit", foeP); sfx(HIT + .02, "IfCrackOpen", foeP); sfx(HIT + .05, "IfGeyser", foeP)
	for k = 0, 3 do sfx(HIT + .1 + k * .1, k % 2 == 0 and "IfJetA" or "IfJetB", foeP) end
	do
		local tt, n = HIT + .15, 0
		while tt < DROP0 - .15 - .3 do n += 1; sfx(tt, cyc(BLB, n), foeP); tt += .4 end
	end
	sfx(HIT + .3, "IfBurn", foeP); sfx(HIT + 2.5, "IfBurn", foeP)
	-- 4. six fire spirits: born one by one, circle (pinging now and then), then strike one at a time; a lava surge rides every strike
	local ORB0, STRT = Path.ORB0, Path.STR
	sfx(ORB0 - .15, "IfSpirits", foeP); sfx(ORB0 + .1, "IfOrbit", foeP); sfx(ORB0, "IfSurge", foeP)
	for k = 1, 6 do
		local t0, tS = ORB0 + (k - 1) * .1 - .15, STRT[k]
		sfx(t0, k % 2 == 1 and "IfPopA" or "IfPopB", foeP)
		local tp, n = t0 + .45, 0
		while tp < tS - .3 do n += 1; sfx(tp, (n + k) % 2 == 0 and "IfTwinkleA" or "IfTwinkleB", foeP); tp += .7 end
		sfx(tS, k == 6 and "IfStrikeHero" or cyc(STRK, k), foeP)
		sfx(tS + .08, "IfTongue", foeP)
		sfx(tS, cyc(BLB, k + 1), foeP)
		if k % 2 == 0 then sfx(tS + .02, "IfSurge", foeP) end
	end
	for k = 0, 4 do sfx(ORB0 + k * .08, "IfJetB", foeP) end
	-- 5. the cubes rise out of the cracks, the foe drops, the hush, the landing
	do
		local rs = table.clone(SEV.rise); table.sort(rs)
		for i = 1, #rs, 4 do sfx(rs[i], cyc(STN, (i - 1) // 4 + 1), foeP) end
	end
	sfx(LAND - .85, "IfCubeRise", foeP); sfx(LAND - .55, "IfCubeRise", foeP); sfx(LAND - .45, "IfCubeSpin", foeP)
	sfx(DROP0, "IfDrop", foeP); sfx(HUSH, "IfHush", foeP)
	sfx(LAND, "IfLand", foeP); sfx(LAND + .02, "IfShockRing", foeP); sfx(LAND + .05, "IfCracks", foeP); sfx(LAND + .35, "IfEmbers", foeP)
	for i = 1, 6 do sfx(LAND + .3 + i * .05, cyc(COL, i + 1), foeP) end -- the six burning patches light
	sfx(HOME0 + .05, "IfTrot")
	do local tt, n = HOME0 + .1, 0; while tt < HOME1 do n += 1; sfx(tt, cyc(PAW, n)); tt += .2 end end
	-- 6. the cage locks block by block, the last one seals it; the fox settles with a proud flare
	do
		local ls = table.clone(SEV.lock); table.sort(ls)
		for i = 1, #ls, 5 do sfx(ls[i], cyc(LCK, (i - 1) // 5 + 1), foeP) end
	end
	sfx(LAND + 1.0, "IfSeal", foeP); sfx(HOME1 + .05, "IfSettle")
	-- 7. three squeezes (each ends with a press into the floor, a crack and a heat pulse); every damage tick pulses the cube
	for k = 1, 3 do
		local t0k = LAND + 1.15 + (k - 1) * .55
		sfx(t0k, SQZ[k], foeP); sfx(t0k + SQ, "IfPress", foeP); sfx(t0k + SQ + .03, "IfCracks", foeP)
	end
	sfx(LAND + .3, "IfPulse", foeP)
	for k = 1, 3 do sfx(LAND + 1.15 + (k - 1) * .55 + SQ, "IfPulse", foeP) end
	sfx(TB - .45, "IfWhite", foeP)
	-- 8. the finale: burst, pillar, debris, two shock rings, fireworks overhead, embers, then the blocks land one by one
	sfx(TB, "IfBurst", foeP); sfx(TB + .05, "IfPillar", foeP); sfx(TB + .1, "IfDebris", foeP)
	sfx(TB, "IfShockRing", foeP); sfx(TB + .15, "IfShockRing", foeP)
	sfx(TB + .2, "IfFireworks", foeP); sfx(TB + .5, "IfFireworkB", foeP); sfx(TB + .8, "IfFireworks", foeP)
	sfx(TB + .9, "IfEmbers", foeP)
	do
		local ld = table.clone(SEV.land); table.sort(ld)
		for i = 1, #ld, 3 do sfx(ld[i], cyc(BLK, (i - 1) // 3 + 1), foeP) end
	end
	-- ===== SFX v3 (2026-12-05, user: "a lot missing: tornado forming, burning, fire burning, explosion at the end"): sustained layers + a big finale =====
	-- the ring of fire stands and burns while the fox runs it; the fox leaves a fire trail
	sfx(GO + .3, "IfRingBurn"); sfx(GO + 3.0, "IfRingBurn")
	sfx(GO + .15, "IfRunFire"); sfx(GO + 1.8, "IfRunFire")
	-- the geyser forms under the foe, lifts it, then roars and burns until the drop
	sfx(HIT + .05, "IfGeyserForm", foeP); sfx(HIT + .15, "IfFoeLift", foeP)
	sfx(HIT + .6, "IfGeyserRoar", foeP); sfx(HIT + 2.6, "IfGeyserRoar", foeP)
	sfx(HIT + 1.4, "IfFireLoop", foeP); sfx(HIT + 3.9, "IfFireLoop", foeP)
	-- six spirits swirl overhead
	sfx(ORB0 + .2, "IfSpiritSwirl", foeP); sfx(ORB0 + 1.8, "IfSpiritSwirl", foeP)
	-- landing: the patches burn, the cubes heat and hum, then the cube builds to white
	sfx(LAND + .4, "IfFireLoop", foeP); sfx(LAND + 2.7, "IfFireLoop", foeP)
	sfx(LAND - .5, "IfCubeHum", foeP); sfx(LAND + 1.5, "IfCubeHum", foeP)
	sfx(TB - 1.6, "IfCubeBuild", foeP); sfx(TB - .12, "IfFlash", foeP)
	-- the finale: a deep boom + a bright crack on the burst, the pillar roars, blocks rain, the aftermath crackles out
	sfx(TB, "IfBoomSub", foeP); sfx(TB, "IfExplosionCrack", foeP)
	sfx(TB + .1, "IfPillarRoar", foeP); sfx(TB + .8, "IfDebrisRain", foeP)
	sfx(TB + 1.5, "IfAftermath", foeP); sfx(TB + 1.9, "IfFireLoop", foeP)
	-- animations v2: the foe is flung out of the burst, thuds down dizzy; the fox is blown back, skids, shakes off and hops proudly
	sfx(TB + .03, "IfFoeLift", foeP); sfx(TB + 1.1, "IfFoeThud", foeP); sfx(DZ0, "IfDizzyStars", foeP)
	sfx(TB + .55, "IfFoxSkid"); sfx(TB + .85, "IfHeadShake"); sfx(TB + 1.95, "IfProudHop"); sfx(TB + 2.35, "IfProudHop")

	return K:run()
end

return M
