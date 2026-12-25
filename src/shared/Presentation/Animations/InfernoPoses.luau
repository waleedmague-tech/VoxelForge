-- INFERNO: RING OF FIRE RUSH, animation v2 (14.7 s). Fox: anticipation crouch -> launch -> blazing circles (leans into the turn, eyes on the foe)
-- -> pounce at the hit -> conducts the fire spirits (head and paw follow them, a flick on every strike) -> rears up and slams at the landing -> trots
-- home -> three straining squeezes -> braces for the burst -> is blown back, lands, shakes off -> proud happy hops.
-- Foe (clip starts at S0 = 3.6, blast = 4.4): wary, tucks and shields its face, flung up and flails (screams), spun by the spirit strikes, falls,
-- slams (hidden in the cube), is flung out of the burst in a backflip, lands with a thud and is DIZZY (sways, head circles, legs wobble) until it shakes it off.
-- Caster path is shared with Renderers.Inferno through Path.cast(t); Path.foe(s) positions the foe for the VFX (a, b, z unchanged from v1).
local sin, cos, exp, abs, pi, atan2, floor = math.sin, math.cos, math.exp, math.abs, math.pi, math.atan2, math.floor
local function sm(u) u = math.clamp(u, 0, 1); return u * u * (3 - 2 * u) end
local function sm5(u) u = math.clamp(u, 0, 1); return u * u * u * (u * (u * 6 - 15) + 10) end
local function kickG(d) if d <= 0 then return 0 end return (d / .1) * exp(1 - d / .1) end -- quick hit that decays in ~.4 s
local M = {}
M.S0 = 3.6
M.GO, M.SP1, M.CL0, M.HIT = 1.0, 2.3, 4.0, 4.4
M.APEXT, M.LAND = 5.3, 9.1
M.HOME0, M.HOME1 = 9.15, 10.25
M.POP1 = M.HIT
M.IMPACT = M.HIT
M.TB = M.LAND + 3.0 -- the cube bursts
local EV = {fin = 11.9} -- the renderer's lingering smoke / embers end relative to this
M.EV = EV
M.CLIP = M.TB + 2.6 -- 14.7: acting and reaction clips run to here
M.DUR = M.CLIP - M.S0
M.SGN = -1 -- twist sign that turns the fox toward +side (its right)
local KC, KO, W = .46, .82, 6.2
M.KC, M.KO = KC, KO
local function omega(t)
	if t < 1.0 then return 0 end
	if t < 1.7 then return W * sm((t - 1.0) / .7) end
	if t < 4.0 then return W end
	if t < 4.8 then return W * (1 - sm((t - 4.0) / .8)) end
	return 0
end
local function kappa(t)
	if t < 1.0 then return 1 end
	if t < 2.3 then return 1 + (KC - 1) * sm((t - 1.0) / 1.3) end
	if t < 4.0 then return KC end
	if t < 4.8 then return KC + (KO - KC) * sm((t - 4.0) / .8) end
	return KO
end
local DT = 1 / 200
local TEND = M.CLIP
local N = math.ceil(TEND / DT) + 3
local FW, SD, HD, RN, KP, TF = {}, {}, {}, {}, {}, {}
do
	local phi = 0
	for i = 1, N do
		local t = (i - 1) * DT
		if i > 1 then phi += omega(t) * DT end
		local k = kappa(t)
		local w = sm5((t - M.HOME0) / (M.HOME1 - M.HOME0))
		FW[i] = (1 - k * cos(phi)) * (1 - w)
		SD[i] = k * sin(phi) * (1 - w)
		KP[i] = k
	end
	local hPrev = 0
	for i = 1, N do
		local a, b = math.max(1, i - 1), math.min(N, i + 1)
		local vf, vs = (FW[b] - FW[a]) / ((b - a) * DT), (SD[b] - SD[a]) / ((b - a) * DT)
		local sp = math.sqrt(vf * vf + vs * vs)
		if sp > 1e-3 then
			local raw = atan2(vs, vf)
			raw += 2 * pi * math.round((hPrev - raw) / (2 * pi))
			hPrev = raw
		end
		local tf = atan2(-SD[i], 1 - FW[i])
		local target = tf + 2 * pi * math.round((hPrev - tf) / (2 * pi))
		local k = sm5(sp / .6)
		HD[i] = target + (hPrev - target) * k
		RN[i] = k
		TF[i] = target
	end
