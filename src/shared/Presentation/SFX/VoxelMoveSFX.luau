--!strict
-- Voxel World move sounds on LihFolkSFX (lihfolk-sfx skill + the Voxel World envelope extension). Client only.
-- Every take: custom ElevenLabs sounds made for this game (v3, 2026-11-30). Manifest: vault Move SFX Method/audio-manifest.md.
--
-- v2 (2026-11-30, after "delayed, empty, no fades, some terrible, wrong endings"):
-- * Every take was MEASURED in Studio (PlaybackLoudness each frame): onset (first > 10 % of max), peak (loudest),
--   end (last > 6 %), max loudness. Values in the TAKES table. Many takes have long lead-ins (Fire Whoosh 1 peaks
--   at 2.23 s, Air Fingers at 1.15 s): starting them on the action made them land 0.2 - 2 s late.
-- * `startAt` skips the dead lead-in, `peak` + def `align` make every layer's loudest moment land ON the action
--   (renderers start the def `leadOf(name)` early), `duration` + `fadeOut` end each layer where the visual ends
--   with a smooth release, `fadeIn` swells beds and builds.
-- * Volume = 150 / measured max * mix level, so takes of different loudness sit right in the mix.
-- * Many more small layers: crackle beds, hiss, pebbles, sizzles, tornado whooshes, a tiny cute exhale.
-- * Retired (likely "terrible"): Bellows (mechanical pump), Rope Swirl as a lead layer, pitched-up body falls.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SFX = require(ReplicatedStorage:WaitForChild("LihFolkSFX"))
-- one ready voice per take (preload) + room for overlaps: Ember + Flare use 23 takes
SFX.Config.maxVoices = math.max(SFX.Config.maxVoices, if SFX.Config.maxVoices <= 16 then 32 else 48)

local R = NumberRange.new
local function id(n: number): string return "rbxassetid://" .. n end

local EL = "ElevenLabs sound effects (generated for this game, owned by the user), uploaded privately to the Voxel World group 2026-11-30: "
local function G(n: number, name: string, vol: number, o: { [string]: any }?): any
	local layer: { [string]: any } = { ids = { id(n) }, source = EL .. name, volume = vol, volumeJitter = 0.06, pitch = R(0.97, 1.03) }
	for k, v in (o or {}) do layer[k] = v end
	return layer
end
local NONE = { layers = {} } -- slot kept so renderer timelines still work; covered by the new takes

