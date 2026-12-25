-- CINDER BARRAGE poses v5 (full remake). Story the body tells, every beat readable and connected:
--  0-.5   coil down, shiver (anticipation)  ->  .5-1.1 spring UP in a real jump and land on the hind legs  ->  1.1-1.65 proud, bouncy build-up
--  throws 1.7/2.05/2.4/2.75/3.1: the ball floats to the paw, the paw pulls back, the whole body pivots and whips it out (hop-step each time), alternate paws
--  3.2-3.5 deep coil  ->  3.5-3.78 explosive jump, both paws overhead  ->  3.78 slam-throw at the apex  ->  4.0 land, slide, recoil  ->  4.7 proud hop, tail wag  ->  5.5 idle
-- FOE: braces, staggers harder with every hit, is blasted back and tumbles (4.25), bounces, slides, lies dazed, shakes, gets up (5.5), then WALKS BACK to its spot (5.7-6.5): no teleport.
-- Every channel is a Catmull-Rom spline or a smooth bump; both creatures end exactly at their idle values.
local sin, cos, exp, abs, pi = math.sin, math.cos, math.exp, math.abs, math.pi
local function sm(u) u = math.clamp(u, 0, 1); return u * u * (3 - 2 * u) end
local function sm5(u) u = math.clamp(u, 0, 1); return u * u * u * (u * (u * 6 - 15) + 10) end
local function bump(age, t0, rise, decay)
	if age <= t0 then return 0 end
	local d = age - t0
	return sm5(d / rise) * exp(-math.max(d - rise, 0) * decay)
end
local function track(age, keys)
	local n = #keys
	if age <= keys[1][1] then return keys[1][2] end
	if age >= keys[n][1] then return keys[n][2] end
	local i = 2
	while age > keys[i][1] do i += 1 end
	local k1, k2 = keys[i - 1], keys[i]
	local k0, k3 = keys[math.max(i - 2, 1)], keys[math.min(i + 1, n)]
	local u = (age - k1[1]) / (k2[1] - k1[1])
	local d = k2[1] - k1[1]
	local m1 = (k2[2] - k0[2]) / math.max(k2[1] - k0[1], 1e-4) * d
	local m2 = (k3[2] - k1[2]) / math.max(k3[1] - k1[1], 1e-4) * d
	if i - 1 == 1 then m1 = 0 end
	if i == n then m2 = 0 end
	local u2, u3 = u * u, u * u * u
	return (2 * u3 - 3 * u2 + 1) * k1[2] + (u3 - 2 * u2 + u) * m1 + (-2 * u3 + 3 * u2) * k2[2] + (u3 - u2) * m2
end
local M = {}
M.S0 = .9
M.THROWS = {1.7, 2.05, 2.4, 2.75, 3.1}
M.BIG = 3.75
M.FLY, M.FLYB = .3, .5
local EV = {up = 5.5, apex = 4.6, land = 4.95, fin = 6.6, back0 = 5.7, back1 = 6.5}
M.EV = EV
M.IMPACT = {}
for i, t in M.THROWS do M.IMPACT[i] = t + M.FLY end
M.IMPACTB = M.BIG + M.FLYB
M.DUR = EV.fin - M.S0
local poses = {}

local REAR = {squash = .04, lift = .07, pitch = .15, head = .3, ear = .3, tail = .4, lf = .42, rf = .42, lb = -.1, rb = -.1, jaw = .3, flair = .25}
local function with(base, o) local r = table.clone(base); for k, v in o do r[k] = v end; return r end
local KEYS = {
	{0, {}},
	{.3, {squash = -.1, lift = -.04, head = -.16, ear = -.32, tail = .2, lf = -.14, rf = -.14, pitch = -.05}},
	{.58, {squash = -.2, lift = -.07, head = -.24, ear = -.4, tail = .3, lf = -.22, rf = -.22, lb = .2, rb = .2, pitch = -.09, jaw = 0}},
	{.82, {squash = .16, lift = .3, pitch = .2, head = .4, ear = .5, tail = .7, lf = .7, rf = .65, lb = -.25, rb = -.25, jaw = .4, flair = .5, pin = -.8}},
	{1.0, {squash = .02, lift = .18, pitch = .18, head = .36, ear = .4, tail = .6, lf = .55, rf = .5, lb = -.15, rb = -.15, jaw = .36, flair = .4, pin = -.4}},
	{1.12, {squash = -.1, lift = .02, pitch = .12, head = .2, ear = .25, tail = .45, lf = .35, rf = .35, lb = -.05, rb = -.05, jaw = .25}},
	{1.32, with(REAR, {squash = .02, lift = .06})},
	{1.5, with(REAR, {squash = .06, lift = .1, tail = .5})},
}
local PAWS = {"rf", "lf", "rf", "lf", "rf"}
for i, t in M.THROWS do
	local sgn = (i % 2 == 0) and -1 or 1
	local pull = {pitch = .2, head = .46, lift = .1, twist = .26 * sgn, tail = .55, jaw = .34, squash = -.06, forward = -.07}
	local whip = {pitch = -.08, head = -.3, lift = .16, forward = .17, twist = -.28 * sgn, squash = .13, tail = .05, jaw = .55, pin = -.45, ear = -.1, roll = -.07 * sgn}
	pull[PAWS[i]] = -.4; whip[PAWS[i]] = 1.05
	local other = PAWS[i] == "rf" and "lf" or "rf"
	pull[other] = .45; whip[other] = .45
	table.insert(KEYS, {t - .2, with(REAR, pull)})
	table.insert(KEYS, {t + .02, with(REAR, whip)})
