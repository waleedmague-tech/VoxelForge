--!nonstrict
-- HOWL (2026-12-01, shared support move, same look for every Voxelmon). A terrifying howl: the foe's Accuracy drops 1 stage.
-- Sources (vault, measured, Layers child): ' /Torso' violet charge (photo 0040) | strengthdifferece FinalHitEffect (0240) howl blast |
-- RingEffect/RingModel (0225) ground sound ring | 'SSJR aura' Torso (0233) fear aura | ' /auraPart' (0035) fear wisps |
-- Brace's Skyrim Healing + Chromatic glints (stat-change emblem burst). Palette: violet + white-hot + black, tinted at the end.
-- Beats (AnimationCatalog Howl = {.55,.30,1.15}): crouch .05-.3, inhale .3-.55, HOWL .55, waves reach the foe .88,
-- fear .95-2.4, accuracy-down emblem 1.2-2.4, life 2.6. No text in the world: the debuff is a cracked pixel target + down chevron.
local Kit = require(script.Parent:WaitForChild("MoveKit"))
local function exp(list) if list[1] and list[1].p and list[1].p.Size == nil then Kit.expand(list) end end
local LY = require(script:WaitForChild("Layers")); exp(LY)
local REC = {}
for _, r in LY do REC[r.n] = r end
local HEAL = require(script.Parent:WaitForChild("BraceShield"):WaitForChild("BuffHeal")); exp(HEAL)
local GLINT = require(script.Parent:WaitForChild("BraceShield"):WaitForChild("BuffGlint")); exp(GLINT)
local M = {}
M.T = {crouch = .05, inhale = .3, howl = .55, hit = .88, fear = .95, tag = 1.2, buff = 1.05, life = 3.8} -- v2: life 3.8 so every particle fades out before cleanup
local T = M.T
M.preload = Kit.preloader({LY, HEAL, GLINT}, {})
local VIOLET, HOT, DEEP, INK = Color3.fromHex("8fc2ff"), Color3.fromHex("f4f9ff"), Color3.fromHex("3f6fb8"), Color3.fromHex("1a2030") -- v2: silver-white + sky blue (user: "it's a howl, why is it purple")
local HUE, SAT = .58, .38
local function backOut(u) u = math.clamp(u, 0, 1); local c1 = 2.2; return 1 + (c1 + 1) * (u - 1) ^ 3 + c1 * (u - 1) ^ 2 end

