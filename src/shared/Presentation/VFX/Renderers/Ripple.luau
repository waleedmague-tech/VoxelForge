--!nonstrict
-- RIPPLE v6 "Tsunami Rush" (tide tier 2, 2026-12-07). FAST: a giant water wall (and a lower one right behind it) rises in front of the caster, is thrown, rushes the foe in
-- about .75 s and crashes in the ring-geyser explosion of v3 (the loved one). About 4.7 s from start to the last drop.
--   the walls     = voxel walls of translucent water slabs (17 columns x 10 rows, curling crest, foam top), bubbles riding inside, a line of vault geysers along the base and crest
--                   spray all the way, floor ripples ahead; the wall breaks into flying water chunks on the foe
--   splash jet    = vault Splash Jet layers: bubble fountains, jets, crest spray, floor ripples, foam, rain after the crash
--   the crash     = Water Orb flash, GeyserRedo huge geyser + three outward rings (7, 11, 15) + random pops, Part spiky burst
-- Timings: Animations.RipplePoses.Path. Every layer fades by its own lifetime; the move ends well after the last emission.
local RS = game:GetService("ReplicatedStorage")
local Kit = require(script.Parent:WaitForChild("MoveKit"))
local L = require(script:WaitForChild("RippleLayers"))
local SJ = require(script.Parent:WaitForChild("SplashJet"):WaitForChild("SplashJetLayers"))
local P = require(RS:WaitForChild("Presentation"):WaitForChild("Animations"):WaitForChild("RipplePoses")).Path
for _, l in {L.ring, L.burst, L.ball, SJ.punch, SJ.slam, SJ.geyser, SJ.orb} do Kit.expand(l) end
local M = {}
M.T = {launch = P.B0, contact = P.X, life = P.LIFE}
M.preload = Kit.preloader({L.ring, L.burst, L.ball, SJ.punch, SJ.slam, SJ.geyser, SJ.orb})
local sin, cos, pi, clamp = math.sin, math.cos, math.pi, math.clamp
local UPF = CFrame.Angles(pi / 2, 0, 0) -- holder whose Front (look) points up
local function sm(u) u = clamp(u, 0, 1); return u * u * (3 - 2 * u) end
local DEEP, AZURE, PALE, FOAM = Color3.fromHex("1450cc"), Color3.fromHex("2b92ff"), Color3.fromHex("6cc4ff"), Color3.fromHex("dff6ff")

