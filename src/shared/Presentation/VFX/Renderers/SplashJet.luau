--!nonstrict
-- SPLASH JET v2 (tide, tier 1): a bubble gun. The caster takes a breath and BLOWS a big cloud of pastel bubbles; they drift out and hover in a
-- half-dome (180 degrees) around the foe, bobbing and twinkling. Then they dart in from every direction one after another and pop into sparkles,
-- droplets and little bubbles. One huge last bubble bursts in a rainbow splash with floor ripples, sparkles, drifting bubbles, drips and a puddle ripple.
-- Sources (measured, vault): RVS WaterVFXPack WaterPunch (small pops), WaterSlam (big pop), GeyserRedo (splash, droplets, ripples),
-- Water Orb (charge glow + dots). Bubble shell = flipbook 16430855742. Timings and layout come from Animations.SplashJetPoses.Path.
local RS = game:GetService("ReplicatedStorage")
local RunS = game:GetService("RunService")
local Kit = require(script.Parent:WaitForChild("MoveKit"))
local L = require(script:WaitForChild("SplashJetLayers"))
for _, list in L do Kit.expand(list) end
local P = require(RS:WaitForChild("Presentation"):WaitForChild("Animations"):WaitForChild("SplashJetPoses")).Path
local B, HERO = P.BUBBLES, P.HERO
local M = {}
M.T = {launch = B[1].t, contact = P.C1, life = HERO.c + 4.4}
local T = M.T
local BUBBLE, SOFT, STRIP = 0, 0, 0
M.preload = Kit.preloader({L.punch, L.slam, L.geyser}, {BUBBLE, SOFT, STRIP, 0, 0, 0})
local function rf(list, n) return Kit.find(L[list], n) end
local sin, cos, exp, pi = math.sin, math.cos, math.exp, math.pi
local PAST = {"ffb3d9", "c9b3ff", "b3ffe0", "9fd6ff", "fff1b3", "ffc9a8"} -- pink, lilac, mint, sky, butter, peach
local function hueOf(i) return Color3.fromHex(PAST[i % 6 + 1]) end
local function white(c, a) return c:Lerp(Color3.new(1, 1, 1), a) end
local function unitOr(v, d) return v.Magnitude > 1e-3 and v.Unit or d end