-- v3 (2026-11-30): every take is a custom ElevenLabs sound (one per action, attack at the file start).
local Defs: { [string]: any } = {
	-- v10 (2026-12-01): the user's detailed per-sound prompts, sent as written, trimmed to a hard attack (25 % of peak), silence trimmed off both ends, every file peak-normalised (-1 dBFS), mono.
	------------------------------------------------------------------ Ember
	EmberIgnite = { priority = 2, rolloff = "ability", layers = { G(0, "E1 ignite", .6) } },
	EmberCrackle = { priority = 2, rolloff = "ability", layers = { G(0, "E2 charge (swells into the spit)", .55, { fadeIn = .1 }) } },
	EmberHiss = NONE,
	EmberCharge = NONE,
	EmberSpit = { priority = 3, rolloff = "ability", layers = { G(0, "E3 spit", .75) } },
	EmberImpact = { priority = 4, rolloff = "ability", layers = { G(0, "E4 impact", .9) } },
	EmberBurn = { priority = 1, rolloff = "ability", layers = { G(0, "E5 burn", .4) } },
	------------------------------------------------------------------ Flare
	FlareCrouch = NONE,
	FlareSpin = { priority = 3, rolloff = "ability", choke = true, layers = { G(0, "F1 spin", .6) } },
	FlareLand = { priority = 2, rolloff = "ability", layers = { G(0, "F2 land", .5) } },
	FlareInhale = { priority = 3, rolloff = "ability", layers = { G(0, "F3 inhale", .55) } },
	FlareHeat = NONE,
	FlareRoar = { priority = 4, rolloff = "ability", layers = { G(0, "F4 breath", .85) } },
	FlareStream = { priority = 2, rolloff = "ability", layers = { G(0, "F4 breath (stream refill)", .6, { pitch = R(.9, .95) }) } },
	FlareSplash = { priority = 3, rolloff = "ability", layers = { G(0, "F5 splash", .7) } },
	FlarePath = NONE,
	FlareBurn = { priority = 1, rolloff = "ability", layers = { G(0, "F8 burn", .4) } },
	FlareFinal = { priority = 4, rolloff = "ability", layers = { G(0, "F7 final blast", 1) } },
	------------------------------------------------------------------ Brace (approved-style prompts, 2026-12-01)
	BracePlant = { priority = 2, rolloff = "ability", layers = { G(0, "B1 plant", .5) } },
	BraceGather = { priority = 2, rolloff = "ability", layers = { G(0, "B2 gather", .55) } },
	BracePop = { priority = 4, rolloff = "ability", layers = { G(0, "B3 shield pop", .9) } },
	BraceRipple = { priority = 3, rolloff = "ability", layers = { G(0, "B4 ripple", .7) } },
	BraceShimmer = { priority = 1, rolloff = "ability", layers = { G(0, "B5 jelly shimmer", .5) } },
	BraceVanish = { priority = 3, rolloff = "ability", layers = { G(0, "B6 vanish", .7) } },
	------------------------------------------------------------------ Mend (approved-style prompts, 2026-12-01)
	MendCurl = { priority = 2, rolloff = "ability", layers = { G(0, "M1 curl", .5) } },
	MendSwirl = { priority = 2, rolloff = "ability", layers = { G(0, "M2 petal swirl", .6) } },
	MendSwirl2 = { priority = 1, rolloff = "ability", layers = { G(0, "M2 petal swirl (2nd pass)", .45, { pitch = R(1.05, 1.1) }) } },
	MendFlower = { priority = 3, rolloff = "ability", layers = { G(0, "M3 flower forms", .7) } },
	MendBloom = { priority = 4, rolloff = "ability", layers = { G(0, "M4 bloom", .85) } },
	MendRain = { priority = 2, rolloff = "ability", layers = { G(0, "M5 healing sparkle rain", .6) } },
	MendHeart = { priority = 3, rolloff = "ability", layers = { G(0, "M6 heart pop", .75) } },
	------------------------------------------------------------------ Rush (approved-style prompts, 2026-12-01)
	RushWiggle = { priority = 2, rolloff = "ability", layers = { G(0, "R1 butt wiggle", .55) } },
	RushCharge = { priority = 2, rolloff = "ability", layers = { G(0, "R7 pure energy charge (plain)", .55) } },
	RushDash = { priority = 3, rolloff = "ability", layers = { G(0, "R2 zoom", .7) } },
	RushBonk = { priority = 4, rolloff = "ability", layers = { G(0, "R3 bonk", .85) } },
	RushOrb = { priority = 3, rolloff = "ability", layers = { G(0, "R8 tail orb", .6) } },
	RushBurst = { priority = 4, rolloff = "ability", layers = { G(0, "R9 orb burst", .75) } },
	RushDizzy = { priority = 2, rolloff = "ability", layers = { G(0, "R4 dizzy stars", .5) } },
	RushFlip = { priority = 2, rolloff = "ability", layers = { G(0, "R5 backflip", .55) } },
	RushLand = { priority = 2, rolloff = "ability", layers = { G(0, "R6 land", .55) } },
	-- Fox/Sunflare fire variant of Rush (RushBonk): its own warm charge + bed; the shared RushPlain uses the neutral Rush* takes
	FoxRushWiggle = { priority = 2, rolloff = "ability", layers = { G(0, "R1 butt wiggle (fox)", .55) } },
	FoxRushCharge = { priority = 2, rolloff = "ability", layers = { G(0, "R7 warm tail charge (fox)", .55) } },
	FoxRushBed = { priority = 1, rolloff = "ability", layers = { G(0, "bed fox rush", .3, { fadeIn = .15 }) } },
	FlareProud = { priority = 2, rolloff = "ability", layers = { G(0, "F9 proud puff", .45) } },
	------------------------------------------------------------------ v12 move beds: one continuous soft layer under each whole move ties the beats into one sound
	EmberBed = { priority = 1, rolloff = "ability", layers = { G(0, "bed ember", .3, { fadeIn = .15 }) } },
	FlareBed = { priority = 1, rolloff = "ability", layers = { G(0, "bed flare", .3, { fadeIn = .15 }) } },
	------------------------------------------------------------------ Howl (shared support move, 2026-12-01)
	HowlCharge = { priority = 2, rolloff = "ability", layers = { G(0, "H1 charge", 1) } },
	HowlInhale = { priority = 2, rolloff = "ability", layers = { G(0, "H2 inhale", 1) } },
	HowlRoar = { priority = 4, rolloff = "ability", layers = { G(0, "H3 howl", 1) } },
	HowlHit = { priority = 3, rolloff = "ability", layers = { G(0, "H4 hit", 1) } },
	HowlFear = { priority = 2, rolloff = "ability", layers = { G(0, "H5 fear", 1) } },
	HowlDown = { priority = 3, rolloff = "ability", layers = { G(0, "H6 down", 1) } },
	HowlClash = { priority = 3, rolloff = "ability", layers = { G(0, "H7 sword clash", 1) } },
	HowlBed = { priority = 1, rolloff = "ability", layers = { G(0, "bed howl", 1, { fadeIn = .15 }) } },
	BraceBed = { priority = 1, rolloff = "ability", layers = { G(0, "bed brace", .3, { fadeIn = .15 }) } },
	------------------------------------------------------------------ Harden (shared support move, 2026-12-02)
	HardenSweep = { priority = 2, rolloff = "ability", layers = { G(0, "H1 sweep", 1) } },
	HardenLock = { priority = 4, rolloff = "ability", layers = { G(0, "H2 lock", 1) } },
	HardenPylons = { priority = 3, rolloff = "ability", layers = { G(0, "H3 pylons", 1) } },
	HardenPlates = { priority = 2, rolloff = "ability", layers = { G(0, "H4 plates", 1) } },
	HardenGlints = { priority = 2, rolloff = "ability", layers = { G(0, "H5 glints", 1) } },
	HardenIcon = { priority = 3, rolloff = "ability", layers = { G(0, "H6 icon", 1) } },
	HardenMelt = { priority = 3, rolloff = "ability", layers = { G(0, "H7 melt", 1) } },
	HardenBed = { priority = 1, rolloff = "ability", layers = { G(0, "bed harden", 1, { fadeIn = .15 }) } },
	------------------------------------------------------------------ Hasten (shared air support move, 2026-12-02)
	HastenGather = { priority = 2, rolloff = "ability", layers = { G(0, "S1 gather", 1) } },
	HastenZip = { priority = 4, rolloff = "ability", layers = { G(0, "S2 zip", 1) } },
	HastenRun = { priority = 2, rolloff = "ability", layers = { G(0, "S3 run", 1) } },
	HastenDizzy = { priority = 2, rolloff = "ability", layers = { G(0, "S4 dizzy", 1) } },
	HastenPop = { priority = 3, rolloff = "ability", layers = { G(0, "S5 pop", 1) } },
	HastenIcon = { priority = 3, rolloff = "ability", layers = { G(0, "S6 icon", 1) } },
	HastenShake = { priority = 3, rolloff = "ability", layers = { G(0, "S7 shake", 1) } },
	HastenBed = { priority = 1, rolloff = "ability", layers = { G(0, "bed hasten", 1, { fadeIn = .15 }) } },
	------------------------------------------------------------------ Spore (shared leaf move that puts the foe to sleep, 2026-12-02)
	SporeGrow = { priority = 2, rolloff = "ability", layers = { G(0, "P1 grow", 1) } },
	SporeEnergy = { priority = 2, rolloff = "ability", layers = { G(0, "P2 energy", 1) } },
	SporeShake = { priority = 4, rolloff = "ability", layers = { G(0, "P3 shake", 1) } },
	SporeGust = { priority = 3, rolloff = "ability", layers = { G(0, "P4 gust", 1) } },
	SporeInhale = { priority = 3, rolloff = "ability", layers = { G(0, "P5 inhale", 1) } },
	SporeShrooms = { priority = 2, rolloff = "ability", layers = { G(0, "P6 shrooms", 1) } },
	SporeMoon = { priority = 3, rolloff = "ability", layers = { G(0, "P7 moon", 1) } },
	SporeFlop = { priority = 3, rolloff = "ability", layers = { G(0, "P8 flop", 1) } },
	SporeZzz = { priority = 2, rolloff = "ability", layers = { G(0, "P9 zzz", 1) } },
	SporeWake = { priority = 3, rolloff = "ability", layers = { G(0, "P10 wake", 1) } },
	SporeBed = { priority = 1, rolloff = "ability", layers = { G(0, "bed spore", 1, { fadeIn = .15 }) } },
	------------------------------------------------------------------ Root (leaf tier 2 drain, 2026-12-03)
	RootGather = { priority = 2, rolloff = "ability", layers = { G(0, "R01 gather", 1) } },
	RootCoil = { priority = 2, rolloff = "ability", layers = { G(0, "R02 coil", 1) } },
	RootStamp = { priority = 4, rolloff = "ability", layers = { G(0, "R03 stamp", 1) } },
	RootCrackRun = { priority = 3, rolloff = "ability", layers = { G(0, "R04 crackrun", 1) } },
	RootSprout = { priority = 2, rolloff = "ability", layers = { G(0, "R05 sprout", 1) } },
	RootFlowerPop = { priority = 2, rolloff = "ability", layers = { G(0, "R06 flowerpop", 1) } },
	RootCageSlam = { priority = 4, rolloff = "ability", layers = { G(0, "R07 cageslam", 1) } },
	RootFlinch = { priority = 3, rolloff = "ability", layers = { G(0, "R08 flinch", 1) } },
	RootCreak = { priority = 2, rolloff = "ability", layers = { G(0, "R09 creak", 1) } },
	RootSqueezeSlam = { priority = 4, rolloff = "ability", layers = { G(0, "R10 squeezeslam", 1) } },
	RootSapStart = { priority = 3, rolloff = "ability", layers = { G(0, "R11 sapstart", 1) } },
	RootDrainFlow = { priority = 2, rolloff = "ability", layers = { G(0, "R12 drainflow", 1) } },
	RootArrive = { priority = 2, rolloff = "ability", layers = { G(0, "R13 arrive", 1) } },
	RootBloomBurst = { priority = 4, rolloff = "ability", layers = { G(0, "R14 bloomburst", 1) } },
	RootWilt = { priority = 2, rolloff = "ability", layers = { G(0, "R15 wilt", 1) } },
	RootSinkRumble = { priority = 2, rolloff = "ability", layers = { G(0, "R16 sinkrumble", 1) } },
	RootSettle = { priority = 2, rolloff = "ability", layers = { G(0, "R17 settle", 1) } },
	RootHeave = { priority = 2, rolloff = "ability", layers = { G(0, "R18 heave", 1) } },
	RootBed = { priority = 1, rolloff = "ability", layers = { G(0, "bed root2", 1, { fadeIn = .15 }) } },
	ThRoots = { priority = 2, rolloff = "ability", layers = { G(0, "T01 roots", 1) } },
	ThCore = { priority = 2, rolloff = "ability", layers = { G(0, "T02 core", 1) } },
	ThPulse = { priority = 3, rolloff = "ability", layers = { G(0, "T03 pulse", 1) } },
	ThLaunch = { priority = 3, rolloff = "ability", layers = { G(0, "T04 launch", 1) } },
	ThWind = { priority = 2, rolloff = "ability", layers = { G(0, "T05 wind", 1) } },
	ThCrack = { priority = 4, rolloff = "ability", layers = { G(0, "T06 crack", 1) } },
	ThSweep = { priority = 3, rolloff = "ability", layers = { G(0, "T07 sweep", 1) } },
	ThWindBig = { priority = 3, rolloff = "ability", layers = { G(0, "T08 windbig", 1) } },
	ThCrackBig = { priority = 4, rolloff = "ability", layers = { G(0, "T09 crackbig", 1) } },
	ThThornStick = { priority = 2, rolloff = "ability", layers = { G(0, "T10 thornstick", 1) } },
	ThFlinch = { priority = 3, rolloff = "ability", layers = { G(0, "T11 flinch", 1) } },
	ThSpikes = { priority = 3, rolloff = "ability", layers = { G(0, "T12 spikes", 1) } },
	ThRing = { priority = 3, rolloff = "ability", layers = { G(0, "T13 ring", 1) } },
	ThBurst = { priority = 3, rolloff = "ability", layers = { G(0, "T14 burst", 1) } },
	ThHelix = { priority = 2, rolloff = "ability", layers = { G(0, "T15 helix", 1) } },
	ThSqueeze = { priority = 3, rolloff = "ability", layers = { G(0, "T16 squeeze", 1) } },
	ThSprout = { priority = 2, rolloff = "ability", layers = { G(0, "T17 sprout", 1) } },
	ThPillar = { priority = 2, rolloff = "ability", layers = { G(0, "T18 pillar", 1) } },
	ThVines = { priority = 4, rolloff = "ability", layers = { G(0, "T19 vines", 1) } },
	ThRoar = { priority = 3, rolloff = "ability", layers = { G(0, "T20 roar", 1) } },
	ThRain = { priority = 2, rolloff = "ability", layers = { G(0, "T21 rain", 1) } },
	ThTrapOpen = { priority = 3, rolloff = "ability", layers = { G(0, "T22 trapopen", 1) } },
	ThBite = { priority = 4, rolloff = "ability", layers = { G(0, "T23 bite", 1) } },
	ThTrapBurst = { priority = 4, rolloff = "ability", layers = { G(0, "T24 trapburst", 1) } },
	ThFade = { priority = 2, rolloff = "ability", layers = { G(0, "T25 fade", 1) } },
	ThPull = { priority = 3, rolloff = "ability", layers = { G(0, "T26 pull", 1) } },
	ThBed = { priority = 1, rolloff = "ability", layers = { G(0, "bed thornwhip", 1, { fadeIn = .15 }) } },
	LfMandala = { priority = 2, rolloff = "ability", layers = { G(0, "mandala", 1) } },
	LfPulse = { priority = 3, rolloff = "ability", layers = { G(0, "pulse", 1) } },
	LfGather = { priority = 2, rolloff = "ability", layers = { G(0, "gather", 1) } },
	LfSpinOut = { priority = 2, rolloff = "ability", layers = { G(0, "spinout", 1) } },
	LfCrown = { priority = 3, rolloff = "ability", layers = { G(0, "crown", 1) } },
	LfSats = { priority = 2, rolloff = "ability", layers = { G(0, "sats", 1) } },
	LfStorm = { priority = 2, rolloff = "ability", layers = { G(0, "storm", 1) } },
	LfZipA = { priority = 2, rolloff = "ability", layers = { G(0, "zipA", 1) } },
	LfZipB = { priority = 2, rolloff = "ability", layers = { G(0, "zipB", 1) } },
	LfZipC = { priority = 2, rolloff = "ability", layers = { G(0, "zipC", 1) } },
	LfHitA = { priority = 3, rolloff = "ability", layers = { G(0, "hitA", 1) } },
	LfHitB = { priority = 3, rolloff = "ability", layers = { G(0, "hitB", 1) } },
	LfHitC = { priority = 3, rolloff = "ability", layers = { G(0, "hitC", 1) } },
	LfHitBig = { priority = 4, rolloff = "ability", layers = { G(0, "hitbig", 1) } },
	LfFlinch = { priority = 3, rolloff = "ability", layers = { G(0, "flinch", 1) } },
	LfSparkle = { priority = 2, rolloff = "ability", layers = { G(0, "sparkle", 1) } },
	LfShock = { priority = 3, rolloff = "ability", layers = { G(0, "shock", 1) } },
	LfPillar = { priority = 3, rolloff = "ability", layers = { G(0, "pillar", 1) } },
	LfGrowA = { priority = 2, rolloff = "ability", layers = { G(0, "growA", 1) } },
	LfGrowB = { priority = 2, rolloff = "ability", layers = { G(0, "growB", 1) } },
	LfRain = { priority = 2, rolloff = "ability", layers = { G(0, "rain", 1) } },
	LfFade = { priority = 2, rolloff = "ability", layers = { G(0, "fade", 1) } },
	LfImpA = { priority = 3, rolloff = "ability", layers = { G(0, "impA", 1) } },
	LfImpB = { priority = 3, rolloff = "ability", layers = { G(0, "impB", 1) } },
	LfImpC = { priority = 3, rolloff = "ability", layers = { G(0, "impC", 1) } },
	LfImpBig = { priority = 4, rolloff = "ability", layers = { G(0, "impBig", 1) } },
	LfSlice = { priority = 2, rolloff = "ability", layers = { G(0, "slice", 1) } },
	LfBits = { priority = 2, rolloff = "ability", layers = { G(0, "bits", 1) } },
	LfPetals = { priority = 2, rolloff = "ability", layers = { G(0, "petals", 1) } },
	LfCrack = { priority = 3, rolloff = "ability", layers = { G(0, "groundcrack", 1) } },
	LfSeed = { priority = 2, rolloff = "ability", layers = { G(0, "seedtrail", 1) } },
	LfTrees = { priority = 2, rolloff = "ability", layers = { G(0, "trees", 1) } },
	LfPops = { priority = 2, rolloff = "ability", layers = { G(0, "flowerpops", 1) } },
	LfRise = { priority = 3, rolloff = "ability", layers = { G(0, "rise", 1) } },
	LfBoom = { priority = 4, rolloff = "ability", layers = { G(0, "boomtail", 1) } },
	LfWhirl = { priority = 2, rolloff = "ability", layers = { G(0, "whirl", 1) } },
	LfBed = { priority = 1, rolloff = "ability", layers = { G(0, "bed leafage", 1, { fadeIn = .15 }) } },
	-- Verdant Storm stampede pass (2026-12-03): new beats; charge / funnel / slam / finisher / garden beats reuse the Lf* takes
	VsMandala = { priority = 2, rolloff = "ability", layers = { G(0, "mandala", 1) } },
	VsHoofA = { priority = 2, rolloff = "ability", layers = { G(0, "VS01 hoofA", 1) } },
	VsHoofB = { priority = 2, rolloff = "ability", layers = { G(0, "VS02 hoofB", 1) } },
	VsHoofC = { priority = 2, rolloff = "ability", layers = { G(0, "VS03 hoofC", 1) } },
	VsLap = { priority = 2, rolloff = "ability", layers = { G(0, "VS04 lap", 1) } },
	VsRear = { priority = 2, rolloff = "ability", layers = { G(0, "VS05 rear", 1) } },
	VsRam = { priority = 4, rolloff = "ability", layers = { G(0, "VS06 ram", 1) } },
	VsFlyUp = { priority = 2, rolloff = "ability", layers = { G(0, "VS07 flyup", 1) } },
	VsSkid = { priority = 2, rolloff = "ability", layers = { G(0, "VS08 skid", 1) } },
	VsCrash = { priority = 3, rolloff = "ability", layers = { G(0, "VS09 crash", 1) } },
	VsGetUp = { priority = 2, rolloff = "ability", layers = { G(0, "VS10 getup", 1) } },
	VsStomp = { priority = 3, rolloff = "ability", layers = { G(0, "VS11 stomp", 1) } },
	VsBloomSlam = { priority = 4, rolloff = "ability", layers = { G(0, "VS12 bloomslam", 1) } },
	VsTendril = { priority = 2, rolloff = 'ability', layers = { G(0, 'VS13 tendril', 1) } },
	VsTreeUpA = { priority = 2, rolloff = 'ability', layers = { G(0, 'VS14 treeupA', 1) } },
	VsTreeUpB = { priority = 2, rolloff = 'ability', layers = { G(0, 'VS15 treeupB', 1) } },
	VsTreeOrbit = { priority = 2, rolloff = 'ability', layers = { G(0, 'VS16 treeorbit', 1) } },
	VsFunnel = { priority = 2, rolloff = 'ability', layers = { G(0, 'VS17 funnelgust', 1) } },
	VsRocks = { priority = 2, rolloff = 'ability', layers = { G(0, 'VS18 rocks', 1) } },
	VsHalo = { priority = 2, rolloff = 'ability', layers = { G(0, 'VS19 halo', 1) } },
	VsRing = { priority = 2, rolloff = 'ability', layers = { G(0, 'VS20 ringpulse', 1) } },
	VsGlint = { priority = 2, rolloff = 'ability', layers = { G(0, 'VS21 antlerglint', 1) } },
	VsLeafTrail = { priority = 2, rolloff = 'ability', layers = { G(0, 'VS22 leaftrail', 1) } },
	VsFlyTrail = { priority = 2, rolloff = 'ability', layers = { G(0, 'VS23 flytrail', 1) } },
	VsUpdraft = { priority = 2, rolloff = 'ability', layers = { G(0, 'VS24 updraft', 1) } },
	VsApexBloom = { priority = 2, rolloff = 'ability', layers = { G(0, 'VS25 apexbloom', 1) } },
	VsFall = { priority = 2, rolloff = 'ability', layers = { G(0, 'VS26 fall', 1) } },
	VsPillar = { priority = 3, rolloff = 'ability', layers = { G(0, 'VS27 pillar', 1) } },
	VsBud = { priority = 2, rolloff = 'ability', layers = { G(0, 'VS28 budrise', 1) } },
	VsBloomOpen = { priority = 3, rolloff = 'ability', layers = { G(0, 'VS29 bloomopen', 1) } },
	VsPollen = { priority = 2, rolloff = 'ability', layers = { G(0, 'VS30 pollen', 1) } },
	VsMoss = { priority = 2, rolloff = 'ability', layers = { G(0, 'VS31 moss', 1) } },
	VsSpikes = { priority = 2, rolloff = 'ability', layers = { G(0, 'VS32 spikes', 1) } },
	VsDebris = { priority = 2, rolloff = 'ability', layers = { G(0, 'VS33 debris', 1) } },
	VsShockRing = { priority = 3, rolloff = 'ability', layers = { G(0, 'VS34 shockring', 1) } },
	VsImplode = { priority = 3, rolloff = 'ability', layers = { G(0, 'VS35 implode', 1) } },
	VsSmackA = { priority = 4, rolloff = 'ability', layers = { G(0, 'VS36 treesmackA', 1) } },
	VsSmackB = { priority = 4, rolloff = 'ability', layers = { G(0, 'VS37 treesmackB', 1) } },
	VsSmackC = { priority = 4, rolloff = 'ability', layers = { G(0, 'VS38 treesmackC', 1) } },
	VsGrass = { priority = 2, rolloff = 'ability', layers = { G(0, 'VS39 grassburst', 1) } },
	VsSparkDash = { priority = 2, rolloff = 'ability', layers = { G(0, 'VS40 sparkdash', 1) } },
	VsBed = { priority = 1, rolloff = "ability", layers = { G(0, "bed verdantstorm", 1, { fadeIn = .15 }) } },
	------------------------------------------------------------------ Cinder Barrage (ember tier 3, fox, 2026-12-03)
	CbCoil = { priority = 2, rolloff = "ability", layers = { G(0, "CB01 coil", 1) } },
	CbSigil = { priority = 2, rolloff = "ability", layers = { G(0, "CB02 sigil", 1) } },
	CbJump = { priority = 3, rolloff = "ability", layers = { G(0, "CB03 jump", 1) } },
	CbLand = { priority = 2, rolloff = "ability", layers = { G(0, "CB04 land", 1) } },
	CbTailFire = { priority = 2, rolloff = "ability", layers = { G(0, "CB05 tailfire", 1) } },
	CbOrbFlare = { priority = 2, rolloff = "ability", layers = { G(0, "CB06 orbflare", 1) } },
	CbOrbit = { priority = 2, rolloff = "ability", layers = { G(0, "CB07 orbit", 1) } },
	CbThrowA = { priority = 3, rolloff = "ability", layers = { G(0, "CB08 throwA", 1) } },
	CbThrowB = { priority = 3, rolloff = "ability", layers = { G(0, "CB09 throwB", 1) } },
	CbThrowC = { priority = 3, rolloff = "ability", layers = { G(0, "CB10 throwC", 1) } },
	CbHitA = { priority = 3, rolloff = "ability", layers = { G(0, "CB11 hitA", 1) } },
	CbHitB = { priority = 3, rolloff = "ability", layers = { G(0, "CB12 hitB", 1) } },
	CbHitC = { priority = 3, rolloff = "ability", layers = { G(0, "CB13 hitC", 1) } },
	CbPathFire = { priority = 2, rolloff = "ability", layers = { G(0, "CB14 pathfire", 1) } },
	CbCharge = { priority = 2, rolloff = "ability", layers = { G(0, "CB15 charge", 1) } },
	CbDeepCoil = { priority = 2, rolloff = "ability", layers = { G(0, "CB16 deepcoil", 1) } },
	CbBigJump = { priority = 3, rolloff = "ability", layers = { G(0, "CB17 bigjump", 1) } },
	CbBigThrow = { priority = 3, rolloff = "ability", layers = { G(0, "CB18 bigthrow", 1) } },
	CbComet = { priority = 3, rolloff = "ability", layers = { G(0, "CB19 comet", 1) } },
	CbBoom = { priority = 4, rolloff = "ability", layers = { G(0, "CB20 boom", 1) } },
	CbShock = { priority = 3, rolloff = "ability", layers = { G(0, "CB21 shock", 1) } },
	CbPillar = { priority = 3, rolloff = "ability", layers = { G(0, "CB22 pillar", 1) } },
	CbFly = { priority = 2, rolloff = "ability", layers = { G(0, "CB23 fly", 1) } },
	CbRingFire = { priority = 2, rolloff = "ability", layers = { G(0, "CB24 ringfire", 1) } },
	CbCrash = { priority = 3, rolloff = "ability", layers = { G(0, "CB25 crash", 1) } },
	CbGetUp = { priority = 2, rolloff = "ability", layers = { G(0, "CB26 getup", 1) } },
	CbHop = { priority = 2, rolloff = "ability", layers = { G(0, "CB27 hop", 1) } },
	CbEmbers = { priority = 2, rolloff = "ability", layers = { G(0, "CB28 embers", 1) } },
	CbBed = { priority = 1, rolloff = "ability", layers = { G(0, "bed cinderbarrage", 1, { fadeIn = .15 }) } },
	MendBed = { priority = 1, rolloff = "ability", layers = { G(0, "bed mend", .3, { fadeIn = .15 }) } },
	RushBed = { priority = 1, rolloff = "ability", layers = { G(0, "bed rush (same as Fox, user 2026-12-01)", .3, { fadeIn = .15 }) } },
	-- Inferno (ember tier 4, 2026-12-05)
	IfBed = { priority = 1, rolloff = "ability", layers = { G(0, "bed inferno", .3, { fadeIn = .15 }) } },
	IfCrouch = { priority = 2, rolloff = "ability", layers = { G(0, "IF01 crouch", .55) } },
	IfGather = { priority = 2, rolloff = "ability", layers = { G(0, "IF02 gather", .55) } },
	IfKnot = { priority = 2, rolloff = "ability", layers = { G(0, "IF03 knot", .55) } },
	IfLaunch = { priority = 3, rolloff = "ability", layers = { G(0, "IF04 launch", .55) } },
	IfRun = { priority = 3, rolloff = "ability", layers = { G(0, "IF05 run", .55) } },
	IfColumn = { priority = 2, rolloff = "ability", layers = { G(0, "IF06 column", .55) } },
	IfRoll = { priority = 2, rolloff = "ability", layers = { G(0, "IF07 roll", .55) } },
	IfTighten = { priority = 2, rolloff = "ability", layers = { G(0, "IF08 tighten", .55) } },
	IfHit = { priority = 4, rolloff = "ability", layers = { G(0, "IF09 hit", .55) } },
	IfGeyser = { priority = 3, rolloff = "ability", layers = { G(0, "IF10 geyser", .55) } },
	IfBlob = { priority = 2, rolloff = "ability", layers = { G(0, "IF11 blob", .55) } },
	IfSpirits = { priority = 3, rolloff = "ability", layers = { G(0, "IF12 spirits", .55) } },
	IfOrbit = { priority = 2, rolloff = "ability", layers = { G(0, "IF13 orbit", .55) } },
	IfStrikeA = { priority = 3, rolloff = "ability", layers = { G(0, "IF14 strikeA", .55) } },
	IfStrikeB = { priority = 3, rolloff = "ability", layers = { G(0, "IF15 strikeB", .55) } },
	IfStrikeC = { priority = 3, rolloff = "ability", layers = { G(0, "IF16 strikeC", .55) } },
	IfStrikeHero = { priority = 4, rolloff = "ability", layers = { G(0, "IF17 strikeHero", .55) } },
	IfTongue = { priority = 2, rolloff = "ability", layers = { G(0, "IF18 tongue", .55) } },
	IfCubeRise = { priority = 2, rolloff = "ability", layers = { G(0, "IF19 cubeRise", .55) } },
	IfDrop = { priority = 3, rolloff = "ability", layers = { G(0, "IF20 drop", .55) } },
	IfHush = { priority = 2, rolloff = "ability", layers = { G(0, "IF21 hush", .55) } },
	IfLand = { priority = 4, rolloff = "ability", layers = { G(0, "IF22 land", .55) } },
	IfCracks = { priority = 2, rolloff = "ability", layers = { G(0, "IF23 cracks", .55) } },
	IfTrot = { priority = 2, rolloff = "ability", layers = { G(0, "IF24 trot", .55) } },
	IfCubeSpin = { priority = 2, rolloff = "ability", layers = { G(0, "IF25 cubeSpin", .55) } },
	IfLockA = { priority = 3, rolloff = "ability", layers = { G(0, "IF26 lockA", .55) } },
	IfLockB = { priority = 3, rolloff = "ability", layers = { G(0, "IF27 lockB", .55) } },
	IfLockC = { priority = 3, rolloff = "ability", layers = { G(0, "IF28 lockC", .55) } },
	IfSeal = { priority = 3, rolloff = "ability", layers = { G(0, "IF29 seal", .55) } },
	IfSettle = { priority = 2, rolloff = "ability", layers = { G(0, "IF30 settle", .55) } },
	IfSqzA = { priority = 3, rolloff = "ability", layers = { G(0, "IF31 squeezeA", .55) } },
	IfSqzB = { priority = 3, rolloff = "ability", layers = { G(0, "IF32 squeezeB", .55) } },
	IfSqzC = { priority = 3, rolloff = "ability", layers = { G(0, "IF33 squeezeC", .55) } },
	IfPress = { priority = 3, rolloff = "ability", layers = { G(0, "IF34 press", .55) } },
	IfWhite = { priority = 3, rolloff = "ability", layers = { G(0, "IF35 white", .55) } },
	IfBurst = { priority = 4, rolloff = "ability", layers = { G(0, "IF36 burst", .55) } },
	IfPillar = { priority = 3, rolloff = "ability", layers = { G(0, "IF37 pillar", .55) } },
	IfDebris = { priority = 3, rolloff = "ability", layers = { G(0, "IF38 debris", .55) } },
	IfFireworks = { priority = 3, rolloff = "ability", layers = { G(0, "IF39 fireworks", .55) } },
	IfBlockA = { priority = 2, rolloff = "ability", layers = { G(0, "IF40 blockA", .55) } },
	IfBlockB = { priority = 2, rolloff = "ability", layers = { G(0, "IF41 blockB", .55) } },
	IfBlockC = { priority = 2, rolloff = "ability", layers = { G(0, "IF42 blockC", .55) } },
	IfEmbers = { priority = 2, rolloff = "ability", layers = { G(0, "IF43 embers", .55) } },
	IfPawA = { priority = 1, rolloff = "ability", layers = { G(0, "IF44 pawA", .55) } },
	IfPawB = { priority = 1, rolloff = "ability", layers = { G(0, "IF45 pawB", .55) } },
	IfPawC = { priority = 1, rolloff = "ability", layers = { G(0, "IF46 pawC", .55) } },
	IfColA = { priority = 2, rolloff = "ability", layers = { G(0, "IF47 colA", .55) } },
	IfColB = { priority = 2, rolloff = "ability", layers = { G(0, "IF48 colB", .55) } },
	IfColC = { priority = 2, rolloff = "ability", layers = { G(0, "IF49 colC", .55) } },
	IfJetA = { priority = 2, rolloff = "ability", layers = { G(0, "IF50 jetA", .55) } },
	IfJetB = { priority = 2, rolloff = "ability", layers = { G(0, "IF51 jetB", .55) } },
	IfSurge = { priority = 3, rolloff = "ability", layers = { G(0, "IF52 surge", .55) } },
	IfBlobB = { priority = 2, rolloff = "ability", layers = { G(0, "IF53 blobB", .55) } },
	IfBlobC = { priority = 2, rolloff = "ability", layers = { G(0, "IF54 blobC", .55) } },
	IfPopA = { priority = 2, rolloff = "ability", layers = { G(0, "IF55 popA", .55) } },
	IfPopB = { priority = 2, rolloff = "ability", layers = { G(0, "IF56 popB", .55) } },
	IfTwinkleA = { priority = 1, rolloff = "ability", layers = { G(0, "IF57 twinkleA", .55) } },
	IfTwinkleB = { priority = 1, rolloff = "ability", layers = { G(0, "IF58 twinkleB", .55) } },
	IfBurn = { priority = 1, rolloff = "ability", layers = { G(0, "IF59 burn", .55) } },
	IfStoneA = { priority = 2, rolloff = "ability", layers = { G(0, "IF60 stoneA", .55) } },
	IfStoneB = { priority = 2, rolloff = "ability", layers = { G(0, "IF61 stoneB", .55) } },
	IfStoneC = { priority = 2, rolloff = "ability", layers = { G(0, "IF62 stoneC", .55) } },
	IfPulse = { priority = 2, rolloff = "ability", layers = { G(0, "IF63 pulse", .55) } },
	IfShockRing = { priority = 3, rolloff = "ability", layers = { G(0, "IF64 shockRing", .55) } },
	IfFireworkB = { priority = 3, rolloff = "ability", layers = { G(0, "IF65 fireworkB", .55) } },
	IfCrackOpen = { priority = 2, rolloff = "ability", layers = { G(0, "IF66 crackOpen", .55) } },
	-- v3 (2026-12-05, user: "a lot of sfx missing: tornado forming/burning, fire burning, explosion at the end"): sustained layers + big finale
	IfRingBurn = { priority = 2, rolloff = "ability", layers = { G(0, "IF67 ringBurn", .55) } },
	IfGeyserForm = { priority = 2, rolloff = "ability", layers = { G(0, "IF68 geyserForm", .55) } },
	IfGeyserRoar = { priority = 2, rolloff = "ability", layers = { G(0, "IF69 geyserRoar", .55) } },
	IfFireLoop = { priority = 2, rolloff = "ability", layers = { G(0, "IF70 fireLoop", .55) } },
	IfSpiritSwirl = { priority = 2, rolloff = "ability", layers = { G(0, "IF71 spiritSwirl", .55) } },
	IfCubeHum = { priority = 2, rolloff = "ability", layers = { G(0, "IF72 cubeHum", .55) } },
	IfCubeBuild = { priority = 2, rolloff = "ability", layers = { G(0, "IF73 cubeBuild", .55) } },
	IfBoomSub = { priority = 4, rolloff = "ability", layers = { G(0, "IF74 boomSub", .82) } },
	IfExplosionCrack = { priority = 4, rolloff = "ability", layers = { G(0, "IF75 explosionCrack", .82) } },
	IfPillarRoar = { priority = 3, rolloff = "ability", layers = { G(0, "IF76 pillarRoar", .68) } },
	IfDebrisRain = { priority = 2, rolloff = "ability", layers = { G(0, "IF77 debrisRain", .55) } },
	IfAftermath = { priority = 1, rolloff = "ability", layers = { G(0, "IF78 aftermath", .42) } },
	IfFlash = { priority = 2, rolloff = "ability", layers = { G(0, "IF79 flash", .55) } },
	IfRunFire = { priority = 2, rolloff = "ability", layers = { G(0, "IF80 runFire", .55) } },
	IfFoeLift = { priority = 2, rolloff = "ability", layers = { G(0, "IF81 foeLift", .55) } },
	-- v4 (2026-12-05, animations v2): dizzy foe, fox knock-back + shake-off + proud hops
	IfDizzyStars = { priority = 2, rolloff = "ability", layers = { G(0, "IF82 dizzyStars", .55) } },
	IfFoeThud = { priority = 3, rolloff = "ability", layers = { G(0, "IF83 foeThud", .68) } },
	IfFoxSkid = { priority = 2, rolloff = "ability", layers = { G(0, "IF84 foxSkid", .55) } },
	IfHeadShake = { priority = 2, rolloff = "ability", layers = { G(0, "IF85 headShake", .55) } },
	IfProudHop = { priority = 2, rolloff = "ability", layers = { G(0, "IF86 proudHop", .55) } },
	-- Splash Jet (tide T1, 2026-12-06)
	SjBed = { priority = 1, rolloff = "ability", layers = { G(0, "bed splashjet", .3, { fadeIn = .15 }) } },
	SjInhale = { priority = 3, rolloff = "ability", layers = { G(0, "SJ01 inhale", .55) } },
	SjBlow = { priority = 3, rolloff = "ability", layers = { G(0, "SJ02 blow", .55) } },
	SjSprayA = { priority = 2, rolloff = "ability", layers = { G(0, "SJ03 sprayA", .55) } },
	SjSprayB = { priority = 2, rolloff = "ability", layers = { G(0, "SJ04 sprayB", .55) } },
	SjPuffA = { priority = 2, rolloff = "ability", layers = { G(0, "SJ05 puffA", .55) } },
	SjPuffB = { priority = 2, rolloff = "ability", layers = { G(0, "SJ06 puffB", .55) } },
	SjPuffC = { priority = 2, rolloff = "ability", layers = { G(0, "SJ07 puffC", .55) } },
	SjPopA = { priority = 2, rolloff = "ability", layers = { G(0, "SJ08 popA", .55) } },
	SjPopB = { priority = 2, rolloff = "ability", layers = { G(0, "SJ09 popB", .55) } },
	SjPopC = { priority = 2, rolloff = "ability", layers = { G(0, "SJ10 popC", .55) } },
	SjPopD = { priority = 2, rolloff = "ability", layers = { G(0, "SJ11 popD", .55) } },
	SjPatter = { priority = 1, rolloff = "ability", layers = { G(0, "SJ12 patter", .55) } },
	SjBigGasp = { priority = 3, rolloff = "ability", layers = { G(0, "SJ13 bigGasp", .55) } },
	SjBigInflate = { priority = 3, rolloff = "ability", layers = { G(0, "SJ14 bigInflate", .55) } },
	SjBigStrain = { priority = 3, rolloff = "ability", layers = { G(0, "SJ15 bigStrain", .55) } },
	SjBigLaunch = { priority = 3, rolloff = "ability", layers = { G(0, "SJ16 bigLaunch", .55) } },
	SjBigFlight = { priority = 2, rolloff = "ability", layers = { G(0, "SJ17 bigFlight", .55) } },
	SjEngulf = { priority = 3, rolloff = "ability", layers = { G(0, "SJ18 engulf", .55) } },
	SjBigPop = { priority = 4, rolloff = "ability", layers = { G(0, "SJ19 bigPop", .55) } },
	SjFilm = { priority = 2, rolloff = "ability", layers = { G(0, "SJ20 film", .55) } },
	SjDrift = { priority = 1, rolloff = "ability", layers = { G(0, "SJ21 drift", .55) } },
	SjHearts = { priority = 2, rolloff = "ability", layers = { G(0, "SJ22 hearts", .55) } },
	SjRain = { priority = 1, rolloff = "ability", layers = { G(0, "SJ23 rain", .55) } },
	SjDrips = { priority = 1, rolloff = "ability", layers = { G(0, "SJ24 drips", .55) } },
	SjFoeShake = { priority = 2, rolloff = "ability", layers = { G(0, "SJ25 foeShake", .55) } },
	SjFoeSplat = { priority = 3, rolloff = "ability", layers = { G(0, "SJ26 foeSplat", .55) } },
	-- Ripple "Tsunami Rush" (tide T2, 2026-12-07)
	RpBed = { priority = 1, rolloff = "ability", layers = { G(0, "bed ripple", .3, { fadeIn = .15 }) } },
	RpGather = { priority = 3, rolloff = "ability", layers = { G(0, "RP01 gather", .55) } },
	RpRise = { priority = 3, rolloff = "ability", layers = { G(0, "RP02 rise", .55) } },
	RpThrow = { priority = 3, rolloff = "ability", layers = { G(0, "RP03 throw", .55) } },
	RpRush = { priority = 2, rolloff = "ability", layers = { G(0, "RP04 rush", .55) } },
	RpCrash = { priority = 4, rolloff = "ability", layers = { G(0, "RP05 crash", .55) } },
	RpFoeHit = { priority = 3, rolloff = "ability", layers = { G(0, "RP06 foeHit", .55) } },
	RpRings = { priority = 3, rolloff = "ability", layers = { G(0, "RP07 rings", .55) } },
	RpSecond = { priority = 3, rolloff = "ability", layers = { G(0, "RP08 second", .55) } },
	RpPops = { priority = 2, rolloff = "ability", layers = { G(0, "RP09 pops", .55) } },
	RpRain = { priority = 2, rolloff = "ability", layers = { G(0, "RP10 rain", .55) } },
	RpShake = { priority = 2, rolloff = "ability", layers = { G(0, "RP11 shake", .55) } },
	RqRise = { priority = 3, rolloff = "ability", layers = { G(0, "RQ01 tsunami rise", 1, { fadeIn = .1 }) } },
	RqRush = { priority = 3, rolloff = "ability", layers = { G(0, "RQ02 tsunami rush", 1) } },
	RqCrash = { priority = 4, rolloff = "ability", layers = { G(0, "RQ03 tsunami crash", 1) } },
	RqWash = { priority = 2, rolloff = "ability", layers = { G(0, "RQ04 tsunami wash", 1) } },
	RqGeyLine = { priority = 2, rolloff = "ability", layers = { G(0, "RQ05 geyser line", 1) } },
	RqSpray = { priority = 2, rolloff = "ability", layers = { G(0, "RQ06 crest spray", 1) } },
	RqRipple = { priority = 2, rolloff = "ability", layers = { G(0, "RQ07 floor ripple", 1) } },
	RqMouth = { priority = 2, rolloff = "ability", layers = { G(0, "RQ08 mouth bubbles", 1) } },
	RqFountA = { priority = 2, rolloff = "ability", layers = { G(0, "RQ09 fountain A", 1) } },
	RqFountB = { priority = 2, rolloff = "ability", layers = { G(0, "RQ10 fountain B", 1) } },
	RqPopA = { priority = 2, rolloff = "ability", layers = { G(0, "RQ11 pop A", 1, { pitch = R(.85, 1.2) }) } },
	RqPopB = { priority = 2, rolloff = "ability", layers = { G(0, "RQ12 pop B", 1, { pitch = R(.85, 1.2) }) } },
	RqPopC = { priority = 2, rolloff = "ability", layers = { G(0, "RQ13 pop C", 1, { pitch = R(.85, 1.2) }) } },
	RqGeyA = { priority = 2, rolloff = "ability", layers = { G(0, "RQ14 geyser pop A", 1, { pitch = R(.8, 1.3) }) } },
	RqGeyB = { priority = 2, rolloff = "ability", layers = { G(0, "RQ15 geyser pop B", 1, { pitch = R(.8, 1.3) }) } },
	RqGeyC = { priority = 2, rolloff = "ability", layers = { G(0, "RQ16 geyser pop C", 1, { pitch = R(.8, 1.3) }) } },
	RqChunks = { priority = 2, rolloff = "ability", layers = { G(0, "RQ17 water chunks", 1) } },
	RqBubBurst = { priority = 2, rolloff = "ability", layers = { G(0, "RQ18 bubble burst", 1) } },
	RqStomp = { priority = 3, rolloff = "ability", layers = { G(0, "RQ19 stomp", 1) } },
	RqCheer = { priority = 3, rolloff = "ability", layers = { G(0, "RQ20 cheer", 1) } },
	RqWobble = { priority = 2, rolloff = "ability", layers = { G(0, "RQ21 foe wobble", 1) } },
}

