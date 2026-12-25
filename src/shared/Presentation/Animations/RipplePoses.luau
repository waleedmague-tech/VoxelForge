--!nonstrict
-- RIPPLE v6 "Tsunami Rush" (tide tier 2, 2026-12-07): FAST. The caster rears up for a beat, a giant water wall (plus a lower one right behind it) rises, is thrown and
-- crashes on the foe at X in the loved ring-geyser explosion. About 4.7 s in all. Everything stays on the ground: no levitation (the stag floated in v5).
-- Caster (poses.Ripple): crouch, arch, a kick per throw, conducts the water, hops at the crash, eases back to idle.
-- Foe (poses.rippleHit, starts PRE s before the crash): sees the wall, braces, is hit at X and again by the second wall, recoils on the ground, shakes the water off.
-- All timings live in Path so Renderers.Ripple and the poses agree.
local sin, abs, exp, pi = math.sin, math.abs, math.exp, math.pi
local function sm(u) u = math.clamp(u, 0, 1); return u * u * (3 - 2 * u) end
local function env(a, b, c, d, t) return sm((t - a) / (b - a)) * (1 - sm((t - c) / (d - c))) end
local function kick(a, age, tau) if age < a then return 0 end local d = age - a; return (1 - exp(-d * 45)) * exp(-d / (tau or .08)) end
local M = {}
M.R0 = .15 -- the big wall starts rising
M.WL = {.6, .75} -- the two walls are thrown
M.TR = .45 -- travel time of every wall
M.WX = {M.WL[1] + M.TR, M.WL[2] + M.TR} -- they crash on the foe: {1.05, 1.2}
M.RISE = {M.R0, .25}
M.X = M.WX[1] -- the big wall crashes: ring explosion
M.B0 = M.WL[1]
M.PRE = .7 -- the foe starts reacting this long before the crash
M.FOE = M.PRE + 2.7
M.CLIP = M.X + 1.5
M.LIFE = M.X + 3.2
local poses = {}
local function raw(p, age)
	local crouch = env(0, .15, .25, .5, age)
	local arch = env(.1, .5, M.WL[1] + .15, M.WL[1] + .45, age)
	local rumble = sin(age * 30) * env(M.RISE[1], M.RISE[1] + .2, M.WL[1] - .03, M.WL[1], age)
	local rel = kick(M.WL[1], age, .18) * 1.5 + kick(M.WL[2], age, .18) * .8
	local rel2 = kick(M.WL[1] + .1, age, .28)
	local conduct = sin(age * 7) * env(M.WL[1] + .1, M.WL[1] + .3, M.X - .1, M.X, age)
	local conduct2 = sin(age * 4.4 + 1) * env(M.WL[1] + .1, M.WL[1] + .3, M.X - .1, M.X, age)
	local watch = env(M.WL[1] + .05, M.WL[1] + .25, M.X - .05, M.X + .12, age)
	local lean = env(M.WL[1], M.WL[1] + .25, M.X - .1, M.X + .1, age)
	local cheer = kick(M.X, age, .14)
	local jump = sin(math.clamp((age - (M.X + .1)) / .6, 0, 1) * pi)
	local settle = env(M.X - .05, M.X + .4, M.X + 1.0, M.X + 1.5, age)
	local wig = sin(age * 20) * settle
	p.pitch += -.2 * crouch + .3 * arch - .3 * rel - .1 * rel2 - .1 * lean + .05 * cheer + .2 * jump
	p.head += -.25 * crouch + .55 * arch + .04 * rumble - .35 * rel + .1 * conduct + .06 * lean + .1 * cheer + .3 * jump
	p.lift += -.08 * crouch + .1 * arch + .12 * rel + .02 * rumble + .05 * cheer + .22 * jump + .05 * wig
	p.forward += .22 * rel + .08 * lean + .05 * cheer
	p.squash += .22 * crouch + .04 * rumble - .1 * rel + .2 * cheer - .1 * jump
	p.gill += .5 * arch + .4 * rel + .3 * cheer + .35 * watch
	p.jaw += .5 * arch + .45 * rel + .3 * lean + .35 * jump
	p.twist += .2 * conduct + .06 * rumble
	p.roll += .1 * conduct2 + .05 * wig
	p.look += .25 * conduct2
	p.ear += .3 * arch + .35 * rel + .2 * watch + .3 * cheer + .3 * jump + .3 * settle
	p.tail += .35 * arch * sin(age * 12) + .3 * conduct + .5 * cheer + .4 * sin(age * 14) * settle + .15 * rumble
	p.flair += .4 * arch + .35 * rel + .3 * watch + .4 * jump
	p.lf += .7 * arch + .9 * rel + .3 * watch + .5 * cheer + .7 * jump + .35 * conduct
	p.rf += .7 * arch + .9 * rel + .3 * watch + .5 * cheer + .7 * jump - .35 * conduct
