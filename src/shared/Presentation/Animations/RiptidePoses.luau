--!nonstrict
-- RIPTIDE (tide tier 3, 2026-12-07). LONG (~8.8 s) and dense: the caster gathers water with bubbles and droplets, SLAMS the floor and a rip current (a river of water slabs with
-- flowing chevrons) races along the ground to the foe; a whirlpool (rotating water funnel) grows around the foe while three more currents converge and mini whirlpools pop
-- around the arena; the whirlpool implodes and bursts in the loved ring-geyser finale at X (the contact). Everything stays on the ground: the foe is spun but never levitates.
-- Caster (poses.Riptide): rear + tremble, slam kick, conducting arms (twist/roll), a push-kick per surge, gather, cheer + hop, ease to idle.
-- Foe (poses.riptideHit, starts PRE s before X): sees the current, startles, is swept at the feet, spins dizzily in the whirlpool, is squeezed by the implosion, blasted at X, shakes it off.
-- All timings live in Path so Renderers.Riptide and the poses agree.
local sin, abs, exp, pi = math.sin, math.abs, math.exp, math.pi
local function sm(u) u = math.clamp(u, 0, 1); return u * u * (3 - 2 * u) end
local function env(a, b, c, d, t) return sm((t - a) / (b - a)) * (1 - sm((t - c) / (d - c))) end
local function kick(a, age, tau) if age < a then return 0 end local d = age - a; return (1 - exp(-d * 45)) * exp(-d / (tau or .08)) end
local M = {}
M.SL = 1.3 -- the slam: the rip current is released
M.CT = .9 -- the current front travels this long to reach the foe
M.RCH = M.SL + M.CT -- 2.2: the current reaches the foe's feet, the whirlpool starts
M.WPK = 4.8 -- the whirlpool is at full strength
M.IMP = 5.7 -- it implodes
M.X = 6.0 -- finale = contact (HP drops here)
M.SURGE = {3.4, 4.6} -- extra pushes of the current
M.SIDE = {3.0, 3.6, 4.2} -- side currents start converging
M.SAT = {2.9, 3.5, 4.1, 4.7} -- mini whirlpools pop around the arena
M.B0 = M.SL
M.PRE = M.X - (M.RCH - .6) -- 4.4: the foe starts reacting this long before X
M.FOE = M.PRE + 2.6 -- 7.0
M.CLIP = M.X + 1.9
M.LIFE = M.X + 2.8 -- 8.8
local poses = {}
local function raw(p, age)
	local SL, IMP, X = M.SL, M.IMP, M.X
	local crouch = env(0, .25, 1.0, SL, age)
	local arch = env(.2, .9, SL - .02, SL + .12, age)
	local trem = sin(age * 32) * env(.3, .7, SL - .05, SL, age)
	local slam = kick(SL, age, .22) * 1.4
	local sur = kick(M.SURGE[1], age, .16) + kick(M.SURGE[2], age, .16)
	local conduct = sin(age * 5) * env(SL + .2, SL + .6, IMP - .2, IMP, age)
	local conduct2 = sin(age * 3.1 + 1) * env(SL + .2, SL + .6, IMP - .2, IMP, age)
	local gather = env(IMP - .15, IMP + .1, X - .04, X, age)
	local cheer = kick(X, age, .14)
	local jump = sin(math.clamp((age - (X + .1)) / .6, 0, 1) * pi)
	local settle = env(X - .05, X + .4, X + 1.1, X + 1.7, age)
	local wig = sin(age * 20) * settle
	local sway = sin(age * 2.2) * env(SL + .3, SL + .9, IMP, IMP + .2, age)
	p.pitch += -.22 * crouch + .3 * arch - .32 * slam - .1 * sur - .08 * gather + .05 * cheer + .2 * jump
	p.head += -.25 * crouch + .55 * arch + .04 * trem - .4 * slam + .1 * conduct - .15 * sur + .1 * cheer + .3 * jump - .1 * gather
	p.lift += -.08 * crouch + .1 * arch + .1 * slam + .02 * trem + .04 * sur + .05 * cheer + .22 * jump + .05 * wig
	p.forward += .22 * slam + .06 * sur + .05 * cheer - .06 * gather
	p.squash += .22 * crouch + .04 * trem - .1 * slam + .12 * gather + .2 * cheer - .1 * jump
	p.gill += .5 * arch + .4 * slam + .25 * sur + .3 * cheer + .3 * env(SL, SL + .4, IMP, IMP + .3, age)
	p.jaw += .5 * arch + .45 * slam + .25 * conduct2 ^ 2 + .35 * jump
	p.twist += .22 * conduct + .06 * trem + .12 * sway
	p.roll += .12 * conduct2 + .05 * wig + .08 * sway
	p.look += .25 * conduct2 + .1 * sway
	p.ear += .3 * arch + .35 * slam + .2 * sur + .3 * cheer + .3 * jump + .3 * settle
	p.tail += .35 * arch * sin(age * 12) + .3 * conduct + .5 * cheer + .4 * sin(age * 14) * settle + .15 * trem + .25 * sin(age * 9) * env(SL, SL + .4, IMP, IMP + .3, age)
	p.flair += .4 * arch + .35 * slam + .3 * sur + .4 * jump
	p.lf += .7 * arch + .9 * slam + .4 * sur + .5 * cheer + .7 * jump + .45 * conduct
	p.rf += .7 * arch + .9 * slam + .4 * sur + .5 * cheer + .7 * jump - .45 * conduct