-- v11 MIX (2026-12-01, user: "they don't blend together properly"): measured loudness of every take in Studio
-- (RMS of PlaybackLoudness at Volume 1) varied 43..231 (~14 dB), so some layers vanished and others jumped out.
-- Each layer volume is now LEVEL[priority] * REF / measured RMS (clamped), so every move sits at one loudness and
-- the role (hero hit > action > texture > bed) decides the balance, not the file.
local LOUD: { [string]: number } = { VsMandala = 85, VsHoofA = 180, VsHoofB = 44, VsHoofC = 69, VsLap = 81, VsRear = 97, VsRam = 61, VsFlyUp = 139, VsSkid = 97, VsCrash = 156, VsGetUp = 202, VsStomp = 194, VsBloomSlam = 214, VsBed = 19, VsTendril = 71, VsTreeUpA = 42, VsTreeUpB = 80, VsTreeOrbit = 100, VsFunnel = 132, VsRocks = 52, VsHalo = 106, VsRing = 93, VsGlint = 142, VsLeafTrail = 96, VsFlyTrail = 105, VsUpdraft = 157, VsApexBloom = 96, VsFall = 112, VsPillar = 142, VsBud = 22, VsBloomOpen = 40, VsPollen = 153, VsMoss = 44, VsSpikes = 30, VsDebris = 70, VsShockRing = 190, VsImplode = 105, VsSmackA = 84, VsSmackB = 233, VsSmackC = 87, VsGrass = 106, VsSparkDash = 128, LfImpA = 204, LfSeed = 60, LfRise = 86, LfBoom = 89, LfWhirl = 100, LfTrees = 86, LfPetals = 39, LfImpBig = 138, LfCrack = 41, LfSlice = 107, LfImpB = 111, LfBits = 26, LfPops = 33, LfImpC = 113, LfBed = 45, LfCrown = 63, LfFade = 98, LfFlinch = 170, LfGather = 104, LfGrowA = 91, LfGrowB = 81, LfHitA = 104, LfHitB = 46, LfHitBig = 121, LfHitC = 85, LfMandala = 84, LfPillar = 143, LfPulse = 187, LfRain = 51, LfSats = 97, LfShock = 102, LfSparkle = 123, LfSpinOut = 122, LfStorm = 91, LfZipA = 113, LfZipB = 54, LfZipC = 86, ThBed = 32, ThBite = 155, ThBurst = 32, ThCore = 147, ThCrack = 122, ThCrackBig = 127, ThFade = 112, ThFlinch = 228, ThHelix = 28, ThLaunch = 123, ThPillar = 102, ThPull = 70, ThPulse = 241, ThRain = 23, ThRing = 89, ThRoar = 107, ThRoots = 28, ThSpikes = 17, ThSprout = 98, ThSqueeze = 21, ThSweep = 200, ThThornStick = 84, ThTrapBurst = 74, ThTrapOpen = 84, ThVines = 130, ThWind = 96, ThWindBig = 152, RootArrive = 62, RootBed = 106, RootBloomBurst = 133, RootCageSlam = 211, RootCoil = 50, RootCrackRun = 38, RootCreak = 67, RootDrainFlow = 108, RootFlinch = 56, RootFlowerPop = 14, RootGather = 134, RootHeave = 158, RootSapStart = 107, RootSettle = 78, RootSinkRumble = 165, RootSprout = 130, RootSqueezeSlam = 60, RootStamp = 101, RootWilt = 51, SporeGrow = 137, SporeEnergy = 99, SporeShake = 99, SporeGust = 77, SporeInhale = 238, SporeShrooms = 51, SporeMoon = 85, SporeFlop = 339, SporeZzz = 132, SporeWake = 109, SporeBed = 88, HastenGather = 143, HastenZip = 93, HastenRun = 179, HastenDizzy = 155, HastenPop = 108, HastenIcon = 269, HastenShake = 73, HastenBed = 92, HardenSweep = 150, HardenLock = 100, HardenPylons = 20, HardenPlates = 81, HardenGlints = 69, HardenIcon = 77, HardenMelt = 178, HardenBed = 150, -- v12 blend takes, measured 2026-12-01
	HowlBed = 170, HowlCharge = 136, HowlClash = 62, HowlDown = 96, HowlFear = 103, HowlHit = 163, HowlInhale = 130, HowlRoar = 151,
	BraceBed = 106, BraceGather = 267, BracePlant = 21, BracePop = 100, BraceRipple = 156, BraceShimmer = 39, BraceVanish = 75,
	EmberBed = 187, EmberBurn = 64, EmberCrackle = 167, EmberIgnite = 98, EmberImpact = 63, EmberSpit = 161,
	FlareBed = 128, FlareBurn = 108, FlareFinal = 113, FlareInhale = 121, FlareLand = 56, FlareProud = 71, FlareRoar = 218, FlareSpin = 129, FlareSplash = 138, FlareStream = 218,
	MendBed = 102, MendBloom = 83, MendCurl = 200, MendFlower = 229, MendHeart = 33, MendRain = 34, MendSwirl = 90, MendSwirl2 = 90,
	RushBed = 79, FoxRushBed = 79, FoxRushWiggle = 106, FoxRushCharge = 119, RushBonk = 92, RushBurst = 130, RushCharge = 119, RushDash = 168, RushDizzy = 125, RushFlip = 95, RushLand = 85, RushOrb = 93, RushWiggle = 106,
	CbBigJump = 253, CbBigThrow = 197, CbBoom = 270, CbCharge = 153, CbCoil = 26, CbComet = 202, CbCrash = 184, CbDeepCoil = 129, CbEmbers = 31, CbFly = 125, CbGetUp = 186, CbHitA = 124, CbHitB = 92, CbHitC = 85, CbHop = 79, CbJump = 90, CbLand = 40, CbOrbFlare = 114, CbOrbit = 102, CbPathFire = 21, CbPillar = 103, CbRingFire = 66, CbShock = 162, CbSigil = 116, CbTailFire = 167, CbThrowA = 166, CbThrowB = 142, CbThrowC = 113, CbBed = 187,
	IfBed = 168, IfBlob = 53, IfBlockA = 14, IfBlockB = 21, IfBlockC = 130, IfBurst = 197, IfColumn = 96, IfCracks = 40, IfCrouch = 55, IfCubeRise = 82, IfCubeSpin = 15, IfDebris = 30, IfDrop = 123, IfEmbers = 25, IfFireworks = 47, IfGather = 133, IfGeyser = 163, IfHit = 71, IfHush = 137, IfKnot = 107, IfLand = 165, IfLaunch = 151, IfLockA = 29, IfLockB = 30, IfLockC = 19, IfOrbit = 89, IfPillar = 87, IfPress = 15, IfRoll = 159, IfRun = 89, IfSeal = 108, IfSettle = 150, IfSpirits = 115, IfSqzA = 48, IfSqzB = 31, IfSqzC = 36, IfStrikeA = 84, IfStrikeB = 30, IfStrikeC = 113, IfStrikeHero = 289, IfTighten = 83, IfTongue = 15, IfTrot = 29, IfWhite = 199,
	IfBlobB = 68, IfBlobC = 134, IfBurn = 54, IfColA = 84, IfColB = 137, IfColC = 114, IfCrackOpen = 23, IfFireworkB = 39, IfJetA = 176, IfJetB = 77, IfPawA = 111, IfPawB = 245, IfPawC = 95, IfPopA = 77, IfPopB = 133, IfPulse = 186, IfShockRing = 134, IfStoneA = 64, IfStoneB = 73, IfStoneC = 12, IfSurge = 165, IfTwinkleA = 31, IfTwinkleB = 68,
	IfAftermath = 119, IfBoomSub = 148, IfCubeBuild = 131, IfCubeHum = 80, IfDebrisRain = 28, IfExplosionCrack = 109, IfFireLoop = 25, IfFlash = 112, IfFoeLift = 145, IfGeyserForm = 130, IfGeyserRoar = 32, IfPillarRoar = 148, IfRingBurn = 68, IfRunFire = 62, IfSpiritSwirl = 159, -- v3 measured 2026-12-05
	IfDizzyStars = 105, IfFoeThud = 54, IfFoxSkid = 190, IfHeadShake = 80, IfProudHop = 94, -- v4 measured 2026-12-05
	SjBed = 96, SjBigFlight = 201, SjBigGasp = 144, SjBigInflate = 99, SjBigLaunch = 171, SjBigPop = 38, SjBigStrain = 146, SjBlow = 69, SjDrift = 152, SjDrips = 38, SjEngulf = 196, SjFilm = 68, SjFoeShake = 71, SjFoeSplat = 46, SjHearts = 76, SjInhale = 149, SjPatter = 39, SjPopA = 16, SjPopB = 63, SjPopC = 126, SjPopD = 9, SjPuffA = 70, SjPuffB = 350, SjPuffC = 145, SjRain = 69, SjSprayA = 81, SjSprayB = 72, -- Splash Jet measured 2026-12-06
}
-- v13 (2026-12-01, user: "feels a tiny bit delayed"): measured time (s) at which each v12 take first reaches 30 % of its peak.
-- Playback starts ONSET_PAD before that, so the body lands on the action; the 20 ms fade-in keeps it click-free and the long tail is untouched.
local ONSET: { [string]: number } = { VsMandala = 0.125, VsHoofA = 0.015, VsHoofB = 0.107, VsHoofC = 0.009, VsLap = 0.526, VsRear = 0.021, VsRam = 0.014, VsFlyUp = 0.195, VsSkid = 0.030, VsCrash = 0.054, VsGetUp = 0.038, VsStomp = 0.018, VsBloomSlam = 0.012, VsTendril = 0.034, VsTreeUpA = 0.361, VsTreeUpB = 0.046, VsTreeOrbit = 0.020, VsFunnel = 0.093, VsRocks = 0.017, VsHalo = 0.014, VsRing = 0.039, VsGlint = 0.013, VsLeafTrail = 0.324, VsFlyTrail = 0.199, VsUpdraft = 0.012, VsApexBloom = 0.010, VsFall = 0.030, VsPillar = 0.054, VsBud = 0.044, VsBloomOpen = 0.010, VsPollen = 0.179, VsMoss = 0.098, VsSpikes = 0.035, VsDebris = 0.014, VsShockRing = 0.109, VsImplode = 0.350, VsSmackA = 0.085, VsSmackB = 0.010, VsSmackC = 0.012, VsGrass = 0.025, VsSparkDash = 0.018, LfImpA = 0.015, LfImpB = 0.114, LfImpC = 0.018, LfImpBig = 0.016, LfSlice = 0.173, LfBits = 0.230, LfPetals = 0.699, LfCrack = 0.033, LfSeed = 0.304, LfTrees = 0.015, LfPops = 0.925, LfRise = 0.201, LfBoom = 0.021, LfWhirl = 0.074, LfBed = 0.151, LfMandala = 0.125, LfPulse = 0.015, LfGather = 0.012, LfSpinOut = 0.035, LfCrown = 0.038, LfSats = 0.024, LfStorm = 0.166, LfZipA = 0.052, LfZipB = 0.262, LfZipC = 0.090, LfHitA = 0.044, LfHitB = 0.182, LfHitC = 0.016, LfHitBig = 0.050, LfFlinch = 0.020, LfSparkle = 0.014, LfShock = 0.097, LfPillar = 0.012, LfGrowA = 0.012, LfGrowB = 0.041, LfRain = 0.032, LfFade = 0.015, ThRoots = 0.068, ThCore = 0.016, ThPulse = 0.014, ThLaunch = 0.011, ThWind = 0.079, ThCrack = 0.009, ThSweep = 0.124, ThWindBig = 0.051, ThCrackBig = 0.008, ThThornStick = 0.027, ThFlinch = 0.013, ThSpikes = 0.053, ThRing = 0.100, ThBurst = 0.107, ThHelix = 0.100, ThSqueeze = 0.190, ThSprout = 0.094, ThPillar = 0.014, ThVines = 0.014, ThRoar = 0.129, ThRain = 0.066, ThTrapOpen = 0.037, ThBite = 0.011, ThTrapBurst = 0.011, ThFade = 0.014, ThPull = 0.132, ThBed = 2.275, RootGather = 0.016, RootCoil = 0.030, RootStamp = 0.013, RootCrackRun = 0.512, RootSprout = 0.010, RootFlowerPop = 0.006, RootCageSlam = 0.017, RootFlinch = 0.011, RootCreak = 0.127, RootSqueezeSlam = 0.029, RootSapStart = 0.250, RootDrainFlow = 0.015, RootArrive = 0.008, RootBloomBurst = 0.040, RootWilt = 0.104, RootSinkRumble = 0.015, RootSettle = 0.009, RootHeave = 0.106, SporeGrow = 0.012, SporeEnergy = 0.175, SporeShake = 0.115, SporeGust = 0.070, SporeInhale = 0.018, SporeShrooms = 0.010, SporeMoon = 0.011, SporeFlop = 0.018, SporeZzz = 0.244, SporeWake = 0.012, HastenGather = 0.015, HastenZip = 0.022, HastenRun = 0.161, HastenDizzy = 0.023, HastenPop = 0.011, HastenIcon = 0.011, HastenShake = 0.021, HardenSweep = 0.013, HardenLock = 0.014, HardenPylons = 0.380, HardenPlates = 0.351, HardenGlints = 0.031, HardenIcon = 0.009, HardenMelt = 0.013, HowlCharge = 0.046, HowlInhale = 0.229, HowlRoar = 0.010, HowlHit = 0.015, HowlFear = 0.017, HowlDown = 0.010, HowlClash = 0.010, BraceGather = 0.010, BracePlant = 0.355, BracePop = 0.017, BraceRipple = 0.017, BraceShimmer = 0.017, BraceVanish = 0.011, EmberBurn = 0.315, EmberCrackle = 0.015, EmberIgnite = 0.017, EmberImpact = 0.011, EmberSpit = 0.027, FlareBurn = 0.231, FlareFinal = 0.011, FlareInhale = 0.282, FlareLand = 0.097, FlareProud = 0.012, FlareRoar = 0.017, FlareSpin = 0.144, FlareSplash = 0.039, FlareStream = 0.017, MendBloom = 0.012, MendCurl = 0.035, MendFlower = 0.011, MendHeart = 0.040, MendRain = 0.052, MendSwirl = 0.015, MendSwirl2 = 0.015, RushBonk = 0.011, RushBurst = 0.009, RushCharge = 0.013, RushDash = 0.072, RushDizzy = 0.017, RushFlip = 0.308, RushLand = 0.119, RushOrb = 0.011, RushWiggle = 0.027, FoxRushWiggle = 0.027, FoxRushCharge = 0.011,
	CbCoil = 0.019, CbSigil = 0.016, CbJump = 0.016, CbLand = 0.030, CbTailFire = 0.013, CbOrbFlare = 0.067, CbOrbit = 0.334, CbThrowA = 0.039, CbThrowB = 0.018, CbThrowC = 0.016, CbHitA = 0.013, CbHitB = 0.013, CbHitC = 0.016, CbPathFire = 0.093, CbCharge = 0.009, CbDeepCoil = 0.101, CbBigJump = 0.039, CbBigThrow = 0.012, CbComet = 0.019, CbBoom = 0.011, CbShock = 0.020, CbPillar = 0.075, CbFly = 0.052, CbRingFire = 0.369, CbCrash = 0.011, CbGetUp = 0.022, CbHop = 0.009, CbEmbers = 0.207, CbBed = 0.058,
	IfBed = 0.071, IfCrouch = 0.092, IfGather = 0.018, IfKnot = 0.012, IfLaunch = 0.126, IfRun = 0.213, IfColumn = 0.018, IfRoll = 0.022, IfTighten = 0.452, IfHit = 0.006, IfGeyser = 0.014, IfBlob = 0.011, IfSpirits = 0.012, IfOrbit = 0.200, IfStrikeA = 0.055, IfStrikeB = 0.023, IfStrikeC = 0.104, IfStrikeHero = 0.032, IfTongue = 0.022, IfCubeRise = 0.065, IfDrop = 0.083, IfHush = 0.024, IfLand = 0.012, IfCracks = 0.089, IfTrot = 0.020, IfCubeSpin = 0.110, IfLockA = 0.172, IfLockB = 0.143, IfLockC = 0.093, IfSeal = 0.034, IfSettle = 0.060, IfSqzA = 0.110, IfSqzB = 0.049, IfSqzC = 0.019, IfPress = 0.008, IfWhite = 0.019, IfBurst = 0.014, IfPillar = 0.018, IfDebris = 0.076, IfFireworks = 0.012, IfBlockA = 0.021, IfBlockB = 0.024, IfBlockC = 0.012, IfEmbers = 0.032,
	IfPawA = 0.013, IfPawB = 0.027, IfPawC = 0.025, IfColA = 0.011, IfColB = 0.093, IfColC = 0.025, IfJetA = 0.042, IfJetB = 0.017, IfSurge = 0.010, IfBlobB = 0.034, IfBlobC = 0.032, IfPopA = 0.010, IfPopB = 0.009, IfTwinkleA = 0.093, IfTwinkleB = 0.011, IfBurn = 0.174, IfStoneA = 0.032, IfStoneB = 0.022, IfStoneC = 0.054, IfPulse = 0.192, IfShockRing = 0.019, IfFireworkB = 0.018, IfCrackOpen = 0.044,
	IfRingBurn = 0.019, IfGeyserForm = 0.086, IfGeyserRoar = 0.154, IfFireLoop = 0.040, IfSpiritSwirl = 0.248, IfCubeHum = 0.148, IfCubeBuild = 0.015, IfBoomSub = 0.010, IfExplosionCrack = 0.020, IfPillarRoar = 0.017, IfDebrisRain = 0.020, IfAftermath = 0.012, IfFlash = 0.018, IfRunFire = 0.438, IfFoeLift = 0.203,
	IfDizzyStars = 0.097, IfFoeThud = 0.036, IfFoxSkid = 0.024, IfHeadShake = 0.012, IfProudHop = 0.011,
	SjInhale = 0.059, SjBlow = 0.288, SjSprayA = 0.139, SjSprayB = 0.100, SjPuffA = 0.066, SjPuffB = 0.037, SjPuffC = 0.032, SjPopA = 0.035, SjPopB = 0.009, SjPopC = 0.101, SjPopD = 0.030, SjPatter = 0.021, SjBigGasp = 0.018, SjBigInflate = 0.072, SjBigStrain = 0.012, SjBigLaunch = 0.018, SjBigFlight = 0.019, SjEngulf = 0.021, SjBigPop = 0.027, SjFilm = 0.018, SjDrift = 0.096, SjHearts = 0.010, SjRain = 0.079, SjDrips = 0.384, SjFoeShake = 0.073, SjFoeSplat = 0.013, SjBed = 0.145 }