end
table.insert(KEYS, {3.3, with(REAR, {squash = -.12, lift = .03, pitch = .08, head = .3, lf = .2, rf = .2, forward = -.08, tail = .55})})
table.insert(KEYS, {3.5, {squash = -.24, lift = -.07, pitch = -.06, head = .1, ear = -.2, tail = .3, lf = -.3, rf = -.3, lb = .22, rb = .22, forward = -.12, jaw = .1}})
table.insert(KEYS, {3.66, {squash = .2, lift = .34, pitch = .24, head = .5, ear = .5, tail = .85, lf = 1.05, rf = 1.05, lb = -.3, rb = -.3, jaw = .6, flair = .6, forward = -.02, pin = -.9}})
table.insert(KEYS, {3.8, {squash = .16, forward = .3, lift = .24, pin = -.9, pitch = -.24, head = -.36, ear = -.5, tail = -.5, lf = .85, rf = .8, lb = -.35, rb = -.35, jaw = .7, flair = .75}})
table.insert(KEYS, {4.05, {squash = -.14, forward = .22, lift = -.02, pitch = -.1, head = -.16, ear = -.3, tail = -.2, lf = .4, rf = .35, lb = .1, rb = .1, jaw = .3, flair = .3}})
table.insert(KEYS, {4.4, {squash = -.05, forward = .1, pitch = -.03, head = -.04, ear = -.1, tail = .1, lf = .2, rf = .15, jaw = .15}})
table.insert(KEYS, {4.8, {squash = .07, lift = .12, head = .14, ear = .32, tail = .4, lf = .3, rf = .3, jaw = .12, pin = -.35}})
table.insert(KEYS, {5.1, {squash = -.04, tail = .2, ear = .1}})
table.insert(KEYS, {5.6, {}})
table.insert(KEYS, {6.6, {}})
local FIELDS = {}
for _, k in KEYS do for f in k[2] do FIELDS[f] = true end end
local TR = {}
for f in FIELDS do
	local list = {}
	for _, k in KEYS do table.insert(list, {k[1], k[2][f] or 0}) end
	table.sort(list, function(a, b) return a[1] < b[1] end)
	TR[f] = list
end

local function rawCinder(p, age, reach)
	local R = math.min(reach or 1, 1.3)
	for f, list in TR do
		local v = track(age, list)
		if f == "forward" then p.forward += v * R
		elseif f == "pin" then p.pin = math.min(p.pin or 1, 1 + v)
		else p[f] = (p[f] or 0) + v end
	end
	if age > .1 and age < .7 then p.roll += sin(age * 40) * .02 * sm5((age - .1) / .2) * (1 - sm5((age - .5) / .2)) end
	if age > 1.1 and age < 1.7 then
		local u = (age - 1.1) / .6
		local w = sin(age * (10 + u * u * 30)) * (.015 + .035 * u) * sm5((age - 1.1) / .12)
		p.look = (p.look or 0) + w * 2.2; p.roll += w * .8; p.tail += w * 5; p.ear += w * 2.5
	end
	if age > 4.5 and age < 5.6 then
		local u = (age - 4.5) / 1.1
		p.tail += sin(age * 22) * .35 * (1 - u); p.ear += sin(age * 18) * .12 * (1 - u)
	end
end
function poses.CinderBarrage(p, age, reach)
	if age >= 6.6 then return end
	local o = {}
	for k, v in p do if type(v) == "number" then o[k] = v end end
	rawCinder(p, age, reach)
	local fade = 1 - sm5((age - 5.6) / 1.0)
	for k, v in o do local n = p[k]; if type(n) == "number" then p[k] = v + (n - v) * fade end end
