--!nonstrict
-- Flare v2 (ember, tier 2, uncommon): fire twirl -> puff -> roaring breath while advancing -> final blast; foe burns.
-- Sources (measured, vault): 1:WORKSHOP/breathing RED (stream: flame puffs, spikes, dots, 8 cone beams, Len 18.3),
-- Inferno Breath/End (splash flames/specs, gold remapped to the ember palette), Ember layers (ball sparks, explosion,
-- ground set). 3D: beam rings (Gale Cyclone method): twirl swirl, heat rings, flowing rings, foe fire tornado, finisher dome.
-- Impact story: the stream hits the foe's front -> flames splash back and fan out around it -> fire climbs its body and
-- a fire tornado wraps it -> the floor burns along the stream's path -> the final thrust pops a blast -> it keeps burning.
-- Beats (AnimationCatalog Flare = {1.05,.25,1.3}). Poses: FlarePoses (twirl, puff, roar-advance, thrust, proud).
local Kit = require(script.Parent:WaitForChild("MoveKit"))
local L = require(script:WaitForChild("FlareLayers"))
local EL = require(script.Parent:WaitForChild("EmberMove"):WaitForChild("EmberLayers"))
Kit.expand(L.breath); Kit.expand(L.fend); Kit.expand(EL.ball); Kit.expand(EL.ground); Kit.expand(EL.burst)
local M = {}
M.T = {spin0 = .10, spin1 = .40, twirl = .52, breath = 1.05, contact = 1.3, stop = 2.0, final = 2.12, life = 4.2}
local T = M.T
do -- also prime this move's sounds when the battle prepares it
 local basePreload = M.preload
 local primed = false
 M.preload = function()
  if not primed then
   primed = true
   pcall(function() local V = require(game:GetService("ReplicatedStorage"):WaitForChild("Presentation"):WaitForChild("SFX"):WaitForChild("VoxelMoveSFX", 2)); V.preload(V.Flare) end)
  end
  return basePreload()
 end
end
local STRIP, FLAME = 0, 0
local extra = {STRIP, FLAME, 0}
for _, b in L.beams do table.insert(extra, b.tex) end
M.preload = Kit.preloader({L.breath, L.fend, EL.ground, EL.burst, EL.ball}, extra)
local HOT, MID, DEEP, PINK = Color3.fromHex("fff0a0"), Color3.fromHex("ff7a1e"), Color3.fromHex("c8200a"), Color3.fromHex("ff2f6a")
local PUFF = {tex = 0, FlipbookLayout = "Grid4x4", FlipbookMode = "OneShot", Color = {{0, "5a3a2a"}, {1, "2a2a2a"}}, Transparency = {{0, 1}, {.15, .5}, {1, 1}}, LightEmission = 0, Brightness = 1, Orientation = "FacingCamera", LockedToPart = false, RotSpeed = {-40, 40}}
local ARC = {1, .6, .2, 0}

local function cs(v)
 if typeof(v) == "Color3" then return ColorSequence.new(v) end
 if type(v) == "string" then return ColorSequence.new(Color3.fromHex(v)) end
 local k = {} for _, p in v do table.insert(k, ColorSequenceKeypoint.new(p[1], Color3.fromHex(p[2]))) end
 return ColorSequence.new(k)
end