-- v2 (2026-12-05, user: "feels delayed"): ANCH = where the take's main knock lands (s into the file) when it is later than its onset; M.lead() tells the renderer how much earlier to start so the knock, not the swell, hits the visual beat.
local ANCH: { [string]: number } = { IfRoll = 0.47, IfStrikeC = 0.25, IfStrikeHero = 0.10, IfLockC = 0.40, IfSeal = 0.33, IfBlockB = 0.52, IfBlobC = 0.125, IfColB = 0.22, IfColC = 0.17, IfPulse = 0.25, IfJetB = 0.17, IfShockRing = 0.12 }
-- Ripple (2026-12-07): LOUD is measured in Play (client), ONSET from make_move_sfx.py
LOUD.RpBed = 121; LOUD.RpGather = 150; LOUD.RpRise = 171; LOUD.RpThrow = 143; LOUD.RpRush = 154; LOUD.RpCrash = 99; LOUD.RpFoeHit = 65; LOUD.RpRings = 66; LOUD.RpSecond = 119; LOUD.RpPops = 121; LOUD.RpRain = 15; LOUD.RpShake = 118; LOUD.RqBubBurst = 136; LOUD.RqCheer = 83; LOUD.RqChunks = 25; LOUD.RqCrash = 133; LOUD.RqFountA = 91; LOUD.RqFountB = 40; LOUD.RqGeyA = 167; LOUD.RqGeyB = 44; LOUD.RqGeyC = 22; LOUD.RqGeyLine = 100; LOUD.RqMouth = 123; LOUD.RqPopA = 22; LOUD.RqPopB = 134; LOUD.RqPopC = 165; LOUD.RqRipple = 77; LOUD.RqRise = 188; LOUD.RqRush = 196; LOUD.RqSpray = 110; LOUD.RqStomp = 83; LOUD.RqWash = 188; LOUD.RqWobble = 54
ONSET.RpGather = 0.011; ONSET.RpRise = 0.014; ONSET.RpThrow = 0.020; ONSET.RpRush = 0.047; ONSET.RpCrash = 0.011; ONSET.RpFoeHit = 0.017; ONSET.RpRings = 0.032; ONSET.RpSecond = 0.011; ONSET.RpPops = 0.011; ONSET.RpRain = 0.027; ONSET.RpShake = 0.480; ONSET.RqRise = 0.349; ONSET.RqRush = 0.051; ONSET.RqCrash = 0.056; ONSET.RqWash = 0.023; ONSET.RqGeyLine = 0.013; ONSET.RqSpray = 0.015; ONSET.RqRipple = 0.014; ONSET.RqMouth = 0.024; ONSET.RqFountA = 0.109; ONSET.RqFountB = 0.009; ONSET.RqPopA = 0.030; ONSET.RqPopB = 0.030; ONSET.RqPopC = 0.067; ONSET.RqGeyA = 0.053; ONSET.RqGeyB = 0.066; ONSET.RqGeyC = 0.041; ONSET.RqChunks = 0.013; ONSET.RqBubBurst = 0.025; ONSET.RqStomp = 0.017; ONSET.RqCheer = 0.009; ONSET.RqWobble = 0.043
local ONSET_PAD = .02
local IF_TRIM = .78 -- 2026-12-05, user: "volume too loud, turn it down a little": one uniform trim on every Inferno take keeps the mix balance
local REF = 150
local LEVEL = { [1] = .42, [2] = .55, [3] = .68, [4] = .82 }
local SECOND = { VsBed = .6, LfBed = .6, ThBed = .6, RootBed = .6, SporeBed = .6, HastenBed = .6, HardenBed = .6, HowlBed = .6, MendSwirl2 = .75, FlareStream = .7, EmberBed = .6, FlareBed = .6, BraceBed = .6, MendBed = .6, RushBed = .6, FoxRushBed = .6, CbBed = .6, IfBed = .6, SjBed = .6, RpBed = .6, RqRise = 1.15, RqRush = 1.15, RqCrash = 1.25, RqWash = .9, RqPopA = .75, RqPopB = .75, RqPopC = .75, RqGeyA = .8, RqGeyB = .8, RqGeyC = .8, RqFountA = .8, RqFountB = .8, RqSpray = .8, RqRipple = .8, RqMouth = .8, RqGeyLine = .9, RqChunks = .9, RqBubBurst = .85, RqWobble = .85 } -- beds sit well under the beats -- echo / refill passes sit under the main pass
for name, def in Defs do
	local L = LOUD[name]
	if L then
		for _, layer in def.layers do
			layer.volume = (LEVEL[def.priority or 2] or .55) * math.clamp(REF / L, .5, 4) * (SECOND[name] or 1) * (name:sub(1, 2) == "If" and IF_TRIM or 1)
			layer.volumeJitter = .04
			layer.startAt = math.max(0, (ONSET[name] or 0) - ONSET_PAD)
			layer.fadeIn = layer.fadeIn or .02 -- files now carry their own soft swell; this only guards against clicks
		end
	end
	SFX.register(name, def)
