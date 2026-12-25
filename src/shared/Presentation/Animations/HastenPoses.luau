-- Hasten "Slipstream": a continuous, flowing performance (no key stops). Beat Hasten = {.60,.15,2.2}: total 2.95 s, ends fully relaxed so nothing snaps.
-- coil (quivering crouch) -> release (.6) -> fast scamper in place with the head tracking the afterimages circling it -> skid and hop at the pop (1.85)
-- -> proud wag that damps out smoothly to idle by 2.9.
local function sm(u) u = math.clamp(u, 0, 1); return u * u * (3 - 2 * u) end
local function env(a, b, c, d, t) return sm((t - a) / (b - a)) * (1 - sm((t - c) / (d - c))) end
local poses = {}
function poses.Hasten(p, age)
	if age >= 2.95 then return end
	local coil = env(0, .45, .54, .68, age)                       -- crouch builds, releases fast
	local anti = env(.0, .12, .12, .3, age) * (1 - coil)           -- tiny pre-dip
	local run = env(.56, .74, 1.5, 1.88, age)                     -- scamper
	local pop = math.exp(-((age - 1.9) / .13) ^ 2)                -- hop at the pop
	local settle = env(1.86, 2.12, 2.2, 2.95, age)                -- proud, damped wag
	local tail = age * 1
	-- body
	p.squash += -.17 * coil + .05 * run * math.sin(age * 28) + .07 * pop - .03 * anti
	p.lift += -.055 * coil + run * (.03 + .035 * math.abs(math.sin(age * 15))) + .15 * pop + .02 * settle * math.abs(math.sin(age * 8))
	p.pitch += -.13 * coil + .15 * run - .12 * pop + .05 * settle
	p.forward += -.035 * coil + .03 * run - .02 * pop
	p.twist += math.sin(age * 7.2) * .13 * run + math.sin(age * 40) * .025 * coil * (age > .15 and 1 or 0)
	p.roll += math.sin(age * 7.2 + 1.2) * .08 * run + math.sin(age * 9) * .03 * settle
	p.side += math.sin(age * 7.2 + .6) * .02 * run
	-- head and ears
	p.head += -.14 * coil + .10 * run + .14 * pop + .08 * settle * math.sin(age * 6)
	p.look += math.sin(age * 7.2 + .4) * .5 * run + math.sin(age * 3.5) * .12 * settle
	p.ear += -.32 * coil + .42 * run + .5 * pop + .1 * settle * math.sin(age * 5)
	-- legs: bent in the coil, a blur of alternating paws while it runs
	local g = math.sin(age * 34)
	p.lf += .22 * coil + .38 * g * run
	p.rf += .22 * coil - .38 * g * run
	p.lb += -.2 * coil - .3 * math.sin(age * 34 + .6) * run
	p.rb += -.2 * coil + .3 * math.sin(age * 34 + .6) * run
	p.lf += .3 * pop; p.rf += .3 * pop
	-- tail: tense quiver, streams back with a flutter, fluffs on the hop, then a happy damped wag
	p.tail += .3 * coil * math.sin(age * 46) - .15 * coil + run * (.5 + .22 * math.sin(age * 19)) + .35 * pop + .42 * settle * math.sin(age * 12) * (1 - sm((age - 2.4) / .55))
	p.flair += .5 * run + .75 * pop + .2 * settle
	p.wing += .5 * run + .7 * pop
	p.pin = 1 - math.clamp(p.lift / .06, 0, 1) * .85
end
return poses
