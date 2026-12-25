--!nonstrict
-- Mend (Fox): cute healing bloom. Curl up -> pink/mint petals spiral up around Fox -> they snap into a 5-petal flower
-- above its head -> the flower BLOOMS (vault Skyrim Healing burst, recoloured mint) -> bursts, sparkles rain down and heal
-- -> a green heart (vault 4x4HeartDissolve flipbook) + voxel heart pops above, rises, fades. No text in the world.
-- Beats (AnimationCatalog speciesBeats Fox.Mend = {.65,.25,1.0}): flower .6, bloom .65, burst .9, heart 1.0, life 2.4.
local Kit = require(script.Parent:WaitForChild("MoveKit"))
local Brace = script.Parent:WaitForChild("BraceShield")
local HEAL = require(Brace:WaitForChild("BuffHeal")); Kit.expand(HEAL)
local GLINT = require(Brace:WaitForChild("BuffGlint")); Kit.expand(GLINT)
local HEART = require(script:WaitForChild("Heart")); Kit.expand(HEART)
local M = {}
M.T = {curl = .05, swirl0 = .1, flower = .6, bloom = .65, burst = .9, heart = 1.0, wilt = 1.75, life = 2.6}
local T = M.T
local PETAL_TEX = 0
M.preload = Kit.preloader({HEAL, GLINT, HEART}, {PETAL_TEX})
do
 local base = M.preload
 local primed = false
 M.preload = function()
  if not primed then
   primed = true
   pcall(function() local V = require(game:GetService("ReplicatedStorage"):WaitForChild("Presentation"):WaitForChild("SFX"):WaitForChild("VoxelMoveSFX", 2)); V.preload(V.Mend or {}) end)
  end
  return base()
 end
end
local PINK, PINK2, MINT, LEAF, GOLD, CREAM = Color3.fromHex("ffb3d1"), Color3.fromHex("ff8fc0"), Color3.fromHex("9ff0c0"), Color3.fromHex("5fcf86"), Color3.fromHex("ffe27a"), Color3.fromHex("fff6e8")
local function backOut(u) u = math.clamp(u, 0, 1); local c1 = 2.2; return 1 + (c1 + 1) * (u - 1) ^ 3 + c1 * (u - 1) ^ 2 end
local function ease(u) u = math.clamp(u, 0, 1); return u * u * (3 - 2 * u) end