end

local M = {}
M.SFX = SFX
M.Defs = Defs
M.Ember = { "EmberBed", "EmberIgnite", "EmberCrackle", "EmberHiss", "EmberCharge", "EmberSpit", "EmberImpact", "EmberBurn" }
M.Howl = { "HowlBed", "HowlCharge", "HowlInhale", "HowlRoar", "HowlHit", "HowlFear", "HowlDown", "HowlClash" }
M.Harden = { "HardenBed", "HardenSweep", "HardenLock", "HardenPylons", "HardenPlates", "HardenGlints", "HardenIcon", "HardenMelt" }
M.Root = { "RootBed", "RootGather", "RootCoil", "RootStamp", "RootCrackRun", "RootSprout", "RootFlowerPop", "RootCageSlam", "RootFlinch", "RootCreak", "RootSqueezeSlam", "RootSapStart", "RootDrainFlow", "RootArrive", "RootBloomBurst", "RootWilt", "RootSinkRumble", "RootSettle", "RootHeave" }
M.Leafage = { "LfBed", "LfMandala", "LfPulse", "LfGather", "LfSpinOut", "LfCrown", "LfSats", "LfStorm", "LfZipA", "LfZipB", "LfZipC", "LfHitA", "LfHitB", "LfHitC", "LfHitBig", "LfFlinch", "LfSparkle", "LfShock", "LfPillar", "LfGrowA", "LfGrowB", "LfRain", "LfFade", "LfImpA", "LfImpB", "LfImpC", "LfImpBig", "LfSlice", "LfBits", "LfPetals", "LfCrack", "LfSeed", "LfTrees", "LfPops", "LfRise", "LfBoom", "LfWhirl" }
M.VerdantStorm = { "VsBed", "VsMandala", "VsHoofA", "VsHoofB", "VsHoofC", "VsLap", "VsRear", "VsRam", "VsFlyUp", "VsSkid", "VsCrash", "VsGetUp", "VsStomp", "VsBloomSlam", "VsTendril", "VsTreeUpA", "VsTreeUpB", "VsTreeOrbit", "VsFunnel", "VsRocks", "VsHalo", "VsRing", "VsGlint", "VsLeafTrail", "VsFlyTrail", "VsUpdraft", "VsApexBloom", "VsFall", "VsPillar", "VsBud", "VsBloomOpen", "VsPollen", "VsMoss", "VsSpikes", "VsDebris", "VsShockRing", "VsImplode", "VsSmackA", "VsSmackB", "VsSmackC", "VsGrass", "VsSparkDash" }
for _, n in M.Leafage do if n ~= "LfBed" then table.insert(M.VerdantStorm, n) end end
M.Thornwhip = { "ThBed", "ThRoots", "ThCore", "ThPulse", "ThLaunch", "ThWind", "ThCrack", "ThSweep", "ThWindBig", "ThCrackBig", "ThThornStick", "ThFlinch", "ThSpikes", "ThRing", "ThBurst", "ThHelix", "ThSqueeze", "ThSprout", "ThPillar", "ThVines", "ThRoar", "ThRain", "ThTrapOpen", "ThBite", "ThTrapBurst", "ThFade", "ThPull" }
M.Spore = { "SporeBed", "SporeGrow", "SporeEnergy", "SporeShake", "SporeGust", "SporeInhale", "SporeShrooms", "SporeMoon", "SporeFlop", "SporeZzz", "SporeWake" }
M.Hasten = { "HastenBed", "HastenGather", "HastenZip", "HastenRun", "HastenDizzy", "HastenPop", "HastenIcon", "HastenShake" }
M.Brace = { "BraceBed", "BracePlant", "BraceGather", "BracePop", "BraceRipple", "BraceShimmer", "BraceVanish" }
M.Mend = { "MendBed", "MendCurl", "MendSwirl", "MendSwirl2", "MendFlower", "MendBloom", "MendRain", "MendHeart" }
M.Inferno = { "IfBed", "IfCrouch", "IfGather", "IfKnot", "IfLaunch", "IfRun", "IfColumn", "IfRoll", "IfTighten", "IfHit", "IfGeyser", "IfBlob", "IfSpirits", "IfOrbit", "IfStrikeA", "IfStrikeB", "IfStrikeC", "IfStrikeHero", "IfTongue", "IfCubeRise", "IfDrop", "IfHush", "IfLand", "IfCracks", "IfTrot", "IfCubeSpin", "IfLockA", "IfLockB", "IfLockC", "IfSeal", "IfSettle", "IfSqzA", "IfSqzB", "IfSqzC", "IfPress", "IfWhite", "IfBurst", "IfPillar", "IfDebris", "IfFireworks", "IfBlockA", "IfBlockB", "IfBlockC", "IfEmbers", "IfPawA", "IfPawB", "IfPawC", "IfColA", "IfColB", "IfColC", "IfJetA", "IfJetB", "IfSurge", "IfBlobB", "IfBlobC", "IfPopA", "IfPopB", "IfTwinkleA", "IfTwinkleB", "IfBurn", "IfStoneA", "IfStoneB", "IfStoneC", "IfPulse", "IfShockRing", "IfFireworkB", "IfCrackOpen", "IfRingBurn", "IfGeyserForm", "IfGeyserRoar", "IfFireLoop", "IfSpiritSwirl", "IfCubeHum", "IfCubeBuild", "IfBoomSub", "IfExplosionCrack", "IfPillarRoar", "IfDebrisRain", "IfAftermath", "IfFlash", "IfRunFire", "IfFoeLift", "IfDizzyStars", "IfFoeThud", "IfFoxSkid", "IfHeadShake", "IfProudHop" }
M.Rush = { "RushBed", "FoxRushBed", "FoxRushWiggle", "FoxRushCharge", "RushWiggle", "RushCharge", "RushDash", "RushBonk", "RushOrb", "RushBurst", "RushDizzy", "RushFlip", "RushLand" }
M.CinderBarrage = { "CbBed", "CbCoil", "CbSigil", "CbJump", "CbLand", "CbTailFire", "CbOrbFlare", "CbOrbit", "CbThrowA", "CbThrowB", "CbThrowC", "CbHitA", "CbHitB", "CbHitC", "CbPathFire", "CbCharge", "CbDeepCoil", "CbBigJump", "CbBigThrow", "CbComet", "CbBoom", "CbShock", "CbPillar", "CbFly", "CbRingFire", "CbCrash", "CbGetUp", "CbHop", "CbEmbers" }
M.Ripple = { "RpBed", "RpGather", "RpRise", "RpThrow", "RpRush", "RpCrash", "RpFoeHit", "RpRings", "RpSecond", "RpPops", "RpRain", "RpShake", "RqRise", "RqRush", "RqCrash", "RqWash", "RqGeyLine", "RqSpray", "RqRipple", "RqMouth", "RqFountA", "RqFountB", "RqPopA", "RqPopB", "RqPopC", "RqGeyA", "RqGeyB", "RqGeyC", "RqChunks", "RqBubBurst", "RqStomp", "RqCheer", "RqWobble" }
M.SplashJet = { "SjBed", "SjInhale", "SjBlow", "SjSprayA", "SjSprayB", "SjPuffA", "SjPuffB", "SjPuffC", "SjPopA", "SjPopB", "SjPopC", "SjPopD", "SjPatter", "SjBigGasp", "SjBigInflate", "SjBigStrain", "SjBigLaunch", "SjBigFlight", "SjEngulf", "SjBigPop", "SjFilm", "SjDrift", "SjHearts", "SjRain", "SjDrips", "SjFoeShake", "SjFoeSplat" }
M.Flare = { "FlareBed", "FlareCrouch", "FlareSpin", "FlareLand", "FlareInhale", "FlareHeat", "FlareRoar", "FlareStream", "FlareSplash", "FlarePath", "FlareBurn", "FlareFinal", "FlareProud" }

