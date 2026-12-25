-- Spore "Lullaby": one flowing performance (no key stops). Beat Spore = {.60,.95,2.9} (AnimationCatalog): total 4.45 s, ends relaxed.
-- bow the crown and quiver (gathering spores) -> a quick head shake that shakes the cloud out of the antlers (.62) -> proud settle with a gentle sway while the foe dozes.
local function sm(u) u = math.clamp(u, 0, 1); return u * u * (3 - 2 * u) end
local function env(a, b, c, d, t) return sm((t - a) / (b - a)) * (1 - sm((t - c) / (d - c))) end
local poses = {}
function poses.Spore(p, age)
	if age >= 6.25 then return end
	local coil = env(0, .95, 1.01, 1.17, age)
	local shake = env(.97, 1.11, 1.55, 1.95, age)
	local settle = env(1.65, 2.35, 5.25, 6.25, age)
	local breath = math.sin(age * 2.3)
	p.squash += -.1 * coil + .035 * shake * math.sin(age * 24) + .02 * settle * breath
	p.lift += -.03 * coil + .02 * shake * math.abs(math.sin(age * 12)) + .01 * settle * math.abs(breath)
	p.pitch += .1 * coil - .06 * shake + .03 * settle
	p.forward += -.02 * coil + .03 * shake
	p.twist += math.sin(age * 12) * .07 * shake + math.sin(age * 1.7) * .03 * settle
	p.roll += math.sin(age * 12 + 1) * .05 * shake + math.sin(age * 1.7 + 1) * .02 * settle
	p.head += .3 * coil + .1 * shake + .06 * settle * breath
	p.look += math.sin(age * 25) * .5 * shake + math.sin(age * 1.4) * .1 * settle
	p.ear += -.25 * coil + .35 * shake + .1 * settle * math.sin(age * 4)
	p.lf += .15 * coil; p.rf += .15 * coil; p.lb += -.12 * coil; p.rb += -.12 * coil
	p.tail += .25 * coil * math.sin(age * 30) + .5 * shake * math.sin(age * 15) + .3 * settle * math.sin(age * 5)
	p.flair += .35 * shake + .15 * settle
	p.pin = 1
end
return poses
