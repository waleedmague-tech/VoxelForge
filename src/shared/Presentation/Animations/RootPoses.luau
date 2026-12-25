-- Root "Thornbind": anticipation crouch with a shiver, a hard stamp that drives roots into the ground, a held pull while the life flows in (heaving breath, pulses at the squeeze), a bloom rise when it heals, then a smooth settle. Beat Root = {.5,.5,2.2} (3.2 s).
local function sm(u) u = math.clamp(u, 0, 1); return u * u * (3 - 2 * u) end
local function env(a, b, c, d, t) return sm((t - a) / (b - a)) * (1 - sm((t - c) / (d - c))) end
local poses = {}
function poses.Root(p, age)
	if age >= 3.2 then return end
	local coil = env(0, .42, .46, .56, age)
	local pop = env(.36, .46, .5, .56, age)
	local stamp = env(.46, .54, .6, .95, age)
	local pull = env(.62, 1.0, 2.1, 2.7, age)
	local pulse = env(1.5, 1.6, 1.64, 1.95, age)
	local bloom = env(2.05, 2.3, 2.6, 3.1, age)
	local settle = env(2.6, 2.9, 3.0, 3.2, age)
	local shiver = math.sin(age * 42) * coil * .5
	local breath = math.sin(age * 6.5) * pull
	p.squash += -.2 * coil + .09 * stamp - .08 * pulse + .035 * breath + .07 * bloom
	p.lift += -.07 * coil + .09 * pop - .03 * stamp - .02 * pulse + .06 * bloom
	p.pitch += .22 * coil - .2 * stamp - .07 * pull + .1 * pulse - .05 * bloom
	p.forward += -.05 * coil + .1 * stamp + .02 * pull - .03 * pulse
	p.twist += .05 * math.sin(age * 3) * pull
	p.roll += shiver * .06 + .04 * math.sin(age * 4) * pull
	p.head += .35 * coil - .25 * stamp + .15 * pull + .25 * bloom
	p.look += math.sin(age * 5) * .1 * pull
	p.ear += -.3 * coil + .35 * stamp + .15 * pull * math.sin(age * 5) + .3 * bloom
	p.lf += .3 * coil - .45 * stamp + .08 * breath; p.rf += .3 * coil - .45 * stamp + .08 * breath
	p.lb += -.15 * coil + .15 * stamp; p.rb += -.15 * coil + .15 * stamp
	p.tail += .5 * coil + .5 * stamp * math.sin(age * 20) + .25 * pull * math.sin(age * 5) + .5 * bloom * math.sin(age * 8)
	p.flair += .35 * stamp + .2 * pull + .6 * bloom
	p.pin = 1
	p.squash += .02 * settle * math.sin(age * 3)
end
return poses