-- v5 player (2026-12-01): every take owns VOICES_PER_TAKE dedicated, pre-loaded Sounds that never change SoundId.
-- Measured in a real battle: the shared LihFolkSFX pool handed takes to voices holding other ids, and the SoundId
-- swap reloaded for 0.35-0.55 s (ignite heard at .60 instead of .06, spit/impact ~.38 s late). No swaps = no reload.
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local Players = game:GetService("Players")
local VOICES_PER_TAKE = 3
local rng = Random.new()
local bank: { [string]: { voices: { any }, i: number } } = {}
local root: Instance? = nil
-- v11 glue bus: every move voice goes through one "MoveFX" group under the SFX bus. A gentle compressor glues
-- overlapping layers into one phrase, a soft EQ trims harsh highs and mud, and a short, quiet shared room
-- reverb puts all takes in the same space so each tail melts into the next instead of cutting off.
local moveBus: SoundGroup? = nil
local function bus(): SoundGroup?
	if moveBus and moveBus.Parent then return moveBus end
	local parentBus = SoundService:FindFirstChild("SFX", true)
	local g = Instance.new("SoundGroup"); g.Name = "MoveFX"; g.Volume = 1
	if not (parentBus and parentBus:IsA("SoundGroup")) then parentBus = nil end -- nested by Parent: MoveFX feeds the SFX bus
	local eq = Instance.new("EqualizerSoundEffect"); eq.LowGain = -1.5; eq.MidGain = 0; eq.HighGain = -2; eq.Priority = 3; eq.Parent = g
	local comp = Instance.new("CompressorSoundEffect"); comp.Threshold = -16; comp.Ratio = 3; comp.Attack = .006; comp.Release = .18; comp.GainMakeup = 2; comp.Priority = 2; comp.Parent = g
	local rv = Instance.new("ReverbSoundEffect"); rv.DecayTime = .55; rv.Density = 1; rv.Diffusion = 1; rv.DryLevel = 0; rv.WetLevel = -15; rv.Priority = 1; rv.Parent = g
	g.Parent = parentBus or SoundService
	moveBus = g
	return g
