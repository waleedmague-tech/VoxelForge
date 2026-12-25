-- Thornwhip: a full performance. Crouch and shiver while the charge builds (a stomp on each ground pulse), rear up, five lashes with body, head and twist driving each one,
-- a huge rear-up and slam for the finisher, a hold while the vines and jaws work, a head jerk on the bite, then victory hops, a proud pose and a smooth settle. 4.3 s total.
local function sm(u) u = math.clamp(u, 0, 1); return u * u * (3 - 2 * u) end
local function env(a, b, c, d, t) return sm((t - a) / (b - a)) * (1 - sm((t - c) / (d - c))) end
local function kick(a, age, tau) if age < a then return 0 end local d = age - a; return (1 - math.exp(-d * 40)) * math.exp(-d / (tau or .12)) end
local OLD = {0, 1.12, 1.30, 1.46, 1.68, 1.82, 2.55, 4.3}
local NEW = {0, 1.4, 1.95, 2.45, 3.1, 3.6, 4.6, 6.35}
local function remap(age)
	for i = 2, #NEW do
		if age <= NEW[i] then local u = (age - NEW[i - 1]) / (NEW[i] - NEW[i - 1]); return OLD[i - 1] + u * (OLD[i] - OLD[i - 1]) end
	end
	return age
end
local poses = {}
function poses.Thornwhip(p, age)
	if age >= 6.35 then return end
	age = remap(age)
	-- charge (0 - 1.1)
	local coil = env(0, .3, 1.0, 1.12, age)
	local shiver = math.sin(age * 46) * env(.1, .5, 1.0, 1.1, age)
	local stomp = kick(.35, age, .14) + kick(.65, age, .14) + kick(.95, age, .14)
	local rear1 = env(.85, 1.08, 1.14, 1.4, age)
	-- lashes: each hit kicks body + head + twist
	local k1, k2, k3, k4, k5 = kick(1.12, age, .2), kick(1.30, age, .16), kick(1.46, age, .16), kick(1.68, age, .16), kick(1.82, age, .18)
	local low = env(1.55, 1.68, 1.9, 2.1, age)
	-- finisher
	local rear2 = env(1.95, 2.45, 2.52, 2.62, age)
	local slam = kick(2.55, age, .3)
	local hold = env(2.5, 2.8, 3.25, 3.5, age)
	local bite = kick(3.3, age, .15)
	local hop = kick(3.5, age, .16) + kick(3.78, age, .16)
	local proud = env(3.4, 3.8, 4.0, 4.3, age)
	local breath = math.sin(age * 6.5)
	p.squash += -.2 * coil + .06 * stomp - .06 * rear1 - .12 * low - .08 * rear2 + .12 * slam + .03 * hold * breath + .05 * hop - .05 * k1 + .04 * bite
	p.lift += -.08 * coil + .1 * stomp + .22 * rear1 + .05 * (k1 + k2 + k3) + .3 * rear2 - .1 * slam + .12 * hop + .08 * proud
	p.pitch += .22 * coil + .45 * rear1 - .3 * k1 - .12 * k2 - .12 * k3 - .1 * (k4 + k5) + .5 * rear2 - .5 * slam - .08 * hold + .12 * proud - .08 * bite
	p.forward += -.05 * coil + .12 * k1 + .06 * (k2 + k3) + .08 * (k4 + k5) - .06 * rear2 + .24 * slam - .05 * proud
	p.twist += .45 * k2 - .45 * k3 + .3 * k4 - .3 * k5 + .12 * math.sin(age * 3) * hold + .1 * math.sin(age * 2) * proud
	p.roll += shiver * .06 + .2 * k4 - .2 * k5 + .12 * (k2 - k3) + .06 * math.sin(age * 4) * hold
	p.head += .35 * coil - .55 * k1 - .35 * (k2 + k3 + k4 + k5) + .45 * rear2 - .5 * slam + .25 * bite + .2 * proud + .1 * hold * breath
	p.look += .45 * (k2 - k3) + .35 * (k5 - k4) + math.sin(age * 5) * .1 * hold + math.sin(age * 22) * .4 * bite + math.sin(age * 2.4) * .12 * proud
	p.ear += -.35 * coil + .4 * stomp + .35 * (k1 + k2 + k3) + .3 * rear2 + .4 * slam + .3 * proud + .15 * hold * math.sin(age * 5)
	p.lf += .3 * coil - .45 * stomp + .8 * rear1 - .3 * k1 + .9 * rear2 - .6 * slam + .3 * hop; p.rf += .3 * coil - .45 * stomp + .8 * rear1 - .3 * k1 + .9 * rear2 - .6 * slam + .3 * hop
	p.lb += -.15 * coil + .2 * stomp - .2 * rear1 + .15 * k1 - .2 * rear2 + .25 * slam; p.rb += -.15 * coil + .2 * stomp - .2 * rear1 + .15 * k1 - .2 * rear2 + .25 * slam
	p.tail += .5 * coil * math.sin(age * 18) + .5 * stomp + .6 * (k1 + k2 + k3 + k4 + k5) + .8 * rear2 + .6 * hold * math.sin(age * 8) + .8 * proud * math.sin(age * 9)
	p.flair += .35 * stomp + .5 * (k1 + k2 + k3) + .6 * rear2 + .7 * slam + .3 * hold + .6 * proud
	p.pin = 1
end
return poses
