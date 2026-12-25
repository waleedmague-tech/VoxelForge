--!nonstrict
-- ElementFinish (2026-12-01): what the shared Rush's energy does to the foe when it lands, one per element
-- (user: "fox Rush sets them on fire - make that different for every element: grass vines, water something cool...").
-- Called by RushPlain at `arrive` (orb lands) and runs until `stop`. Every layer is a measured vault record:
--   ember   FlameSword#2 fire wraps the foe (same as Fox's variant)
--   leaf    Model#9 Vine beams grow up and coil around the foe + Model#7 sprouts and leaf specks, then wilt
--   tide    a whirlpool: 3 water rings spiral up the foe (CircularTrail), Model#7 splash ripples, rising droplets, mist
--   electric Ki Ball / IntCharge lightning storm crackling over the foe + shock flashes
--   stone   Dash debris and rock chips bursting up from the foe's feet + dust ring
--   ice     frost streaks rushing inward, a frozen glow and ice sparkles
--   air     Dash wind rings ripple around the foe + fast whirl trails
--   psychic Projectile/Blast half-rings pulse in and out
--   ghost   violet spirit flames (FlameSword) + dark wisps
--   plain   soft neutral glow + sparks
-- Layers here set their own colours and are marked ElementKeep so RushPlain's tint pass leaves them alone.
local F = {}
local function hex(h) return Color3.fromHex(h) end

