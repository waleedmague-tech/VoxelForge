--!nonstrict
-- SPLASH JET v2 (tide tier 1): a bubble gun. The caster takes a long breath, then BLOWS a big cloud of bubbles (26, one every .058 s, quick puffs of the jaw)
-- that drift out and hover in a half-dome (180 degrees) around the foe, bobbing and twinkling. A proud little cheer, then the bubbles dart in from every
-- direction one after another and pop on the foe; a deep second breath and one huge last bubble.
-- Foe (poses.splashHit): jerked by every pop, thrown back in a hop by the big one, soaked: ears droop, shakes itself off like a wet dog.
-- All timings and the per-bubble layout (angle, height, size, hover time, attack time) live here (Path) so Renderers.SplashJet and the poses agree.
local sin, abs, exp, pi = math.sin, math.abs, math.exp, math.pi
local function sm(u) u = math.clamp(u, 0, 1); return u * u * (3 - 2 * u) end
local function env(a, b, c, d, t) return sm((t - a) / (b - a)) * (1 - sm((t - c) / (d - c))) end
local function kick(a, age, tau) if age < a then return 0 end local d = age - a; return (1 - exp(-d * 45)) * exp(-d / (tau or .08)) end
local function fr(x) return x - math.floor(x) end
local M = {}
local N = 200
local order = {}
for i = 1, N do order[i] = {i, fr(i * .4142 + .1)} end
table.sort(order, function(a, b) return a[2] < b[2] end)
local rank = {}
for r, o in order do rank[o[1]] = r - 1 end
M.BUBBLES = {}
for i = 1, N do
	local b = {i = i}
	b.t = .85 + (i - 1) * .0155 -- blown out of the mouth
	b.fl = .5 + .2 * fr(i * .731) -- a quick spray -- drifts to its place in the dome
	b.d = .22 + .3 * fr(i * .377 + .2) -- diameter (x caster size)
	b.az = math.rad(-82 + 164 * fr(i * .618034)) -- -82..82 deg around the foe (180 degree arc facing the caster)
	b.el = math.rad(8 + 62 * fr(i * .754878 + .3)) -- height angle
	b.rad = .8 + .55 * fr(i * .5698 + .5)
	b.land = b.t + b.fl
	b.a = b.land
	b.afl = 0
	b.c = b.land -- pops on the foe as it arrives
	M.BUBBLES[i] = b
end
M.HERO = {t = 5.0, fl = .8, d = 1.5, pre = 1.5, hero = true} -- pre = the big charge-up
do
	local lastc = 0
	for _, b in M.BUBBLES do lastc = math.max(lastc, b.c) end
	M.HERO.t = lastc + M.HERO.pre - .4 -- the charge starts as the last small ones land
	M.HERO.c = M.HERO.t + M.HERO.fl