end
local function at(tab, t)
	local x = math.clamp(t, 0, TEND) / DT + 1
	local i = floor(x); local f = x - i
	local a, b = tab[i], tab[math.min(i + 1, N)]
	return a + (b - a) * f
end
function M.cast(t) return at(FW, t), at(SD, t), at(HD, t), at(RN, t) end
function M.kap(t) return at(KP, t) end
-- angle between where the fox runs and where the foe is (for the head to look at him)
function M.rel(t) return at(TF, t) - at(HD, t) end

M.DROP0 = 8.7
M.ORB0 = 5.6 -- the fire spirits come out of the tornado and start to circle the foe
M.STR = {6.9, 7.2, 7.5, 7.8, 8.1, 8.4} -- the spirits strike one at a time
M.SPW = 2.4 -- spirit orbit speed (rad/s)
function M.spiritAngle(k) return (k - 1) * pi / 3 + M.SPW * (M.STR[k] - M.ORB0) end

-- ===================================== THE FOX =====================================
local crouch = {squash = -.18, lift = -.07, pitch = -.2, head = -.14, ear = -.35, tail = .3, lf = .25, rf = .25, lb = .4, rb = .4}
local deep = {squash = -.26, lift = -.1, pitch = -.26, head = -.2, ear = -.5, tail = .4, lf = .3, rf = .3, lb = .5, rb = .5, flair = .3}
local rise = {squash = .16, lift = .14, pitch = .24, head = .55, ear = .45, tail = .85, lf = .6, rf = .6, lb = -.1, rb = -.1, jaw = .9, flair = 1, pin = -.6}
local strike = {squash = .1, lift = .08, pitch = .34, head = .5, ear = .2, tail = .9, lf = .95, rf = .95, lb = -.25, rb = -.25, jaw = .9, flair = 1, pin = -.6}
local plant = {squash = -.1, lift = -.04, pitch = -.1, head = .12, ear = .35, tail = .5, lf = .2, rf = .2, lb = .25, rb = .25, flair = .3}
local watch = {squash = .04, lift = .015, pitch = .08, head = .24, ear = .5, tail = .6, lf = .05, rf = .05, flair = .35}
local windup = {squash = .18, lift = .16, pitch = .3, head = .5, ear = .4, tail = .9, lf = .85, rf = .85, lb = -.15, rb = -.15, jaw = .5, flair = 1, pin = -.6}
local slam = {squash = -.24, lift = -.09, pitch = -.3, head = -.3, ear = -.45, tail = .4, lf = .55, rf = .55, lb = .3, rb = .3, flair = .6}
local settle = {squash = .05, lift = .02, pitch = .06, head = .2, ear = .3, tail = .5, flair = .2}
local push = {squash = -.15, lift = -.06, pitch = -.17, head = -.2, ear = -.5, tail = .5, lf = .6, rf = .6, lb = .35, rb = .35, flair = .35}
local proud = {squash = .07, lift = .035, pitch = .12, head = .3, ear = .4, tail = .7, flair = .5}
local keys = {{0, {}}, {.6, crouch}, {.98, deep}, {1.12, rise, true}, {1.5, {}}, {4.2, {}}, {4.45, strike, true}, {4.85, plant}, {5.4, watch}, {8.45, watch}, {8.78, windup, true}, {9.1, slam, true}, {9.5, settle}, {10.4, {}}, {14.69, {}}}
local function addPose(p, pose, w)
	for k, v in pose do
		if k == "pin" then p.pin = math.min(p.pin or 1, 1 + v * w) else p[k] = (p[k] or 0) + v * w end
	end
end
local function play(p, time)
	local left = keys[1]
	for _, right in keys do
		if left ~= right and time <= right[1] then
			local f = math.clamp((time - left[1]) / (right[1] - left[1]), 0, 1)
			if right[3] then f = 1 - (1 - f) ^ 3 else f = sm(f) end
			local seen = {}
			for k in left[2] do seen[k] = true end
			for k in right[2] do seen[k] = true end
			for k in seen do
				local a, b = left[2][k] or 0, right[2][k] or 0
				if k == "pin" then p.pin = math.min(p.pin or 1, 1 + (a + (b - a) * f))
				else p[k] = (p[k] or 0) + (a + (b - a) * f) end
			end
			return
		end
		left = right
	end