function F.play(el, c)
	local K, V, E, s, h, th, up = c.K, c.V, c.E, c.s, c.h, c.th, c.up
	local A, Z = c.arrive, c.stop
	local function keep(e) if e then e:SetAttribute("ElementKeep", true) end; return e end
	local function v(name, holder, sc, col, extra) local o = extra or {}; o.Color = col; return keep(V(name, holder, sc, o)) end
	local function e(name, holder, sc, col, extra) local o = extra or {}; o.Color = col; return keep(E(name, holder, sc, o)) end
	local floor = K:holder("FinishFloor", CFrame.new(c.ground + up * .15), Vector3.new(th, .1, th))
	local foeH, foeFire = c.foeH, c.foeFire
	local orbits = {}
	-- spiral trail rings around the foe (whirlpool / whirlwind)
	local function whirl(n, col, col2, speed, rise, w)
		for k = 1, n do
			local ph = K:holder("Whirl", CFrame.new(c.impact()), Vector3.new(.1, .1, .1))
			local tr = keep(c.mkTrail(ph, 0, w, .4, k % 2 == 0 and col2 or col, 1.4))
			c.trailWindow(tr, A + k * .03, Z)
			table.insert(orbits, {h = ph, off = k / n * math.pi * 2, speed = speed, rise = rise, t0 = A + k * .03})
		end
	end

	if el == "ember" then
		K:window(v("fl/art", foeFire, 4.2, "ff7a2a"), A, Z, 150); K:window(v("fl/gaga", foeFire, 4, "ff6a1f"), A, Z, 70)
		K:window(v("fl/pinksmoke", foeFire, 3.8, "ff9a3c"), A, Z - .05, 16)
	elseif el == "ghost" then
		K:window(v("fl/art", foeFire, 4.2, "9b6bff"), A, Z, 130); K:window(v("fl/gaga", foeFire, 4, "7a4dff"), A, Z, 60)
		K:window(v("kb/Smoke1#2", foeH, .11, "5a2a9e", {LightEmission = 0}), A, Z, 18)
		K:window(v("pj/Specs#3", foeFire, .07, "c9a8ff"), A, Z, 30)
	elseif el == "leaf" then
		-- vines: 6 vault Vine beams + Aura glows rise from the ground and coil around the foe, then wilt
		local GD = require(script.Parent:WaitForChild("Garden"))
		local VR, AR = GD.beams[1], GD.beams[2]
		local vines = {}
		local G = th * .55
		for k = 1, 6 do
			local a = k / 6 * math.pi * 2
			local sg = k % 2 == 0 and 1 or -1
			local p0 = K:holder("VineRoot", CFrame.new(c.ground + Vector3.new(math.cos(a) * G, .1, math.sin(a) * G)))
			local a2 = a + sg * 2.3
			local top = c.ground + up * th * (.85 + .1 * (k % 3)) + Vector3.new(math.cos(a2) * th * .22, 0, math.sin(a2) * th * .22)
			local p1 = K:holder("VineTip", CFrame.new(top))
			local at0, at1 = Instance.new("Attachment"), Instance.new("Attachment"); at0.Parent = p0; at1.Parent = p1
			local function beam(rec, wmul, col, br)
				local b = Instance.new("Beam")
				b.Attachment0, b.Attachment1 = at0, at1
				b.Texture = "rbxassetid://" .. rec.tex; b.TextureMode = Enum.TextureMode.Wrap; b.TextureLength = rec.p.TL; b.TextureSpeed = rec.p.TSp
				b.Width0 = rec.p.W0 * s * wmul; b.Width1 = rec.p.W1 * s * wmul; b.LightEmission = rec.p.LE; b.Brightness = br; b.Color = ColorSequence.new(col)
				b.FaceCamera = true; b.Segments = rec.p.Seg; b.ZOffset = rec.p.Z or 0
				b.CurveSize0 = rec.p.CurveSize0 * s * sg * 1.2; b.CurveSize1 = rec.p.CurveSize1 * s * sg * 1.2
				b.Transparency = NumberSequence.new(1); b.Parent = p0
				return b
			end
			table.insert(vines, {v = beam(VR, 1.4, hex("3fbf62"), 4.5), a = beam(AR, .5, hex("9ff0c0"), 2), d = A + k * .035})
		end
		local function wipe(g0, base, endT)
			g0 = math.clamp(g0, 0, 1)
			if g0 <= .01 then return NumberSequence.new(1) end
			local en = math.min(g0 + .04, 1)
			local kp = {NumberSequenceKeypoint.new(0, endT), NumberSequenceKeypoint.new(math.max(.001, g0 * .5), base)}
			if g0 < .99 then table.insert(kp, NumberSequenceKeypoint.new(g0, base)); table.insert(kp, NumberSequenceKeypoint.new(en, 1)); if en < 1 then table.insert(kp, NumberSequenceKeypoint.new(1, 1)) end
			else table.insert(kp, NumberSequenceKeypoint.new(1, base)) end
			return NumberSequence.new(kp)
		end
		K:every(function(t)
			for _, vn in vines do
				local grow = math.clamp((t - vn.d) / .3, 0, 1)
				local wilt = math.clamp((t - Z + .1) / .35, 0, 1)
				local g0 = (1 - (1 - grow) ^ 2) * (1 - wilt)
				vn.v.Transparency = wipe(g0, 0, .35); vn.a.Transparency = wipe(g0, .7, .95)
			end
		end)
		-- sprouts + leaf specks + green ground ripple
		local plant
		for _, r in GD.sprout do if r.n == "plants" then plant = r end end
		for k = 1, 6 do
			local a = k / 6 * math.pi * 2 + .5
			local ph = K:holder("Sprout", CFrame.new(c.ground + Vector3.new(math.cos(a) * G * 1.15, .05, math.sin(a) * G * 1.15)))
			local sp = keep(K:emitter(plant, ph, .45 * s, {Color = k % 2 == 0 and "8fe3a0" or "4fbf6a", LightEmission = 0, Brightness = 2, Lifetime = {1, 1.2}}))
			K:burst(sp, 1, A + .05 + k * .03)
		end
		for _, r in GD.sprout do
			if r.n == "groundwiggle" then K:burst(keep(K:emitter(r, floor, .4 * s, {Color = "5fd07a"})), 2, A) end
		end
		K:window(v("pj/Specs#2", foeFire, .06, "9ff0a8"), A, Z, 26)
	elseif el == "tide" then
		-- whirlpool: water rings spiral up the foe, splash ripples at its feet, droplets rise, mist
		local GD = require(script.Parent:WaitForChild("Garden"))
		for _, r in GD.sprout do
			if r.n == "groundsplash" then local x = keep(K:emitter(r, floor, .45 * s, {Brightness = 1})); K:burst(x, 1, A); K:burst(x, 1, A + .35) end
			if r.n == "groundwiggle" then K:window(keep(K:emitter(r, floor, .4 * s)), A, Z, 6) end
			if r.n == "mistglow" then K:window(keep(K:emitter(r, foeFire, .35 * s)), A, Z, 14) end
			if r.n == "squarespecs" then K:window(keep(K:emitter(r, floor, .25 * s)), A, Z, 30) end
		end
		whirl(3, "3fa8ff", "bfe6ff", 9, th * 1.1, h * .16)
		K:burst(v("sh/1#2", foeH, .24, "6cc4ff"), 3, A)
	elseif el == "electric" then
		local set = {v("kb/ToonLightning", foeH, .8, "ffe14a"), v("kb/movinglightning", foeH, .8, "fff07a"), v("kb/lightning", foeH, .85, "ffd21f"), v("ic/lightning", foeH, .9, "fff3a6")}
		for tt = A, Z - .1, .09 do for j, x in set do K:burst(x, j == 4 and 3 or 1, tt + j * .01) end end
		local fl = v("sh/4#2", foeH, .22, "fff09a")
		for tt = A, Z - .2, .27 do K:burst(fl, 1, tt) end
		K:window(v("pj/Specs#2", foeFire, .06, "fff6b0"), A, Z, 30)
	elseif el == "stone" then
		local deb1, deb2 = e("Effect/Debris1", floor, .2 * s, "a97b4f", {LightEmission = 0}), e("Effect/Debris2", floor, .2 * s, "7e5a3a", {LightEmission = 0})
		local sticks = e("Effect/Sticks", floor, .2 * s, "d6b48a", {LightEmission = 0})
		for tt = A, Z - .2, .22 do K:burst(deb1, 8, tt); K:burst(deb2, 8, tt + .05); K:burst(sticks, 10, tt) end
		local dust = e("Ground/Dust3", floor, .2 * s, "c9a982", {LightEmission = 0})
		K:burst(dust, 18, A); K:burst(dust, 10, A + .4)
		K:burst(v("sh/5#2", floor, .24, "d9b27a"), 3, A)
	elseif el == "ice" then
		K:window(v("ic/Charge#2", foeH, .9, "bff2ff"), A, Z - .1, 60)
		K:window(v("kb/Smoke1#2", foeH, .1, "9fe6ff"), A, Z, 20)
		K:window(v("pj/Specs#2", foeFire, .07, "e6fbff"), A, Z, 34)
		K:burst(v("sh/4#2", foeH, .26, "c9f4ff"), 1, A); K:burst(v("sh/1#2", foeH, .2, "9fe6ff"), 2, A + .25)
	elseif el == "air" then
		local wh = K:holder("WindRing", CFrame.new(c.impact()) * CFrame.Angles(0, 0, math.rad(90)))
		local r1, r2 = e("Wind/Circle1", wh, .14 * s, "d8fff0"), e("Wind3/Circle1", wh, .14 * s, "a8f0d8")
		for tt = A, Z - .15, .2 do K:burst(r1, 1, tt); K:burst(r2, 1, tt + .1) end
		whirl(4, "c8fff0", "ffffff", 14, th * .9, h * .12)
		K:window(v("pj/Specs#2", foeFire, .06, "eafff7"), A, Z, 24)
	elseif el == "psychic" then
		local r1, r2 = v("pj/HalfRing1", foeH, .12, "ff8fe0"), v("bl/HalfRing1#3", foeH, .14, "d98cff")
		for tt = A, Z - .15, .22 do K:burst(r1, 3, tt); K:burst(r2, 2, tt + .11) end
		K:window(v("pj/Specs#2", foeFire, .06, "ffc8f0"), A, Z, 30)
	else -- plain
		K:window(v("kb/Smoke1#2", foeFire, .1, "fff3d8", {Lifetime = {.2, .3}}), A, Z, 24)
		K:window(v("pj/Specs#2", foeFire, .07, "fff6e0"), A, Z, 40)
		K:window(v("ic/Sparkflipx2#2", foeFire, .9, "fff1cf"), A, Z - .05, 26)
	end

	if #orbits > 0 then
		K:every(function(t)
			local ip = c.impact()
			local base = c.ground
			for _, o in orbits do
				local u = math.max(0, t - o.t0)
				local ang = o.off + u * o.speed
				local hgt = math.min(o.rise, u * o.rise * 1.4) + .1 -- rise once, no wrap-around (a wrap would streak the trail)
				local r = th * (.62 - .25 * (hgt / o.rise))
				o.h.CFrame = CFrame.new(Vector3.new(ip.X, base.Y, ip.Z) + Vector3.new(math.cos(ang) * r, hgt, math.sin(ang) * r))
			end
		end)
	end