local function ring(holder, tex, color, le, br)
 local atts, beams = {}, {}
 for i = 1, 4 do local a = Instance.new("Attachment"); a.Parent = holder; atts[i] = a end
 for i = 1, 4 do
  local b = Instance.new("Beam")
  b.Attachment0, b.Attachment1 = atts[i], atts[i % 4 + 1]
  b.Texture = "rbxassetid://"..tex; b.TextureMode = Enum.TextureMode.Stretch; b.TextureSpeed = 1.6
  b.Color = ColorSequence.new({ColorSequenceKeypoint.new(0, HOT), ColorSequenceKeypoint.new(.5, color), ColorSequenceKeypoint.new(1, HOT)})
  b.LightEmission = le or .8; b.Brightness = br or 3; b.LightInfluence = 0; b.FaceCamera = false; b.Segments = 16
  b.Transparency = NumberSequence.new(1); b.Parent = holder; beams[i] = b
 end
 local R = {beams = beams}
 function R.set(r, w, alpha, spin, prof)
  local c = 4 / 3 * math.tan(math.pi / 8) * r
  for i = 1, 4 do
   atts[i].CFrame = CFrame.Angles(0, -((i - 1) * math.pi / 2 + spin), 0) * CFrame.new(r, 0, 0) * CFrame.Angles(0, math.pi / 2, 0)
   local b = beams[i]
   b.CurveSize0 = -c; b.CurveSize1 = c; b.Width0 = w; b.Width1 = w
   local o = 1 - math.clamp(alpha, 0, 1)
   if prof then b.Transparency = NumberSequence.new(1 - o * prof[i], 1 - o * prof[i % 4 + 1])
   else b.Transparency = NumberSequence.new(1 - o) end
  end
 end
 function R.off() R.set(.1, .1, 1, 0) end
 R.off()
 return R
end