end
local LEAN, LOOK = 1, -1 -- signs (measured in Play: the body tilts into the turn with LEAN=1; the head looked 32 deg AWAY from the foe with LOOK=1, so it is -1)
local SQ = .42
local poses = {}
function poses.Inferno(p, age, reach)
	if age >= M.CLIP - .02 then return end
	play(p, age)
	reach = reach or 1
	local fw, sd, hd, run = M.cast(age)
	-- Actors.pose moves the body by side*actor.width and forward*actor.height; the renderer publishes the real distance and actor size (M.geo)
	local g = M.geo
	if g then
		p.forward += g.d * fw / g.h
		p.side += g.d * sd / g.w
	end
	p.twist += M.SGN * hd
	-- the run: bounding gait, body leans into the turn, head and ears on the foe
	local ph = age * 17
	p.lf += .9 * run * sin(ph); p.rf += .9 * run * sin(ph + pi)
	p.lb += .8 * run * sin(ph + pi * .9); p.rb += .8 * run * sin(ph + pi * 1.9)
	p.lift += .05 * run * abs(sin(age * 8.5))
	p.pitch += .12 * run + .04 * run * sin(age * 17 + .6)
	p.tail += .5 * run * sin(age * 12) + .3 * run
	p.ear -= .4 * run
	p.pin = math.min(p.pin or 1, 1 - run)
	if run > .01 then
		local lean = omega(age) / W
		p.roll += LEAN * .16 * lean * run
		p.look += LOOK * math.clamp(M.rel(age), -1, 1) * .6 * run
		p.head += .05 * run * sin(age * 17)
		p.jaw += .15 * run
	end
	-- anticipation: a nervous shiver while the crouch deepens
	if age > .5 and age < 1.0 then local u = sm((age - .5) / .5); p.roll += sin(age * 40) * .03 * u; p.tail += sin(age * 22) * .3 * u end
	-- the launch: a quick shake-out of the head as it leaps into the run
	if age > 1.0 and age < 1.5 then local u = sin(pi * (age - 1.0) / .5); p.look += sin(age * 30) * .15 * u end
	-- the pounce at the hit: front paws swipe, a snort, then it plants and the head follows the foe up
	local ph0 = kickG(age - M.HIT)
	p.squash += .05 * ph0; p.jaw += .3 * ph0
	-- conducting the spirits (5.0 -> 8.45): head and paw follow their circle, a flick on every strike
	local cw = sm((age - 5.0) / .5) * (1 - sm((age - 8.4) / .3))
	if cw > 0 then
		local sp = M.SPW * (age - M.ORB0)
		p.look += cw * .34 * sin(sp * .5 + .3)
		p.head += cw * (.1 + .08 * sin(sp))
		p.rf += cw * .3 * (.5 + .5 * sin(sp))
		p.tail += cw * .25 * sin(age * 5)
		p.ear += cw * .1 * sin(age * 7)
		p.flair += cw * .2 * sin(age * 3)
		p.squash += cw * .015 * sin(age * 2.6)
		for k, ts in M.STR do
			local gg = kickG(age - ts)
			if gg > 0 then
				local hero = k == 6
				p.head -= (hero and .4 or .22) * gg
				p.rf += (hero and .7 or .45) * gg
				p.squash -= .05 * gg
				p.tail += (hero and .9 or .3) * gg
				if hero then p.pitch += .22 * gg; p.jaw += .6 * gg; p.pin = math.min(p.pin or 1, 1 - .5 * gg) end
			end
		end
	end
	-- the drop: a trembling wind-up, then the slam; the paws bounce off the ground
	if age > 8.45 and age < 8.78 then local u = sm((age - 8.45) / .33); p.roll += sin(age * 50) * .03 * u end
	local sl = kickG(age - M.LAND)
	p.squash -= .06 * sl; p.lift -= .03 * sl
	-- the three squeezes: effort builds with each one, snaps off at the press, and a tremble builds toward the burst
	local TB = M.TB
	if age > M.LAND + .9 and age < TB + .02 then
		local eff = 0
		for k = 1, 3 do
			local c0 = M.LAND + 1.15 + (k - 1) * .55
			eff += sm((age - c0) / .36) * (1 - sm((age - (c0 + SQ)) / .08))
			local rel = kickG(age - (c0 + SQ))
			p.squash += .07 * rel; p.head += .15 * rel; p.lift += .03 * rel
		end
		local base = sm((age - (M.LAND + 1.0)) / .3) * .3
		local build = sm((age - (TB - .6)) / .55)
		local E = math.clamp(eff + base, 0, 1) * (1 - build) + build * 1.15
		addPose(p, push, E)
		p.roll += sin(age * 52) * .018 * E * (1 + build * 1.4)
		p.tail += sin(age * 38) * .14 * E
		p.jaw -= .1 * build
		p.pin = math.min(p.pin or 1, 1)
	end
	-- the burst: blown back in a hop, lands skidding, shakes it all off, then proud happy hops
	local u = age - TB
	if u > -.02 then
		local hop = (u > 0 and u < .55) and sin(pi * u / .55) or 0
		local back = sm5(u / .5)
		local ret = sm5((u - 1.45) / .7)
		p.forward -= .5 * back * (1 - ret)
		p.lift += .45 * hop
		p.pitch += .32 * hop * (1 - hop * .3) + .1 * back * (1 - ret)
		p.squash += .14 * hop - .24 * kickG(u - .55)
		p.ear -= .5 * hop + .25 * back * (1 - ret)
		p.tail -= .3 * hop
		p.lf -= .3 * hop; p.rf -= .3 * hop
		p.lb += .4 * back * (1 - ret) * (1 - hop)
		p.rb += .4 * back * (1 - ret) * (1 - hop)
		p.pin = math.min(p.pin or 1, 1 - hop)
		local sh = sm((u - .8) / .12) * (1 - sm((u - 1.5) / .2))
		p.roll += sin(u * 46) * .1 * sh; p.twist += sin(u * 38) * .12 * sh
		p.ear += sin(u * 50) * .25 * sh; p.head += sin(u * 30) * .1 * sh
		p.tail += sin(u * 33) * .3 * sh
		local pr = sm((u - 1.5) / .35) * (1 - sm((u - 2.4) / .22))
		addPose(p, proud, pr)
		p.tail += sin(age * 17) * .35 * pr
		local hu = u - 1.55
		if hu > 0 and hu < .8 then p.lift += abs(sin(hu * pi / .4)) * .1 * (1 - sm((hu - .55) / .25)); p.lf += .25 * abs(sin(hu * pi / .4)) end
	end