end
-- LANDING (2026-12-01, user: "make a vfx landing for rush for all elements"): when the attacker lands from the backflip
-- (T.land) its element bursts out under its feet. Flat layers sit on a floor holder (Top = world up), so rings lie on the ground.
--   ember: flame burst + ember ring | leaf: sprouts pop up + leaf ring | tide: water splash + droplets | electric: static burst
--   stone: rock chips + dust ring | ice: frost ring + sparkles | air: wind ring + dust puff | psychic: pink ring pulse
--   ghost: violet wisp flames | plain: sparkle ring
function F.landing(el, c)
	local K, V, E, s, up, t = c.K, c.V, c.E, c.s, c.up, c.t
	local function keep(e) if e then e:SetAttribute("ElementKeep", true) end; return e end
	local function v(name, holder, sc, col, extra) local o = extra or {}; o.Color = col; return keep(V(name, holder, sc, o)) end
	local function e(name, holder, sc, col, extra) local o = extra or {}; o.Color = col; return keep(E(name, holder, sc, o)) end
	local floor = K:holder("LandFloor", CFrame.new(c.ground + up * .12), Vector3.new(c.h * .5, .1, c.h * .5))
	local mid = K:holder("LandMid", CFrame.new(c.ground + up * c.h * .3), Vector3.new(c.h * .4, c.h * .3, c.h * .4))
	local function ring(col, sc) K:burst(v("sh/1#2", floor, sc or .26, col), 2, t); K:burst(v("sh/5#2", floor, (sc or .26) * .8, col), 3, t + .02) end
	if el == "ember" then
		K:burst(v("fl/art", mid, 3.6, "ff7a2a", {Lifetime = {.35, .5}}), 18, t); K:burst(v("fl/gaga", mid, 3.4, "ff6a1f", {Lifetime = {.35, .5}}), 10, t)
		K:burst(v("pj/Specs#3", mid, .05, "ffb347"), 16, t); ring("ff9a3c")
	elseif el == "ghost" then
		K:burst(v("fl/art", mid, 3.6, "9b6bff", {Lifetime = {.35, .5}}), 16, t); K:burst(v("kb/Smoke1#2", mid, .07, "5a2a9e", {LightEmission = 0}), 3, t)
		K:burst(v("pj/Specs#3", mid, .05, "c9a8ff"), 14, t); ring("9b6bff")
	elseif el == "leaf" then
		local GD = require(script.Parent:WaitForChild("Garden"))
		local plant, wig
		for _, r in GD.sprout do if r.n == "plants" then plant = r elseif r.n == "groundwiggle" then wig = r end end
		for k = 1, 5 do
			local a = k / 5 * math.pi * 2
			local ph = K:holder("LandSprout", CFrame.new(c.ground + Vector3.new(math.cos(a) * c.h * .45, .05, math.sin(a) * c.h * .45)))
			K:burst(keep(K:emitter(plant, ph, .45 * s, {Color = k % 2 == 0 and "8fe3a0" or "4fbf6a", LightEmission = 0, Brightness = 2, Lifetime = {.8, 1}})), 1, t + k * .02)
		end
		K:burst(keep(K:emitter(wig, floor, .5 * s, {Color = "5fd07a"})), 1, t)
		K:burst(v("pj/Specs#2", mid, .05, "9ff0a8"), 14, t); ring("6fd884")
	elseif el == "tide" then
		local GD = require(script.Parent:WaitForChild("Garden"))
		for _, r in GD.sprout do
			if r.n == "groundsplash" then K:burst(keep(K:emitter(r, floor, .55 * s, {Brightness = 1})), 1, t) end
			if r.n == "squarespecs" then K:burst(keep(K:emitter(r, floor, .3 * s)), 30, t) end
			if r.n == "mistglow" then K:burst(keep(K:emitter(r, mid, .4 * s)), 6, t) end
		end
		ring("6cc4ff")
	elseif el == "electric" then
		for j, n in {"kb/ToonLightning", "kb/movinglightning", "kb/lightning", "ic/lightning"} do K:burst(v(n, mid, .75, j % 2 == 0 and "fff07a" or "ffd21f"), 3, t + j * .015) end
		K:burst(v("sh/4#2", floor, .24, "fff09a"), 1, t); ring("ffe14a")
	elseif el == "stone" then
		K:burst(e("Effect/Debris1", floor, .2 * s, "a97b4f", {LightEmission = 0}), 10, t); K:burst(e("Effect/Debris2", floor, .2 * s, "7e5a3a", {LightEmission = 0}), 10, t)
		K:burst(e("Ground/Dust3", floor, .2 * s, "c9a982", {LightEmission = 0}), 14, t); ring("d9b27a")
	elseif el == "ice" then
		K:burst(v("ic/Charge#2", mid, .5, "bff2ff"), 40, t); K:burst(v("pj/Specs#2", mid, .05, "e6fbff"), 18, t)
		K:burst(v("sh/4#2", floor, .24, "c9f4ff"), 1, t); ring("9fe6ff")
	elseif el == "air" then
		local wh = K:holder("LandWind", CFrame.new(c.ground + up * .3) * CFrame.Angles(0, 0, math.rad(90)))
		K:burst(e("Wind/Circle1", wh, .15 * s, "d8fff0"), 1, t); K:burst(e("Wind3/Circle1", wh, .15 * s, "a8f0d8"), 1, t + .06)
		K:burst(e("Ground/Dust3", floor, .12 * s, "e8f3ee", {LightEmission = 0}), 10, t); ring("c8fff0")
	elseif el == "psychic" then
		K:burst(v("pj/HalfRing1", floor, .08, "ff8fe0"), 3, t); K:burst(v("bl/HalfRing1#3", floor, .09, "d98cff"), 2, t + .05)
		K:burst(v("pj/Specs#2", mid, .05, "ffc8f0"), 14, t); ring("ff8fe0")
	else
		K:burst(v("pj/Specs#2", mid, .05, "fff6e0"), 16, t); K:burst(v("ic/Sparkflipx2#2", mid, .6, "fff1cf"), 10, t); ring("fff1cf")
	end