end
-- v11 ducking: a bigger beat (higher priority) briefly lowers the layers already ringing, then lets them back,
-- so hits read clearly and the beds sit underneath instead of fighting.
local active: { [any]: { pri: number, vol: number } } = {}
local tweens: { [any]: Tween } = {}
local function tween(s: any, info: TweenInfo, props: any): Tween
	local old = tweens[s]
	if old then old:Cancel() end
	local t = TweenService:Create(s, info, props)
	tweens[s] = t
	t:Play()
	return t
end
local function duck(pri: number, except: any)
	for s, info in active do
		if s ~= except and s.IsPlaying and info.pri < pri then
			local depth = if pri - info.pri >= 2 then .45 else .65
			tween(s, TweenInfo.new(.03, Enum.EasingStyle.Sine), { Volume = info.vol * depth })
			task.delay(.12, function()
				if active[s] == info and s.IsPlaying then tween(s, TweenInfo.new(.28, Enum.EasingStyle.Sine), { Volume = info.vol }) end
			end)
		end
	end
end
local function holder(): Instance
	if root and root.Parent then return root end
	local f = Instance.new("Folder"); f.Name = "VoxelMoveSFX voices"; f.Parent = workspace.Terrain
	root = f
	return f
end
local function newVoice(id: string): any
	local att = Instance.new("Attachment"); att.Name = id:match("%d+$") or "v"; att.Parent = holder()
	local snd = Instance.new("Sound")
	snd.SoundId = id; snd.Volume = 0; snd.Looped = false
	snd.RollOffMode = Enum.RollOffMode.InverseTapered; snd.RollOffMinDistance = 12; snd.RollOffMaxDistance = 200
	snd.SoundGroup = bus(); snd.Parent = att
	return { att = att, sound = snd, serial = 0 }