end
function poses.Ripple(p, age)
	if age >= M.CLIP then return end
	local o = {}
	for k, v in p do if type(v) == "number" then o[k] = v end end
	raw(p, age)
	local f = 1 - sm((age - (M.X + .8)) / .6) -- the whole pose eases out to idle, no hard cut
	for k, v in o do local n = p[k]; if type(n) == "number" then p[k] = v + (n - v) * f end end
	if f > .02 then p.pin = 1 end
end
function poses.rippleHit(p, t, critical)
	local s = t * M.FOE - M.PRE -- 0 at the crash, negative before it
	local span = M.FOE - M.PRE
	local h2 = M.WX[2] - M.X
	local aware = env(-.7, -.5, -.1, .03, s)
	local wsway = sin(s * 5) * aware
	local startle = kick(-.5, s, .2)
	local hit = kick(0, s, .13) + kick(h2, s, .13) * .6
	local pops = kick(0, s, .07) - kick(h2, s, .07)
	local brace = env(-.3, -.12, -.02, .05, s)
	local shiver = sin(s * 34) * brace
	local big = kick(0, s, .4)
	local wob = sin(s * 22) * env(0, .05, .4, .75, s)
	local hop = sin(math.clamp((s - .35) / .5, 0, 1) * pi) -- a small recoil bounce, feet stay down
	local soak = sm((s + .2) / .5) * (1 - sm((s - span + .35) / .35)) -- gets wet
	local sh2 = sm((s - 1.3) / .06) * (1 - sm((s - 1.8) / .12)) -- shakes the water off
	local fade = 1 - sm((s - span + .35) / .35)
	local g = (critical and 1.15 or 1) * fade
	p.forward -= (.28 * hit + .24 * big + .12 * brace + .08 * startle) * g
	p.head += (.35 * hit + .55 * big - .1 * soak + .1 * wob + .2 * aware + .15 * startle - .15 * brace) * g
	p.pitch += (.22 * hit + .3 * big + .15 * startle + .1 * brace) * g
	p.roll += (.18 * hit + .28 * big + .15 * wob + .12 * sin((s - 1.3) * 36) * sh2 + .15 * wsway + .1 * shiver) * g
	p.twist += (.14 * hit + .25 * wob + .5 * sin((s - 1.3) * 30) * sh2 + .3 * big + .3 * wsway) * g
	p.look += (.1 * hit + .3 * sin((s - 1.3) * 28) * sh2 + .35 * wsway) * g
	p.lift += (.04 * hit + .05 * hop + .04 * startle) * g
	p.squash -= (.16 * hit + .14 * big - .2 * brace - .05 * startle) * g
	p.lf += (.3 * hit + .45 * big + .2 * wob + .3 * startle + .15 * brace) * g; p.rf += (.3 * hit + .4 * big + .2 * wob + .3 * startle + .15 * brace) * g
	p.ear -= (.4 * hit + .5 * big + .35 * soak + .3 * brace) * g
	p.ear += (.3 * wob + .3 * sin((s - 1.3) * 34) * sh2 + .35 * aware + .3 * startle) * g
	p.tail -= (.3 * hit + .4 * big + .3 * soak + .25 * brace) * g
	p.tail += (.3 * shiver) * g
	p.gill += (.3 * hit + .4 * big + .3 * startle) * g; p.jaw += (.2 * hit + .2 * big + .15 * startle) * g
	p.pin = 1 - .25 * hop * fade - .1 * startle -- feet stay planted on the floor
end
poses.Path = M
return poses