function M.play(parent, ctx)
	local K, keep = Kit.new(parent, ctx, {name = "Ripple", life = P.LIFE})
	if not K then return keep end
	task.defer(M.preload)
	local f = K.f
	local s, h, th, up = f.s, f.h, f.th, Kit.up
	local ts = math.max(th / 4, s, .9)
	local right = f.dir:Cross(up).Unit
	local src = f.src + up * .14
	local fc = (f.hit and f.dst or (f.dst + right * ts * 3.5)) + up * .14 -- foe on the floor
	local flat = (fc - src) * Vector3.new(1, 0, 1)
	local D = math.max(flat.Magnitude, 6)
	local fdir = flat.Magnitude > .01 and flat.Unit or f.dir
	local chest = fc + up * (th * .5)
	local chestF = fc + up * (th * .6)
	local low = K.low
	local rnd = Random.new()
	local X, TR, WL, WX, RISE = P.X, P.TR, P.WL, P.WX, P.RISE
	local mid = (src + fc) * .5
	local arenaR = math.max(math.min(D * .7, 11 * ts), 5)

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
	local function mkRip(sc) -- a flat ripple that can be fired anywhere
		local hd = holderAt("Rip", src)
		local set = pool(SJ.geyser, {"WaterRippleBlue", "WaterRippleWhite"}, hd, sc)
		local set2 = pool(SJ.slam, {"ShockwaveWater1"}, hd, sc * .8)
		return function(pos, mult) hd.CFrame = CFrame.new(pos + up * .05); emit(set, mult); emit(set2, mult) end
	end
	local function mkSplash(sc) -- a splash thrown up with a water puff
		local hu = holderAt("SplU", src, nil, UPF)
		local set = pool(SJ.punch, {"ShardSplash1", "BubbleSplash1", "StarsBurst1", "WaterCracklesTrail1"}, hu, sc)
		local hb = holderAt("SplB", src)
		local set2 = pool(L.ball, {"dots", "shards", "water", "B"}, hb, sc * .45)
		return function(pos, mult) hu.CFrame = CFrame.new(pos) * UPF; hb.CFrame = CFrame.new(pos + up * .5); emit(set, mult); emit(set2, mult) end
	end
	local function mkGeyser(sc)
		local hd = holderAt("Gey", src, Vector3.new(14, .4, 14) * sc)
		local set = pool(SJ.geyser, {"WaterStars", "WaterBubbles", "WaterCracklesGravity", "Waterburstground", "Waterburstfacecamera", "WaterSplash"}, hd, sc)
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

	local lightF = K:light("7fb8ff", 22 * ts, holderAt("FoeLight", fc + up * th * .8))

	-- ===== shared splash-jet pools =====
	local popFx = mkFx(SJ.punch, {"BubbleSplash1"}, .07 * ts, nil, nil, UPF)
	local bigBub = mkFx(SJ.punch, {"BubbleSplash1"}, .32 * ts, nil, nil, UPF)
	local mouthB = mkFx(SJ.punch, {"BubbleSplash1"}, .12 * ts, nil, nil, UPF)
	local shSplash, shCool = mkSplash(.12 * ts), 0
	local crestFx = cycle(function() return mkFx(SJ.punch, {"ShardSplash1", "WaterCracklesTrail1", "WaterPunchLines1"}, .2 * ts, nil, nil, UPF) end, 4)
	local crestB = cycle(function() return mkFx(SJ.punch, {"StarsBurst1", "BubbleSplash1"}, .2 * ts, nil, nil, UPF) end, 3)
	local baseGey = cycle(function() return mkGeyser(.26 * ts) end, 6)
	local floorRip = cycle(function() return mkRip(.4 * ts) end, 5)
	local fountain = cycle(function() return mkFx(SJ.slam, {"BubbleCrash1"}, .2 * ts, nil, nil, UPF) end, 4) -- bubble fountains
	local fountain2 = cycle(function() return mkFx(SJ.geyser, {"WaterBubbles"}, .22 * ts) end, 3)
	local rainSpl = cycle(function() return mkSplash(.13 * ts) end, 3)
	local rainRip = cycle(function() return mkRip(.22 * ts) end, 3)
	local mouthP = src + up * h * .95 + fdir * h * .35
	local hFoam = holderAt("Foam", src, Vector3.new(13.5, .25, 13.5))
	local foam = pool(L.ring, {"Suds22", "Suds11"}, hFoam, 1)
	local function foamAt(pos, k)
		hFoam.CFrame = CFrame.new(pos + up * .15); hFoam.Size = Vector3.new(13.5, .25, 13.5) * .3 * ts * (k or 1)
		emit(foam, .5)
	end

	-- ===== flying water chunks (the broken walls) =====
	local function flyStep(c, t, dt)
		local a = (t - c.t0) / c.life
		if a >= 1 then c.mode = "off"; c.p.Transparency = 1; return end
		c.vel += Vector3.new(0, -55, 0) * dt
		c.pos += c.vel * dt
		if c.pos.Y < fc.Y + .2 then
			if c.vel.Y < -6 and shCool <= 0 then shCool = .06; shSplash(Vector3.new(c.pos.X, fc.Y + .1, c.pos.Z), .5) end
			c.pos = Vector3.new(c.pos.X, fc.Y + .2, c.pos.Z); c.vel = Vector3.new(c.vel.X * .6, -c.vel.Y * .3, c.vel.Z * .6)
		end
		local tt = t - c.t0
		c.p.Size = c.size * math.max(1 - sm(a), .02)
		c.p.CFrame = CFrame.new(c.pos) * CFrame.Angles(c.spin.X * tt, c.spin.Y * tt, c.spin.Z * tt)
		c.p.Transparency = c.base + (1 - c.base) * a * a
	end
	local function mkSlab(col, parentF)
		local p = Instance.new("Part"); p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false
		p.Material = Enum.Material.SmoothPlastic; p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth; p.Transparency = 1; p.Size = Vector3.one * .1
		p.Color = col; p.Parent = parentF
		return p
	end

	-- ===== the walls =====
	local thickBase = 1.7 * ts
	local Hmax = math.max(th * 2.3, 6 * ts)
	local base0 = src + fdir * math.min(3.4 * ts, D * .3)
	local sideR = math.min(D * .9, 13 * ts)
	local function around(ang) return fc + (-fdir * cos(ang) + right * sin(ang)) * sideR end
	local NC, NR = low and 11 or 17, low and 7 or 10
	local defs = {
		{start = base0, r0 = RISE[1], wl = WL[1], x = WX[1], W0 = 8 * ts, W1 = math.max(15 * ts, th * 3.2), H = Hmax * 1.5},
		{start = around(.45), r0 = RISE[2], wl = WL[2], x = WX[2], W0 = 6 * ts, W1 = 11 * ts, H = Hmax * .95},
	}
	local waves = {}
	local function makeWave(d, idx)
		local w = {d = d, idx = idx, state = "idle", cells = {}, acc = {base = 0, crest = 0, rip = 0, foam = 0}}
		local dirv = ((fc - d.start) * Vector3.new(1, 0, 1)).Unit
		local rightv = dirv:Cross(up).Unit
		local thick = thickBase * (.75 + .25 * d.H / Hmax)
		local endP = fc - dirv * (th * .5 + thick * .3)
		local S = {base = d.start, w = d.W0, h = 0, tr = 0, rise = 0}
		w.S = S
		function w.state_(t)
			local rise = sm((t - d.r0) / (d.wl - d.r0 + .12)) -- keeps growing a little after the throw
			local tr = clamp((t - d.wl) / TR, 0, 1)
			S.base = d.start:Lerp(endP, tr ^ 1.25) -- rolls from the start and surges at the end
			S.tr, S.rise = tr, rise
			S.w = (d.W0 + (d.W1 - d.W0) * sm(tr)) * (.5 + .5 * rise)
			S.h = d.H * rise * (1 + .06 * sin(t * 5.3 + idx))
		end
		function w.colH(u, t) return S.h * (1 - .2 * u * u * u * u) * (1 + .07 * sin(u * 6 + t * 4.2 + idx) + .04 * sin(u * 13 - t * 6.1)) end
		function w.point(u, hf, dz, t)
			local Hc = w.colH(u, t)
			local lag = u * u * 2.2 * ts * S.tr -- the edges trail behind: a crescent front
			return S.base + rightv * (u * S.w * .5) + dirv * (hf ^ 2.4 * Hc * .6 * (1 + .5 * S.tr) - lag + (dz or 0)) + up * (hf * Hc)
		end
		local wf = Instance.new("Folder"); wf.Name = "Wave" .. idx; wf.Parent = K.folder
		for c = 1, NC do
			for r = 1, NR do
				local u, hf = ((c - .5) / NC) * 2 - 1, (r - .5) / NR
				local col = hf < .35 and DEEP:Lerp(AZURE, hf / .35) or hf < .8 and AZURE:Lerp(PALE, (hf - .35) / .45) or PALE:Lerp(FOAM, (hf - .8) / .2)
				if r == NR then col = FOAM end
				col = col:Lerp(Color3.new(1, 1, 1), .06 * (1 + sin(c * 1.9 + r * 2.3)))
				w.cells[#w.cells + 1] = {p = mkSlab(col, wf), u = u, hf = hf, c = c, r = r, base = .36 - .2 * hf + (r == NR and .12 or 0) + (idx == 1 and .1 or 0), mode = "wall", pos = Vector3.zero, vel = Vector3.zero, size = Vector3.one, t0 = 0, life = 1, spin = Vector3.zero}
			end
		end
		w.shadow = Instance.new("Part"); w.shadow.Anchored = true; w.shadow.CanCollide = false; w.shadow.CanQuery = false; w.shadow.CanTouch = false; w.shadow.CastShadow = false
		w.shadow.Material = Enum.Material.SmoothPlastic; w.shadow.Color = Color3.fromHex("0a3d91"); w.shadow.Transparency = 1; w.shadow.Size = Vector3.new(1, .05, 1); w.shadow.Parent = wf
		w.hLight = holderAt("WaveLight" .. idx, d.start)
		w.light = K:light("6fa0ff", 20 * ts, w.hLight); w.light.Brightness = 0
		function w.breakWall(t)
			w.state = "fly"
			for _, c in w.cells do
				if c.mode == "wall" then
					c.mode = "fly"; c.t0 = t; c.life = rnd:NextNumber(.7, 1.4)
					c.pos = w.point(c.u, c.hf, 0, t)
					c.size = c.p.Size * .55
					c.vel = dirv * rnd:NextNumber(3, 14) + rightv * (c.u * rnd:NextNumber(4, 12)) + up * rnd:NextNumber(3, 13) * (.5 + c.hf)
					c.spin = Vector3.new(rnd:NextNumber(-6, 6), rnd:NextNumber(-6, 6), rnd:NextNumber(-6, 6))
				end
			end
		end
		local rndU = function() return rnd:NextNumber(-.9, .9) end
		function w.update(t, dt)
			if t < d.r0 then return end
			if w.state == "idle" then w.state = "wall" end
			if w.state == "wall" then
				w.state_(t)
				local visible = S.h > .08
				local fadeIn = clamp(S.rise * 3, 0, 1)
				for _, c in w.cells do
					if not visible then c.p.Transparency = 1
					else
						local Hc = w.colH(c.u, t)
						local pos = w.point(c.u, c.hf, 0, t)
						c.p.Size = Vector3.new(S.w / NC * 1.06, Hc / NR * 1.06 + .02, thick * (1 - .35 * c.hf) * (1 + .15 * sin(t * 6 + c.c)))
						c.p.CFrame = CFrame.lookAt(pos, pos + dirv) * CFrame.Angles(-c.hf * .5, 0, 0)
						c.p.Transparency = 1 - (1 - c.base) * fadeIn
					end
				end
				if S.h > 1 then
					local a = w.acc
					a.base += dt; a.crest += dt; a.rip += dt; a.foam += dt
					local moving = t >= d.wl
					if a.base > (moving and .03 or .06) then a.base = 0; baseGey(w.point(rndU(), 0, 0, t), (moving and .7 or .45) * (.6 + .4 * d.H / Hmax)) end
					if a.crest > .03 then a.crest = 0; crestFx(w.point(rndU(), 1, 0, t) + dirv * .4 * ts, .55); if rnd:NextNumber() < .5 then crestB(w.point(rndU(), .8, thick * .5, t), .5) end end
					if moving and a.rip > .1 then a.rip = 0; floorRip(w.point(rndU(), 0, thick * 1.3 + S.tr * 2 * ts, t), .6) end
					if moving and a.foam > .16 then a.foam = 0; foamAt(w.point(rndU() * .6, 0, -thick * .5, t), .8) end
				end
				if S.h > .3 then
					local fl = Vector3.new(S.base.X, fc.Y + .06, S.base.Z)
					w.shadow.Size = Vector3.new(S.w * 1.05, .05, thick * 2.4); w.shadow.CFrame = CFrame.lookAt(fl, fl + dirv); w.shadow.Transparency = 1 - .45 * fadeIn
				else w.shadow.Transparency = 1 end
				w.hLight.CFrame = CFrame.new(S.base + up * d.H * .55 + dirv * thick)
				w.light.Brightness = .9 * S.rise * (1 + .2 * sin(t * 14)); w.light.Range = 20 * ts * (.5 + .5 * S.rise)
			elseif w.state == "fly" then
				w.shadow.Transparency = 1; w.light.Brightness = w.light.Brightness * math.exp(-dt * 9)
				local alive = false
				for _, c in w.cells do if c.mode == "fly" then flyStep(c, t, dt); alive = true end end
				if not alive then w.state = "done" end
			end
		end
		return w
	end
	for i, d in defs do waves[i] = makeWave(d, i) end

	-- ===== bubbles: ride inside the walls, rise off the floor all over the arena, burst at the crash =====
	local bubF = Instance.new("Folder"); bubF.Name = "Bubbles"; bubF.Parent = K.folder
	local function ball(mat, col, tr, refl)
		local b = Instance.new("Part"); b.Shape = Enum.PartType.Ball; b.Anchored = true; b.CanCollide = false; b.CanQuery = false; b.CanTouch = false; b.CastShadow = false
		b.Material = mat; b.Color = col; b.Transparency = tr; b.Reflectance = refl or 0; b.Size = Vector3.one * .1; b.Parent = bubF
		return b
	end
	local bubs = {}
	for i = 1, (low and 14 or 30) do
		bubs[i] = {p = ball(Enum.Material.Glass, Color3.fromHex("a8e4ff"), 1, .12), hl = ball(Enum.Material.Neon, Color3.new(1, 1, 1), 1), mode = "off", t0 = 0, life = 0, sz = .3, w = nil, lx = 0, hf0 = .3, dz = 0, ph = 0, pos = Vector3.zero, vel = Vector3.zero}
	end
	local curT, popBudget, riseAcc, fountAcc = 0, 0, 0, 0
	local function spawnRide(b, t, w)
		b.mode = "ride"; b.w = w; b.t0 = t; b.life = rnd:NextNumber(.7, 1.4); b.sz = ts * rnd:NextNumber(.26, .6)
		b.lx = rnd:NextNumber(-.9, .9); b.hf0 = rnd:NextNumber(.08, .7); b.dz = rnd:NextNumber(-.6, .6) * thickBase; b.ph = rnd:NextNumber() * 6.28
	end
	local function spawnRise(b, t, pos, big)
		b.mode = "free"; b.t0 = t; b.life = rnd:NextNumber(1.2, 2.4); b.sz = ts * rnd:NextNumber(.26, .62) * (big and 1.6 or 1); b.pos = pos; b.ph = rnd:NextNumber() * 6.28
		b.vel = Vector3.new(rnd:NextNumber(-.6, .6), rnd:NextNumber(2.5, 5), rnd:NextNumber(-.6, .6))
	end
	local function popB(b)
		b.mode = "off"; b.p.Transparency = 1; b.hl.Transparency = 1
		if popBudget > 0 then popBudget -= 1; popFx(b.pos, .25) end
	end
	local function bubBlast(center, n, speed)
		for _, b in bubs do
			if n <= 0 then break end
			if b.mode == "off" or b.mode == "ride" then
				if b.mode == "off" then spawnRise(b, curT, center) end
				b.mode = "free"; b.t0 = curT; b.life = rnd:NextNumber(1.0, 2.2)
				b.vel = Vector3.new(rnd:NextNumber(-1, 1), rnd:NextNumber(.1, 1), rnd:NextNumber(-1, 1)).Unit * rnd:NextNumber(.5, 1) * (speed or 12)
				n -= 1
			end
		end
	end
	local END = X + 2.3
	local function bubUpdate(t, dt)
		curT = t; popBudget = 1; shCool -= dt
		local cam = workspace.CurrentCamera
		local cr = cam and cam.CFrame.RightVector or Vector3.xAxis
		local cu = cam and cam.CFrame.UpVector or up
		for _, w in waves do
			if w.state == "wall" and w.S.rise > .3 then
				local active = 0
				for _, b in bubs do if b.mode == "ride" and b.w == w then active += 1 end end
				if active < math.floor(8 * clamp(w.S.rise, 0, 1) * (w.d.H / Hmax) ^ .5 + .5) then
					for _, b in bubs do if b.mode == "off" then spawnRide(b, t, w); break end end
				end
			end
		end
		if t >= .1 and t < END then
			riseAcc += dt
			local gap = .16 - .08 * clamp(t / X, 0, 1)
			if riseAcc > gap then
				riseAcc = 0
				for _, b in bubs do
					if b.mode == "off" then
						spawnRise(b, t, arenaPoint() + up * .3, rnd:NextNumber() < .2); break
					end
				end
			end
		end
		for _, b in bubs do
			if b.mode ~= "off" then
				local a = t - b.t0
				if b.mode == "ride" then
					if b.w.state ~= "wall" then b.mode = "free"; b.pos = b.w.point(b.lx, clamp(b.hf0 + .22 * a, 0, .96), b.dz, t); b.vel = Vector3.new(rnd:NextNumber(-3, 3), rnd:NextNumber(2, 6), rnd:NextNumber(-3, 3)); b.t0 = t; b.life = rnd:NextNumber(.9, 1.8)
					else b.pos = b.w.point(b.lx, clamp(b.hf0 + .22 * a, 0, .96), b.dz + sin(t * 3 + b.ph) * .3 * ts, t) end
				else
					b.vel = Vector3.new(b.vel.X * (1 - dt * .6), b.vel.Y + .5 * dt, b.vel.Z * (1 - dt * .6))
					b.pos += b.vel * dt + Vector3.new(sin(t * 3 + b.ph), 0, cos(t * 2.6 + b.ph)) * .8 * dt
				end
				if a >= b.life then popB(b)
				else
					local sz = b.sz * sm(a / .2) * (1 + .3 * sm((a - b.life + .12) / .12)) -- swells a touch right before it pops
					b.p.Size = Vector3.one * sz; b.p.CFrame = CFrame.new(b.pos); b.p.Transparency = .38
					b.hl.Size = Vector3.one * sz * .3; b.hl.CFrame = CFrame.new(b.pos + (-cr * .22 + cu * .26) * sz); b.hl.Transparency = .1
				end
			end
		end
		fountAcc += dt
		local fg = .26 - .16 * clamp(t / X, 0, 1)
		if t >= .1 and t < END and fountAcc > fg then
			fountAcc = 0
			fountain(arenaPoint(), .8)
			if rnd:NextNumber() < .6 then fountain2(arenaPoint(), .7) end
		end
	end

	-- ===== the charge, each wall's rise and throw, the crashes =====
	local ripA = {mkRip(.35 * s), mkRip(.6 * s), mkRip(.85 * s)}
	for i, t in {.08, .3, .55} do K:at(t, function() ripA[i](src + fdir * h * .3, 1) end) end
	local ripW = cycle(function() return mkRip(.8 * ts) end, 3)
	local splHead, burstB, flareC = cycle(function() return mkSplash(.3 * ts) end, 2), cycle(function() return mkBurst(.28 * ts, true) end, 2), colorFx("00e5ff", .3 * ts)
	local hitGey, hitSpl, hitOrb, hitRip = cycle(function() return mkGeyser(.6 * ts) end, 3), cycle(function() return mkSplash(.4 * ts) end, 3), cycle(function() return mkOrbX(.55 * ts) end, 3), cycle(function() return mkRip(1.1 * ts) end, 3)
	local hitBurst = cycle(function() return mkBurst(.3 * ts, true) end, 3)
	for i, w in waves do
		local d = w.d
		for k, dt0 in {.02, .2, .4} do K:at(d.r0 + dt0, function() ripW(d.start, .6 + .15 * k); foamAt(d.start, 1 + .15 * k); if i > 1 then baseGey(d.start, .9) end end) end
		K:at(d.wl, function() -- the throw
			splHead(d.start, 1); burstB(d.start + up * d.H * .45, 1); flareC(d.start + up * d.H * .5, 1); bigBub(d.start + up * d.H * .3, 1); foamAt(d.start, 1.6); lightF.Brightness = 2
			bubBlast(d.start + up * d.H * .3, 4, 8)
		end)
		if i > 1 then
			K:at(d.x, function() -- the second wall hits the foe right after the crash
				hitGey(fc, 1); hitSpl(fc + up * th * .3, 1); hitOrb(chestF, 1); hitRip(fc, 1); hitBurst(chest, 1); bigBub(chestF, 1); lightF.Brightness = 6
				w.breakWall(d.x); bubBlast(chestF, 5, 10)
			end)
		end
	end
	local mouthAcc = 0

	-- ===== the crash: the big wall + the ring explosion (v3, loved) =====
	local geyF, burstF, orbF = mkGeyser(.85 * ts), mkBurst(.5 * ts), mkOrbX(.95 * ts)
	local ripFin = {mkRip(1.5 * ts), mkRip(1.9 * ts), mkRip(2.3 * ts)}
	local splF, ripCF = mkSplash(.5 * ts), mkRip(.8 * s)
	K:at(X, function()
		geyF(fc, 1); burstF(chest + up * th * .2); orbF(chestF, 1); splF(fc); ripFin[1](fc); ripCF(src); lightF.Brightness = 10
		waves[1].breakWall(X); bubBlast(chestF, 18, 14)
	end)
	K:at(X + .14, function() geyF(fc, .8); ripFin[2](fc) end)
	K:at(X + .3, function() geyF(fc, .6); ripFin[3](fc) end)
	K:at(X + .5, function() geyF(fc, .4); splF(fc, .6) end)
	local rg1 = clamp(th * .9 + 3.5, 6, 11)
	local rg2, rg3 = rg1 * 1.7, rg1 * 2.4
	local ringEv, randEv = {}, {}
	local function ringPops(n, r, t0, gap, gey, rip)
		local a0 = rnd:NextNumber() * 2 * pi
		for k = 0, n - 1 do
			local a = a0 + k / n * 2 * pi
			local pos = fc + (fdir * cos(a) + right * sin(a)) * r
			ringEv[#ringEv + 1] = {t0 + k * gap, pos, n, k}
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
		randEv[#randEv + 1] = {X + 1.0 + k * .09, pos}
		K:at(X + 1.0 + k * .09, function() gsR(pos, .8); rsR(pos, .6) end)
	end
	local rainAcc = 0

	-- ===== per frame =====
	K:every(function(t, dt)
		for _, w in waves do w.update(t, dt) end
		lightF.Brightness = lightF.Brightness * math.exp(-dt * 4.5)
		mouthAcc += dt
		if t >= .1 and t < WL[1] + .1 and mouthAcc > .07 then mouthAcc = 0; mouthB(mouthP, .35) end
		-- the rain after the crash: little splashes and rings all over the arena
		if t >= X + .5 and t < END then
			rainAcc += dt
			if rainAcc > .1 then rainAcc = 0; local p = arenaPoint(arenaR * 1.2); rainSpl(p, .6); if rnd:NextNumber() < .7 then rainRip(p, .7) end end
		end
		bubUpdate(t, dt)
	end)

	-- ===== SFX (voxel-move-sfx method, 2026-12-07): one take per visible beat + one bed, cued from the same times the visuals use =====
	do
		local okS, V = pcall(function() return not ctx.manual and not ctx.mute and require(RS:WaitForChild("Presentation"):WaitForChild("SFX"):WaitForChild("VoxelMoveSFX", 2)) or nil end)
		V = okS and V or nil
		if V then
			local AUDIO_LATENCY = .07
			local function sfx(t, name, pos) K:at(math.max(0, t - AUDIO_LATENCY - (V.lead(name) or 0)), function() V.play(name, pos or mouthP) end) end
			task.defer(function() pcall(V.preload, V.Ripple) end)
			sfx(.08, "RpGather", mouthP); sfx(.2, "RpRise", base0 + up * 2)
			sfx(WL[1], "RpThrow", base0); sfx(WL[1] + .02, "RpRush", mid)
			sfx(X, "RpCrash", chestF); sfx(X + .03, "RpFoeHit", chestF); sfx(X + .08, "RpRings", fc)
			sfx(WX[2], "RpSecond", fc); sfx(X + .55, "RpRain", fc); sfx(X + .9, "RpPops", fc); sfx(X + 1.3, "RpShake", chestF)
			-- v2 (2026-12-07, "missing a lot of sfx, a huge tsunami feeling"): the tsunami body + a sound for every small beat
			sfx(.12, "RqRise", base0 + up * Hmax * .6)                 -- the colossal swell builds under the rising walls
			sfx(WL[1] - .05, "RqRush", mid)                            -- the giant rush
			sfx(X - .02, "RqCrash", chestF)                            -- the huge crash (hero)
			sfx(X + .3, "RqWash", fc)                                  -- the water rolls out and settles
			sfx(.1, "RqMouth", mouthP); sfx(.5, "RqMouth", mouthP)     -- bubbles from the mouth while it gathers
			sfx(.1, "RqStomp", src); sfx(.55, "RqStomp", src); sfx(.3, "RqRipple", src + fdir * h * .5)
			sfx(WL[1], "RqGeyLine", base0); sfx(WL[2] + .05, "RqGeyLine", mid)
			sfx(.35, "RqSpray", base0 + up * Hmax * .5); sfx(WL[1] + .1, "RqSpray", mid + up * 3); sfx(X + .12, "RqSpray", chestF)
			sfx(WL[1] + .1, "RqRipple", mid); sfx(X + .05, "RqRipple", fc); sfx(X + .3, "RqRipple", fc); sfx(X + .6, "RqRipple", fc)
			sfx(X + .02, "RqBubBurst", chestF); sfx(WX[2] + .02, "RqBubBurst", fc)
			sfx(X + .2, "RqChunks", fc); sfx(WX[2] + .15, "RqChunks", fc); sfx(X + .65, "RqChunks", fc + fdir * 2)
			sfx(X + .38, "RqCheer", mouthP); sfx(X + .6, "RqWobble", chestF)
			-- bubble fountains all over the arena, bubble pops, ring geysers popping one by one
			local fr = Random.new(7)
			local ft = {.28, .5, .72, .9, 1.1, 1.3, 1.5, 1.75, 2.0, 2.3, 2.65, 3.0}
			for i, t in ft do sfx(t, i % 2 == 0 and "RqFountA" or "RqFountB", arenaPoint()) end
			local pn = {"RqPopA", "RqPopB", "RqPopC"}
			for i = 0, 17 do sfx(.35 + i * .17 + fr:NextNumber() * .06, pn[fr:NextInteger(1, 3)], arenaPoint()) end
			local gn = {"RqGeyA", "RqGeyB", "RqGeyC"}
			for _, e in ringEv do
				local step = e[3] <= 7 and 1 or e[3] <= 11 and 2 or 3
				if e[4] % step == 0 then sfx(e[1], gn[fr:NextInteger(1, 3)], e[2]) end
			end
			for i, e in randEv do if i % 2 == 1 then sfx(e[1], gn[fr:NextInteger(1, 3)], e[2]) end end
		end
	end

	for _, e in K.all do e.Brightness = math.min(e.Brightness, 30) end
	return K:run()
end

return M