end
local function voiceAlive(v: any): boolean
	return v.sound ~= nil and v.att ~= nil and v.sound.Parent == v.att and v.att:IsDescendantOf(game)
end
local function voicesFor(id: string)
	local b = bank[id]
	if b and #b.voices > 0 then
		for k, v in b.voices do
			if not voiceAlive(v) then
				pcall(function() v.att:Destroy() end)
				b.voices[k] = newVoice(id)
			end
		end
		return b
	end
	b = { voices = {}, i = 0 }
	bank[id] = b
	for _ = 1, (id:find("0") and 12 or VOICES_PER_TAKE) do
		local att = Instance.new("Attachment"); att.Name = id:match("%d+$") or "v"; att.Parent = holder()
		local snd = Instance.new("Sound")
		snd.SoundId = id; snd.Volume = 0; snd.Looped = false
		snd.RollOffMode = Enum.RollOffMode.InverseTapered; snd.RollOffMinDistance = 12; snd.RollOffMaxDistance = 200
		snd.SoundGroup = bus(); snd.Parent = att
		table.insert(b.voices, { att = att, sound = snd, serial = 0 })
	end
	task.spawn(function()
		local list = {}
		for _, v in b.voices do table.insert(list, v.sound) end
		pcall(function() game:GetService("ContentProvider"):PreloadAsync(list) end)
	end)
	return b
end
local function idsOf(names: { string })
	local out = {}
	for _, n in names do
		local def = Defs[n]
		for _, layer in (def and def.layers or {}) do for _, id in layer.ids do table.insert(out, id) end end
	end
	return out
end
local function playLayer(layer: any, at: Vector3?, pri: number?)
	local id = layer.ids[rng:NextInteger(1, #layer.ids)]
	local b = voicesFor(id)
	-- prefer an idle, loaded voice; else the oldest one
	local v
	for k = 1, #b.voices do
		local c = b.voices[(b.i + k - 1) % #b.voices + 1]
		if not c.sound.IsPlaying then v = c; break end
	end
	b.i = b.i % #b.voices + 1
	v = v or b.voices[b.i]
	if not voiceAlive(v) then
		local k = table.find(b.voices, v)
		local nv = newVoice(id)
		if k then b.voices[k] = nv end
		v = nv
	end
	v.serial += 1
	local serial, s = v.serial, v.sound
	local cam = workspace.CurrentCamera
	v.att.WorldPosition = at or (cam and cam.CFrame.Position) or Vector3.zero
	if not s.SoundGroup then s.SoundGroup = bus() end
	local p = layer.pitch
	s.PlaybackSpeed = if p then rng:NextNumber(p.Min, p.Max) else 1
	local vol = (layer.volume or 1) * (1 + (rng:NextNumber() - .5) * 2 * (layer.volumeJitter or 0))
	s.TimePosition = layer.startAt or 0
	s.Volume = if layer.fadeIn then 0 else vol
	-- v2 fix (2026-12-05): the watchdog below re-played any take that had already FINISHED before its check (a finished Sound resets TimePosition to 0), so short takes (< .6 s) sounded twice, about .5 s late
	local started, done = false, false
	local pc = s.Played:Connect(function() started = true end)
	s:Play()
	local startAt = layer.startAt or 0
	if not s.IsLoaded then task.spawn(function() pcall(function() game:GetService("ContentProvider"):PreloadAsync({ s }) end) end) end
	for _, wt in { .08, .25, .6 } do -- watchdog: a Play() that never started (asset evicted / still loading, device hiccup) is retried up to 3 times
		task.delay(wt, function()
			if v.serial == serial and not started and not done and not s.IsPlaying and s.Parent and s.TimePosition < startAt + .01 then
				pcall(function() s.TimePosition = startAt; s:Play() end)
			end
		end)
	end
	task.delay(.7, function() pc:Disconnect() end) -- the watchdog is done by then
	local info = { pri = pri or 2, vol = vol }
	active[s] = info
	if (pri or 2) >= 3 then duck(pri or 2, s) end
	local conn; conn = s.Ended:Connect(function() done = true; pc:Disconnect(); if active[s] == info then active[s] = nil end; conn:Disconnect() end)
	if layer.fadeIn then tween(s, TweenInfo.new(layer.fadeIn, Enum.EasingStyle.Sine), { Volume = vol }) end
	if layer.duration then
		local fade = math.min(layer.fadeOut or .08, layer.duration)
		task.delay(layer.duration - fade, function()
			if v.serial ~= serial then return end
			tween(s, TweenInfo.new(fade, Enum.EasingStyle.Sine, Enum.EasingDirection.In), { Volume = 0 })
			task.delay(fade, function() if v.serial == serial then s:Stop() end end)
		end)
	end
end
local ready = false
function M.ready()
	if ready then return end
	ready = true
	pcall(SFX.setupBuses)
	for _, id in idsOf(M.Ember) do voicesFor(id) end
	for _, id in idsOf(M.Flare) do voicesFor(id) end
	for _, id in idsOf(M.Brace) do voicesFor(id) end
	for _, id in idsOf(M.Harden) do voicesFor(id) end
	for _, id in idsOf(M.Hasten) do voicesFor(id) end
	for _, id in idsOf(M.Spore) do voicesFor(id) end
	for _, id in idsOf(M.Root) do voicesFor(id) end
	for _, id in idsOf(M.Thornwhip) do voicesFor(id) end
	for _, id in idsOf(M.Leafage) do voicesFor(id) end
	for _, id in idsOf(M.VerdantStorm) do voicesFor(id) end
	for _, id in idsOf(M.Howl) do voicesFor(id) end
	for _, id in idsOf(M.Mend) do voicesFor(id) end
	for _, id in idsOf(M.Rush) do voicesFor(id) end
	for _, id in idsOf(M.Inferno) do voicesFor(id) end
	for _, id in idsOf(M.CinderBarrage) do voicesFor(id) end
	for _, id in idsOf(M.SplashJet) do voicesFor(id) end
	for _, id in idsOf(M.Ripple) do voicesFor(id) end
end
task.spawn(function()
	while true do
		task.wait(4)
		local list = {}
		for _, b in bank do for _, v in b.voices do if v.sound and v.sound.Parent and not v.sound.IsPlaying and not v.sound.IsLoaded then table.insert(list, v.sound) end end end
		if #list > 0 then pcall(function() game:GetService("ContentProvider"):PreloadAsync(list) end) end
	end
end)
function M.preload(names: { string }) M.ready(); for _, id in idsOf(names) do voicesFor(id) end end
function M.lead(name: string): number local a = ANCH[name]; if not a then return 0 end; return math.max(0, a - ((ONSET[name] or 0) - ONSET_PAD)) end
-- v12: the first cue of a move also starts that move's continuous bed (once per 1.5 s), so every beat sits on one sound
local BED_FOR = { VsMandala = "VsBed", LfMandala = "LfBed", ThRoots = "ThBed", RootGather = "RootBed", SporeGrow = "SporeBed", HastenGather = "HastenBed", HardenSweep = "HardenBed", HowlCharge = "HowlBed", EmberIgnite = "EmberBed", FlareCrouch = "FlareBed", FlareSpin = "FlareBed", BracePlant = "BraceBed", MendCurl = "MendBed", RushWiggle = "RushBed", FoxRushWiggle = "FoxRushBed", CbCoil = "CbBed", IfCrouch = "IfBed", SjInhale = "SjBed", RpGather = "RpBed" }
local bedAt: { [string]: number } = {}
function M.play(name: string, at: Vector3?)
	M.ready()
	local lp = Players.LocalPlayer
	if lp and lp:GetAttribute("VW_sound") == false then return end
	local bed = BED_FOR[name]
	if bed and os.clock() - (bedAt[bed] or -9) > 1.5 then
		bedAt[bed] = os.clock()
		local bd = Defs[bed]
		if bd then for _, layer in bd.layers do playLayer(layer, at, 1) end end
	end
	local def = Defs[name]
	if not def then return end
	for _, layer in def.layers do
		local d = layer.delay or 0
		if d > 0 then task.delay(d, playLayer, layer, at, def.priority) else playLayer(layer, at, def.priority) end
	end
end
task.defer(M.ready) -- load every move voice as soon as the client requires this module
return M
