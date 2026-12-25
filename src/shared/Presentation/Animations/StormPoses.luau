-- Verdant Storm poses: ANTLER STAMPEDE.
-- CASTER (10 s): crouch, three hoof stomps, a big rear-up that calls the cyclone, a head-whip slam, then he GALLOPS through the funnel wall straight at the foe
-- (accelerating, hoof beats every stride) and rams it from below with his antlers at 3.05 s: a short hit-stop, the foe is launched. He wheels round, gallops home
-- while the foe is in the sky, pirouettes back to face it on his spot (5.0 s), watches it crash, shakes it off, paws the ground three times, rears up and slams
-- the flower into the foe, then settles. Travel is in body heights scaled by the real distance to the foe (reach), so it works on any leaf body.
-- FOE (8.8 s, starts 0.9 s after the move starts): buffeted, caught by the funnel, swept up on an accelerating spiral while it tumbles, knocked about by every
-- tree, pulled into the eye, HURLED far up into the sky by the antler ram, falls and crashes, lies there, slowly gets up in two stages, stands dazed, is blasted
-- by the flower (flung up, back-flip, lands) and staggers back to its feet.
-- M.foe(s) is shared with the renderer so the trees, trails and impacts follow the foe where it really is. M.warp is the shared hit-stop clock.
local sin, cos, exp, abs, pi = math.sin, math.cos, math.exp, math.abs, math.pi
local function sm(u) u = math.clamp(u, 0, 1); return u * u * (3 - 2 * u) end
local function kick(a, age, rate, decay)
	if age < a then return 0 end
	local d = age - a
	return (1 - exp(-d * rate)) * exp(-d * decay)