end
-- BRACE extras (2026-12-01, shared Brace is elemental): small element touches around the hex dome, on Brace's own beats.
local expanded = {}
local function records(Kit, mod)
	local list = require(mod)
	if not expanded[list] then expanded[list] = true; Kit.expand(list) end
	local byName = {}
	for _, r in list do byName[r.n] = r end
	return byName
end
function F.brace(el, c)
	local K, Kit, s, up, T = c.K, c.Kit, c.s, c.up, c.T
	local host = script.Parent
	local TR = records(Kit, host:WaitForChild("TailV4"))
	local PR = records(Kit, host:WaitForChild("Pro"))
	local GD = require(host:WaitForChild("Garden"))
	local function em(r, holder, sc, col, extra)
		if not r then return end
		local o = extra or {}; o.Color = col
		local e = K:emitter(r, holder, sc * s, o); e:SetAttribute("ElementKeep", true); return e
	end
	local floor = K:holder("BraceFloor", CFrame.new(c.ground + up * .12), Vector3.new(c.R0 * 2.2, .1, c.R0 * 2.2))
	local dome = K:holder("BraceDome", CFrame.new(c.center), Vector3.one * c.R0 * 2)
	local P, RP, V = T.pop, T.ripple, T.vanish
	if el == "leaf" then
		local plant; for _, r in GD.sprout do if r.n == "plants" then plant = r end end
		for k = 1, 7 do
			local a = k / 7 * math.pi * 2
			local ph = K:holder("BraceSprout", CFrame.new(c.ground + Vector3.new(math.cos(a) * c.R0 * 1.15, .05, math.sin(a) * c.R0 * 1.15)))
			local e = K:emitter(plant, ph, .4 * s, {Color = k % 2 == 0 and "8fe3a0" or "4fbf6a", LightEmission = 0, Brightness = 2, Lifetime = {1, 1.3}})
			e:SetAttribute("ElementKeep", true); K:burst(e, 1, P + k * .02)
		end
		K:window(em(TR["pj/Specs#2"], dome, .06, "9ff0a8", {Acceleration = {0, -3, 0}}), P, V, 18)
	elseif el == "tide" then
		for _, r in GD.sprout do
			if r.n == "groundsplash" then K:burst(em(r, floor, .45, nil, {Brightness = 1}), 1, P) end
			if r.n == "squarespecs" then K:window(em(r, floor, .22), P, V, 22) end
		end
	elseif el == "stone" then
		K:burst(em(PR["Effect/Debris1"], floor, .18, "a97b4f", {LightEmission = 0}), 12, P)
		K:burst(em(PR["Effect/Debris2"], floor, .18, "7e5a3a", {LightEmission = 0}), 12, P + .04)
		K:burst(em(PR["Ground/Dust3"], floor, .18, "c9a982", {LightEmission = 0}), 16, P)
	elseif el == "ice" then
		K:window(em(TR["ic/Charge#2"], dome, .8, "bff2ff"), T.gather, P, 50)
		K:window(em(TR["pj/Specs#2"], dome, .06, "e6fbff"), P, V, 22)
	elseif el == "air" then
		local wh = K:holder("BraceWind", CFrame.new(c.ground + up * .4) * CFrame.Angles(0, 0, math.rad(90)))
		local w1, w2 = em(PR["Wind/Circle1"], wh, .14, "d8fff0"), em(PR["Wind3/Circle1"], wh, .14, "a8f0d8")
		K:burst(w1, 1, P); K:burst(w2, 1, RP)
	elseif el == "electric" then
		local set = {em(TR["kb/ToonLightning"], dome, .6, "ffe14a"), em(TR["kb/lightning"], dome, .65, "ffd21f"), em(TR["ic/lightning"], dome, .7, "fff3a6")}
		for _, tt in {P, RP, RP + .3, V - .2} do for _, x in set do K:burst(x, 2, tt) end end
	elseif el == "psychic" then
		local r1 = em(TR["pj/HalfRing1"], dome, .1, "ff8fe0")
		for _, tt in {P, RP, RP + .35} do K:burst(r1, 3, tt) end
	elseif el == "ghost" then
		K:window(em(TR["fl/art"], dome, 3.4, "9b6bff", {Lifetime = {.4, .6}}), P, V, 40)
		K:window(em(TR["kb/Smoke1#2"], dome, .08, "5a2a9e", {LightEmission = 0}), P, V, 6)
	elseif el == "ember" then
		K:burst(em(TR["pj/Specs#3"], dome, .05, "ffb347"), 16, P)
	end
end
return F