function M.play(parent, ctx)
 local K, keep = Kit.new(parent, ctx, {name = "Mend", life = T.life})
 if not K then return keep end
 task.defer(M.preload)
 local f = K.f
 local up = Kit.up
 local h, s = f.h, f.s
 local PS = 2.1 * s -- part scale: petals/flower/heart read at battle distance
 local ground = f.src
 local chest = ground + up * h * .45
 local flowerPos = ground + up * h * 1.25
 local lightH = K:holder("Core", CFrame.new(chest))
 local light = K:light("9ff0c0", 10, lightH)

 local function part(name, shape, col, mat)
  local p = K:holder(name, CFrame.new(chest))
  p.Shape = Enum.PartType.Block; p.Color = col; p.Material = mat or Enum.Material.SmoothPlastic; p.Transparency = 1
  if shape == Enum.PartType.Ball then
   -- Ball parts are always round (smallest axis); a Sphere SpecialMesh stretches with Size -> real petal/leaf ovals
   local sm = Instance.new("SpecialMesh"); sm.MeshType = Enum.MeshType.Sphere; sm.Parent = p
  end
  return p
 end
 ---------------- petals: 10 swirl up around Fox; the first 5 become the flower petals, 3 become leaves
 local petals = {}
 for i = 1, 10 do
  local col = i % 2 == 0 and PINK or (i % 3 == 0 and MINT or PINK2)
  table.insert(petals, {p = part("Petal", Enum.PartType.Ball, col, Enum.Material.SmoothPlastic), a = i / 10 * math.pi * 2, d = (i - 1) * .006, i = i})
 end
 local center = part("FlowerCore", Enum.PartType.Ball, GOLD, Enum.Material.Neon)
 local leaves = {}
 for i = 1, 2 do table.insert(leaves, part("Leaf", Enum.PartType.Ball, LEAF)) end
 -- PIXEL HEART: 7x6 cubes (voxel-game style) in pinks, with a white-pink shine pixel and a deeper rim; pops in pixel by pixel
 local HEART_ROWS = {".XX.XX.", "XXXXXXX", "XXXXXXX", ".XXXXX.", "..XXX..", "...X..."}
 local HP_RIM, HP_BODY, HP_LIGHT, HP_SHINE = Color3.fromHex("e8508f"), Color3.fromHex("ff7fb4"), Color3.fromHex("ffa8cf"), Color3.fromHex("fff0f6")
 local heartPix = {}
 for r, row in HEART_ROWS do
  for c = 1, #row do
   if row:sub(c, c) == "X" then
    local left, right = row:sub(c - 1, c - 1), row:sub(c + 1, c + 1)
    local up_ = HEART_ROWS[r - 1] and HEART_ROWS[r - 1]:sub(c, c) or "."
    local dn = HEART_ROWS[r + 1] and HEART_ROWS[r + 1]:sub(c, c) or "."
    local edge = left ~= "X" or right ~= "X" or up_ ~= "X" or dn ~= "X"
    local col = edge and HP_RIM or ((r <= 3 and c <= 3) and HP_LIGHT or HP_BODY)
    if r == 2 and c == 2 then col = HP_SHINE end
    local p = part("HeartPix", nil, col)
    table.insert(heartPix, {p = p, x = c - 4, y = 3.5 - r, d = (math.abs(c - 4) + r) * .012, col = col})
   end
  end
 end
 local heartParts = {}

 ---------------- falling petal particles (game texture) + vault layers
 local flowerH = K:holder("Flower", CFrame.new(flowerPos), Vector3.new(h * .8, .2, h * .8))
 local rain = Instance.new("ParticleEmitter")
 rain.Texture = "rbxassetid://" .. PETAL_TEX; rain.Rate = 0; rain.Enabled = false
 rain.Color = ColorSequence.new(PINK, MINT); rain.LightEmission = .3; rain.Lifetime = NumberRange.new(.8, 1.2)
 rain.Speed = NumberRange.new(1, 3); rain.SpreadAngle = Vector2.new(60, 60); rain.EmissionDirection = Enum.NormalId.Bottom
 rain.Acceleration = Vector3.new(0, -4 * s, 0); rain.Drag = 1.5; rain.RotSpeed = NumberRange.new(-180, 180); rain.Rotation = NumberRange.new(0, 360)
 rain.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, .35 * s), NumberSequenceKeypoint.new(1, .1 * s)})
 rain.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(.7, 0), NumberSequenceKeypoint.new(1, 1)})
 rain.Parent = flowerH; table.insert(K.all, rain)
 K:burst(rain, 18, T.burst); K:window(rain, T.burst, T.burst + .5, 30, true)

 local REMAP = {ff8e4c = "4fd47f", ff5015 = "22a85a", ff6d3c = "6ee09a", ff561d = "6ee09a", ff5825 = "ffe6a0", ff612c = "8fe8b0"} -- saturated green: pale mint blew out to white in daylight
 local OVER = {LightRays = {Lifetime = .9, Brightness = 2.2}, Light = {Lifetime = {.4, .7}, Brightness = 2.5}, Ring = {Brightness = 4},
  Specs = {Lifetime = {.8, 1.4}}, Cracks = {Lifetime = .9, Brightness = 3}}
 local healE = {}
 for _, r in HEAL do
  local o = table.clone(OVER[r.n] or {})
  if type(r.p.Color) == "string" and REMAP[r.p.Color] then o.Color = REMAP[r.p.Color] end
  healE[r.n] = K:emitter(r, flowerH, 1.7 * s, o)
 end
 K:burst(healE.LightRays, 2, T.bloom); K:burst(healE.Specs, 1, T.bloom); K:burst(healE.Cracks, 1, T.burst)
 K:window(healE.Light, T.bloom, T.bloom + .3, 14); K:window(healE.Ring, T.bloom, T.bloom + .35, 4); K:window(healE.RingBG, T.bloom, T.bloom + .35, 4)
 K:window(healE.Slashes, T.bloom, T.bloom + .45, 3); K:window(healE["Slashes#2"], T.bloom, T.bloom + .45, 3)
 K:window(healE.Specs, T.bloom, T.burst + .4, 25, true)
 -- sparkle rain (Chromatic's Spinners glints) falling from the flower onto Fox
 local rainH = K:holder("SparkRain", CFrame.new(flowerPos), Vector3.new(h * .9, .2, h * .9))
 for _, r in GLINT do
  local o = r.n == "dots" and {Color = "c8f7da", Acceleration = {0, -10, 0}, EmissionDirection = "Bottom"} or {Color = "eafff2"}
  local e = K:emitter(r, rainH, .8 * s, o)
  if r.n == "dots" then K:burst(e, 12, T.burst); K:window(e, T.burst, T.burst + .6, 40, true)
  else K:window(e, T.bloom, T.burst + .5, 8) end
 end
 -- heart: vault 4x4HeartDissolve flipbook (recoloured mint -> pink rim) behind the voxel heart
 local heartPos = ground + up * h * 1.55
 local heartH = K:holder("Heart", CFrame.new(heartPos))
 local hf = K:emitter(HEART[1], heartH, 1.1 * s, {Color = {{0, "ff8fc0"}, {.6, "ffb8d8"}, {1, "ffb8d8"}}, LightEmission = .5, Brightness = 2, Lifetime = 1.1})
 K:burst(hf, 1, T.heart)
 -- rising mint motes from Fox's feet while healing
 local feet = K:holder("Feet", CFrame.new(ground + up * .2), Vector3.new(h * .9, .2, h * .9))
 local motes = Instance.new("ParticleEmitter")
 motes.Texture = "rbxassetid://" .. GLINT[1].tex; motes.Rate = 0; motes.Enabled = false; motes.LightEmission = 1
 motes.Color = ColorSequence.new(MINT); motes.Lifetime = NumberRange.new(.6, 1); motes.Speed = NumberRange.new(2, 4)
 motes.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, .5 * s), NumberSequenceKeypoint.new(1, 0)})
 motes.Parent = feet; table.insert(K.all, motes)
 K:window(motes, T.burst, T.burst + .8, 24, true)

 K:every(function(t)
  local cam = workspace.CurrentCamera
  -- petals: spiral up and in, then snap to flower slots
  for _, pe in petals do
   local p = pe.p
   local u = math.clamp((t - T.swirl0 - pe.d) / (T.flower - T.swirl0), 0, 1)
   if t < T.swirl0 + pe.d then p.Transparency = 1; continue end
   local inFlower = pe.i <= 5
   local pos, cf, size
   if t < T.flower then
    local ang = pe.a + u * 9
    local r = h * (.95 - .55 * ease(u))
    pos = ground + up * h * (.1 + 1.15 * ease(u)) + Vector3.new(math.cos(ang) * r, 0, math.sin(ang) * r)
    cf = CFrame.new(pos) * CFrame.Angles(t * 6 + pe.i, t * 4, pe.i)
    size = Vector3.new(.5, .14, .32) * PS * (.6 + .4 * u)
    p.Transparency = .05
   elseif inFlower and t < T.burst then
    local k = backOut((t - T.flower) / .18)
    local bloom = t > T.bloom and 1 + .35 * backOut((t - T.bloom) / .2) or 1
    local ang = (pe.i - 1) / 5 * math.pi * 2 + t * .8
    local face = cam and CFrame.lookAt(flowerPos, cam.CFrame.Position) or CFrame.new(flowerPos)
    cf = face * CFrame.Angles(0, 0, ang) * CFrame.new(0, .32 * PS * bloom * k, 0) * CFrame.Angles(math.rad(-15), 0, 0)
    size = Vector3.new(.34, .55, .12) * PS * k * bloom
    p.Transparency = 0
   else
    -- non-flower petals drift down and fade; flower petals fly out on the burst
    local v = (t - (inFlower and T.burst or T.flower)) / .5
    if v > 1 then p.Transparency = 1; continue end
    local ang = pe.a + t * 3
    pos = flowerPos + Vector3.new(math.cos(ang), -1.4 * v, math.sin(ang)) * h * .55 * v
    cf = CFrame.new(pos) * CFrame.Angles(t * 8, t * 5, pe.i)
    size = Vector3.new(.34, .12, .5) * PS
    p.Transparency = math.clamp(v, 0, 1)
   end
   p.Size = size; p.CFrame = cf
  end
  -- flower core + leaves
  if t >= T.flower and t < T.burst + .1 then
   local k = backOut((t - T.flower) / .18)
   local bloom = t > T.bloom and 1 + .3 * backOut((t - T.bloom) / .2) or 1
   local pop = t > T.burst and 1 + 2 * (t - T.burst) / .1 or 1
   center.Size = Vector3.one * .3 * PS * k * bloom * pop; center.CFrame = CFrame.new(flowerPos)
   center.Transparency = t > T.burst and math.clamp((t - T.burst) / .1, 0, 1) or 0
   for i, lf in leaves do
    local sg = i == 1 and 1 or -1
    lf.Size = Vector3.new(.55, .12, .3) * PS * k; lf.CFrame = CFrame.new(flowerPos - up * .45 * PS) * CFrame.Angles(0, t * .8, sg * math.rad(25)) * CFrame.new(sg * .45 * PS, 0, 0)
    lf.Transparency = t > T.burst and 1 or .05
   end
  else
   center.Transparency = 1; for _, lf in leaves do lf.Transparency = 1 end
  end
  -- pixel heart: each cube pops in from the centre out, the whole heart bobs/beats, rises and fades
  if t >= T.heart and t < T.life - .1 then
   local u = (t - T.heart) / (T.life - .1 - T.heart)
   local beat = 1 + .08 * math.max(0, math.sin((t - T.heart) * 9)) * (1 - u)
   local pos = heartPos + up * h * .35 * (1 - (1 - u) ^ 2)
   local face = cam and CFrame.lookAt(pos, cam.CFrame.Position) or CFrame.new(pos)
   heartH.CFrame = face
   local px = .2 * PS * beat
   local fade = math.clamp((u - .55) / .45, 0, 1)
   for _, hp in heartPix do
    local k = math.max(0, backOut((t - T.heart - hp.d) / .2))
    if k > .02 then
     hp.p.Size = Vector3.new(px * .96, px * .96, px * .6) * k
     hp.p.CFrame = face * CFrame.new(hp.x * px, hp.y * px, 0)
     hp.p.Transparency = fade
    else hp.p.Transparency = 1 end
   end
  else
   for _, hp in heartPix do hp.p.Transparency = 1 end
  end
  -- light: soft mint, swells on bloom and while healing
  lightH.CFrame = CFrame.new(t < T.burst and flowerPos or chest)
  light.Brightness = Kit.after(t, T.bloom, 1.2, .3) + Kit.after(t, T.burst, 1, .5) + (t > T.swirl0 and t < T.heart + .6 and .3 or 0)
  light.Range = h * 2.2
 end)

 ---------------- HEALING GARDEN around Fox (vault Model#9 'Tarnished Soul Rift' vines/aura/petals/specks + Model#7 plant sprouts,
 -- recoloured green/pink; voxel ground flowers + grass tufts built like the head flower). Grows .05-.7, holds, wilts 1.75-2.5.
 local GD = require(script:WaitForChild("Garden")); Kit.expand(GD.shrine); Kit.expand(GD.sprout)
 local G = h * 1.15
 local GREEN, GREEN2, DEEPG = Color3.fromHex("4fbf6a"), Color3.fromHex("8fe3a0"), Color3.fromHex("2f8a4c")
 local GREMAP = {ffe26f = "b6f5c4", fff672 = "ff9cc8", fff04f = "8fe3a0", f4ff93 = "c8f7d2", fff375 = "e8ffe8", ffff7c = "5fd07a",
  ["3172ff"] = "4fbf6a", ["40a3ff"] = "8fe3a0", ["234bff"] = "c8f7d2"}
 local function recol(r) local c = r.p.Color; if type(c) == "string" and GREMAP[c] then return GREMAP[c] end; if type(c) == "table" then return {{0, "3fa85e"}, {1, "8fe3a0"}} end end
 local floor = K:holder("GardenFloor", CFrame.new(ground + up * .15), Vector3.new(G * 2, .1, G * 2))
 -- ground ripples + mist + rising specks (Model#7)
 local spE = {}
 for _, r in GD.sprout do if r.n ~= "plants" then spE[r.n] = K:emitter(r, floor, .55 * s, {Color = recol(r), Brightness = r.n == "groundsplash" and 1 or nil}) end end
 K:burst(spE.groundsplash, 1, T.curl); K:burst(spE.groundsplash, 1, T.bloom)
 K:window(spE.groundwiggle, T.curl, T.flower, 6); K:window(spE.mistglow, .15, T.wilt, 10, true)
 K:window(spE.squarespecs, .3, T.wilt, 10, true)
 -- plant sprouts at 12 ring points (Model#7 'plants' 8x8 flipbook, grows up out of the ground)
 local plantRec = Kit.find(GD.sprout, "plants")
 for k = 1, 12 do
  local a = k / 12 * math.pi * 2 + .2
  local rr = G * (k % 2 == 0 and .95 or .75)
  local ph = K:holder("Sprout", CFrame.new(ground + Vector3.new(math.cos(a) * rr, .05, math.sin(a) * rr)))
  local e = K:emitter(plantRec, ph, .55 * s, {Color = k % 3 == 0 and "8fe3a0" or "4fbf6a", LightEmission = 0, Brightness = 2, Lifetime = {1.6, 2}})
  K:burst(e, 1, .25 + k * .02); K:burst(e, 1, .55 + k * .015)
 end
 -- ivy: 6 vault Vine beams + Aura glows spiralling up around Fox, growing in from the ground (transparency wipe)
 local VR, AR = GD.beams[1], GD.beams[2]
 local vines = {}
 for k = 1, 6 do
  local a = k / 6 * math.pi * 2
  local sg = k % 2 == 0 and 1 or -1
  local p0 = K:holder("VineRoot", CFrame.new(ground + Vector3.new(math.cos(a) * G * .9, .1, math.sin(a) * G * .9)))
  local a2 = a + sg * 2.1
  local top = ground + up * h * (1.05 + .12 * (k % 3)) + Vector3.new(math.cos(a2) * h * .32, 0, math.sin(a2) * h * .32)
  local p1 = K:holder("VineTip", CFrame.new(top))
  local at0, at1 = Instance.new("Attachment"), Instance.new("Attachment"); at0.Parent = p0; at1.Parent = p1
  local function beam(rec, wmul, col, br)
   local b = Instance.new("Beam")
   b.Attachment0, b.Attachment1 = at0, at1
   b.Texture = "rbxassetid://" .. rec.tex; b.TextureMode = Enum.TextureMode.Wrap; b.TextureLength = rec.p.TL; b.TextureSpeed = rec.p.TSp
   b.Width0 = rec.p.W0 * s * wmul; b.Width1 = rec.p.W1 * s * wmul; b.LightEmission = rec.p.LE; b.Brightness = br; b.Color = ColorSequence.new(col)
   b.FaceCamera = true; b.Segments = rec.p.Seg; b.ZOffset = rec.p.Z or 0
   b.CurveSize0 = rec.p.CurveSize0 * s * sg * 1.4; b.CurveSize1 = rec.p.CurveSize1 * s * sg * 1.4
   b.Transparency = NumberSequence.new(1); b.Parent = p0
   return b
  end
  table.insert(vines, {v = beam(VR, 1.5, Color3.fromHex("3fbf62"), 4.5), a = beam(AR, .55, Color3.fromHex("9ff0c0"), 2), d = .15 + k * .04}) -- thicker/brighter for daylight (override)
 end
 local function wipe(g0, base, endT)
  g0 = math.clamp(g0, 0, 1)
  if g0 <= .01 then return NumberSequence.new(1) end
  local e = math.min(g0 + .04, 1)
  local kp = {NumberSequenceKeypoint.new(0, endT), NumberSequenceKeypoint.new(math.max(.001, g0 * .5), base)}
  if g0 < .99 then table.insert(kp, NumberSequenceKeypoint.new(g0, base)); table.insert(kp, NumberSequenceKeypoint.new(e, 1)); if e < 1 then table.insert(kp, NumberSequenceKeypoint.new(1, 1)) end
  else table.insert(kp, NumberSequenceKeypoint.new(1, base)) end
  return NumberSequence.new(kp)
 end
 -- voxel ground flowers (8) with vault petal rings (Model#9 'petal' x4 per flower) + sparkle specks
 local gflowers = {}
 local petRecs = {}
 for _, r in GD.shrine do if r.n:match("^petal") then table.insert(petRecs, r) end end
 local fSpec = Kit.find(GD.shrine, "FlowerSpec")
 for k = 1, 8 do
  local a = k / 8 * math.pi * 2 + .4
  local rr = G * (k % 2 == 0 and 1.05 or .85)
  local pos = ground + Vector3.new(math.cos(a) * rr, .1, math.sin(a) * rr)
  local col = k % 3 == 0 and Color3.fromHex("fff0a8") or (k % 2 == 0 and PINK or PINK2)
  local fp = {}
  for j = 1, 5 do fp[j] = part("GFPetal", Enum.PartType.Ball, col) end
  local core = part("GFCore", Enum.PartType.Ball, GOLD, Enum.Material.Neon)
  local stem = part("GFStem", nil, GREEN)
  local fh = K:holder("GFlower", CFrame.new(pos + up * .35 * PS))
  for _, r in petRecs do
   local hp = K:holder("GFPet", CFrame.new(pos + up * .3 * PS) * CFrame.new(r.pos and Vector3.new(r.pos[1], r.pos[2], r.pos[3]) * PS or Vector3.zero) * CFrame.Angles(math.rad(r.ori[1]), math.rad(r.ori[2]), 0))
   local e = K:emitter(r, hp, .9 * s, {Color = k % 2 == 0 and "ff9cc8" or "ffc2dc"})
   K:window(e, .45 + k * .04, T.wilt, 4)
  end
  local se = K:emitter(fSpec, fh, .9 * s, {Color = "e8ffe8"})
  K:window(se, .5 + k * .04, T.wilt, 3)
  gflowers[k] = {pos = pos, fp = fp, core = core, stem = stem, d = .35 + k * .04, spin = a}
 end
 -- voxel grass tufts (6 tufts x 4 blades) between the flowers
 local blades = {}
 for k = 1, 6 do
  local a = k / 6 * math.pi * 2 + .15
  local base = ground + Vector3.new(math.cos(a) * G * .7, 0, math.sin(a) * G * .7)
  for j = 1, 4 do
   local p = part("Blade", nil, j % 2 == 0 and GREEN or GREEN2)
   table.insert(blades, {p = p, base = base + Vector3.new((j - 2.5) * .18 * PS, 0, ((j % 2) - .5) * .2 * PS), hgt = (.55 + .2 * (j % 3)) * PS, tilt = (j - 2.5) * .22, d = .22 + k * .03 + j * .015, ph = k + j})
  end
 end
 -- garden glow at Fox's core (Model#9 Soft Flames, flat) + halo/shine at the head flower on bloom
 local core = K:emitter(Kit.find(GD.shrine, "Soft Flames"), floor, .7 * s, {Color = "8fe3a0", Brightness = 1.5})
 K:window(core, .1, T.wilt, 2)
 local haloH = K:holder("GardenHalo", CFrame.new(flowerPos))
 for _, n in {"Halo", "Light shine", "Light shine#2"} do
  local r = Kit.find(GD.shrine, n)
  local e = K:emitter(r, haloH, .5 * s, {Color = recol(r), Brightness = 2.5})
  K:burst(e, 1, T.bloom); K:burst(e, 1, T.burst)
 end

 K:every(function(t)
  -- ivy grow / hold / wilt (wipe from the root up, then fade from the top)
  for _, vn in vines do
   local grow = math.clamp((t - vn.d) / .45, 0, 1)
   local wilt = math.clamp((t - T.wilt - vn.d * .3) / .5, 0, 1)
   local g0 = (1 - (1 - grow) ^ 2) * (1 - wilt)
   vn.v.Transparency = wipe(g0, 0, .35)
   vn.a.Transparency = wipe(g0, .7, .95)
  end
  -- ground flowers: stem rises, petals open like a cup with back-out, gentle bob; close and sink on wilt
  for _, gf in gflowers do
   local k = math.max(0, backOut((t - gf.d) / .3))
   local close = math.clamp((t - T.wilt - gf.d * .2) / .4, 0, 1)
   local open = k * (1 - close)
   local stemH = .45 * PS * math.min(1, k) * (1 - close * .8)
   gf.stem.Size = Vector3.new(.08 * PS, math.max(.01, stemH), .08 * PS); gf.stem.CFrame = CFrame.new(gf.pos + up * stemH / 2)
   gf.stem.Transparency = (k > .02 and close < .99) and 0 or 1
   local head = gf.pos + up * (stemH + .05 * PS) + up * math.sin(t * 5 + gf.spin) * .03 * PS
   for j, p in gf.fp do
    local ang = (j - 1) / 5 * math.pi * 2 + gf.spin + t * .4
    p.Size = Vector3.new(.24, .07, .4) * PS * math.max(.01, open)
    p.CFrame = CFrame.new(head) * CFrame.Angles(0, ang, 0) * CFrame.new(0, 0, -.18 * PS * open) * CFrame.Angles(math.rad(-35 * open), 0, 0)
    p.Transparency = open > .02 and 0 or 1
   end
   gf.core.Size = Vector3.one * .16 * PS * math.max(.01, open); gf.core.CFrame = CFrame.new(head + up * .03 * PS)
   gf.core.Transparency = open > .02 and 0 or 1
  end
  -- grass: blades spring up with overshoot, sway, shrink on wilt
  for _, b in blades do
   local k = math.max(0, backOut((t - b.d) / .3))
   local close = math.clamp((t - T.wilt - .1) / .45, 0, 1)
   local hh = b.hgt * k * (1 - close)
   if hh > .02 then
    local sway = math.sin(t * 4 + b.ph) * .12
    b.p.Size = Vector3.new(.09 * PS, hh, .05 * PS)
    b.p.CFrame = CFrame.new(b.base) * CFrame.Angles(0, b.ph, b.tilt + sway) * CFrame.new(0, hh / 2, 0)
    b.p.Transparency = 0
   else b.p.Transparency = 1 end
  end
 end)

 -- sounds (VoxelMoveSFX defs, started AUDIO_LATENCY early); skipped in manual mode
 local okS, V = pcall(function() return not ctx.manual and not ctx.mute and require(game:GetService("ReplicatedStorage"):WaitForChild("Presentation"):WaitForChild("SFX"):WaitForChild("VoxelMoveSFX", 2)) or nil end)
 V = okS and V or nil
 local AUDIO_LATENCY = .07
 local function sfx(t, name, pos) K:at(math.max(0, t - AUDIO_LATENCY), function() if V then V.play(name, pos) end end) end
 sfx(T.curl, "MendCurl", ground); sfx(T.swirl0, "MendSwirl", chest); sfx(.38, "MendSwirl2", chest); sfx(T.flower, "MendFlower", flowerPos)
 sfx(T.bloom, "MendBloom", flowerPos); sfx(T.burst, "MendRain", chest); sfx(T.heart, "MendHeart", heartPos)
 return K:run()
end
return M