end
local function track(age, keys)
	if age <= keys[1][1] then return keys[1][2] end
	for i = 2, #keys do
		local k0, k1 = keys[i - 1], keys[i]
		if age <= k1[1] then
			local u = (age - k0[1]) / (k1[1] - k0[1])
			local e = k1[3]
			if e == "in" then u = u * u * u elseif e == "out" then u = 1 - (1 - u) ^ 3 else u = sm(u) end
			return k0[2] + (k1[2] - k0[2]) * u
		end
	end
	return keys[#keys][2]
end

local M = {}
M.S0 = .9   -- the foe's clock starts this long after the move starts (the hit mark is at 1.7 s and the foe reacts from 0.8 s before it)
-- move-time landmarks, shared with the renderer
local EV = {launch = 3.05, apex = 4.25, land = 5.1, up0 = 5.7, up1 = 6.95, hit = 7.5, apex2 = 8.05, land2 = 8.65, fin = 9.7}
M.EV = EV
M.LAND = {a = .32, b = .22}   -- where the foe crashes down (foe heights, away from caster / sideways)
M.DUR = EV.fin - M.S0
M.SLAMS = {}
for i = 1, 6 do M.SLAMS[i] = 1.7 + (i - 1) * .24 end
local ZAP, ZK = 5.5, 2.3   -- sky height of the launch, height of the flower blast (in foe heights)
local CONTACT = .84        -- how much of the reach distance the stag covers (the antlers do the rest)
local GAIT1, GAIT2 = {t0 = 1.62, fa = 3.4, fb = 1.8, t1 = 3.05}, {t0 = 3.45, f = 4.2, t1 = 4.65}   -- stride rates (strides per second); the lap accelerates
local poses = {}

-- hit-stop: for 0.08 s after the ram everything (stag and foe) is held, then time catches up smoothly
local HS = .08
function M.warp(T)
	if T <= EV.launch then return T end
	local d = T - EV.launch
	local lag
	if d < HS then lag = d else lag = HS * (1 - sm((d - HS) / .42)) end
	return T - lag
end

-- the gallop gait: stride phase, and the times the front hooves land (used by the renderer for dust and divots)
local function ph1(t)
	local tau = t - GAIT1.t0
	return 2 * pi * (GAIT1.fa * tau + GAIT1.fb * tau * tau / (2 * (GAIT1.t1 - GAIT1.t0)))
end
local function ph2(t) return 2 * pi * GAIT2.f * (t - GAIT2.t0) end
local function gaitPhase(age)
	if age < 3.4 then return ph1(age) end
	return ph2(age)
end
M.FOOT = {}
do
	local function scan(phf, t0, t1)
		local k, t = 0, t0
		while t < t1 do
			t += .004
			if phf(t) >= pi * .5 + 2 * pi * k then
				M.FOOT[#M.FOOT + 1] = {t = t, leg = (k % 2 == 0) and "R" or "L"}
				k += 1
			end
		end
	end
	scan(ph1, GAIT1.t0, GAIT1.t1)
	scan(ph2, GAIT2.t0, GAIT2.t1)
end
M.GAIT = {{GAIT1.t0, GAIT1.t1}, {GAIT2.t0, GAIT2.t1}}

-- ===================== caster =====================
local K_PITCH = {{0, 0}, {.3, -.06}, {.9, -.06}, {1.15, .88, "out"}, {1.3, .92}, {1.55, -.24, "in"}, {1.75, -.2}, {2.7, -.14}, {3.05, -.22, "in"}, {3.2, .24, "out"}, {3.5, .08}, {3.7, -.08}, {4.5, -.05}, {5.0, -.02}, {5.12, -.1}, {5.7, -.03}, {6.3, -.12}, {6.5, -.15}, {7.0, .9, "out"}, {7.42, .94}, {7.52, -.28, "in"}, {7.95, -.1}, {8.6, .03}, {9.6, 0}}
local K_HEAD = {{0, 0}, {.3, -.4}, {.9, -.4}, {1.15, .6, "out"}, {1.3, .62}, {1.55, -.6, "in"}, {1.75, -.5}, {2.8, -.7}, {3.05, -.78, "in"}, {3.2, .85, "out"}, {3.45, .5}, {3.7, .2}, {4.35, .65}, {4.95, .2}, {5.12, -.35, "in"}, {5.6, -.2}, {6.3, -.45}, {6.5, -.5}, {7.0, .6, "out"}, {7.42, .62}, {7.52, -.7, "in"}, {8.0, -.2}, {8.7, .12}, {9.6, 0}}
local K_FORE = {{0, 0}, {.3, .05}, {.9, .05}, {1.15, 1.15, "out"}, {1.3, 1.15}, {1.55, .3, "in"}, {1.75, .15}, {3.05, .2}, {3.2, 1.0, "out"}, {3.5, .1}, {5.12, .12}, {6.4, .12}, {7.0, 1.15, "out"}, {7.42, 1.15}, {7.52, .05, "in"}, {9.6, 0}}
local K_HIND = {{0, 0}, {.3, -.05}, {.9, -.05}, {1.15, -.8, "out"}, {1.3, -.85}, {1.55, .2, "in"}, {1.75, 0}, {3.05, 0}, {3.2, -.5, "out"}, {3.6, 0}, {6.5, 0}, {7.0, -.8, "out"}, {7.42, -.85}, {7.52, .25, "in"}, {8.3, 0}, {9.6, 0}}
local K_SQ = {{0, 0}, {.28, -.11}, {.9, -.11}, {1.15, -.03}, {1.3, -.03}, {1.55, .03, "in"}, {1.75, -.08}, {3.0, -.04}, {3.05, 0}, {3.15, .07}, {3.5, 0}, {5.12, 0}, {6.4, -.1}, {7.0, -.03}, {7.42, -.03}, {7.52, .03, "in"}, {9.6, 0}}
local K_EAR = {{0, 0}, {.3, -.35}, {.9, -.35}, {1.15, -.55, "out"}, {1.55, .45, "in"}, {1.75, -.55}, {3.05, -.6}, {3.15, .6, "out"}, {3.6, -.3}, {4.3, .7}, {5.12, -.3, "in"}, {5.7, .2}, {6.4, -.35}, {7.0, -.55, "out"}, {7.52, .5, "in"}, {9.6, 0}}
local K_TAIL = {{0, 0}, {.3, .25}, {.9, .25}, {1.15, .7}, {1.55, -.15}, {1.75, .4}, {3.05, .95}, {3.15, 1.0}, {3.6, .5}, {5.12, .9, "in"}, {6.4, .25}, {7.0, .7}, {7.52, 1.0, "in"}, {8.6, .4}, {9.6, 0}}
local STOMPS = {.3, .55, .8, 6.3, 6.55, 6.8}
-- THE ROUTE (body heights, f = toward the foe, s = to his right; R = the distance to the foe in body heights).
-- 1.62-3.05: he leaves his spot and gallops a tightening LAP around the cyclone (out to the right, round behind it, back along the left, then in), accelerating, and
-- drives his antlers into the foe from the front at 3.05. Then he swoops round the foe's left side and gallops home in an S-curve, turning on the spot back to the foe.
-- Heading always follows the direction he is running in. The route is sampled once per reach and cached.
local PT0, PT1 = 1.62, 3.05
local SIDEK = 1.36   -- `side` is measured in body widths: heights -> widths for the stag
local DT = 1 / 60
local pathCache = {}
local function lapGeom(R)
	-- the lap as geometry: out to the right, round behind the cyclone, back along its left side, then in at the foe's front; sampled with cumulative length
	local ro, re = math.clamp(R * .43, .8, 1.15), R * (1 - CONTACT)
	local NW = 480
	local G = {f = table.create(NW + 1), s = table.create(NW + 1), L = table.create(NW + 1)}
	local len = 0
	for k = 0, NW do
		local w = k / NW
		local phi = 2 * pi * (1 - (1 - math.min(w / .8, 1)) ^ 1.8)
		local A = ro + (R - ro) * (1 - sm(w / .22))
		local b = sm((w - .55) / .45)
		local rho = A * (1 - b) + re * b
		local f, s = R - rho * cos(phi), rho * sin(phi)
		G.f[k + 1], G.s[k + 1] = f, s
		if k > 0 then len += math.sqrt((f - G.f[k]) ^ 2 + (s - G.s[k]) ^ 2) end
		G.L[k + 1] = len
	end
	G.total = len
	return G
end
local function lapPos(G, age)
	local u = math.clamp((age - PT0) / (PT1 - PT0), 0, 1)
	local e = .6 * sm(u) + .4 * u        -- accelerates through the lap, still fast at the ram
	local d = e * G.total
	local lo, hi = 1, #G.L
	while hi - lo > 1 do
		local mid = (lo + hi) // 2
		if G.L[mid] <= d then lo = mid else hi = mid end
	end
	local span = G.L[hi] - G.L[lo]
	local fr = span > 1e-6 and (d - G.L[lo]) / span or 0
	return G.f[lo] + (G.f[hi] - G.f[lo]) * fr, G.s[lo] + (G.s[hi] - G.s[lo]) * fr
end
local function postKeys(R)
	return {{3.05, R * CONTACT, 0}, {3.22, R * .9, -.15}, {3.45, R * .86, -.7}, {3.7, R * .66, -1.05}, {4.05, R * .4, -.85}, {4.4, R * .15, -.3}, {4.75, 0, 0}, {5.2, 0, 0}}
end
local function hermite(keys, age)
	local n = #keys
	for i = 1, n - 1 do
		local k0, k1 = keys[i], keys[i + 1]
		if age <= k1[1] or i == n - 1 then
			local function tan(j)
				local a, b = keys[math.max(j - 1, 1)], keys[math.min(j + 1, n)]
				local d = b[1] - a[1]
				return (b[2] - a[2]) / d, (b[3] - a[3]) / d
			end
			local h = k1[1] - k0[1]
			local u = math.clamp((age - k0[1]) / h, 0, 1)
			local u2, u3 = u * u, u * u * u
			local h00, h10, h01, h11 = 2 * u3 - 3 * u2 + 1, u3 - 2 * u2 + u, -2 * u3 + 3 * u2, u3 - u2
			local m0f, m0s = tan(i)
			local m1f, m1s = tan(i + 1)
			return h00 * k0[2] + h10 * h * m0f + h01 * k1[2] + h11 * h * m1f, h00 * k0[3] + h10 * h * m0s + h01 * k1[3] + h11 * h * m1s
		end
	end
	return keys[n][2], keys[n][3]
end
local function rawPos(G, keys, age)
	if age < PT0 then
		local d = .05 * sm((age - 1.38) / .2) * (1 - sm((age - PT0) / .12))
		return -d, 0
	elseif age <= PT1 then
		return lapPos(G, age)
	end
	return hermite(keys, age)
end
local function buildPath(R)
	local keys, G = postKeys(R), lapGeom(R)
	local N = math.floor(5.2 / DT) + 2
	local P = {f = table.create(N), s = table.create(N), h = table.create(N), lap = G.total}
	local hOut, k = 0, 1 - exp(-DT / .06)
	for i = 1, N do
		local t = (i - 1) * DT
		local f1, s1 = rawPos(G, keys, t + DT * .5)
		local f0, s0 = rawPos(G, keys, t - DT * .5)
		local df, ds = f1 - f0, s1 - s0
		if math.sqrt(df * df + ds * ds) / DT > .6 then
			local tg = math.atan2(-ds, df)
			tg += 2 * pi * math.floor((hOut - tg) / (2 * pi) + .5)
			hOut += (tg - hOut) * k
		end
		P.f[i], P.s[i] = rawPos(G, keys, t)
		P.h[i] = hOut
	end
	-- the turn on the spot back to face the foe (finishes facing it: a whole number of turns)
	local i0 = math.floor(4.45 / DT) + 1
	local h0 = P.h[i0]
	local T = 2 * pi * math.ceil((h0 - .3) / (2 * pi))
	for i = i0, N do
		local t = (i - 1) * DT
		P.h[i] = h0 + (T - h0) * sm((t - 4.45) / .5)
	end
	return P
end
local function pathAt(R, age)
	if age >= 4.95 then
		local P = pathCache[math.floor(R * 1000 + .5)]
		return 0, 0, 0
	end
	local key = math.floor(R * 1000 + .5)
	local P = pathCache[key]
	if not P then
		local c = 0
		for _ in pathCache do c += 1 end
		if c > 12 then pathCache = {} end
		P = buildPath(R); pathCache[key] = P
	end
	local x = math.max(age, 0) / DT
	local i = math.floor(x)
	local fr = x - i
	local a, b = i + 1, math.min(i + 2, #P.f)
	return P.f[a] + (P.f[b] - P.f[a]) * fr, P.s[a] + (P.s[b] - P.s[a]) * fr, P.h[a] + (P.h[b] - P.h[a]) * fr
end
M.pathAt = pathAt
local function rawStorm(p, age, reach)
	age = M.warp(age)
	local pitch = track(age, K_PITCH)
	local head = track(age, K_HEAD)
	local fore = track(age, K_FORE)
	local hind = track(age, K_HIND)
	local sq = track(age, K_SQ)
	local ear = track(age, K_EAR)
	local tail = track(age, K_TAIL)
	local rf, lf = fore, fore
	-- pawing: the right fore hoof lifts, then stamps with a body bump (at the start, and again to call the flower)
	for _, t0 in STOMPS do
		local up_ = sm((age - (t0 - .17)) / .17)
		if age >= t0 then up_ *= exp(-(age - t0) * 24) end
		rf += .85 * up_
		local k = kick(t0, age, 40, 14)
		sq += .05 * k; head -= .09 * k; pitch -= .02 * k
	end
	-- every tree is a blow the stag takes through its hooves
	for i, ts in M.SLAMS do
		local k = kick(ts, age, 45, 11)
		local w = (i == 1) and 1.8 or 1
		if ts < 1.0 then head -= .16 * k * w; sq += .02 * k * w; pitch -= .03 * k * w end
		tail += .15 * k
		if ts < 1.0 then
			local lr = sm((age - (ts - .14)) / .14)
			if age >= ts then lr *= exp(-(age - ts) * 22) end
			if i % 2 == 1 then rf += .6 * lr else lf += .6 * lr end
		end
	end
	local kl = kick(1.55, age, 40, 9)
	sq += .12 * kl; pitch += .05 * kl
	-- the ram: a hard jolt through the whole body
	local kr = kick(EV.launch, age, 50, 7)
	sq += .1 * kr; tail += .3 * kr
	-- the foe crashes down: the stag flinches with it
	local kd = kick(EV.land, age, 40, 8)
	sq += .07 * kd; head -= .12 * kd; ear -= .3 * kd; tail += .25 * kd
	-- the flower blast: huge double-hoof slam
	local kh = kick(EV.hit, age, 45, 5)
	sq += .22 * kh; head += .25 * kick(EV.hit + .1, age, 20, 5); pitch += .1 * kick(EV.hit + .1, age, 20, 5); tail += .3 * kh
	-- conducting the cyclone up before the charge
	local env = 0
	local sw = sin((age - 1.72) * 2.6)
	local trem = 0
	-- watching the foe soar, fall and crash
	local wsky = sm((age - 3.3) / .4) * (1 - sm((age - 5.05) / .15))
	local shoulder = sm((age - 3.6) / .2) * (1 - sm((age - 4.45) / .2))   -- looks back over his shoulder while galloping home
	-- calling the flower up out of the ground
	local env2 = sm((age - 6.35) / .3) * (1 - sm((age - 7.0) / .12))
	local sw2 = sin((age - 6.35) * 3.2)
	local wag = sm((age - 5.2) / .2) * (1 - sm((age - 6.3) / .2))
	-- THE GALLOP: legs reach and pull in a stride cycle, body bobs off the ground
	local G1 = sm((age - GAIT1.t0) / .15) * (1 - sm((age - GAIT1.t1) / .06))
	local G2 = sm((age - GAIT2.t0) / .15) * (1 - sm((age - GAIT2.t1) / .15))
	local G = math.max(G1, G2)
	local ph = gaitPhase(age)
	local lbv, rbv = hind, hind
	if G > .001 then
		rf += .8 * G * sin(ph); lf += .8 * G * sin(ph - .55)
		lbv += .6 * G * sin(ph + pi * .85); rbv += .6 * G * sin(ph + pi * .85 - .3)
		p.lift += .05 * G * abs(sin(ph))
		pitch += -.03 * G + .04 * G * sin(ph + .5)
		p.pin = (p.pin or 1) * (1 - .65 * G)
	end
	-- travel along the path to the foe (body heights, scaled by the real distance), and the wheel round
	local R = reach or 2.2
	local pf, ps, ph_ = pathAt(R, age)
	local pivotCorr = (Vector3.new(0, 0, .35) - CFrame.Angles(pitch, 0, 0):VectorToWorldSpace(Vector3.new(0, 0, .35)))
	p.pitch += pitch + trem * .008
	p.forward += pf - pivotCorr.Z
	p.side += ps * SIDEK
	p.twist += ph_
	p.head += head
	p.look += .3 * sw * env + .28 * sin((age - 3.3) * 1.7) * wsky + .35 * sw2 * env2 + .85 * shoulder
	p.twist += .1 * sw * env + .12 * sw2 * env2
	p.roll += .012 * trem
	p.squash += sq
	p.lf += lf; p.rf += rf
	p.lb += lbv; p.rb += rbv
	p.ear += ear
	p.tail += tail + .15 * sin(age * 6) * env + .25 * sin(age * 9) * wag
	p.flair += tail * .8
end
function poses.VerdantStorm(p, age, reach)
	if age >= 10.2 then return end
	local o = {}
	for k, v in p do if type(v) == "number" then o[k] = v end end
	rawStorm(p, age, reach)
	local f = 1 - sm((age - 9.4) / .8)
	for k, v in o do local n = p[k]; if type(n) == "number" then p[k] = v + (n - v) * f end end
end

-- ===================== foe =====================
-- Returns the foe's state at foe-time s: position offset (a away from the caster, b sideways, z up; units of the foe's height) and body rotations.
local function yawRaw(sc, caught)
	local u = math.max(sc - .35, 0)
	local th = 5.2 * u + 1.4 * u ^ 1.7 + .3 * sin(sc * 7.3) * caught
	return th, .45 * th + .7 * sin(sc * 2.3) * caught
end
local function zTornado(sc, caught)
	return 1.05 * sm((sc - .45) / .9) + .6 * sm((sc - 1.25) / .9) + (.14 * sin(sc * 4.1 + 1) + .08 * sin(sc * 9.3)) * caught
end
function M.foe(s)
	local r = {}
	s = M.warp(s + M.S0) - M.S0   -- hit-stop
	local sL, sAp, sLd = EV.launch - M.S0, EV.apex - M.S0, EV.land - M.S0
	local sU0, sU1 = EV.up0 - M.S0, EV.up1 - M.S0
	local sH, sL2 = EV.hit - M.S0, EV.land2 - M.S0
	local LA, LB = M.LAND.a, M.LAND.b
	local sc = math.min(s, sL)   -- the tornado state freezes at the launch
	local caught = sm((s - .35) / .5)
	local ramp = sm((sc - .5) / 1.0)
	local pull = 1 - sm((sc - (sL - .4)) / .4)   -- pulled into the eye, right where the antlers meet it
	local th, yaw = yawRaw(sc, caught)
	local rho = (.95 * ramp * (1 + .3 * sin(sc * 5.1 + .7)) + .06 * sin(sc * 13) * caught) * pull
	local ka, kb, kz, kspin, kroll = 0, 0, 0, 0, 0
	for i, ts in M.SLAMS do
		local k = kick(ts - M.S0, sc, 34, 3.0)
		local ph = i * 2.4 + .5
		ka += cos(ph) * .42 * k; kb += sin(ph) * .42 * k; kz += .13 * k
		kspin += ((i % 2 == 0) and -1 or 1) * k * .9
		kroll += ((i % 3 == 0) and -1 or 1) * k * .8
	end
	local kfade = 1 - sm((sc - (sL - .3)) / .3)
	local zDrop = .75 * sm((sc - (sL - .45)) / .45)   -- sinks into the eye so the antlers can scoop it up from below
	local a = rho * cos(th) + ka * kfade - .12 * sin(math.clamp(s / .5, 0, 1) * pi) * (1 - caught)
	local b = rho * sin(th) + kb * kfade
	local z = zTornado(sc, caught) + kz * kfade - zDrop
	local pitch = caught * (.95 * sin(sc * 3.3 + .6) + .45 * sin(sc * 7.1))
	local roll = caught * (1.25 * sin(sc * 4.1) + .55 * sin(sc * 8.3 + 1) + kroll)
	local Y = yaw + kspin * .8 * caught
	local zL = zTornado(sL, 1) - .75
	local lying, lying2, rec, brace = 0, 0, 0, 0
	local e1 = caught
	if s >= sL and s < sLd then
		-- LAUNCH: shot out of the top of the cyclone, tumbling and spinning, up into the sky and back down
		local fu = math.clamp((s - sL) / (sLd - sL), 0, 1)
		local eo = 1 - (1 - fu) ^ 2
		local p0, r0, Y0 = pitch, roll, Y
		local Yend = math.ceil((Y0 + 4 * pi) / (2 * pi)) * 2 * pi
		Y = Y0 + (Yend - Y0) * eo
		pitch = p0 + (2 * pi - p0) * eo + .5 * sin(pi * fu) * sin(fu * 9)
		roll = r0 * (1 - eo) + .9 * sin(fu * 11) * sin(pi * fu)
		local rr = .3 * sin(pi * fu)
		local ang = th + 5.5 * (s - sL)
		a = rr * cos(ang) + LA * sm(fu)
		b = rr * sin(ang) + LB * sm(fu)
		if s < sAp then
			local ur = (s - sL) / (sAp - sL)
			z = zL + (ZAP - zL) * (1 - (1 - ur) ^ 2)
		else
			local ud = math.clamp((s - sAp) / (sLd - sAp), 0, 1)
			z = ZAP * (1 - ud * ud)
		end
	elseif s >= sLd then
		-- CRASH, lie there, slowly get up in two stages, stand dazed
		pitch, roll, Y = 0, 0, 0
		local d = s - sLd
		local gg = sm((s - sU0) / (sU1 - sU0))
		a = LA * (1 - gg); b = LB * (1 - gg)
		z = .24 * exp(-d * 7) * abs(sin(d * 12))
		lying = sm(d / .08) * (1 - .5 * sm((s - sU0) / .5) - .5 * sm((s - sU0 - .8) / .45))
		rec = sm((s - sU0) / .3) * (1 - sm((s - sH + .05) / .05))
		e1 = 1 - sm(d / .1)
		brace = sm((s - (sH - .4)) / .3) * (1 - sm((s - sH) / .03))
	end
	-- SECOND IMPACT: the flower blasts the foe: flung up, back-flip, spin, lands and staggers
	local e2 = 0
	if s >= sH and s < sL2 then
		local u2 = (s - sH) / (sL2 - sH)
		z = ZK * (1 - (2 * u2 - 1) ^ 2)
		a = .55 * sm(u2); b = .2 * sm(u2)
		pitch = 2 * pi * sm(u2); Y = 2 * pi * sm(u2); roll = .6 * sin(u2 * 7) * sin(pi * u2)
		e2 = sm((s - sH) / .06)
		lying = 0; rec = 0
	elseif s >= sL2 then
		local d = s - sL2
		a = .55 * (1 - sm(d / .9)); b = .2 * (1 - sm(d / .9))
		z = .2 * exp(-d * 8) * abs(sin(d * 12))
		lying2 = .5 * sm(d / .08) * (1 - sm((d - .25) / .5))
		rec = sm(d / .15) * (1 - sm((d - .7) / .4))
		pitch, roll, Y = 0, 0, 0
		lying = 0
		e2 = 1 - sm(d / .1)
	end
	local env = math.max(e1, e2)
	local ly = lying + lying2
	roll += 1.35 * ly
	pitch += .15 * ly
	z -= .27 * ly
	roll += .12 * sin(s * 12) * rec
	r.a, r.b, r.z = a, b, z
	r.pitch, r.roll, r.twist = pitch, roll, Y
	r.env, r.lying, r.rec, r.caught, r.brace = env, ly, rec, caught, brace
	return r
end

function poses.stormHit(p, t, critical)
	local s = t * M.DUR
	local f = M.foe(s)
	local g = critical and 1.1 or 1
	-- rotate about the body centre, not the feet
	local R = CFrame.Angles(f.pitch, f.twist, f.roll)
	local c = Vector3.new(0, .5, 0)
	local corr = c - R:VectorToWorldSpace(c)
	-- world offset (a away from the caster, b sideways) -> the foe's local frame: it faces the caster, so local x = -b and local z = a
	p.side += -f.b * g + corr.X
	p.forward += -(f.a * g) - corr.Z
	p.lift += f.z * g + corr.Y
	p.pitch += f.pitch; p.roll += f.roll; p.twist += f.twist
	local e = f.env
	local wob = f.rec
	p.lf += .9 * e * sin(s * 9 + 1) + .4 * wob * sin(s * 11)
	p.rf += .9 * e * sin(s * 9.7 + 2.5) + .4 * wob * sin(s * 12 + 1)
	p.lb += .8 * e * sin(s * 8.6 + 4) + .3 * wob * sin(s * 10)
	p.rb += .8 * e * sin(s * 8.1) + .3 * wob * sin(s * 10.5 + 2)
	p.ear -= .5 * e + .3 * wob + .5 * f.brace
	p.tail += .6 * e * sin(s * 11) + .5 * wob * sin(s * 9)
	p.head += .3 * e * sin(s * 6) + .35 * wob * sin(s * 8) + .3 * f.lying - .25 * f.brace
	p.look += .4 * e * sin(s * 5.3) + .5 * wob * sin(s * 6.5)
	p.jaw += .25 * e
	p.gill += .4 * e
	p.squash -= .06 * f.lying + .1 * f.brace
	-- feet stay on the ground only when the foe is
	p.pin = math.clamp(1 - e * 1.0, 0, 1)
	if s < .35 then p.pin = 1; p.roll += sin(s * 40) * .05 * (1 - sm(s / .35)); p.head += .15 * sin(s * 31) end
end
poses.Path = M
return poses