function M.play(parent, ctx)
 local K, keep = Kit.new(parent, ctx, {name = "Howl", life = T.life})
 if not K then return keep end
 task.defer(M.preload)
 local f = K.f
 local up = Kit.up
 local h, s = f.h, f.s
 local ground = ctx.sourceGround or f.src
 local mouth = ctx.origin or (ground + up * h * .8)
 local foe = ctx.target or f.chest
 local foeGround = ctx.targetGround or f.dst
 local th = ctx.height or f.th or h
 local flat = (foe - mouth) * Vector3.new(1, 0, 1)
 local dir = flat.Magnitude > .01 and flat.Unit or Vector3.new(0, 0, -1)
 local function E(name, holder, sc, extra) local e = K:emitter(REC[name], holder, sc * s, extra); return e end -- one value (Kit:emitter returns e, p)
 local function face(pos, to) return CFrame.lookAt(pos, to) end

 ---------------- 1. CHARGE (crouch + inhale): violet energy gathers on the body, rings ripple out on the floor
 local floorH = K:holder("HowlFloor", CFrame.new(ground + up * .12), Vector3.new(h, .1, h))
 local chestH = K:holder("HowlChest", CFrame.new(ground + up * h * .45), Vector3.new(h * .6, h * .5, h * .6))
 local mouthH = K:holder("HowlMouth", face(mouth, mouth + dir))
 K:window(E("ch/Circle16", floorH, .55), T.crouch, T.howl, 18)
 K:burst(E("ch/Circle29", floorH, .7), 1, T.inhale)
 K:window(E("ch/Fire1", chestH, 1.2, {LightEmission = .3}), .1, T.howl + .05, 35)
 K:window(E("ch/Smoke45", chestH, 1.3, {LightEmission = .2}), .1, T.howl, 18)
 K:burst(E("ch/Flares12", mouthH, .6), 2, T.howl - .1)
 K:burst(E("ch/Flare28", mouthH, .8), 1, T.howl - .05)

 ---------------- 2. HOWL: the FinalHitEffect blast fires from the mouth toward the foe + the RingModel sound ring on the ground
 local SI = .3 -- (first pass .12 read tiny in daylight)
 local blast = {Flash = 1, Shock = 4, Shockwave = 3, WindRings = 21, WindRings2 = 15, Stripes = 13, RingAround = 8}
 local blastE = {}
 for n, c in blast do blastE[n] = E("bl/" .. n, mouthH, SI); K:burst(blastE[n], c, T.howl) end
 -- the howl keeps vibrating: smaller pulses while the head is up
 for _, tt in {.7, .84, .98, 1.12} do K:burst(blastE.WindRings, 6, tt); K:burst(blastE.Shockwave, 1, tt); K:burst(blastE.RingAround, 2, tt) end
 local ringH = K:holder("HowlGroundRing", CFrame.new(ground + up * .15))
 K:burst(E("rg/EffectCrecent", ringH, .22), 1, T.howl); K:burst(E("rg/EffectStatic", ringH, .22, {Transparency = {{0, 1, 0}, {.12, .45, 0}, {.6, .55, 0}, {1, 1, 0}}}), 1, T.howl)
 K:burst(E("rg/EffectOutSide", ringH, .14, {Transparency = {{0, 1, 0}, {.12, .5, 0}, {.6, .6, 0}, {1, 1, 0}}}), 1, T.howl + .03)
 K:burst(E("rg/EffectLines", ringH, .2), 34, T.howl); K:burst(E("rg/EffectSpercs", ringH, .2), 30, T.howl + .02)
 local gfx = K:holder("HowlGroundFx", face(ground + up * .2, ground + up * .2 + dir))
 K:burst(E("bl/Ground", ringH, .26, {LightEmission = 0}), 1, T.howl)
 K:burst(E("bl/Dust", gfx, .2, {LightEmission = 0}), 30, T.howl)

 ---------------- 3. SOUND WAVES travel to the foe: 4 ring emitters ride eased paths mouth -> foe, shedding rings perpendicular to travel
 local waves = {}
 for k = 1, 4 do
  local wh = K:holder("HowlWave", face(mouth, mouth + dir))
  local t0 = T.howl + (k - 1) * .09
  K:window(E("bl/Shockwave", wh, .2 + k * .03, {LockedToPart = false}), t0, t0 + .34, 26)
  K:window(E("bl/WindRings", wh, .16 + k * .03, {LockedToPart = false}), t0, t0 + .34, 30)
  waves[k] = {h = wh, t0 = t0}
 end

 ---------------- 4. IMPACT on the foe: ring burst + stripes + orbs + smoke
 local foeH = K:holder("HowlFoe", face(foe, foe + dir))
 for n, c in {ShockCenter = 7, Shock = 3, StripesOut = 18, SideOrbs = 12, Smoke = 6} do K:burst(E("bl/" .. n, foeH, .3), c, T.hit) end

 ---------------- 5. FEAR on the foe: dark SSJR aura wraps it, wisps + smoke curl up over its head (it's scared)
 local fs = math.max(1, th / 3.5)
 local auraH = K:holder("HowlFear", CFrame.new(foe), Vector3.new(th * .7, th * .8, th * .7))
 local fearE = {E("fe/ParticleEmitter", auraH, 1.5 * fs), E("fe/ParticleEmitter#2", auraH, 1.5 * fs), E("fe/ParticleEmitter#3", auraH, 1.5 * fs), E("fe/ParticleEmitter#6", auraH, 1.4 * fs)}
 for i, e in fearE do K:window(e, T.fear, 2.5, ({30, 18, 10, 3})[i], true) end -- tapers off, last particles gone by ~3.5
 local headH = K:holder("HowlFearHead", CFrame.new(foeGround + up * th * 1.05), Vector3.new(th * .5, .3, th * .5))
 K:window(E("wi/Spec43", headH, .9 * fs), T.fear, 2.4, 30, true)
 K:window(E("wi/Smoke32", headH, .35 * fs), T.fear, 2.3, 10, true)

 ---------------- 6. ACCURACY DOWN emblem (no text): pixel-cube target with a crack + one down chevron, bursting out of the
 -- Skyrim Healing burst above the foe, then sinking and fading (debuffs sink, buffs rise)
 local tagH = K:holder("HowlTag", CFrame.new(foeGround + up * (th * 1.55 + .6)))
 local TAG0, TAG1 = T.tag, 3.1
 local REMAP = {ff8e4c = "cfe3ff", ff5015 = "8fb8ff", ff6d3c = "a9cbff", ff561d = "a9cbff", ff5825 = "eef5ff", ff612c = "eef5ff"}
 local hs = 1.9 * s
 local healE = {}
 for _, r in HEAL do
  local o = {}
  if type(r.p.Color) == "string" and REMAP[r.p.Color] then o.Color = REMAP[r.p.Color] end
  if r.n == "LightRays" then o.Lifetime = 1.1; o.Brightness = 4 elseif r.n == "Light" then o.Brightness = 5 end
  healE[r.n] = K:emitter(r, tagH, hs, o)
 end
 K:burst(healE.LightRays, 2, TAG0); if healE.Specs then K:burst(healE.Specs, 1, TAG0) end
 if healE.Light then K:window(healE.Light, TAG0, TAG0 + .4, 18) end
 if healE.Ring then K:window(healE.Ring, TAG0, TAG0 + .35, 4) end
 for _, r in GLINT do
  local e = K:emitter(r, tagH, .8 * s, {Color = "e6f1ff"})
  if r.n == "dots" then K:burst(e, 6, TAG0 + .05) else K:window(e, TAG0 + .1, TAG1 - .4, 6) end
 end
 -- ACCURACY DOWN icon = a small SCARED pixel face (user reference, 2026-12-01): worried brows, big round blank eyes with
 -- black rims + under-eye lines, wavy open orange mouth, sweat drop. Trembles, eyes pulse, mouth wobbles, drop slides.
 local px = math.max(.1, th * .034)
 local cubes = {}
 local function cube(x, y, col, part) local p = K:holder("TagPix", CFrame.new(tagH.Position)); p.Material = Enum.Material.SmoothPlastic; p.Color = col; p.Transparency = 1; p.CastShadow = false
  table.insert(cubes, {p = p, x = x, y = y, part = part, d = math.sqrt(x * x + y * y) * .012}) end
 local BLACK, WHITE, BROW, MOUTH, MOUTH2, DROP = Color3.fromHex("1b1b22"), Color3.fromHex("ffffff"), Color3.fromHex("7a4317"), Color3.fromHex("e07a52"), Color3.fromHex("f4a07c"), Color3.fromHex("cfe9ff")
 for _, ex in {-5, 5} do
  local sg = ex < 0 and -1 or 1
  local side = ex < 0 and "L" or "R"
  for x = -3, 3 do for y = -3, 3 do
   local dd = math.sqrt(x * x + y * y)
   if dd < 2.6 then cube(ex + x, 1 + y, WHITE, "eye" .. side) elseif dd < 3.6 then cube(ex + x, 1 + y, BLACK, "eye" .. side) end
  end end
  for _, q in {{3, -3}, {2, -3.5}, {1, -3.8}} do cube(ex + sg * q[1], q[2], BLACK, "lash") end -- under-eye lines (outer side)
  for _, q in {{-2.5, 5.6}, {-1.5, 6}, {-.5, 6}, {.5, 5.8}, {1.5, 5.2}, {2.3, 4.5}} do cube(ex - sg * q[1], q[2], BROW, "brow") end -- brows dip toward the middle
 end
 for x = -2, 2 do for y = -9, -5 do
  if (x * x) / 6.5 + ((y + 7) ^ 2) / 5 <= 1 and not (y == -5 and x == 0) then cube(x, y, y >= -6 and MOUTH or MOUTH2, "mouth") end
 end end
 cube(7, -3, WHITE, "drop"); cube(7, -4, DROP, "drop"); cube(7, -5, DROP, "drop")
 local chev = {}
 local tag0 = tagH.Position

 ---------------- 7. ATTACK UP on the howler (buffs rise): Skyrim Healing burst in warm red + a pixel-cube up arrow with 1 chevron
 local buffH = K:holder("HowlBuff", CFrame.new(ground + up * (h * 1.6 + 1.2)))
 local BREMAP = {ff8e4c = "ff9a6a", ff5015 = "ff4a3a", ff6d3c = "ff6a4a", ff561d = "ff6a4a", ff5825 = "ffd0b8", ff612c = "ffd0b8"}
 local bE = {}
 for _, r in HEAL do
  local o = {}
  if type(r.p.Color) == "string" and BREMAP[r.p.Color] then o.Color = BREMAP[r.p.Color] end
  if r.n == "LightRays" then o.Lifetime = 1.1; o.Brightness = 4 elseif r.n == "Light" then o.Brightness = 5 end
  bE[r.n] = K:emitter(r, buffH, 1.6 * s, o)
 end
 K:burst(bE.LightRays, 2, T.buff); if bE.Specs then K:burst(bE.Specs, 1, T.buff) end
 if bE.Light then K:window(bE.Light, T.buff, T.buff + .4, 18, true) end
 if bE.Ring then K:window(bE.Ring, T.buff, T.buff + .35, 4, true) end
 -- ATTACK UP = a small glowing pixel sword (user, 2026-12-01: "just make it a sword"); swings upright, a shine runs up the blade
 local bpx = math.max(.15, h * .045)
 local arrow = {}
 local SW = 1
 local function acube(x, y, col, blade) local p = K:holder("BuffPix", CFrame.new(buffH.Position)); p.Material = Enum.Material.SmoothPlastic; p.Color = col; p.Transparency = 1; p.CastShadow = false; table.insert(arrow, {p = p, x = x, y = y, col = col, blade = blade, sw = SW, d = (y + 4) * .015}) end
 local STEEL, EDGE, GOLD, GRIP, GEM = Color3.fromHex("dfe9f5"), Color3.fromHex("9fb4cc"), Color3.fromHex("ffc23a"), Color3.fromHex("7a4a2a"), Color3.fromHex("ff4a3a")
 -- shape from the user's reference (crossed knightly swords): long blade with a fuller groove + pointed tip,
 -- angled diamond cross-guard, short grip, round ring pommel. Drawn blade-up here; the pair is flipped so tips point DOWN.
 local FULLER = Color3.fromHex("8ea6c2")
 for sw = 1, 2 do SW = sw
 for y = 1, 11 do acube(-1, y, STEEL, true); acube(1, y, STEEL, true); acube(0, y, y <= 10 and FULLER or STEEL, true) end
 acube(-.5, 12, STEEL, true); acube(.5, 12, STEEL, true); acube(0, 13, STEEL, true) -- pointed tip
 for x = -3, 3 do acube(x, 0, GOLD) end; for x = -2, 2 do acube(x, -1, GOLD) end -- diamond guard
 acube(-4, .5, GOLD); acube(4, .5, GOLD)
 acube(0, 0, GEM)
 for y = -4, -2 do acube(0, y, GRIP); acube(y == -2 and -.5 or 0, y, GRIP) end -- grip
 for _, q in {{-1, -5}, {0, -5}, {1, -5}, {-1.5, -6}, {1.5, -6}, {-1, -7}, {0, -7}, {1, -7}} do acube(q[1], q[2], GOLD) end -- ring pommel (hole in the middle)
 end
 local CLASH = T.buff + .28
 K:burst(E("bl/ShockCenter", buffH, .12), 4, CLASH); K:burst(E("bl/StripesOut", buffH, .12), 12, CLASH); K:burst(E("ch/Flare28", buffH, .35), 1, CLASH)
 local swordLight = K:light("ffb59a", h * 2.2, buffH)
 local swordGlow = {}
 for _, r in GLINT do
  local e = K:emitter(r, buffH, .55 * s, {Color = "ffd2c2"})
  if r.n == "dots" then K:burst(e, 10, T.buff + .05) else K:window(e, T.buff + .1, 2.3, 10, true) end
  swordGlow[#swordGlow + 1] = e
 end
 local B0, B1 = T.buff, 2.9

 ---------------- lights + camera
 local lightH = K:holder("HowlLight", CFrame.new(mouth))
 local light = K:light("cfe3ff", h * 3, lightH)
 local foeLightH = K:holder("HowlFoeLight", CFrame.new(foe))
 local foeLight = K:light("9fc4f0", th * 3, foeLightH)
 local cam = not ctx.manual and not ctx.noShake and workspace.CurrentCamera
 local RunS = game:GetService("RunService")
 local shakeName = "HowlShake" .. game:GetService("HttpService"):GenerateGUID(false)
 local bound = false
 K:at(T.howl, function()
  if not cam then return end
  local t0 = os.clock(); bound = true
  RunS:BindToRenderStep(shakeName, Enum.RenderPriority.Camera.Value + 1, function()
   local u = os.clock() - t0
   if u > .45 or not K.folder.Parent then RunS:UnbindFromRenderStep(shakeName); bound = false; return end
   local a = (1 - u / .45) ^ 2 * .55
   cam.CFrame = cam.CFrame * CFrame.Angles(math.rad(math.noise(u * 26, 1) * a), math.rad(math.noise(u * 26, 2) * a), 0)
  end)
 end)
 K.folder.Destroying:Connect(function() if bound then RunS:UnbindFromRenderStep(shakeName) end end)
 -- the battle HUD banner ("Accuracy fell"), live battles only
 if not ctx.manual and not ctx.showcase and ctx.hit ~= false then
  K:at(TAG0, function() pcall(function() require(game:GetService("ReplicatedStorage"):WaitForChild("VoxelHud"):WaitForChild("StatBanner")).show("accuracy", false) end) end)
  K:at(T.buff, function() pcall(function() require(game:GetService("ReplicatedStorage"):WaitForChild("VoxelHud"):WaitForChild("StatBanner")).show("attack", true) end) end)
 end

 K:every(function(t)
  -- sword: swings up from a tilt with a bounce, bobs, shine sweeps up the blade twice, glow pulses, then rises and fades
  do
   local u = (t - B0) / (B1 - B0)
   if u < 0 or u >= 1 then for _, c in arrow do c.p.Transparency = 1 end; swordLight.Brightness = 0 else
    local cam0 = workspace.CurrentCamera
    local pos = buffH.Position + up * (h * .35 * (u ^ 1.4) + math.sin(t * 4) * bpx * .6)
    local base = cam0 and CFrame.lookAt(pos, cam0.CFrame.Position) or CFrame.new(pos)
    local inU = math.clamp((t - B0) / .28, 0, 1); inU = inU * inU * (3 - 2 * inU)
    local recoil = math.max(0, 1 - (t - B0 - .28) / .25) * (t > B0 + .28 and 1 or 0)
    local ang = math.rad(40) + (1 - inU) * math.rad(80) + recoil * math.rad(8) * math.sin((t - B0 - .28) * 40)
    local cfs = {base * CFrame.Angles(0, 0, ang + math.pi) * CFrame.new(0, -bpx * 4, 0), base * CFrame.Angles(0, 0, -ang + math.pi) * CFrame.new(0, -bpx * 4, .02)}
    local fade = math.clamp((u - .55) / .45, 0, 1) ^ .7
    local shineY = ((t - B0 - .3) % .9) / .55 * 16 - 5 -- runs bottom -> tip
    for _, c in arrow do
     local k = math.max(0, backOut((t - B0 - c.d) / .22))
     c.p.Size = Vector3.one * bpx * .97 * math.min(1, k)
     c.p.CFrame = cfs[c.sw] * CFrame.new(c.x * bpx * k, c.y * bpx * k, 0)
     local glint = c.blade and math.clamp(1 - math.abs(c.y - shineY) / 1.6, 0, 1) or 0
     c.p.Color = c.col:Lerp(Color3.new(1, 1, 1), glint)
     c.p.Material = glint > .5 and Enum.Material.Neon or Enum.Material.SmoothPlastic
     c.p.Transparency = k > .02 and math.clamp(.95 * fade, 0, 1) or 1
    end
    swordLight.Brightness = recoil * 4 + (2.5 + math.sin(t * 10)) * (1 - fade) * math.min(1, (t - B0) / .15)
   end
  end
  -- waves: eased travel mouth -> foe with a slight arc, holder faces along travel so rings stand across the path
  for _, w in waves do
   local u = math.clamp((t - w.t0) / .33, 0, 1)
   local e = 1 - (1 - u) ^ 2
   local pos = mouth:Lerp(foe, e) + up * math.sin(math.pi * e) * h * .25
   w.h.CFrame = face(pos, pos + (foe - mouth).Unit)
  end
  light.Brightness = Kit.after(t, T.inhale, .25 * 4, .3) + Kit.after(t, T.howl, 4, .55)
  foeLight.Brightness = Kit.after(t, T.hit, 3, .4) + (t > T.fear and math.clamp((2.9 - t) / .8, 0, 1) or 0) -- fades, never snaps
  -- emblem
  local u = (t - TAG0) / (TAG1 - TAG0)
  if u < 0 or u >= 1 then
   for _, c in cubes do c.p.Transparency = 1 end
   for _, p in chev do p.Transparency = 1 end
   return
  end
  local camera = workspace.CurrentCamera
  local pos = tag0 - up * (th * .2 * (u ^ 1.6)) -- debuffs sink
  local cf = camera and CFrame.lookAt(pos, camera.CFrame.Position) or CFrame.new(pos)
  tagH.CFrame = cf
  local fade = math.clamp((u - .55) / .45, 0, 1) ^ .7
  local trem = math.sin(t * 55) * .35 * px * (1 - fade) -- scared shiver
  local eyeS = 1 + .12 * math.max(0, math.sin((t - TAG0) * 7)) -- eyes go wide in pulses
  local browY = math.abs(math.sin((t - TAG0) * 6)) * .6
  local mouthS = 1 + .15 * math.sin(t * 16)
  local dropU = ((t - TAG0) % .9) / .9
  for _, c in cubes do
   local k = math.max(0, backOut((t - TAG0 - c.d) / .22))
   local x, y, sc, extra = c.x, c.y, 1, 0
   if c.part == "eyeL" then x = -5 + (x + 5) * eyeS; y = 1 + (y - 1) * eyeS
   elseif c.part == "eyeR" then x = 5 + (x - 5) * eyeS; y = 1 + (y - 1) * eyeS
   elseif c.part == "brow" then y = y + browY
   elseif c.part == "mouth" then y = -7 + (y + 7) * mouthS; x = x * (2 - mouthS)
   elseif c.part == "drop" then y = y - dropU * 4; sc = 1 - dropU * .5; extra = dropU * .8 end
   local g = (c.part == "eyeL" or c.part == "eyeR") and eyeS or (c.part == "mouth" and mouthS) or 1
   c.p.Size = Vector3.one * px * 1.02 * k * sc * g -- grows with the spread, so no gaps
   c.p.CFrame = cf * CFrame.new(x * px * k + trem, y * px * k, 0)
   c.p.Transparency = k > .02 and math.clamp(.95 * fade + extra, 0, 1) or 1
  end
 end)

 -- tint every layer to the howl violet (keeps each colour's brightness; dust and the dark ground ring stay natural)
 for _, d in K.folder:GetDescendants() do
  local ring = d:IsA("ParticleEmitter") and d.Name:match("^bl/") and not (d.Name:find("Dust") or d.Name:find("Ground") or d.Name:find("Flash") or d.Name:find("Smoke"))
  if ring then
   d.Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromHex("ffffff")), ColorSequenceKeypoint.new(.3, Color3.fromHex("cfe5ff")), ColorSequenceKeypoint.new(1, Color3.fromHex("6f9fe0"))})
   d.LightEmission = .25; d.Brightness = math.max(d.Brightness, 4)
  elseif d:IsA("ParticleEmitter") and not (d.Name:find("Dust") or d.Name:find("bl/Ground") or d.Name:find("fe/ParticleEmitter#2") or d.Name:find("fe/ParticleEmitter#6")) then
   local kp = {}
   for _, k in d.Color.Keypoints do
    local h0, s0, v0 = k.Value:ToHSV()
    table.insert(kp, ColorSequenceKeypoint.new(k.Time, Color3.fromHSV(HUE, math.clamp(SAT * (.38 + s0 * 1.3), 0, 1), v0)))
   end
   d.Color = ColorSequence.new(kp)
  elseif d:IsA("ParticleEmitter") and (d.Name:find("fe/ParticleEmitter#2") or d.Name:find("fe/ParticleEmitter#6")) then
   d.Color = ColorSequence.new(Color3.fromHex("141a26"))
  end
 end

 -- sounds (VoxelMoveSFX defs; added in the SFX pass)
 local okS, V = pcall(function() return not ctx.manual and not ctx.mute and require(game:GetService("ReplicatedStorage"):WaitForChild("Presentation"):WaitForChild("SFX"):WaitForChild("VoxelMoveSFX", 2)) or nil end)
 V = okS and V or nil
 local AUDIO_LATENCY = .07
 local function sfx(t, name, pos) K:at(math.max(0, t - AUDIO_LATENCY), function() if V and V.Defs and V.Defs[name] then V.play(name, pos) end end) end
 sfx(T.crouch, "HowlCharge", mouth); sfx(T.inhale, "HowlInhale", mouth); sfx(T.howl, "HowlRoar", mouth)
 sfx(T.hit, "HowlHit", foe); sfx(T.fear, "HowlFear", foe); sfx(T.tag, "HowlDown", foe); sfx(T.buff + .28, "HowlClash", ground + up * h * 1.6)
 return K:run()
end
return M