function M.play(parent, ctx)
 local K, keep = Kit.new(parent, ctx, {name = "Flare", life = T.life})
 if not K then return keep end
 task.defer(M.preload)
 local f = K.f
 local s = f.s
 local up = Kit.up
 local ts = math.max(f.th / 4, s, .9)
 local to = ctx.target or (f.chest - f.dir * f.th * .45)
 local from = f.mouth + f.dir * .3 * s
 local hit = f.hit
 local model, tModel = ctx.sourceModel, ctx.targetModel
 local anchor = model and (model:FindFirstChild(ctx.anchorName or "Head") or model:FindFirstChild("Jaw"))
 local anchorOff = anchor and anchor.CFrame:PointToObjectSpace(from)
 local function mouthNow()
  if anchor and anchor.Parent then return anchor.CFrame:PointToWorldSpace(anchorOff) + anchor.CFrame.LookVector * .25 * s end
  return from
 end
 local tail = model and (model:FindFirstChild("Tail2") or model:FindFirstChild("Tail1") or model:FindFirstChild("Tail"))
 local tSize = tModel and tModel:GetExtentsSize() or Vector3.new(f.th, f.th, f.th)
 local tw = math.clamp(math.max(tSize.X, tSize.Z) * .5, 1, 6)

 ---------------- 1. TWIRL (0 -> .75): fire swirls up around the body, the tail flings embers
 local sw = {}
 for i, d in {{STRIP, MID}, {FLAME, PINK}, {STRIP, HOT}} do
  local h = K:holder("Swirl"..i, CFrame.new(f.src)); sw[i] = {h = h, r = ring(h, d[1], d[2], 1, 5)}
 end
 local swirlH2 = K:holder("Swirl2", CFrame.new(f.src)); local sw2 = ring(swirlH2, FLAME, MID, 1, 5)
 local swirlH3 = K:holder("Swirl3", CFrame.new(f.src)); local sw3 = ring(swirlH3, STRIP, PINK, 1, 5)
 local tailH = K:holder("TailFx", tail and tail.CFrame or CFrame.new(f.src + up * f.h * .5))
 local fling = K:emitter(Kit.find(EL.ball, "ParticleEmitter#3"), tailH, .55 * s, {Speed = {8, 16}, SpreadAngle = {180, 180}, LockedToPart = false, Acceleration = {0, -6, 0}, Lifetime = {.4, .8}})
 local flingFire = K:emitter(Kit.find(L.breath, "Smoke"), tailH, .25 * s, {Speed = {2, 5}, SpreadAngle = {180, 180}, LockedToPart = false, Lifetime = {.25, .45}})
 K:window(fling, .12, .7, 90, false); K:window(flingFire, .12, .7, 40, false)
 -- fire trails circling the body during the spin (same speed as the turn)
 local orbiters = {}
 for i, d in {{.35, 0, HOT, MID}, {.62, math.pi, MID, PINK}, {.48, math.pi * .5, HOT, PINK}} do
  local h = K:holder("SpinTrail"..i, CFrame.new(f.src))
  local ra, rb = Instance.new("Attachment"), Instance.new("Attachment")
  ra.Position = Vector3.new(0, .28 * s, 0); rb.Position = Vector3.new(0, -.28 * s, 0); ra.Parent = h; rb.Parent = h
  local tr = Instance.new("Trail"); tr.Attachment0, tr.Attachment1 = ra, rb
  tr.Texture = "rbxassetid://"..STRIP; tr.TextureMode = Enum.TextureMode.Stretch; tr.FaceCamera = true
  tr.Color = ColorSequence.new({ColorSequenceKeypoint.new(0, d[3]), ColorSequenceKeypoint.new(.5, d[4]), ColorSequenceKeypoint.new(1, DEEP)})
  tr.LightEmission = 1; tr.Brightness = 4; tr.Lifetime = .22; tr.Enabled = false
  tr.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(.7, .5), NumberSequenceKeypoint.new(1, 1)})
  tr.WidthScale = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, .3)})
  tr.Parent = h
  local fire = K:emitter(Kit.find(L.breath, "Smoke"), h, .18 * s, {Speed = {0, 1}, Lifetime = {.15, .3}, LockedToPart = false})
  K:window(fire, T.spin0 + .02, T.spin1 + .04, 70, false)
  orbiters[i] = {h = h, tr = tr, y = d[1], off = d[2]}
 end
 K:at(T.spin0 + .02, function() for _, o in orbiters do o.tr.Enabled = true end end)
 K:at(T.spin1 + .08, function() for _, o in orbiters do o.tr.Enabled = false end end)
 local feet = K:holder("Feet", CFrame.new(f.src + up * .15))
 for _, n in {".87", "blaze", "25", "rocs", ".11"} do
  local e = K:emitter(Kit.find(EL.ground, n), feet, .32 * s)
  K:burst(e, n == "rocs" and 4 or 1, T.twirl)
 end
 local landWave = K:emitter(Kit.find(EL.burst, "ShWave1"), feet, .035 * s)
 K:burst(landWave, 2, T.twirl)

 ---------------- 2. PUFF (.75 -> 1.05): heat gathers in the mouth
 local mouth = K:holder("Mouth", CFrame.lookAt(from, to), Vector3.one * .1)
 local suck = K:holder("Suck", CFrame.new(from), Vector3.one * 3 * s)
 local inward = K:emitter(Kit.find(EL.ball, "ParticleEmitter#3"), suck, .45 * s,
  {Shape = "Sphere", ShapeInOut = "Inward", ShapeStyle = "Surface", Speed = {5, 9}, Lifetime = {.25, .35}, LockedToPart = false, Color = "ffb040"})
 local inward2 = K:emitter(Kit.find(EL.ball, "new"), suck, .3 * s,
  {Shape = "Sphere", ShapeInOut = "Inward", ShapeStyle = "Surface", Speed = {7, 10}, Lifetime = {.25, .3}, LockedToPart = false})
 local glow = K:emitter(Kit.find(EL.ball, "circle"), mouth, .07 * s)
 local hot = K:emitter(Kit.find(EL.ball, "circle#4"), mouth, .05 * s, {Color = "fff0a0", LightEmission = 1})
 local lick = K:emitter(Kit.find(L.breath, "Smoke"), mouth, .14 * s, {Speed = {3, 6}, Lifetime = {.25, .4}, SpreadAngle = {50, 50}})
 K:window(inward, .7, T.breath, 80); K:window(inward2, .75, T.breath, 45)
 K:window(glow, .75, T.final, 18); K:window(hot, .8, T.final, 16); K:window(lick, .8, T.breath, 35)
 local heatH = K:holder("Heat", CFrame.new(from))
 local heat1, heat2 = ring(heatH, STRIP, MID), ring(heatH, STRIP, PINK)
 local light = K:light("ff7a2e", 6 * s, mouth)

 ---------------- 3. ROAR (1.05 -> 2.0): the stream
 for _, r in L.breath do
  local e = K:emitter(r, mouth, 1.15 * s, r.n ~= "Dots2" and {LockedToPart = false} or nil)
  if r.n == "Dots2" then K:burst(e, 40, T.breath + .08); K:burst(e, 40, T.final)
  else K:window(e, T.breath, T.stop, (r.p.Rate or 30) * 1.4); K:window(e, T.stop, T.final + .05, (r.p.Rate or 30) * 3) end
 end
 local a0 = Instance.new("Attachment"); a0.Parent = mouth
 local tipH = K:holder("Tip", CFrame.new(from))
 local a1 = Instance.new("Attachment"); a1.Parent = tipH
 local beams = {}
 local function addBeam(tex, w0, w1, tl, tsp, le, br, col, z, dark)
  local b = Instance.new("Beam")
  b.Attachment0, b.Attachment1 = a0, a1
  b.Texture = "rbxassetid://"..tex; b.TextureMode = Enum.TextureMode.Stretch; b.TextureLength = tl; b.TextureSpeed = tsp
  b.Width0 = w0; b.Width1 = w1; b.LightEmission = le; b.Brightness = br; b.LightInfluence = 0
  b.Color = cs(col); b.ZOffset = z; b.Segments = 20; b.FaceCamera = true
  b.Transparency = NumberSequence.new(1); b.Parent = mouth
  table.insert(beams, {b = b, dark = dark, w0 = w0, w1 = w1})
 end
 for _, br in L.beams do
  local p = br.p
  addBeam(br.tex, (p.W0 or 0) * s + .3 * s, (p.W1 or 1) * ts, p.TL or 3, p.TSp or 2, p.LE or 0, math.min(p.Br or 1, 2), p.C, p.Z or 0, p.C == "000000")
 end
 addBeam(STRIP, .25 * s, 1.1 * ts, 1, 4, 1, 3, HOT, .3, false) -- white-hot core
 -- helix: 4 runners with trails spiral down the stream
 local runners = {}
 for i = 1, 4 do
  local h = K:holder("Helix"..i, CFrame.new(from))
  local ra, rb = Instance.new("Attachment"), Instance.new("Attachment")
  ra.Position = Vector3.new(0, .22 * s, 0); rb.Position = Vector3.new(0, -.22 * s, 0); ra.Parent = h; rb.Parent = h
  local tr = Instance.new("Trail"); tr.Attachment0, tr.Attachment1 = ra, rb
  tr.Texture = "rbxassetid://"..STRIP; tr.TextureMode = Enum.TextureMode.Stretch; tr.FaceCamera = true
  tr.Color = ColorSequence.new(HOT, i % 2 == 0 and PINK or MID); tr.LightEmission = 1; tr.Brightness = 3
  tr.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, .05), NumberSequenceKeypoint.new(1, 1)})
  tr.Lifetime = .18; tr.Enabled = false; tr.Parent = h
  runners[i] = {h = h, tr = tr, ph = (i - 1) / 4, side = i % 2 == 0 and 1 or -1}
 end
 local flows = {}
 for i = 1, 5 do
  local h = K:holder("Flow"..i, CFrame.new(from))
  flows[i] = {h = h, r = ring(h, STRIP, i % 2 == 0 and MID or Color3.fromHex("ff4a1c"), .8, 3), ph = (i - 1) / 5}
 end
 -- floor along the stream's path: embers rain from it, small fires lick up, scorch spreads toward the foe
 local pathLen = ((f.dst - f.src) * Vector3.new(1, 0, 1)).Magnitude
 local pathH = K:holder("Path", CFrame.lookAt(f.src:Lerp(f.dst, .55) + up * .2, f.dst + up * .2), Vector3.new(.6 * s, .1, pathLen * .55))
 local licks = K:emitter(Kit.find(L.fend, "Flame#2"), pathH, .045 * ts, {EmissionDirection = "Top", SpreadAngle = {12, 12}, Speed = {4, 9}, Lifetime = {.2, .4}, Drag = 3, Brightness = 3, LockedToPart = false})
 local rain = K:emitter(Kit.find(EL.ball, "ParticleEmitter#3"), pathH, .4 * s, {EmissionDirection = "Top", Speed = {3, 6}, SpreadAngle = {30, 30}, Acceleration = {0, 4, 0}, LockedToPart = false})
 K:window(licks, T.contact - .1, T.final + .1, 70, false); K:window(rain, T.breath + .1, T.final + .3, 45, true)
 for i, u in {.35, .6, .85} do
  local h = K:holder("Scorch"..i, CFrame.new(f.src:Lerp(f.dst, u) + up * .15))
  for _, n in {".11", "blaze"} do
   local e = K:emitter(Kit.find(EL.ground, n), h, .25 * ts)
   K:burst(e, 1, T.breath + .1 + u * .25)
  end
 end

 ---------------- 4. IMPACT (1.3 -> 2.0): splash back + fan, fire climbs the foe, fire tornado around it
 local splash = K:holder("Splash", CFrame.lookAt(to, to - f.dir))
 local back = K:holder("Back", CFrame.fromMatrix(to, f.dir:Cross(up), -f.dir)) -- Top points back at the caster
 local body = K:holder("Body", CFrame.new(f.dst + up * tSize.Y * .5), Vector3.new(tSize.X * .8, tSize.Y * .8, tSize.Z * .8))
 local tornH = {}
 if hit then
  for _, r in L.fend do
   if r.n ~= "Flame#5" then
    local e = K:emitter(r, splash, .12 * ts, {LockedToPart = false, Brightness = math.min(r.p.Brightness or 1, r.n:find("Specs") and 3 or 4)})
    K:window(e, T.contact, T.stop, r.n:find("Specs") and 40 or (r.n == "Lighting" and 6 or 45), false)
   end
  end
  local fan = K:emitter(Kit.find(L.fend, "Flame#2"), back, .08 * ts, {EmissionDirection = "Top", SpreadAngle = {80, 80}, Speed = {18, 34}, Lifetime = {.2, .45}, Drag = 5, LockedToPart = false, Brightness = 4})
  local fanSparks = K:emitter(Kit.find(L.fend, "Specs"), back, .08 * ts, {EmissionDirection = "Top", SpreadAngle = {85, 85}, Speed = {20, 45}, LockedToPart = false})
  K:window(fan, T.contact, T.stop, 70, false); K:window(fanSparks, T.contact, T.stop, 50, false)
  local climb = K:emitter(Kit.find(L.fend, "Flame#2"), body, .05 * ts, {Shape = "Box", ShapeStyle = "Surface", EmissionDirection = "Top", SpreadAngle = {10, 10}, Speed = {3, 7}, Lifetime = {.25, .45}, Drag = 3, Brightness = 3, LockedToPart = false})
  K:window(climb, T.contact + .1, T.life - .4, 110, true)
  for i = 1, 3 do
   local h = K:holder("Torn"..i, CFrame.new(f.dst))
   tornH[i] = {h = h, r = ring(h, i == 2 and FLAME or STRIP, ({MID, PINK, HOT})[i], 1, 5), ph = (i - 1) / 3}
  end
  local smoke = K:emitter(Kit.find(EL.burst, "Smoke2"), splash, .08 * ts, PUFF)
  K:window(smoke, T.contact + .2, T.final + .8, 12, true)
 else
  local e = K:emitter(Kit.find(L.fend, "Specs"), splash, .1 * ts, {LockedToPart = false})
  K:window(e, T.contact, T.stop, 20)
 end
 local tLight = K:light("ff6a1a", 10 * ts, splash)

 ---------------- 5. FINAL BLAST (2.12): the thrust pops the fire on the foe
 local floorAtt = K:holder("HitFloor", CFrame.new(f.dst + up * .2))
 local dome = {}
 if hit then
  local hs = .16 * ts
  for _, n in {"Shockwave1", "ShWave1", "ShWave1#2", "Spec1", "Spec3", "Glow", "Flare"} do
   local r = Kit.find(EL.burst, n)
   local flat = r.p.Orientation == "VelocityPerpendicular"
   local big = n == "Glow" or n == "Flare"
   local e = K:emitter(r, flat and floorAtt or splash, big and hs * .4 or hs, big and {Brightness = 3} or nil)
   K:burst(e, math.ceil(((r.a and r.a.EmitCount) or 1) * (n:find("Spec") and .6 or 1)), T.final)
  end
  for _, n in {".87", ".45", "blaze", "rocs", ".3", ".5"} do
   local r = Kit.find(EL.ground, n)
   local e = K:emitter(r, floorAtt, .45 * ts)
   K:burst(e, (r.a and r.a.EmitCount) or 1, T.final)
  end
  for i, lat in {0, 35} do
   local h = K:holder("DomeLat"..i, CFrame.new(f.dst)); dome[#dome + 1] = {h = h, r = ring(h, STRIP, i == 1 and HOT or MID, 1, 5), lat = math.rad(lat), kind = "lat"}
  end
  for i, yaw in {0, 90} do
   local h = K:holder("DomeMer"..i, CFrame.new(f.dst)); dome[#dome + 1] = {h = h, r = ring(h, STRIP, MID, 1, 5), yaw = math.rad(yaw), kind = "mer"}
  end
 end
 -- burn marker
 local burnH = K:holder("Burn", CFrame.new(to + up * f.th * .25))
 local burnFlame = K:emitter(Kit.find(L.fend, "Flame#2"), burnH, .07 * ts, {Speed = {6, 12}, SpreadAngle = {18, 18}, Lifetime = {.25, .45}, EmissionDirection = "Top", Drag = 3, LockedToPart = false, Brightness = 3})
 local burnEmb = K:emitter(Kit.find(EL.ball, "ParticleEmitter#3"), burnH, .6 * ts, {Speed = {2, 4}, Acceleration = {0, 5, 0}, LockedToPart = false, Lifetime = {.6, 1}})
 if hit then K:window(burnFlame, T.final, T.life - .3, 30, true); K:window(burnEmb, T.final, T.life - .2, 20, true) end

 -- camera: rumble during the roar, a kick on the final blast (live only)
 local cam = not ctx.manual and not ctx.noShake and workspace.CurrentCamera
 local RunS = game:GetService("RunService")
 local name = "FlareCam"..game:GetService("HttpService"):GenerateGUID(false)
 local bound = false
 K:at(T.breath, function()
  if not cam then return end
  bound = true
  local t0 = os.clock()
  RunS:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 1, function()
   local u = os.clock() - t0
   local total = T.final - T.breath + .4
   if u > total or not K.folder.Parent then RunS:UnbindFromRenderStep(name); bound = false; return end
   local kick = u > T.final - T.breath and (1 - (u - (T.final - T.breath)) / .4) ^ 2 * .7 or 0
   local a = (u < .15 and .3 or .12) + (hit and kick or 0)
   cam.CFrame = cam.CFrame * CFrame.Angles(math.rad(math.noise(u * 30, 1) * a), math.rad(math.noise(u * 30, 2) * a), 0)
  end)
 end)
 K.folder.Destroying:Connect(function() if bound then RunS:UnbindFromRenderStep(name) end end)

 K:every(function(t)
  local mp = mouthNow()
  local aim = CFrame.lookAt(mp, to)
  mouth.CFrame = aim
  suck.CFrame = CFrame.new(mp)
  if tail and tail.Parent then tailH.CFrame = tail.CFrame end
  if tModel and tModel.Parent then
   local p = tModel:GetPivot().Position
   burnH.CFrame = CFrame.new(Vector3.new(p.X, math.max(p.Y, f.dst.Y) + f.th * .35, p.Z))
  end
  -- spin trails follow the turn (same easing as FlarePoses)
  if t >= T.spin0 and t <= T.spin1 + .1 then
   local u = math.clamp((t - T.spin0) / (T.spin1 - T.spin0), 0, 1)
   local e = u < .15 and (u / .15) ^ 2 * .075 or .075 + (u - .15) / .85 * .925
   local ang = e * math.pi * 2 + (t > T.spin1 and (t - T.spin1) * 18 or 0)
   for _, o in orbiters do
    local a = ang * 1.5 + o.off
    o.h.CFrame = CFrame.new(f.src + up * f.h * o.y + Vector3.new(math.cos(a), 0, math.sin(a)) * f.h * .62)
   end
  end
  -- twirl swirl: three rings climb the body while the Fox spins, plus two tilted rings
  if t < T.twirl + .2 then
   local u = math.clamp(t / T.twirl, 0, 1)
   local fade = t < .1 and 1 - t / .1 or (t > T.twirl and (t - T.twirl) / .2 or 0)
   for i, q in sw do
    local y = ((u * 1.3 + (i - 1) * .3) % 1)
    q.h.CFrame = CFrame.new(f.src + up * (.2 + y * f.h * .9))
    q.r.set((1.1 - .3 * y) * f.h * .5, (.45 + .25 * (1 - y)) * s, math.clamp(.05 + fade + y * .45, 0, 1), -t * 16 - i, ARC)
   end
   swirlH2.CFrame = CFrame.new(f.src + up * f.h * .45) * CFrame.Angles(math.rad(25), t * 3, 0)
   swirlH3.CFrame = CFrame.new(f.src + up * f.h * .35) * CFrame.Angles(math.rad(-30), -t * 3, math.rad(15))
   sw2.set(f.h * .55, .5 * s, math.clamp(.25 + fade, 0, 1), -t * 18, ARC); sw3.set(f.h * .5, .45 * s, math.clamp(.3 + fade, 0, 1), t * 20, ARC)
  else
   for _, q in sw do q.r.off() end; sw2.off(); sw3.off()
  end
  -- heat rings at the mouth
  heatH.CFrame = aim * CFrame.Angles(math.rad(90), 0, 0)
  if t > T.twirl and t < T.final + .1 then
   local g = Kit.ease(math.clamp((t - T.twirl) / (T.breath - T.twirl), 0, 1))
   local r = t < T.breath and (1.6 - 1.1 * g) * s or (.55 + .12 * math.sin(t * 40)) * s
   local a = t < T.breath and (1 - .8 * g) or .2
   heat1.set(r, (.15 + .25 * g) * s, a, t * 12, ARC); heat2.set(r * .8, (.12 + .2 * g) * s, a + .1, -t * 15, ARC)
  else heat1.off(); heat2.off() end
  light.Brightness = t < T.twirl and 0 or (t < T.breath and (.4 + 2 * (1 + .4 * math.sin(t * 25)) * (t - T.twirl) / (T.breath - T.twirl)) or (t < T.final and 2.4 + .6 * math.noise(t * 8, 3) or Kit.after(t, T.final, 3, .2)))
  -- stream
  local headU = math.clamp((t - T.breath) / (T.contact - T.breath), 0, 1)
  local tailU = math.clamp((t - T.final) / .2, 0, 1)
  tipH.CFrame = CFrame.new(mp:Lerp(to, Kit.ease(headU)))
  a0.WorldPosition = mp:Lerp(to, tailU)
  local on = t >= T.breath and tailU < 1
  local surge = (t > T.stop and t < T.final + .05) and 1.6 or 1
  local flick = .1 * math.noise(t * 12, 7)
  for _, bb in beams do
   if on then
    bb.b.Width1 = bb.w1 * surge
    bb.b.Transparency = bb.dark and NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(.3, .75), NumberSequenceKeypoint.new(1, 1)})
     or NumberSequence.new({NumberSequenceKeypoint.new(0, .15 + flick), NumberSequenceKeypoint.new(.6, .35), NumberSequenceKeypoint.new(1, 1)})
   else bb.b.Transparency = NumberSequence.new(1) end
  end
  local dir = (to - mp)
  local axis = CFrame.lookAt(mp, to)
  for _, rn in runners do
   if on then
    local u = ((t - T.breath) * 2.6 + rn.ph) % 1
    local reach = Kit.ease(headU) * (1 - tailU)
    local along = u * math.max(reach, .05) + tailU
    local ang = along * 14 + rn.ph * math.pi * 2
    local rad = (.25 + .9 * along) * s * surge
    rn.h.CFrame = axis * CFrame.new(math.cos(ang) * rad * rn.side, math.sin(ang) * rad, -dir.Magnitude * along)
    if u < .04 then rn.tr.Enabled = false else rn.tr.Enabled = true end
   else rn.tr.Enabled = false end
  end
  for _, fl in flows do
   if on then
    local u = ((t - T.breath) * 2.2 + fl.ph) % 1
    local reach = Kit.ease(headU) * (1 - tailU)
    local p = mp:Lerp(to, u * math.max(reach, .05) + tailU)
    fl.h.CFrame = CFrame.lookAt(p, to) * CFrame.Angles(math.rad(90), 0, 0)
    fl.r.set((.25 + 1.1 * u) * ts * .8 * surge, (.12 + .25 * u) * ts, .2 + .75 * u, t * 9 + fl.ph * 6, {1, .7, .7, .3})
   else fl.r.off() end
  end
  -- fire tornado around the foe
  for i, th in tornH do
   if t > T.contact and t < T.final + .6 then
    local u = ((t - T.contact) * .9 + th.ph) % 1
    local fade = t > T.final and (t - T.final) / .6 or 0
    th.h.CFrame = CFrame.new(f.dst + up * (u * tSize.Y * 1.1 + .2))
    th.r.set(tw * (1.1 - .4 * u) + (fade * 2 * tw), (.5 + .3 * (1 - u)) * ts, math.clamp(.05 + u * .55 + fade, 0, 1), t * (10 + i * 3), ARC)
   else th.r.off() end
  end
  tLight.Brightness = (hit and t > T.contact and t < T.final) and 2 + math.noise(t * 10, 5) or Kit.after(t, T.final, hit and 4 or 0, .25)
  -- finisher dome
  if #dome > 0 and t >= T.final then
   local du = math.clamp((t - T.final) / .4, 0, 1)
   local R = (.6 + 3 * (1 - (1 - du) ^ 3)) * ts
   local alpha = du < .25 and .05 or .05 + .95 * (du - .25) / .75
   local w = (1 - .8 * du) * ts
   local c = f.dst + up * (.4 + .5 * du) * ts
   for _, d in dome do
    if d.kind == "lat" then d.h.CFrame = CFrame.new(c + up * R * math.sin(d.lat)); d.r.set(R * math.cos(d.lat), w, alpha, t * 3)
    else d.h.CFrame = CFrame.new(c) * CFrame.Angles(0, d.yaw + t, 0) * CFrame.Angles(0, 0, math.rad(90)); d.r.set(R, w * .8, math.min(1, alpha + .1), -t * 4, {1, .7, .7, 1}) end
   end
  end
 end)
 -- sounds: LihFolkSFX defs in Presentation.SFX.VoxelMoveSFX (licensed takes, layered, pooled, full natural length),
 -- timed on this renderer's own clock; skipped in manual freeze mode
 local okS, V = pcall(function() return not ctx.manual and not ctx.mute and require(game:GetService("ReplicatedStorage"):WaitForChild("Presentation"):WaitForChild("SFX"):WaitForChild("VoxelMoveSFX", 2)) or nil end)
 V = okS and V or nil
 -- each sound is started `lead` seconds early so its measured peak lands exactly on the visual moment `t`
 local AUDIO_LATENCY = .07 -- start a hair early: sound reaches the speakers ~50 ms after Play()
 local function sfx(t, name, pos) K:at(math.max(0, t - AUDIO_LATENCY - (V and V.lead(name) or 0)), function() if V then V.play(name, pos) end end) end
 -- paw shuffle on the crouch -> the spin whoosh peaks mid-turn -> landing thump + feet flame + pebbles -> fire crackling in
 -- the mouth under a big suck-in breath, then a short quiet beat -> the roar: torch burst + sizzling fiery body held to the
 -- final -> fire rings rushing down the stream -> splash + tornado whoosh on the foe, the floor and the foe start burning
 -- -> the final flame burst with a low tail and rocks -> a tiny happy puff on the proud pose; the burning dies away
 sfx(.06, "FlareCrouch", f.src); sfx(T.spin0 + .02, "FlareSpin", f.src); sfx(T.twirl, "FlareLand", f.src)
 sfx(.62, "FlareHeat", f.mouth); sfx(.63, "FlareInhale", f.mouth)
 sfx(T.breath, "FlareRoar", f.mouth); sfx(1.4, "FlareStream", f.src:Lerp(f.dst, .5)); sfx(1.75, "FlareStream", f.src:Lerp(f.dst, .6))
 if hit then
  sfx(T.contact, "FlareSplash", to); sfx(T.contact - .05, "FlarePath", f.src:Lerp(f.dst, .6)); sfx(T.contact + .25, "FlareBurn", to)
  sfx(T.final, "FlareFinal", to)
 end
 sfx(2.6, "FlareProud", f.mouth)
 return K:run()
end

return M