end

-- ===================================== THE FOE =====================================
local APEXZ, ABACK = 3.4, 0
M.DROP0 = 8.7
function M.foe(s)
	local r = {}
	local age = s + M.S0
	local a, b, z, pitch, roll, yaw = 0, 0, 0, 0, 0, 0
	local lying, rec, env, brace, walk = 0, 0, 0, 0, 0
	local pre = sm5((age - M.S0) / .5)
	brace = pre; env = pre * .5
	roll += sin(age * 38) * pre * .07; yaw += sin(age * 29) * pre * .04
	if age < M.HIT then
		local col = sm5((age - M.CL0) / .4)
		env = .3 + .5 * col
		roll += sin(age * 45) * col * .1
		a = -.05 * col
	elseif age < M.LAND then
		local up = sm5((age - M.HIT) / (M.APEXT - M.HIT))
		local hold = age - M.APEXT
		if age < M.DROP0 then
			z = APEXZ * up + .1 * sin((age - M.HIT) * 4) * sm(hold / .3)
			yaw = 4 * pi * up + 2 * pi * sm5(hold / (M.DROP0 - M.APEXT))
		else
			local f = (age - M.DROP0) / (M.LAND - M.DROP0)
			z = (APEXZ + .1 * sin((M.DROP0 - M.HIT) * 4)) * (1 - f * f)
			yaw = 6 * pi
		end
		pitch = .25 * sin(pi * up) * (1 - sm5((age - M.DROP0) / (M.LAND - M.DROP0)) * .6)
		roll = sin(age * 9) * .08 * sm5((age - M.HIT) / .2)
		for k, ts in M.STR do
			local gk = kickG(age - ts)
			if gk > 0 then
				local th = M.spiritAngle(k)
				local amp = k == 6 and .34 or .22
				a -= cos(th) * amp * gk; b -= sin(th) * amp * gk
				z += .12 * gk
				pitch += cos(th) * .3 * gk; roll -= sin(th) * .3 * gk
			end
		end
		brace = 1; env = 1
	else
		-- after the landing the foe is hidden inside the magma cube (renderer): slam, bounce, flat, then upright again
		local dd = age - M.LAND
		z = .24 * exp(-dd * 6.5) * abs(sin(dd * 11))
		lying = sm5(dd / .15) * (1 - sm5((age - (M.LAND + .85)) / .3))
		env = exp(-dd * 5) * .8
	end
	roll += 1.35 * lying; pitch += .15 * lying; z -= .27 * lying
	r.a, r.b, r.z = a, b, z
	r.pitch, r.roll, r.twist = pitch, roll, yaw
	r.env, r.lying, r.rec, r.caught, r.brace, r.walk = env, lying, rec, 0, brace, walk
	-- flung out of the burst: ballistic hop with a backflip, thud on landing (applied by infernoHit only, so the VFX anchors don't move)
	local ub = age - M.TB
	local zb, pb = 0, 0
	if ub > 0 and ub < 1.1 then zb = 1.7 * (1 - ((ub - .55) / .55) ^ 2) end
	if ub > 0 then pb = 2 * pi * sm5(ub / 1.0) end
	if ub > 1.1 then zb += .12 * exp(-(ub - 1.1) * 8) * abs(sin((ub - 1.1) * 14)) end
	r.zb, r.pb = zb, pb
	return r
end
function poses.infernoHit(p, t, critical)
	local s = t * M.DUR
	local age = s + M.S0
	local f = M.foe(s)
	local g = critical and 1.1 or 1
	local R = CFrame.Angles(f.pitch + f.pb, f.twist, f.roll)
	local c = Vector3.new(0, .5, 0)
	local corr = c - R:VectorToWorldSpace(c)
	p.side += -f.b * g + corr.X
	p.forward += -(f.a * g) - corr.Z
	p.lift += f.z * g + f.zb + corr.Y
	p.pitch += f.pitch + f.pb; p.roll += f.roll; p.twist += f.twist
	-- phase weights
	local wary = sm5((age - M.S0) / .3) * (1 - sm5((age - M.CL0) / .25))
	local tuck = sm5((age - M.CL0) / .35) * (1 - sm5((age - M.HIT - .06) / .12))
	local aloft = sm5((age - M.HIT) / .1) * (1 - sm5((age - (M.DROP0 - .05)) / .12))
	local fall = sm5((age - M.DROP0) / .12) * (1 - sm5((age - M.LAND) / .05))
	local launch = kickG(age - M.HIT)
	local scream = aloft * (1 - sm5((age - M.HIT - 1.6) / .8) * .7)
	local flail = aloft * (.6 + .4 * exp(-(age - M.HIT) / 1.5))
	local lie = f.lying
	local e = f.env
	-- 1. wary: ears up, head tracks the circling fox, one paw lifted, tail twitching
	p.ear += .35 * wary; p.head += .12 * wary; p.look += .45 * sin(age * 1.9) * wary; p.tail += .2 * wary + .15 * sin(age * 9) * wary
	p.lf += .3 * wary * (.5 + .5 * sin(age * 3)); p.squash += .03 * wary
	-- 2. tuck: curled, paws up to shield the face, shaking
	p.squash -= .16 * tuck; p.head -= .3 * tuck; p.ear -= .6 * tuck; p.tail -= .4 * tuck
	p.lf += .6 * tuck; p.rf += .6 * tuck; p.lb += .3 * tuck; p.rb += .3 * tuck
	p.roll += sin(age * 45) * .05 * tuck
	-- 3. flung up: stretched at the launch, then flailing limbs, screaming, ears flat, tail whipping
	p.squash += .14 * launch + .04 * aloft
	p.lf += .9 * flail * sin(s * 9 + 1); p.rf += .9 * flail * sin(s * 9.7 + 2.5)
	p.lb += .8 * flail * sin(s * 8.6 + 4); p.rb += .8 * flail * sin(s * 8.1)
	p.ear -= .5 * aloft; p.tail += .6 * flail * sin(s * 11); p.jaw += .8 * scream + .15 * aloft
	p.head += .3 * flail * sin(s * 6); p.look += .4 * flail * sin(s * 5.3)
	-- 4. every spirit strike: head snaps, jaw pops, squash
	for k, ts in M.STR do
		local gk = kickG(age - ts)
		if gk > 0 then
			local hero = k == 6
			p.head -= (hero and .5 or .3) * gk; p.jaw += .4 * gk; p.ear -= .2 * gk; p.squash -= (hero and .1 or .06) * gk
			p.tail += .3 * gk * sin(age * 30); p.lf -= .3 * gk; p.rf -= .3 * gk
		end
	end
	-- 5. the fall: limbs stream up, ears blown up, mouth open
	p.lf += .9 * fall; p.rf += .9 * fall; p.lb += .7 * fall; p.rb += .7 * fall
	p.ear += .9 * fall; p.jaw += .6 * fall; p.squash += .1 * fall; p.tail += .5 * fall
	-- 6. the slam and lying flat in the cube
	local sl = kickG(age - M.LAND)
	p.squash -= .3 * sl + .06 * lie; p.head += .3 * lie; p.lf += .35 * lie * sin(s * 11); p.rf += .35 * lie * sin(s * 12 + 1)
	p.jaw += .25 * lie; p.ear -= .4 * lie
	-- 7. flung out of the burst: spread-eagled, screaming, then a thud
	local ub = age - M.TB
	if ub > 0 then
		local air = sm5(ub / .08) * (1 - sm5((ub - 1.05) / .1))
		p.lf += .9 * air * sin(ub * 14); p.rf += .9 * air * sin(ub * 14 + 2); p.lb += .7 * air * sin(ub * 13 + 1); p.rb += .7 * air * sin(ub * 13 + 3)
		p.ear -= .6 * air; p.jaw += .7 * air; p.tail += .6 * air * sin(ub * 12); p.squash += .12 * air * (1 - sm(ub / .4))
		p.squash -= .3 * kickG(ub - 1.1); p.head -= .2 * kickG(ub - 1.1)
		-- 8. DIZZY: sways, head circles, legs wobble, ears droop, tongue out, then a head shake and it is back
		local A = sm((ub - 1.15) / .3) * (1 - sm((age - (M.CLIP - .6)) / .5))
		if A > 0 then
			p.twist += .9 * sin(ub * 2.6) * A
			p.roll += .3 * sin(ub * 3.2 + 1) * A
			p.side += .16 * sin(ub * 2.6 + .7) * A; p.forward += .06 * sin(ub * 2.2) * A
			p.head += (.12 * cos(ub * 5) - .1) * A; p.look += .5 * sin(ub * 5) * A
			p.pitch += .05 * sin(ub * 2.6 + 2) * A
			p.lf += .35 * sin(ub * 6) * A; p.rf += .35 * sin(ub * 6 + pi) * A; p.lb += .3 * sin(ub * 6 + 1.5) * A; p.rb += .3 * sin(ub * 6 + 4.6) * A
			p.ear -= (.45 + .1 * sin(ub * 5)) * A; p.tail -= (.3 - .15 * sin(ub * 4)) * A
			p.jaw += .25 * A; p.squash -= .04 * A
		end
		local shk = sm((ub - 1.95) / .05) * (1 - sm((ub - 2.4) / .2))
		p.look += sin((ub - 1.95) * 30) * .55 * shk; p.ear += sin((ub - 1.95) * 34) * .3 * shk; p.roll += sin((ub - 1.95) * 26) * .05 * shk
	end
	-- feet on the ground except while flung / falling
	p.pin = math.clamp(1 - math.max(e * 1.0, aloft, fall, sm5(ub / .08) * (1 - sm5((ub - 1.05) / .1))), 0, 1)
	if s < .2 then p.pin = 1 end
end
poses.Path = M
return poses