end
local c1 = math.huge
for _, b in M.BUBBLES do c1 = math.min(c1, b.c) end
M.C1 = c1 -- first pop = the foe's reaction starts here
M.CLIP = M.HERO.c + 1.35 -- caster
M.FOE = M.HERO.c - M.C1 + 2.3 -- foe reaction span, from the first pop
local H = M.HERO
local poses = {}
local function raw(p, age)
	local wind = env(0, .75, .82, .95, age) -- the long inhale
	local blowEnd = .85 + (N - 1) * .0155
	local blow = env(.85, .97, blowEnd - .05, blowEnd + .15, age)
	local puff = blow * (.5 + .5 * sin(age * 26)) -- one puff per few bubbles
	local cheer = 0
	local hop = abs(sin(age * 8)) * cheer
	local conduct = 0
	local sway = sin(age * 5) * conduct
	local thrust = 0
	for j = 0, 11 do thrust += kick(.9 + j * .26, age, .1) end
	local gasp = env(H.t - H.pre, H.t - H.pre + .7, H.t - .03, H.t + .07, age)
	local strain = env(H.t - 1.0, H.t - .5, H.t - .03, H.t, age) * sin(age * 38) -- deeper breath before the big one
	local hero = kick(H.t, age, .3)
	local settle = env(H.c - .1, H.c + .3, H.c + 1.0, H.c + 1.35, age)
	local hop2 = abs(sin(age * 9)) * env(H.c + .05, H.c + .2, H.c + .8, H.c + 1.2, age)
	local shiver = sin(age * 36) * env(.1, .4, .7, .85, age)
	p.pitch += .16 * wind + .3 * gasp + .12 * settle - .1 * thrust - .32 * hero + .05 * cheer
	p.head += .3 * wind + .42 * gasp + .15 * settle - .22 * puff - .12 * thrust - .5 * hero + .12 * cheer
	p.lift += .02 * strain + .06 * wind + .1 * gasp + .14 * hop + .08 * hop2 - .02 * hero + .03 * blow
	p.forward += .03 * puff + .05 * thrust + .16 * hero
	p.squash += .1 * gasp + .06 * wind + .05 * gasp - .05 * puff - .12 * hero
	p.gill += .6 * wind + .7 * gasp - .4 * puff - .5 * hero
	p.jaw += .7 * puff + .3 * blow + .3 * thrust + .9 * hero + .15 * wind
	p.twist += .08 * sin(age * 3) * blow + .3 * sway + .06 * sin(age * 4) * wind
	p.roll += .12 * sway + .04 * shiver + .05 * strain
	p.look += .25 * sway
	p.ear += .25 * wind + .3 * gasp + .4 * cheer + .3 * settle + .15 * puff
	p.tail += .35 * wind * sin(age * 16) + .5 * cheer * sin(age * 14) + .3 * thrust + .5 * hero + .5 * settle * sin(age * 15)
	p.flair += .3 * wind + .4 * gasp + .3 * blow + .4 * cheer + .5 * hero
	p.lf += .15 * wind + .1 * thrust + .2 * cheer; p.rf += .15 * wind + .1 * thrust + .2 * cheer
end
function poses.SplashJet(p, age)
	if age >= M.CLIP then return end
	local o = {}
	for k, v in p do if type(v) == "number" then o[k] = v end end
	raw(p, age)
	local f = 1 - sm((age - (H.c + .7)) / .65) -- the whole pose eases out to idle, no hard cut
	for k, v in o do local n = p[k]; if type(n) == "number" then p[k] = v + (n - v) * f end end
	if f > .02 then p.pin = 1 end
end
function poses.splashHit(p, t, critical)
	local s = t * M.FOE
	local sum, alt = 0, 0
	for _, b in M.BUBBLES do
		local kk = kick(b.c - M.C1, s, .07)
		sum += kk; alt += kk * ((b.i % 2 == 0) and -1 or 1)
	end
	sum = math.min(sum / 4, 2); alt = alt / 4
	local h0 = H.c - M.C1
	local big = kick(h0, s, .35)
	local hop = sin(math.clamp((s - h0) / .5, 0, 1) * pi)
	local soak = sm((s - h0 - .15) / .3) * (1 - sm((s - M.FOE + .35) / .35)) -- soaked: ears and tail droop
	local shake = sm((s - (h0 + .45)) / .06) * (1 - sm((s - (h0 + .95)) / .15)) -- wet-dog shake-off
	local fade = 1 - sm((s - M.FOE + .35) / .35)
	local g = (critical and 1.15 or 1) * fade
	p.forward -= (.02 * sum + .16 * big) * g
	p.head += (.14 * sum + .5 * big - .15 * soak) * g
	p.pitch += (.05 * sum + .28 * big) * g
	p.roll += (.07 * alt + .25 * big + .12 * sin((s - h0 - .45) * 36) * shake) * g
	p.twist += (.1 * alt + .5 * sin((s - h0 - .45) * 30) * shake) * g
	p.look += (.12 * alt + .3 * sin((s - h0 - .45) * 28) * shake) * g
	p.lift += (.02 * sum + .2 * hop) * g
	p.squash -= (.03 * sum + .12 * big) * g
	p.lf += (.15 * sum + .45 * big) * g; p.rf += (.15 * sum + .4 * big) * g
	p.ear -= (.2 * sum + .5 * big + .35 * soak) * g
	p.ear += .3 * sin((s - h0 - .45) * 34) * shake * g
	p.tail -= (.15 * sum + .4 * big + .3 * soak) * g
	p.gill += (.15 * sum + .4 * big) * g; p.jaw += (.1 * sum + .2 * big) * g
	p.pin = .38 - .23 * hop * fade
end
poses.Path = M
return poses
