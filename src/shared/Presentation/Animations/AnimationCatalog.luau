-- Presentation data only. Beat rows: anticipation, travel, recovery, rig landmark, pose style.
local families={Sunflare="Fox",Groveheart="Stag",Craglord="Cairnback",Rivercrest="Brookfin"}
local beats={
 -- anticipation, flight, recovery, landmark, action style
 Ember={1.0,.38,.7,"mouth","breath"},Flare={1.05,.25,1.3,"mouth","breath"},
 Rush={.78,.28,1.12,"fore","dash"} --[[ shared cute Rush (2026-12-01), same beats for every species ]],Struggle={.31,.38,.39,"fore","scramble"},
 Quake={.52,.51,.45,"ground","stamp"},Boulder={.44,.55,.39,"fore","pitch"},
 Ripple={.6,.45,3.2,"fore","shake"},Riptide={1.3,4.7,2.8,"fore","shake"},Spore={1.05,.95,4.25,"crown","shake"},Root={.5,.5,2.2,"fore","shake"},Thornwhip={1.4,2.6,2.5,"fore","shake"},Leafage={1.25,.16,1.16,"fore","flick"},VerdantStorm={1.4,.3,8.5,"fore","shake"},CinderBarrage={1.4,.3,4.4,"fore","flick"},Inferno={4.1,.3,10.3,"fore","dash"},SplashJet={.85,.57,6.381,"mouth","breath"},
 Gust={1.75,.40,1.25,"wing","sweep"},Arc={.40,.24,.36,"crown","snap"},
 Rime={.43,.52,.40,"ground","rake"},Mirage={.51,.43,.41,"crown","weave"},
 Wisp={.44,.56,.40,"tail","flick"},Brace={.55,.20,.95,"chest","brace"} --[[ shared Brace (2026-12-01): every species on Fox's approved beats ]],
 Howl={.55,.30,1.15,"mouth","breath"},Harden={.55,.20,.95,"chest","brace"},Hasten={.60,.15,3.3,"chest","brace"}, -- shared Harden (2026-12-02): Brace beats

 Mend={.65,.25,1.0,"chest","bloom"} --[[ shared Mend: every species on Fox's approved beats ]],
}
local gait={
 Fox={1.16,.96,.65},Sunflare={1.05,1.12,.71},Stag={.92,.82,1.0},Groveheart={.81,.72,1.08},
 Cairnback={.68,.47,1.40},Craglord={.61,.39,1.56},Brookfin={.97,.83,.71},Rivercrest={.87,.96,.80},Kitelet={1.24,1.16,.48},
}
return {
 families=families, gaits=gait, beats=beats,
 speciesBeats={Fox={Rush={.78,.28,1.12,"fore","dash"},Brace={.55,.20,.95,"chest","brace"},Mend={.65,.25,1.0,"chest","bloom"}},Sunflare={Rush={.78,.28,1.12,"fore","dash"},Brace={.55,.20,.95,"chest","brace"},Mend={.65,.25,1.0,"chest","bloom"}}},
 -- Cues keep authoring order; the timeline schedules their absolute timestamps.
 markers={Fox={}}, -- old ghost-wolf Rush markers removed 2026-12-01 (cute Rush, RushBonk renderer)
 attackPoses={["*"]={Rush="RushPoses",Brace="BracePoses",Mend="MendPoses",Howl="HowlPoses",Harden="HardenPoses",Hasten="HastenPoses",Spore="SporePoses",Root="RootPoses",Thornwhip="ThornwhipPoses",Leafage="LeafagePoses",VerdantStorm="StormPoses",CinderBarrage="CinderPoses",Inferno="InfernoPoses",SplashJet="SplashJetPoses",Ripple="RipplePoses",Riptide="RiptidePoses"},Fox={Mend="MendPoses",Brace="BracePoses",Rush="RushPoses",Flare="FlarePoses",Gust="GustPoses",Ember="EmberPoses"},Sunflare={Rush="RushPoses",Mend="MendPoses",Brace="BracePoses",Gust="GustPoses",Ember="EmberPoses",Flare="FlarePoses"},Kitelet={Gust="GustPoses"},
  Rivercrest={Gust="GustPoses"},Brookfin={Gust="GustPoses"}},
 reactionPoses={leafageHit="LeafagePoses",stormHit="StormPoses",cinderHit="CinderPoses",infernoHit="InfernoPoses",splashHit="SplashJetPoses",rippleHit="RipplePoses",riptideHit="RiptidePoses",rushHit="FoxPoses",rushDodge="FoxPoses",gustHit="GustPoses"},
}