end
function poses.Riptide(p, age)
	if age >= M.CLIP then return end
	local o = {}
	for k, v in p do if type(v) == "number" then o[k] = v end end
	raw(p, age)
	local f = 1 - sm((age - (M.X + 1.0)) / .7) -- the whole pose eases out to idle, no hard cut
	for k, v in o do local n = p[k]; if type(n) == "number" then p[k] = v + (n - v) * f end end
	if f > .02 then p.pin = 1 end
end
function poses.riptideHit(p, t, critical)
	local s = t * M.FOE - M.PRE -- 0 at X, negative before it
	local a = s + M.X -- age on the move clock
	local RCH, WPK, IMP, X = M.RCH, M.WPK, M.IMP, M.X
	local aware = env(RCH - .6, RCH - .35, RCH - .05, RCH + .1, a)
	local startle = kick(RCH - .3, a, .2)
	local sweep = kick(RCH, a, .16) -- the current sweeps its feet
	local w = sm((a - RCH) / (WPK - RCH)) * (1 - sm((a - IMP) / (X - IMP))) -- whirlpool strength
	local spin = sin(a * 5.5) * w
	local spin2 = sin(a * 3.1 + 1) * w
	local dizzy = sin(a * 7.3) * w
	local squeeze = env(IMP - .05, IMP + .12, X - .03, X + .02, a)
	local hit = kick(X, a, .13)
	local big = kick(X, a, .4)
	local pops = kick(X, a, .07)
	local wob = sin((a - X) * 22) * env(X, X + .05, X + .4, X + .75, a)
	local hop = sin(math.clamp((a - (X + .35)) / .5, 0, 1) * pi)
	local soak = sm((a - RCH) / 1.5) * (1 - sm((a - (X + 2.2)) / .4))
	local sh2 = sm((a - (X + 1.4)) / .06) * (1 - sm((a - (X + 1.9)) / .12)) -- shakes the water off
	local fade = 1 - sm((a - (X + 2.2)) / .4)
	local g = (critical and 1.15 or 1) * fade
	p.forward -= (.2 * sweep + .1 * w + .08 * spin2 + .28 * hit + .24 * big + .1 * aware + .08 * startle) * g
	p.head += (.3 * hit + .5 * big - .1 * soak + .1 * wob + .2 * aware + .15 * startle + .15 * dizzy - .1 * squeeze) * g
	p.pitch += (.2 * hit + .3 * big + .15 * startle + .12 * sweep + .1 * spin2) * g
	p.roll += (.16 * hit + .26 * big + .15 * wob + .12 * sin((a - X - 1.4) * 36) * sh2 + .3 * spin2 + .12 * sweep) * g
	p.twist += (.14 * hit + .25 * wob + .5 * sin((a - X - 1.4) * 30) * sh2 + .3 * big + 1.1 * spin + .3 * sweep) * g
	p.look += (.1 * hit + .3 * sin((a - X - 1.4) * 28) * sh2 + .5 * dizzy) * g
	p.lift += (.04 * hit + .05 * hop + .04 * startle + .03 * w) * g
	p.squash -= (.16 * hit + .14 * big + .22 * squeeze - .05 * startle + .06 * dizzy) * g
	p.lf += (.3 * hit + .45 * big + .2 * wob + .3 * startle + .35 * w + .2 * dizzy) * g
	p.rf += (.3 * hit + .4 * big + .2 * wob + .3 * startle + .35 * w - .2 * dizzy) * g
	p.ear -= (.4 * hit + .5 * big + .35 * soak + .3 * squeeze + .2 * w) * g
	p.ear += (.3 * wob + .3 * sin((a - X - 1.4) * 34) * sh2 + .35 * aware + .3 * startle + .3 * spin) * g
	p.tail -= (.3 * hit + .4 * big + .3 * soak + .25 * squeeze) * g
	p.tail += (.4 * spin + .3 * sin(a * 13) * w) * g
	p.gill += (.3 * hit + .4 * big + .3 * startle + .2 * w) * g; p.jaw += (.2 * hit + .2 * big + .15 * startle + .15 * w) * g
	p.pin = 1 - .25 * hop * fade - .1 * startle -- feet stay planted on the floor
end
poses.Path = M
return poses
