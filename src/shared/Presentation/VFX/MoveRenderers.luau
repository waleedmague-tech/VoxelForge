local rush = {
	module = "RushBonk", -- cute Rush (2026-12-01); old ghost wolf: FoxRushVoxelWolf
	context = "rush",
	ownSound = true,
}
local rushPlain = {
	module = "RushPlain", -- shared plain Rush for every species (2026-12-01)
	context = "rush",
	ownSound = true,
}
local howl = {
	module = "HowlRoar", -- shared Howl (2026-12-01): same for every species
	context = "flare",
	ownSound = true,
	requireResult = true,
	targetFoe = true, -- self-class move whose VFX hits the foe
}
local flare = {
	module = "FlareBreath",
	context = "flare", -- mouth origin, target chest, hit flag, source/target models
	requireResult = true,
}
local gust = {
	module = "GaleCycloneGust",
	context = "flare", -- source/target ground, heights, hit flag
	requireResult = true,
}
local brace = {
	module = "BraceShield",
	context = "flare", -- self move: target = own chest/ground
	ownSound = true, -- renderer plays its own VoxelMoveSFX defs; skip the generic cue sheet
	requireResult = true,
}
local harden = {
	module = "HardenIron", -- shared Harden (2026-12-02)
	context = "flare", -- self move
	ownSound = true,
	requireResult = true,
}
local hasten = {
	module = "HastenWind", -- shared Hasten (2026-12-02)
	context = "flare", -- self move
	ownSound = true,
	requireResult = true,
}
local spore = {
	module = "SporeLullaby", -- shared Spore (2026-12-02)
	context = "flare", -- mouth origin, target chest, hit flag
	ownSound = true,
	requireResult = true,
}
local root = {
	module = "RootDrain", -- leaf tier 2 (2026-12-02)
	context = "flare",
	ownSound = true,
	requireResult = true,
}
local thornwhip = {
	module = "ThornwhipLash", -- leaf tier 3 (2026-12-03), library + custom flipbooks test
	context = "flare",
	ownSound = true,
	requireResult = true,
}
local leafage = {
	module = "LeafageFlick", -- leaf tier 1 (2026-12-03)
	context = "flare",
	ownSound = true,
	requireResult = true,
}
local verdantstorm = {
	module = "VerdantStormCyclone", -- leaf tier 4 (2026-12-03)
	context = "flare",
	ownSound = true, -- stampede SFX pass done 2026-12-03 (cues in the renderer's SOUND block)
	requireResult = true,
}
local cinder = {
	module = "CinderBarrage", -- ember tier 3 (2026-12-03)
	context = "flare",
	ownSound = true, -- SFX pass 2026-12-03 (cues in the renderer's SFX block)
	requireResult = true,
}
local inferno = {
	module = "Inferno", -- ember tier 4 (2026-12-04)
	context = "flare",
	ownSound = true, -- SFX pass comes after VFX approval
	requireResult = true,
}
local splashjet = {
	module = "SplashJet", -- tide tier 1 (2026-12-06), bubble gun
	context = "flare",
	ownSound = true, -- SFX pass comes after VFX approval
	requireResult = true,
}
local ripple = {
	module = "Ripple", -- tide tier 2 (2026-12-06), ring-waves + whirlpool + lotus ripple
	context = "flare",
	ownSound = true, -- SFX pass comes after VFX approval
	requireResult = true,
}
local riptide = {
	module = "Riptide", -- tide tier 3 (2026-12-07), rip current + whirlpool
	context = "flare",
	ownSound = true, -- SFX pass comes after VFX approval
	requireResult = true,
}
local mend = {
	module = "MendBloom",
	context = "flare", -- self move
	ownSound = true,
	requireResult = true,
}
local ember = {
	module = "EmberMove",
	context = "flare", -- mouth origin, target chest, hit flag
	requireResult = true,
}
return {
	Fox = { Rush = rush, Ember = ember, Flare = flare, Gust = gust, Brace = brace, Mend = mend },
	Sunflare = { Rush = rush, Ember = ember, Flare = flare, Gust = gust, Brace = brace, Mend = mend },
	["*"] = { Rush = rushPlain, Brace = brace, Mend = mend, Howl = howl, Harden = harden, Hasten = hasten, Spore = spore, Root = root, Thornwhip = thornwhip, Leafage = leafage, VerdantStorm = verdantstorm, CinderBarrage = cinder, Inferno = inferno, SplashJet = splashjet, Ripple = ripple, Riptide = riptide }, -- shared moves every species uses unless it has its own variant
	Kitelet = { Gust = gust },
	Rivercrest = { Gust = gust },
	Brookfin = { Gust = gust },
}