end

function M.foe(s)
	local r = {}
	local age = s + M.S0
	local a, b, z, pitch, roll, yaw = 0, 0, 0, 0, 0, 0
	local lying, rec, env, brace, walk = 0, 0, 0, 0, 0
	local pre = 1 - sm5((age - M.IMPACTB) / .06)
	for i, ti in M.IMPACT do
		local sgn = (i % 2 == 0) and -1 or 1
		local k = bump(age, ti, .08, 6)
		a += .26 * k * pre; b += -sgn * .12 * k; z += .12 * k * pre
		roll += sgn * .42 * k; pitch += .22 * k; yaw += -sgn * .34 * k
		env = math.max(env, k * 1.3)
	end
	brace = sm5((age - 1.7) / .5) * pre
	local tb = M.IMPACTB
	if age >= tb and age < EV.land then
		local fu = (age - tb) / (EV.land - tb)
		local ap = (EV.apex - tb) / (EV.land - tb)
		z = .95 * (1 - ((fu - ap) / math.max(ap, 1 - ap)) ^ 2)
		z = math.max(z, 0)
		local eo = 1 - (1 - fu) ^ 2.2
		a = .2 + 1.0 * eo; b = 0
		pitch = 2 * pi * sm(fu); yaw = 2.2 * eo; roll = .45 * sin(fu * 7) * sin(pi * fu)
		env = 1
	elseif age >= EV.land then
		local d = age - EV.land
		local back = sm5((age - EV.back0) / (EV.back1 - EV.back0))
		a = (1.2 + .06 * (1 - exp(-d * 5))) * (1 - back); b = 0
		z = .24 * exp(-d * 6.5) * abs(sin(d * 11))
		lying = sm5(d / .3) * (1 - sm5((age - EV.up) / .6))
		rec = sm5((age - EV.up) / .3) * (1 - sm5((age - EV.fin + .4) / .4))
		walk = sm5((age - EV.back0) / .2) * (1 - sm5((age - EV.back1 + .15) / .2))
		z += .035 * walk * abs(sin(s * 13))
		env = 1 - sm5(d / .25)
		pitch = 0
	end
	roll += 1.35 * lying; pitch += .15 * lying; z -= .27 * lying
	roll += .12 * sin(s * 12) * rec * (1 - walk)
	r.a, r.b, r.z = a, b, z
	r.pitch, r.roll, r.twist = pitch, roll, yaw
	r.env, r.lying, r.rec, r.caught, r.brace, r.walk = env, lying, rec, 0, brace, walk
	return r
end
function poses.cinderHit(p, t, critical)
	local s = t * M.DUR
	local f = M.foe(s)
	local g = critical and 1.1 or 1
	local R = CFrame.Angles(f.pitch, f.twist, f.roll)
	local c = Vector3.new(0, .5, 0)
	local corr = c - R:VectorToWorldSpace(c)
	p.side += -f.b * g + corr.X
	p.forward += -(f.a * g) - corr.Z
	p.lift += f.z * g + corr.Y
	p.pitch += f.pitch; p.roll += f.roll; p.twist += f.twist
	local e, wob, wk = f.env, f.rec, f.walk
	p.lf += .9 * e * sin(s * 9 + 1) + .4 * wob * sin(s * 11) + .5 * wk * sin(s * 13)
	p.rf += .9 * e * sin(s * 9.7 + 2.5) + .4 * wob * sin(s * 12 + 1) - .5 * wk * sin(s * 13)
	p.lb += .8 * e * sin(s * 8.6 + 4) + .3 * wob * sin(s * 10) - .5 * wk * sin(s * 13)
	p.rb += .8 * e * sin(s * 8.1) + .3 * wob * sin(s * 10.5 + 2) + .5 * wk * sin(s * 13)
	p.ear -= .5 * e + .3 * wob + .5 * f.brace
	p.tail += .6 * e * sin(s * 11) + .5 * wob * sin(s * 9)
	p.head += .3 * e * sin(s * 6) + .35 * wob * sin(s * 8) + .3 * f.lying - .25 * f.brace
	p.look += .4 * e * sin(s * 5.3) + .5 * wob * sin(s * 6.5)
	p.jaw += .25 * e
	p.gill += .4 * e
	p.squash -= .06 * f.lying + .1 * f.brace
	p.pin = math.clamp(1 - e * 1.0, 0, 1)
	if s < .2 then p.pin = 1 end
end
poses.Path = M
return poses