function M.play(parent, ctx)
 local K, keep = Kit.new(parent, ctx, {name = "SplashJet", life = T.life})
 if not K then return keep end
 task.defer(M.preload)
 local f = K.f
 local s, up = f.s, Kit.up
 local ts = math.max(f.th / 4, s, .9)
 local right = f.dir:Cross(up).Unit
 local to = ctx.target or (f.chest - f.dir * f.th * .45)
 local C = f.chest
 local foeR = math.clamp(f.th * .38, 1, 4)
 local Rbase = math.max(5.5, ts * 3.6)
 local hit = f.hit
 local floor = f.dst + up * .2

 -- the bubbles ride the caster's head so they leave its mouth through every puff
 local model = ctx.sourceModel
 local anchor = model and (model:FindFirstChild(ctx.anchorName or "Head") or model:FindFirstChild("Jaw"))
 local from = f.mouth + f.dir * .4 * s
 local anchorOff = anchor and anchor.CFrame:PointToObjectSpace(from)
 local function mouthNow(g)
  if anchor and anchor.Parent then
   return anchor.CFrame:PointToWorldSpace(anchorOff) + anchor.CFrame.LookVector * (.25 + .45 * g) * s
  end
  return from + f.dir * (.45 * g) * s
 end

 -- measured record -> emitter; sz scales sizes, sp scales speeds and acceleration separately (vault effects are huge and fast)
 local function E(r, holder, sz, sp, over)
  local e = K:emitter(r, holder, sz, over)
  local v = (over and over.Speed) or r.p.Speed
  if v ~= nil then
   if type(v) == "number" then e.Speed = NumberRange.new(v * sp)
   else e.Speed = NumberRange.new(math.min(v[1], v[2]) * sp, math.max(v[1], v[2]) * sp) end
  end
  local a = r.p.Acceleration
  if a then e.Acceleration = Vector3.new(a[1], a[2], a[3]) * sp end
  return e
 end
 local function sphere(name, color, transp, mat)
  local p = Instance.new("Part")
  p.Name = name; p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false
  p.Material = mat; p.Color = color; p.Transparency = transp; p.Size = Vector3.one * .1
  local m = Instance.new("SpecialMesh"); m.MeshType = Enum.MeshType.Sphere; m.Parent = p
  p.Parent = K.folder
  return p
 end
 local function tint(c) return ColorSequence.new(c) end

 local burstFace = rf("slam", "WaterBurstFaceCamera1")
 local bubR, starR, shardR, lineR = rf("punch", "BubbleSplash1"), rf("punch", "StarsBurst1"), rf("punch", "ShardSplash1"), rf("punch", "WaterPunchLines1")
 local mouthH = K:holder("Mouth", CFrame.new(mouthNow(1)))

 local heroDia = math.clamp(f.th * 1.5, 5 * s, 10 * s) -- the last bubble is HUGE
 ---------------- every bubble (26 + the big one): body, shell, fill, trail, wake, twinkle
 local bs = {}
 for i = 1, #B + 1 do
  local d = B[i] or HERO
  local b = {d = d, i = i, hero = d.hero, hue = hueOf(i), sgn = (i % 2 == 0) and -1 or 1}
  b.dia = b.hero and heroDia or d.d * 2.2 * s
  if b.hero then
   b.t, b.fl, b.pre, b.land, b.a, b.c = d.t, d.fl, d.pre, d.c, d.c, d.c
   b.T = hit and to or (to + right * ts * 1.2)
   b.D = b.T
   b.dirI = -f.dir
  else
   b.t, b.fl, b.land, b.a, b.afl, b.c = d.t, d.fl, d.land, d.a, d.afl, d.c
   b.pre = i == 1 and d.t or 0
   local ox, oy = d.az / math.rad(82), (d.el - math.rad(39)) / math.rad(31)
   local spot = C + right * ox * foeR * 1.05 + up * oy * f.th * .45 - f.dir * foeR * .5
   b.dirI = unitOr(-f.dir + right * ox * .6 + up * oy * .5, -f.dir)
   b.T = hit and spot or (spot + right * b.sgn * ts * 1.2)
   b.D = b.T
   b.amp = (.5 + .9 * ((i * .911) % 1)) * s
  end
  b.vis = b.t - b.pre
  b.body = sphere("Bubble"..i, white(b.hue, .1), 1, Enum.Material.Glass)
  b.glint = sphere("Glint"..i, Color3.new(1, 1, 1), 1, Enum.Material.Neon)
  local ramp = math.max(b.pre, .07) / 6
  b.shell = K:emitter({n = "Shell", tex = BUBBLE, p = {Size = {{0, 0}, {ramp, 1}, {1, 1.04}}, Lifetime = 6, Speed = 0,
   Transparency = .1, Color = {{0, "ffffff"}, {1, "ffffff"}}, LightEmission = .55, Brightness = 2.2, Orientation = "FacingCamera",
   LockedToPart = true, FlipbookLayout = "Grid4x4", FlipbookMode = "Loop", FlipbookFramerate = 14, FlipbookStartRandom = true}}, b.body, b.dia * 1.25)
  do
   local ks = {ColorSequenceKeypoint.new(0, white(hueOf(i), .1))}
   for q = 1, 5 do table.insert(ks, ColorSequenceKeypoint.new(q / 5, white(hueOf(i + q), .05))) end
   b.shell.Color = ColorSequence.new(ks)
  end
  if b.hero then
   b.heartIn = K:emitter({n = "HeroHeart", tex = 0, p = {Size = {{0, .4}, {.2, .62}, {.3, .45}, {.45, .65}, {.6, .47}, {.75, .66}, {1, .5}},
    Lifetime = 1.0, Speed = 0, Transparency = .1, Color = "ff9bd0", LightEmission = 1, Brightness = 3, Orientation = "FacingCamera", LockedToPart = true}}, b.body, b.dia * .8)
  end
  b.fill = K:emitter({n = "Fill", tex = SOFT, p = {Size = {{0, 0}, {ramp, 1}, {1, 1}}, Lifetime = 6, Speed = 0,
   Transparency = .7, Color = "ffffff", LightEmission = .35, Brightness = 1.2, Orientation = "FacingCamera", LockedToPart = true}}, b.body, b.dia * 1.05)
  b.fill.Color = tint(b.hue)
  if b.hero then
   b.shell.Transparency = NumberSequence.new(1); b.fill.Transparency = NumberSequence.new(1)
   b.rim = Instance.new("Highlight")
   b.rim.Adornee = b.body; b.rim.FillColor = white(b.hue, .2); b.rim.FillTransparency = .86
   b.rim.OutlineColor = Color3.new(1, 1, 1); b.rim.OutlineTransparency = .1
   b.rim.DepthMode = Enum.HighlightDepthMode.Occluded; b.rim.Enabled = false; b.rim.Parent = K.folder
  end
  if i % 3 == 0 or b.hero then b.wake = E(bubR, b.body, b.dia * (b.hero and .12 or .3), .012, {Lifetime = {.4, .8}, Color = white(b.hue, .4), Brightness = 3}) end
  if i % 3 == 1 or b.hero then b.twinkle = E(starR, b.body, b.dia * .2, .015 * s, {Color = "ffffff", Brightness = 7, Lifetime = {.35, .6}, LockedToPart = false}) end
  local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
  a0.Position = Vector3.new(0, b.dia * .32, 0); a1.Position = Vector3.new(0, -b.dia * .32, 0)
  a0.Parent = b.body; a1.Parent = b.body
  local tr = Instance.new("Trail")
  tr.Attachment0, tr.Attachment1 = a0, a1
  tr.Texture = "rbxassetid://"..STRIP; tr.TextureMode = Enum.TextureMode.Stretch
  tr.Color = ColorSequence.new(Color3.new(1, 1, 1), b.hue)
  tr.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, .3), NumberSequenceKeypoint.new(1, 1)})
  tr.WidthScale = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, .2)})
  tr.Lifetime = .3; tr.LightEmission = .5; tr.Brightness = 2; tr.FaceCamera = true; tr.Enabled = false; tr.Parent = b.body
  b.trail = tr
  b.acc, b.nextTw = 0, b.land + .15 + .4 * ((i * .37) % 1)
  bs[i] = b
  K:at(b.vis, function()
   b.body.Transparency = .5; b.glint.Transparency = .4
   b.shell:Emit(1); b.fill:Emit(1)
   if b.rim then b.rim.Enabled = true end
  end)
  if b.heartIn then K:at(b.t - 1.0, function() b.heartIn:Emit(1) end); K:at(b.t, function() b.heartIn:Emit(1) end) end
  K:at(b.t, function() tr.Enabled = true end)
  if not b.hero then
   if b.a > b.land + .05 then
    K:at(b.land, function() tr.Enabled = false end)
    K:at(b.a, function() tr.Enabled = true end)
   end
  end
  K:at(b.c, function()
   -- Glass still renders at Transparency 1, so the part is also shrunk to nothing (it used to leave a ghost dome on the foe)
   tr.Enabled = false; b.body.Transparency = 1; b.glint.Transparency = 1
   b.body.Size = Vector3.one * .02; b.glint.Size = Vector3.one * .02
   b.shell:Clear(); b.fill:Clear(); if b.heartIn then b.heartIn:Clear() end
   if b.rim and not b.hero then b.rim.Enabled = false end
  end)
 end
 local hero = bs[#bs]

 -- where a bubble is, how it points, how it is squashed: they spray out of the mouth in a corkscrew fan and land all over the foe
 local function flight1(b, u)
  if b.hero then
   return b.start:Lerp(b.T, u ^ 1.5) + up * sin(u * pi) * .06 * b.dia
  end
  local ph = b.i * 2.399 + u * 5
  local sw = (right * cos(ph) + up * sin(ph)) * b.amp * sin(u * pi)
  return b.start:Lerp(b.T, u ^ 1.3) + sw
 end
 local function state(b, t)
  local dia = b.dia
  if t < b.t then
   local g = math.clamp((t - b.vis) / b.pre, 0, 1)
   if b.hero then
    local w = 1 + (.03 + .07 * g) * sin(t * (22 + 30 * g))
    return mouthNow(1) + f.dir * dia * .42 * g, f.dir, Vector3.new(dia * g * w, dia * g * (2 - w), dia * g * w)
   end
   return mouthNow(g), f.dir, Vector3.one * dia * Kit.ease(g) * (1 + .07 * sin(t * 28) * g)
  end
  if not b.start then b.start = b.hero and (mouthNow(1) + f.dir * dia * .42) or mouthNow(1) end
  local k = t - b.t
  local u = math.clamp(k / b.fl, 0, 1)
  local p = flight1(b, u)
  local fwd = unitOr(flight1(b, math.min(u + .04, 1)) - flight1(b, math.max(u - .04, 0)), f.dir)
  local inf = b.pre > 0 and 1 or Kit.ease(k / .07)
  local sq = .35 * exp(-k * 9) + .07 * sin(k * 26 + b.i) * (1 - u * .6)
  local wob = .05 * sin(k * 24 + b.i * 2)
  local bulge = b.hero and 1 + .1 * math.max(0, (u - .9) / .1) or 1
  local st = (b.hero and 0 or .35) * u
  return p, fwd, Vector3.new(dia * (1 - sq * .45 + wob) * (1 - st * .2), dia * (1 - sq * .45 - wob) * (1 - st * .2), dia * (1 + sq + st)) * inf * bulge
 end

 ---------------- charge: pink-blue glow, sparkles and tiny bubbles gather at the mouth while the first bubble swells
 local chargeH = K:holder("Charge", CFrame.new(mouthNow(0)))
 local glow = K:emitter(rf("orb", "glow"), chargeH, .09 * s, {Color = "ffd1ec"})
 local dots = K:emitter(rf("orb", "dots"), chargeH, .07 * s, {Color = "ffe3f4"})
 local suck = K:holder("Suck", CFrame.new(mouthNow(0)), Vector3.one * 2.4 * s)
 local inward = E(bubR, suck, .3 * s, .02, {Shape = "Sphere", ShapeInOut = "Inward", ShapeStyle = "Surface", Speed = {60, 110},
  Lifetime = {.35, .5}, LockedToPart = false, Color = "ffffff", Brightness = 3})
 local inStars = E(starR, suck, .22 * s, .02, {Shape = "Sphere", ShapeInOut = "Inward", ShapeStyle = "Surface", Speed = {60, 110},
  Lifetime = {.35, .5}, LockedToPart = false, Color = "fff1b3", Brightness = 6})
 K:window(dots, .08, B[1].t, 22); K:window(inward, .05, B[1].t - .05, 40); K:window(inStars, .15, B[1].t - .05, 16)
 K:burst(glow, 1, .05); K:burst(glow, 1, .45); K:burst(glow, 1, .75)
 K:burst(glow, 1, HERO.t - .3)
 local light = K:light("ffc9ec", 5 * s, chargeH)

 ---------------- while blowing: a stream of tiny bubbles and sparkles out of the mouth, a spray with every puff
 local t0, t1 = B[1].t, B[#B].t + .1
 local blowS = E(bubR, mouthH, .2 * s, .03 * s, {Color = "ffffff", Brightness = 3, Lifetime = {.4, .8}})
 local blowStar = E(starR, mouthH, .22 * s, .03 * s, {Color = "fff1b3", Brightness = 6, Lifetime = {.3, .6}})
 -- spray windows ease out (full rate, then a long taper to zero) so the stream never cuts off
 local function taper(e, a, b, rate) K:window(e, a, b - .5, rate); K:window(e, b - .5, b + .5, rate, true) end
 taper(blowS, t0, t1, 240); taper(blowStar, t0, t1, 45)
 local mist = E(bubR, mouthH, .17 * s, 1, {Speed = {16, 30}, Lifetime = {.3, .55}, SpreadAngle = {14, 14}, Brightness = 4, Color = "ffffff"})
 local mistS = E(starR, mouthH, .2 * s, 1, {Speed = {18, 32}, Lifetime = {.25, .45}, SpreadAngle = {12, 12}, Brightness = 7, Color = "ffd1ec"})
 taper(mist, t0, t1, 300); taper(mistS, t0, t1, 60)
 K:burst(mistS, 20, HERO.t); K:burst(mist, 30, HERO.t)
 local puffRing = E(rf("slam", "ShockwaveWater1"), mouthH, .012 * s, 0, {Orientation = "FacingCamera", Color = "ffd1ec", Brightness = 2, LightEmission = .3, Lifetime = .3})
 for j = 0, math.floor((t1 - t0) / .26) do K:burst(puffRing, 1, t0 + j * .26) end
 K:burst(puffRing, 1, HERO.t)
 K:burst(blowS, 60, HERO.t); K:burst(blowStar, 24, HERO.t)

 -- a bubble outline that swells and vanishes as each bubble pops; ATV Cappucinna heart (0)
 local popRingR = {n = "PopRing", tex = BUBBLE, p = {Size = {{0, .9}, {1, 1.8}}, Lifetime = .28, Speed = 0, Transparency = {{0, .15}, {1, 1}},
  Color = "ffffff", LightEmission = .5, Brightness = 2, Orientation = "FacingCamera", FlipbookLayout = "Grid4x4", FlipbookMode = "Loop",
  FlipbookFramerate = 14, FlipbookStartRandom = true}}
 local heartR = {n = "Heart", tex = 0, p = {Size = {{0, 0}, {.2, 1}, {.7, 1}, {1, 0}}, Lifetime = {.9, 1.5}, Speed = {.8, 2},
  SpreadAngle = {35, 35}, Transparency = {{0, 0}, {.7, 0}, {1, 1}}, Color = "ff9bd0", LightEmission = 1, Brightness = 2, Orientation = "FacingCamera",
  Acceleration = {0, 1.5, 0}, Rotation = {-20, 20}, Drag = 1}}
 ---------------- small pop: a pool of 16 emitter sets reused round-robin (the pops come one after another)
 local pool = {}
 for j = 1, 16 do
  local back = K:holder("PopBack"..j, CFrame.new(floor))
  local ball = K:holder("PopBall"..j, CFrame.new(floor))
  pool[j] = {back = back, ball = ball,
   burst = E(burstFace, ball, .1, 0, {Orientation = "FacingCamera", LightEmission = .25, Brightness = 2.5, Lifetime = {.22, .34}}),
   shards = E(shardR, back, .45, .05 * s, {Brightness = 4}),
   bub = E(bubR, back, .5, .03 * s, {Brightness = 4}),
   lines = E(lineR, back, .25, .05 * s, {Brightness = 8}),
   stars = E(starR, ball, .25, .04 * s, {Brightness = 8, Color = "ffffff"}),
   ring = K:emitter(popRingR, ball, 1), heart = E(heartR, ball, 1.0 * s, 1, {})}
 end
 local nPop = 0
 local function pop(b)
  K:at(b.c, function()
   nPop += 1
   local set = pool[(nPop - 1) % 16 + 1]
   local pos, k = b.T, b.dia
   set.back.CFrame = CFrame.lookAt(pos, pos + b.dirI)
   set.ball.CFrame = CFrame.new(pos)
   local h2 = white(b.hue, .35)
   set.burst.Size = Kit.nseq(burstFace.p.Size, k * .1); set.burst.Color = tint(b.hue)
   set.shards.Size = Kit.nseq(shardR.p.Size, k * .45); set.shards.Color = ColorSequence.new(Color3.new(1, 1, 1), h2)
   set.bub.Size = Kit.nseq(bubR.p.Size, k * .5); set.bub.Color = tint(white(b.hue, .5))
   set.lines.Size = Kit.nseq(lineR.p.Size, k * .25); set.lines.Color = tint(h2)
   set.stars.Size = Kit.nseq(starR.p.Size, k * .25)
   set.ring.Size = Kit.nseq(popRingR.p.Size, k * 1.1); set.ring.Color = ColorSequence.new(Color3.new(1, 1, 1), white(b.hue, .3))
   set.burst:Emit(1); set.shards:Emit(4); set.bub:Emit(3); set.lines:Emit(3); set.stars:Emit(3); set.ring:Emit(1)
   if nPop % 3 == 0 then set.heart.Color = tint(white(b.hue, .15)); set.heart:Emit(1) end
  end)
 end
 for _, b in bs do if not b.hero then pop(b) end end

 ---------------- the big bubble bursts: rainbow splash, floor ripples, sparkle fountain, drifting bubbles, drips, puddle
 local c = hero.c
 if not hit then pop(hero) end
 -- the giant bubble's rim melts away with the film instead of switching off
 K:every(function(t)
  local u = math.clamp((t - c) / .32, 0, 1)
  if hero.rim and t >= c then
   hero.rim.OutlineTransparency = .1 + .9 * u; hero.rim.FillTransparency = .86 + .14 * u
   if u >= 1 then hero.rim.Enabled = false end
  end
 end)
 if hit then
  local gF = math.clamp(hero.dia / (2.55 * s), 1, 2.6)
  local ts = ts * gF
  local k = hero.dia
  local pos = hero.T
  local back = K:holder("HeroBack", CFrame.lookAt(pos, pos - f.dir))
  local ball = K:holder("HeroBall", CFrame.new(pos))
  local flat = K:holder("HeroFlat", CFrame.new(floor))
  -- the film of the bubble swells outward and vanishes
  local film = sphere("BubbleFilm", Color3.fromHex("ffd1ec"), 1, Enum.Material.Glass)
  K:every(function(t)
   local u = (t - c) / .26
   if u < 0 or u > 1 then film.Transparency = 1; film.Size = Vector3.one * .02; return end
   film.Size = Vector3.one * k * (1 + .7 * u)
   film.CFrame = CFrame.new(pos)
   film.Transparency = .45 + .55 * u
  end)
  -- clean bubble splash (no smoky vault textures): six bubble outlines swell outward in pastel rings, a soft pink flash, big drifting bubbles
  for j, hex in PAST do
   local rr = K:emitter(popRingR, ball, 1)
   rr.Size = Kit.nseq(popRingR.p.Size, k * (.8 + .18 * (j - 1)))
   rr.Lifetime = NumberRange.new(.3 + .06 * j)
   rr.Color = ColorSequence.new(white(Color3.fromHex(hex), .3), Color3.fromHex(hex))
   K:burst(rr, 1, c + .04 * (j - 1))
  end
  local flash = K:emitter({n = "PopFlash", tex = SOFT, p = {Size = {{0, .6}, {1, 1.9}}, Lifetime = .4, Speed = 0, Transparency = {{0, .35}, {1, 1}},
   Color = "ffd1ec", LightEmission = .5, Brightness = 2, Orientation = "FacingCamera"}}, ball, k * 1.2)
  K:burst(flash, 1, c)
  -- big clean bubbles (the flipbook outlines) fly out of the pop, slow down and drift up, fading away
  local dropR = {n = "Drop", tex = BUBBLE, p = {Size = {{0, .3}, {.15, 1}, {1, 1.15}}, Lifetime = {.9, 1.7}, Speed = {k * 1.2, k * 3.2}, Drag = 2.2,
   SpreadAngle = {180, 180}, Acceleration = {0, 1.6 * s, 0}, Transparency = {{0, .1}, {.6, .25}, {1, 1}}, Color = "ffffff", LightEmission = .5, Brightness = 2,
   Orientation = "FacingCamera", FlipbookLayout = "Grid4x4", FlipbookMode = "Loop", FlipbookFramerate = 14, FlipbookStartRandom = true, Rotation = {-30, 30}}}
  for _, hex in PAST do
   local dr = K:emitter(dropR, ball, k * .2)
   dr.Color = ColorSequence.new(white(Color3.fromHex(hex), .3), Color3.fromHex(hex))
   K:burst(dr, 8, c + .03)
  end
  K:burst(E(rf("geyser", "WaterRippleWhite"), flat, .1 * ts, 0, {Brightness = 2}), 1, c + .15)
  K:burst(E(rf("geyser", "WaterRippleBlue"), flat, .045 * ts, 0, {Color = "9fd6ff", Brightness = 2}), 1, c + 1.2)
  -- the bubble shatters: pastel shards, a spray of bubbles in four hues, speed lines, sparkles
  for _, hex in {"ffb3d9", "c9b3ff", "b3ffe0", "9fd6ff"} do
   K:burst(E(bubR, ball, k * .2, .12 * s, {Color = hex, Brightness = 2.5, Lifetime = {.5, 1.3}}), 24, c + .01)
  end
  K:burst(E(lineR, ball, k * .14, .14 * s, {Color = "ffd1ec", Brightness = 3}), 30, c)
  local stars = E(rf("geyser", "WaterStars"), ball, .7 * s, .06 * ts, {Brightness = 4, Color = {{0, "ffffff"}, {1, "fff1b3"}}, Lifetime = {.5, 1.3}})
  K:burst(stars, 26, c); K:burst(stars, 14, c + .25)
  K:burst(E(starR, ball, k * .2, .08 * ts, {Brightness = 5, Color = "ffffff", Lifetime = {.5, 1}}), 20, c + .02)
  -- afterglow: bubbles drift up around the foe and sparkle softly
  local driftH = K:holder("Drift", CFrame.new(C - up * f.th * .3), Vector3.new(ts * 2.2, ts * .5, ts * 2.2))
  for _, hex in {"ffb3d9", "b3ffe0", "c9b3ff"} do
   local dr = E(bubR, driftH, .5 * s, 1, {Color = hex, Brightness = 4, Speed = {.8, 2.2}, SpreadAngle = {25, 25}, Lifetime = {1, 1.8}, LockedToPart = false, ShapeStyle = "Volume"})
   dr.Acceleration = Vector3.new(0, 2.2 * s, 0)
   K:window(dr, c + .15, c + 1.0, 12, true)
  end
  local dst = E(starR, driftH, .3 * s, 1, {Color = "ffffff", Brightness = 7, Speed = {.5, 1.5}, Lifetime = {.5, 1}, LockedToPart = false})
  K:window(dst, c + .2, c + 1.2, 14, true)
  local rainH = K:holder("Rain", CFrame.new(C + up * f.th * 1.5), Vector3.new(ts * 5, .5, ts * 5))
  for _, hex in {"ffb3d9", "c9b3ff", "b3ffe0", "fff1b3"} do
   local rn = E(bubR, rainH, .3 * s, 1, {Color = hex, Brightness = 4, Speed = {0, .4}, Lifetime = {1.3, 2.1}, SpreadAngle = {180, 180}, LockedToPart = false})
   rn.Acceleration = Vector3.new(0, -3.2 * s, 0)
   K:window(rn, c + .25, c + 1.7, 14, true)
  end
  local rs = E(starR, rainH, .24 * s, 1, {Color = "ffffff", Brightness = 8, Speed = {0, .4}, Lifetime = {1, 1.8}, SpreadAngle = {180, 180}, LockedToPart = false})
  rs.Acceleration = Vector3.new(0, -2.4 * s, 0)
  K:window(rs, c + .2, c + 1.8, 18, true)
  -- hearts float up from the big pop and around the foe
  K:burst(E(heartR, ball, 1.4 * s, 1.6, {Color = "ff9bd0", SpreadAngle = {70, 70}}), 12, c + .1)
  K:burst(E(heartR, ball, 1.1 * s, 1.4, {Color = "c9b3ff", SpreadAngle = {70, 70}}), 8, c + .2)
  local hd = E(heartR, driftH, .9 * s, 1, {Color = "ffb3d9", LockedToPart = false})
  K:window(hd, c + .2, c + 1.1, 9, true)
  -- the foe is left soaked: a faint wet sheen that dries away
  local tm = ctx.targetModel
  if tm and tm.Parent then
   local hl = Instance.new("Highlight")
   hl.Adornee = tm; hl.FillColor = Color3.fromHex("9fd6ff"); hl.OutlineTransparency = 1; hl.FillTransparency = 1
   hl.DepthMode = Enum.HighlightDepthMode.Occluded; hl.Parent = K.folder
   K:every(function(t)
    local u = (t - c) / 2.4
    hl.FillTransparency = u < 0 and 1 or (u < .04 and .55 + .17 * (u / .04) or .72 + .28 * math.clamp((u - .04) / .96, 0, 1) ^ 1.5)
   end)
  end
  -- the foe drips for a while
  local dripH = K:holder("Drip", CFrame.new(to + up * ts * .3), Vector3.new(ts * 1.3, ts * .4, ts * .9))
  local drip = E(rf("geyser", "WaterBubbles"), dripH, .22 * s, 1, {Brightness = 6, Color = "bfe3ff", Lifetime = {.5, 1.1}, Speed = {0, .6}, SpreadAngle = {180, 180}, LockedToPart = false})
  drip.Acceleration = Vector3.new(0, -22 * s, 0)
  K:window(drip, c + .1, c + 1.0, 24, true)
  -- big pop: light flash and a camera nudge (live only)
  local lightH = K:holder("PopLight", CFrame.new(pos))
  local pl = K:light("ffd1ec", 9 * ts, lightH)
  K:every(function(t) pl.Brightness = Kit.after(t, c, .5, .3) end)
  local cam = not ctx.manual and not ctx.noShake and workspace.CurrentCamera
  local shakeBound, shakeT0 = false, nil
  local name = "SplashShake"..game:GetService("HttpService"):GenerateGUID(false)
  K:at(c, function()
   if not cam then return end
   shakeT0 = os.clock(); shakeBound = true
   RunS:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 1, function()
    local u = os.clock() - shakeT0
    if u > .3 or not K.folder.Parent then RunS:UnbindFromRenderStep(name); shakeBound = false; return end
    local a = (1 - u / .3) ^ 2 * .45
    cam.CFrame = cam.CFrame * CFrame.Angles(math.rad(math.noise(u * 25, 1) * a), math.rad(math.noise(u * 25, 2) * a), 0)
   end)
  end)
  K.folder.Destroying:Connect(function() if shakeBound then RunS:UnbindFromRenderStep(name) end end)
 end

 ---------------- the BIG charge-up: the last bubble swells at the mouth while glow, bubbles and sparkles are pulled in and a light builds
 local H0 = HERO.t - HERO.pre
 local bigH = K:holder("BigCharge", CFrame.new(mouthNow(1)))
 local bigGlow = E(rf("orb", "glow"), bigH, .3 * s, 1, {Color = "ffd1ec"})
 for _, q in {0, .3, .6, .85, 1.05, 1.2, 1.32, 1.42} do K:burst(bigGlow, 1, H0 + q * HERO.pre / 1.5) end
 local bigSuck = K:holder("BigSuck", CFrame.new(mouthNow(1)), Vector3.one * heroDia * 1.7)
 local bigIn = E(bubR, bigSuck, .3 * s, 1, {Shape = "Sphere", ShapeInOut = "Inward", ShapeStyle = "Surface", Speed = {heroDia * 2.2, heroDia * 3.4},
  Lifetime = {.35, .5}, LockedToPart = false, Color = "ffffff", Brightness = 3})
 local bigStars = E(starR, bigSuck, .26 * s, 1, {Shape = "Sphere", ShapeInOut = "Inward", ShapeStyle = "Surface", Speed = {heroDia * 2.2, heroDia * 3.4},
  Lifetime = {.35, .5}, LockedToPart = false, Color = "fff1b3", Brightness = 6})
 K:window(bigIn, H0 + .1, H0 + .8, 35); K:window(bigIn, H0 + .8, HERO.t - .03, 95)
 K:window(bigStars, H0 + .2, H0 + .8, 14); K:window(bigStars, H0 + .8, HERO.t - .03, 40)
 local bigL = K:light("ffc9ec", 16 * s, bigH)
 K:every(function(t)
  if t >= H0 and t < HERO.t then
   local g = (t - H0) / HERO.pre
   local pp = hero.body.Position
   bigH.CFrame = CFrame.new(pp); bigSuck.CFrame = CFrame.new(pp)
   bigL.Brightness = 1.1 * g * g * (1 + .25 * math.max(0, sin(t * 30)))
  else
   bigL.Brightness = Kit.after(t, HERO.t, 1.1, .3)
  end
 end)

 ---------------- small lovely details: pulsing pastel rings on the floor under the cloud, a colour-cycling glow, hearts over the proud caster
 local function sm(u) u = math.clamp(u, 0, 1); return u * u * (3 - 2 * u) end
 local flat2 = K:holder("CloudFloor", CFrame.new(floor))
 for j = 0, 5 do
  K:burst(E(rf("geyser", "WaterRippleBlue"), flat2, (.045 + .008 * j) * ts, 0, {Color = PAST[j % 6 + 1], Brightness = 2.5}), 1, HERO.t - HERO.pre + j * HERO.pre / 6)
 end
 local cloudH = K:holder("CloudLight", CFrame.new(C + up * foeR * 1.6))
 local cloudL = K:light("ffffff", 14, cloudH)
 K:every(function(t)
  cloudL.Color = Color3.fromHSV((t * .15) % 1, .35, 1)
  cloudL.Brightness = .6 * sm((t - (HERO.t - HERO.pre)) / .6) * (1 - sm((t - (HERO.c - .2)) / .5))
 end)
 local headH = K:holder("HeadHearts", CFrame.new(mouthNow(1)))
 local hh1 = E(heartR, headH, .95 * s, 1, {Color = "ff9bd0"})
 local hh2 = E(heartR, headH, .8 * s, 1, {Color = "fff1b3"})
 K:burst(hh1, 5, HERO.c + .3); K:burst(hh1, 5, HERO.c + .6); K:burst(hh2, 4, HERO.c + .45)
 K:every(function() headH.CFrame = CFrame.new((anchor and anchor.Parent and anchor.Position or mouthNow(1)) + up * 1.1 * s) end)

 ---------------- more small details: foam clinging to the foe, a puddle that spreads and dries, a pastel flash on the foe with every pop
 local foamH = K:holder("Foam", CFrame.new(C), Vector3.new(ts * 1.1, f.th * .8, ts * 1.1))
 local foam = E(bubR, foamH, .14 * s, 1, {Color = "ffffff", Brightness = 4, Speed = {0, .5}, Lifetime = {1.2, 2.4}, SpreadAngle = {180, 180}, LockedToPart = false, ShapeStyle = "Volume"})
 foam.Acceleration = Vector3.new(0, -.9 * s, 0)
 K:window(foam, P.C1, HERO.c + .6, 16, true)
 local pud = Instance.new("Part")
 pud.Name = "Puddle"; pud.Shape = Enum.PartType.Cylinder; pud.Anchored = true; pud.CanCollide = false; pud.CanQuery = false; pud.CanTouch = false; pud.CastShadow = false
 pud.Material = Enum.Material.Glass; pud.Color = Color3.fromHex("9fd6ff"); pud.Transparency = 1; pud.Size = Vector3.new(.06, 1, 1); pud.Parent = K.folder
 K:every(function(t)
  local g = sm((t - P.C1) / (HERO.c - P.C1 + .4))
  local fade = sm((t - (HERO.c + 1.3)) / 1.4)
  local d = ts * (.5 + 2.2 * g) * (1 - .25 * fade)
  pud.Size = Vector3.new(.06, d, d)
  pud.CFrame = CFrame.new(floor + up * .03) * CFrame.Angles(0, 0, pi / 2)
  pud.Transparency = t < P.C1 and 1 or .5 + .5 * math.max(fade, 1 - sm((t - P.C1) / .5))
  if pud.Transparency >= .995 then pud.Size = Vector3.new(.02, .02, .02) end
 end)
 local pt = {}
 for _, b in bs do if not b.hero then table.insert(pt, b) end end
 table.sort(pt, function(a, b) return a.c < b.c end)
 local pk, lastC, lastHue = 1, -9, Color3.new(1, 1, 1)
 local flashH = K:holder("PopFlash", CFrame.new(C))
 local flashL = K:light("ffffff", 9 * ts, flashH)
 K:every(function(t)
  while pk <= #pt and pt[pk].c <= t do lastC = pt[pk].c; lastHue = white(pt[pk].hue, .2); pk += 1 end
  flashL.Color = lastHue
  flashL.Brightness = .4 * exp(-(t - lastC) / .12)
 end)

 ---------------- per-frame: charge light, bubble motion, wobble, twinkles
 K:every(function(t, dt)
  local mp = mouthNow(1)
  mouthH.CFrame = CFrame.lookAt(mp, mp + f.dir)
  if t < B[1].t then
   local g = math.clamp(t / B[1].t, 0, 1)
   local cp = mouthNow(g)
   chargeH.CFrame = CFrame.new(cp); suck.CFrame = CFrame.new(cp)
   light.Brightness = .15 + .6 * Kit.ease(g) * (1 + .3 * math.max(0, sin(t * 26)))
   light.Range = (3 + 4 * g) * s
  else
   light.Brightness = Kit.after(t, B[1].t, .45, .25)
  end
  for _, b in bs do
   if t >= b.vis and t < b.c then
    local pos, fwd, sz = state(b, t)
    if b.i == 1 and t < b.t then chargeH.CFrame = CFrame.new(pos) end
    b.body.CFrame = CFrame.lookAt(pos, pos + fwd)
    b.body.Size = sz
    local m = math.max(sz.X, sz.Y, sz.Z)
    b.glint.Size = Vector3.one * math.max(.05, m * .2)
    b.glint.CFrame = CFrame.new(pos + up * m * .28 - right * m * .18)
    local flying = (t >= b.t and t < b.land) or t >= b.a
    if flying then
     b.acc += dt * 22
     local k = b.a <= t and t - b.a or t - b.t
     while b.acc >= 1 do b.acc -= 1; if k > .03 and b.wake then b.wake:Emit(1) end end
     if b.twinkle and k > .05 and math.random() < .12 then b.twinkle:Emit(1) end
    elseif t >= b.land and t >= b.nextTw then
     b.nextTw = t + .35 + .5 * ((b.i * 7.13 + t) % 1)
     if b.twinkle then b.twinkle:Emit(1) end
    end
   end
  end
 end)
 -- ===== SFX (voxel-move-sfx method, 2026-12-06): one take per visible beat + one bed, cued from the same times the visuals use =====
 do
  local okS, V = pcall(function() return not ctx.manual and not ctx.mute and require(RS:WaitForChild("Presentation"):WaitForChild("SFX"):WaitForChild("VoxelMoveSFX", 2)) or nil end)
  V = okS and V or nil
  if V then
   local AUDIO_LATENCY = .07
   local pM, pF = f.mouth, to
   local function sfx(t, name, pos) K:at(math.max(0, t - AUDIO_LATENCY - (V.lead(name) or 0)), function() V.play(name, pos or pM) end) end
   task.defer(function() pcall(V.preload, V.SplashJet) end)
   local PUF, POP = {"SjPuffA", "SjPuffB", "SjPuffC"}, {"SjPopA", "SjPopB", "SjPopC", "SjPopD"}
   local blow0, blow1 = B[1].t, B[#B].t
   local H0 = HERO.t - HERO.pre
   -- 1. inhale, then the long spray from the mouth (a puff of the jaw every ~.8 s)
   sfx(.1, "SjInhale"); sfx(blow0, "SjBlow"); sfx(blow0 + .05, "SjSprayA"); sfx(blow0 + 2.5, "SjSprayB")
   do local tp, n = blow0 + .45, 0
    while tp < blow1 do n += 1; sfx(tp, PUF[(n - 1) % 3 + 1]); tp += .78 end
   end
   -- 2. bubbles pop on the foe one after another: a pop take every ~13th bubble, a patter at the first pop and halfway
   sfx(P.C1, "SjPatter", pF); sfx(B[#B // 2].c, "SjPatter", pF)
   do local n = 0
    for i = 1, #B, 13 do n += 1; sfx(B[i].c, POP[(n - 1) % 4 + 1], pF) end
   end
   -- 3. the giant bubble: gasp + inflate + strain, launch, flight, engulf, pop
   sfx(H0, "SjBigGasp"); sfx(H0 + .05, "SjBigInflate"); sfx(H0 + 1.0, "SjBigStrain")
   sfx(HERO.t, "SjBigLaunch"); sfx(HERO.t + .05, "SjBigFlight", pF)
   sfx(HERO.c - .12, "SjEngulf", pF); sfx(HERO.c, "SjBigPop", pF); sfx(HERO.c, "SjFoeSplat", pF)
   -- 4. aftermath: soap film dome, floating bubbles + drips, hearts, the rain of tiny bubbles, the soaked foe shakes itself off
   sfx(HERO.c + .05, "SjFilm", pF); sfx(HERO.c + .15, "SjDrift", pF); sfx(HERO.c + .15, "SjDrips", pF)
   sfx(HERO.c + .3, "SjHearts", pF); sfx(HERO.c + .35, "SjRain", pF); sfx(HERO.c + .45, "SjFoeShake", pF)
   sfx(HERO.c + 1.9, "SjDrips", pF) -- second drip pass carries the sound to the end of the rain and foam bubbles
  end
 end
 for _, e in K.all do
  e.Brightness = math.min(e.Brightness, 2)
  e.LightEmission = e.LightEmission * .7
 end
 return K:run()
end

return M
