-- Leafage v3 (leaf tier 1): crouch + shiver while the ground mandala opens, a proud rear-up with the head lifted while the leaves spiral out and the crown spins, seven quick head-flicks (one per leaf) with a twist each, a heavy slam on the last one, then a smooth settle. 2.27 s.
local function sm(u) u = math.clamp(u, 0, 1); return u * u * (3 - 2 * u) end
local function env(a, b, c, d, t) return sm((t - a) / (b - a)) * (1 - sm((t - c) / (d - c))) end
local function kick(a, age, tau) if age < a then return 0 end local d = age - a; return (1 - math.exp(-d * 45)) * math.exp(-d / (tau or .08)) end
local poses = {}
local function rawLeafage(p, age)
	local coil = env(0, .25, .4, .6, age)
	local stomp = kick(.05, age, .12) + kick(.55, age, .12) + kick(1.0, age, .12)
	local rear = env(.4, .85, 1.3, 1.55, age)
	local ks, alt = 0, 0
	for i = 1, 7 do
		local k = kick(1.25 + (i - 1) * .09, age, .09)
		ks += k; alt += k * ((i % 2 == 0) and -1 or 1)
	end
	local slam = kick(1.25 + 6 * .09 + .02, age, .28)
	local settle = env(1.75, 2.0, 2.1, 2.27, age)
	local shiver = math.sin(age * 38) * env(.05, .3, .7, .95, age)
	p.squash += -.14 * coil + .05 * stomp + .03 * ks - .03 * rear + .08 * slam
	p.lift += -.05 * coil + .06 * stomp + .1 * rear + .04 * ks - .05 * slam
	p.pitch += .16 * coil + .32 * rear - .2 * ks - .3 * slam
	p.forward += -.03 * coil + .05 * ks + .14 * slam
	p.twist += .3 * alt + .06 * math.sin(age * 3) * rear
	p.roll += shiver * .05 + .1 * alt
	p.head += .25 * coil + .42 * rear - .35 * ks - .4 * slam + .1 * settle
	p.look += .3 * alt + math.sin(age * 9) * .1 * rear
	p.ear += -.3 * coil + .3 * stomp + .35 * rear + .3 * ks + .3 * slam
	p.lf += .3 * coil - .35 * stomp + .5 * rear - .3 * ks - .5 * slam; p.rf += .3 * coil - .35 * stomp + .5 * rear - .3 * ks - .5 * slam
	p.lb += -.1 * coil + .15 * stomp + .1 * ks + .2 * slam; p.rb += -.1 * coil + .15 * stomp + .1 * ks + .2 * slam
	p.tail += .4 * coil * math.sin(age * 18) + .4 * stomp + .5 * rear + .5 * ks + .6 * slam + .4 * settle * math.sin(age * 8)
	p.flair += .3 * coil + .35 * stomp + .5 * rear + .4 * ks + .6 * slam
end
-- the whole pose eases out to idle over 1.85 to 2.55 s (no hard cut at the end of the slam); pin releases only once it is gone
function poses.Leafage(p, age)
	if age >= 2.6 then return end
	local o = {}
	for k, v in p do if type(v) == "number" then o[k] = v end end
	rawLeafage(p, age)
	local f = 1 - sm((age - 1.85) / .7)
	for k, v in o do local n = p[k]; if type(n) == "number" then p[k] = v + (n - v) * f end end
	if f > .02 then p.pin = 1 end
end
-- The foe being hit by the volley: seven quick slash recoils (alternating sides, getting pushed back), a heavy knockback hop on the last leaf, a wobble while the garden grows, then a smooth recovery. Spans 1.7 s (the presentation passes duration 1.7 for this kind).
function poses.leafageHit(p, t, critical)
	local s = t * 1.7
	local function k(a, tau) if s < a then return 0 end local d = s - a; return (1 - math.exp(-d * 50)) * math.exp(-d / (tau or .1)) end
	local sum, alt = 0, 0
	for i = 1, 6 do local kk = k((i - 1) * .09, .1); sum += kk; alt += kk * ((i % 2 == 0) and -1 or 1) end
	local big = k(.54, .34)
	local push = sm(s / .55) * (1 - sm((s - .9) / .6))
	local hop = math.sin(math.clamp((s - .54) / .5, 0, 1) * math.pi)
	local wob = (s > .6) and math.sin(s * 14) * math.exp(-(s - .6) / .35) or 0
	local fade = 1 - sm((s - 1.3) / .4)
	local g = (critical and 1.15 or 1) * fade
	p.forward -= (.05 * sum + .16 * big + .07 * push) * g
	p.head += (.3 * sum + .5 * big + .12 * push) * g
	p.pitch += (.14 * sum + .3 * big) * g
	p.roll += (.1 * alt + .25 * big + .12 * wob) * g
	p.twist += (.22 * alt + .1 * wob) * g
	p.look += (.2 * alt + .25 * wob) * g
	p.lift += (.04 * sum + .2 * hop) * g
	p.squash -= (.04 * sum + .1 * big) * g
	p.lf += (.35 * sum + .5 * big) * g; p.rf += (.3 * sum + .45 * big) * g
	p.ear -= (.4 * sum + .5 * big) * g
	p.tail -= (.35 * sum + .5 * big + .2 * wob) * g
	p.gill += (.3 * sum + .4 * big) * g; p.jaw += (.12 * sum + .2 * big) * g
	p.pin = .38 - .23 * hop * fade
end
return poses
