--!nonstrict
-- Ember v2 (ember, tier 1): suspense charge -> fired fireball with trail -> combustion explosion.
-- Sources (measured, vault): Skill FireBall — FireBall (ball), Explosion (burst), Start/AoE (ground blaze).
-- 3D: rings of curved textured Beams (Gale Cyclone / Tornado#2 method), fire-tinted.
-- Beats (AnimationCatalog Ember = {1.0,.38,.7}): launch 1.0, contact 1.38.
local Kit = require(script.Parent:WaitForChild("MoveKit"))
local L = require(script:WaitForChild("EmberLayers"))
Kit.expand(L.ball); Kit.expand(L.burst); Kit.expand(L.ground)
local M = {}
M.T = {launch = 1.0, contact = 1.38, life = 3.2}
local STRIP, STRIP2, FLAME = 0, 0, 0
M.preload = Kit.preloader({L.ball, L.burst, L.ground}, {STRIP, STRIP2, FLAME})
local T = M.T
do -- also prime this move's sounds when the battle prepares it
 local basePreload = M.preload
 local primed = false
 M.preload = function()
  if not primed then
   primed = true
   pcall(function() local V = require(game:GetService("ReplicatedStorage"):WaitForChild("Presentation"):WaitForChild("SFX"):WaitForChild("VoxelMoveSFX", 2)); V.preload(V.Ember) end)
  end
  return basePreload()
 end
end
-- soft round smoke puff (vault ground smoke texture) instead of the wispy flipbook that read as black scratches
local PUFF = {tex = 0, FlipbookLayout = "Grid4x4", FlipbookMode = "OneShot", Color = {{0, "5a3a2a"}, {1, "2a2a2a"}}, Transparency = {{0, 1}, {.15, .45}, {1, 1}}, LightEmission = 0, Brightness = 1, Orientation = "FacingCamera", LockedToPart = false, RotSpeed = {-40, 40}}
local HOT, MID, DEEP = Color3.fromHex("fff0a0"), Color3.fromHex("ff7a1e"), Color3.fromHex("c8200a")

-- closed ring of 4 curved beams around a holder's Y axis (3D look)
local function ring(K, holder, tex, color)
 local atts, beams = {}, {}
 for i = 1, 4 do local a = Instance.new("Attachment"); a.Parent = holder; atts[i] = a end
 for i = 1, 4 do
  local b = Instance.new("Beam")
  b.Attachment0, b.Attachment1 = atts[i], atts[i % 4 + 1]
  b.Texture = "rbxassetid://"..tex; b.TextureMode = Enum.TextureMode.Stretch; b.TextureSpeed = 1.6
  b.Color = ColorSequence.new({ColorSequenceKeypoint.new(0, HOT), ColorSequenceKeypoint.new(.5, color), ColorSequenceKeypoint.new(1, HOT)})
  b.LightEmission = .6; b.Brightness = 2.2; b.LightInfluence = 0; b.FaceCamera = false; b.Segments = 16
  b.Transparency = NumberSequence.new(1); b.Parent = holder; beams[i] = b
 end
 local R = {beams = beams}
 function R.set(r, w, alpha, spin, prof)
  local c = 4 / 3 * math.tan(math.pi / 8) * r
  for i = 1, 4 do
   local ang = (i - 1) * math.pi / 2 + spin
   local a = atts[i]
   a.CFrame = CFrame.Angles(0, -ang, 0) * CFrame.new(r, 0, 0) * CFrame.Angles(0, math.pi / 2, 0)
   local b = beams[i]
   b.CurveSize0 = -c; b.CurveSize1 = c
   b.Width0 = w; b.Width1 = w
   if prof then
    local o = 1 - math.clamp(alpha, 0, 1)
    b.Transparency = NumberSequence.new(1 - o * prof[i], 1 - o * prof[i % 4 + 1])
   else
    b.Transparency = NumberSequence.new(math.clamp(alpha, 0, 1))
   end
  end
 end
 R.set(.1, .1, 1, 0)
 return R
end

function M.play(parent, ctx)
 local K, keep = Kit.new(parent, ctx, {name = "Ember", life = T.life})
 if not K then return keep end
 task.defer(M.preload)
 local f = K.f
 local s = f.s
 local up = Kit.up
 local ts = math.max(f.th / 4, s, .9)
 local from, to = f.mouth + f.dir * .4 * s, ctx.target or (f.chest - f.dir * f.th * .45)

 -- holders for ground layers (down = flat card holder, down2 = sideways ring holder)
 local function groundSet(pos, sc, t, skip)
  local base = CFrame.new(pos + up * .15)
  local h1 = K:holder("Ground", base)
  local h2 = K:holder("Ground2", base * CFrame.new(0, .224 * sc, 0) * CFrame.Angles(0, 0, math.rad(90)))
  for _, r in L.ground do
   if not (skip and skip[r.n]) then
    local e = K:emitter(r, r.at == "down2" and h2 or h1, sc)
    K:burst(e, r.a.EmitCount or 1, t + (r.a.EmitDelay or 0))
   end
  end
 end

 -- follow the caster's head (or hand) so the ball sits at the mouth through the rear-up and the snap
 local model = ctx.sourceModel
 local anchor = model and (model:FindFirstChild(ctx.anchorName or "Head") or model:FindFirstChild("Jaw"))
 local anchorOff = anchor and anchor.CFrame:PointToObjectSpace(from)
 local function mouthNow(g)
  if anchor and anchor.Parent then
   return anchor.CFrame:PointToWorldSpace(anchorOff) + anchor.CFrame.LookVector * (.25 + .45 * g) * s
  end
  return from + f.dir * (.45 * g) * s
 end
 local ARC = {1, .55, .15, 0}
 local orbitDefs = {
  {tilt = CFrame.Angles(math.rad(70), 0, 0), col = Color3.fromHex("ffd23c"), sp = 7, tex = FLAME},
  {tilt = CFrame.Angles(math.rad(-35), 0, math.rad(60)), col = Color3.fromHex("ff6a1a"), sp = -9, tex = FLAME},
  {tilt = CFrame.Angles(math.rad(20), 0, math.rad(-65)), col = Color3.fromHex("ff2f6a"), sp = 11, tex = STRIP},
 }
 local orbits = {}
 for i, d in orbitDefs do
  local h = K:holder("Orbit"..i, CFrame.new(from))
  orbits[i] = {h = h, r = ring(K, h, d.tex, d.col), d = d}
 end
 local flareR = Kit.find(L.burst, "Flare")
 ---------------- 1. CHARGE (0 -> 1.0): ball swells and glows, sparks sucked in, rings spin up
 local ball = K:holder("Ball", CFrame.new(from) * f.axis, Vector3.one * .1)
 local coreR, core2R, swirlR = Kit.find(L.ball, "circle"), Kit.find(L.ball, "circle#4"), Kit.find(L.ball, "swirls")
 local core = K:emitter(coreR, ball, .05 * s)
 local core2 = K:emitter(core2R, ball, .04 * s)
 local hotcore = K:emitter(core2R, ball, .03 * s, {Color = "fff0a0", LightEmission = 1, ZOffset = 1})
 local swirl = K:emitter(swirlR, ball, .03 * s)
 local glowR = Kit.find(L.ball, "circle#3")
 local glow = K:emitter(glowR, ball, .1 * s)
 -- inward sparks from a sphere around the ball
 local suck = K:holder("Suck", CFrame.new(from), Vector3.one * 3.2 * s)
 local inward = K:emitter(Kit.find(L.ball, "ParticleEmitter#3"), suck, .5 * s,
  {Shape = "Sphere", ShapeInOut = "Inward", ShapeStyle = "Surface", Speed = {4, 7}, Lifetime = {.35, .5}, LockedToPart = false, Color = "ffb040"})
 local inward2 = K:emitter(Kit.find(L.ball, "new"), suck, .3 * s,
  {Shape = "Sphere", ShapeInOut = "Inward", ShapeStyle = "Surface", Speed = {6, 9}, Lifetime = {.3, .4}, LockedToPart = false})
 K:window(core, .05, T.launch, 18); K:window(core2, .05, T.launch, 14); K:window(hotcore, .3, T.launch, 14)
 K:window(swirl, .1, T.launch, 30)
 K:window(inward, .05, T.launch - .05, 55); K:window(inward2, .2, T.launch - .05, 35)
 K:burst(glow, 1, .05); K:burst(glow, 1, .45); K:burst(glow, 2, .8)
 -- small scorch at the caster's feet
 groundSet(f.src, .3 * s, .15, {rocs = true, flare = true, ash = true, [".3"] = true, [".5"] = true})

 local chargeRingH = K:holder("ChargeRing", CFrame.new(from) * f.axis)
 local cr1, cr2 = ring(K, chargeRingH, STRIP, MID), ring(K, chargeRingH, STRIP2, DEEP)

 local light = K:light("ff7a2e", 6 * s, ball)

 ---------------- 2. LAUNCH (1.0): muzzle flash + shock ring at the mouth
 local mouthAtt = K:holder("Muzzle", CFrame.new(from) * f.axis)
 local flash = K:emitter(Kit.find(L.ball, "circle#4"), mouthAtt, .2 * s, {Lifetime = .25})
 local spit = K:emitter(Kit.find(L.ball, "ParticleEmitter#2"), mouthAtt, .4 * s, {LockedToPart = false})
 K:burst(flash, 2, T.launch); K:burst(spit, 10, T.launch)
 local burstR = Kit.find(L.burst, "Shockwave1")
 local muzzleWave = K:emitter(burstR, mouthAtt, .04 * s)
 K:burst(muzzleWave, 1, T.launch)

 ---------------- 3. TRAVEL: trail, sparks, streaks, smoke
 local tA0, tA1 = Instance.new("Attachment"), Instance.new("Attachment")
 tA0.Position = Vector3.new(0, .45 * s, 0); tA1.Position = Vector3.new(0, -.45 * s, 0)
 tA0.Parent = ball; tA1.Parent = ball
 local trail = Instance.new("Trail")
 trail.Attachment0, trail.Attachment1 = tA0, tA1
 trail.Texture = "rbxassetid://"..STRIP; trail.TextureMode = Enum.TextureMode.Stretch
 trail.Color = ColorSequence.new({ColorSequenceKeypoint.new(0, HOT), ColorSequenceKeypoint.new(.35, MID), ColorSequenceKeypoint.new(1, DEEP)})
 trail.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, .1), NumberSequenceKeypoint.new(1, 1)})
 trail.WidthScale = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, .2)})
 trail.Lifetime = .35; trail.LightEmission = .7; trail.Brightness = 2.5; trail.FaceCamera = true; trail.Enabled = false
 trail.Parent = ball
 local sparks = K:emitter(Kit.find(L.ball, "ParticleEmitter#3"), ball, .4 * s, {LockedToPart = false})
 local streak = K:emitter(Kit.find(L.ball, "new"), ball, .45 * s, {LockedToPart = false})
 local smokeT = K:emitter(Kit.find(L.burst, "Smoke2"), ball, .035 * s, PUFF)
 K:window(core, T.launch, T.contact, 30); K:window(core2, T.launch, T.contact, 24); K:window(hotcore, T.launch, T.contact, 24)
 K:window(swirl, T.launch, T.contact, 50)
 K:window(sparks, T.launch, T.contact, 90); K:window(streak, T.launch, T.contact, 70); K:window(smokeT, T.launch, T.contact, 70)
 K:at(T.launch, function() trail.Enabled = true end)
 K:at(T.contact, function() trail.Enabled = false end)

 ---------------- 4. IMPACT (1.38): full explosion + ground blaze + expanding 3D fire rings
 local hitAtt = K:holder("Hit", CFrame.new(to) * f.axis)
 local floorAtt = K:holder("HitFloor", CFrame.new(f.dst + up * .2))
 local hs = (f.hit and .22 or .1) * ts
 for _, r in L.burst do
  if r.n == "Spec2" then continue end -- black spark copy reads as flat scratches in the sky
  local big = r.n == "Glow" or r.n == "Flare"
  local flat = r.p.Orientation == "VelocityPerpendicular"
  local e = K:emitter(r, flat and floorAtt or hitAtt, big and hs * .45 or hs, r.n == "Smoke2" and PUFF or big and {Brightness = math.min(r.p.Brightness or 1, 4)} or nil)
  local n = (r.a and r.a.EmitCount) or 1
  if r.n == "Smoke2" then n = 8 end
  if f.hit or r.n == "Shockwave1" or r.n == "Spec3" then K:burst(e, n, T.contact) end
  if f.hit and (r.n == "Spec1" or r.n == "Spec3" or r.n == "Glow") then K:burst(e, math.ceil(n * .6), T.contact + .12) end
 end
 if f.hit then
  groundSet(f.dst, .6 * ts, T.contact, {ash = true, ["-.3"] = true})
  local linger = K:emitter(Kit.find(L.burst, "Smoke2"), hitAtt, .1 * ts, PUFF)
  K:window(linger, T.contact + .2, T.contact + 1.1, 10, true)
  local embers = K:emitter(Kit.find(L.ball, "ParticleEmitter#3"), hitAtt, .6 * ts, {LockedToPart = false, Speed = {6, 16}, Acceleration = {0, 6, 0}})
  K:burst(embers, 24, T.contact); K:window(embers, T.contact, T.contact + 1.2, 18, true)
 end
 local dome = {}
 for i, lat in {0, 30, 58} do
  local h = K:holder("DomeLat"..i, CFrame.new(to))
  dome[#dome + 1] = {h = h, r = ring(K, h, STRIP, i == 1 and HOT or MID), lat = math.rad(lat), kind = "lat"}
 end
 for i, yaw in {0, 60, 120} do
  local h = K:holder("DomeMer"..i, CFrame.new(to))
  dome[#dome + 1] = {h = h, r = ring(K, h, STRIP, i == 2 and HOT or MID), yaw = math.rad(yaw), kind = "mer"}
 end
 for _, d in dome do for _, b in d.r.beams do b.LightEmission = 1; b.Brightness = 5 end end
 local domeBase = f.dst + up * .2
 local blastH = K:holder("BlastRing", CFrame.new(to))
 local br1, br2 = ring(K, blastH, STRIP, MID), ring(K, blastH, STRIP2, HOT)
 local blastH2 = K:holder("BlastRing2", CFrame.new(to) * CFrame.Angles(math.rad(70), 0, math.rad(20)))
 local br3 = ring(K, blastH2, STRIP, MID)

 -- small camera shake on hit (live only)
 local cam = not ctx.manual and not ctx.noShake and workspace.CurrentCamera
 local shakeBound = false
 local RunS = game:GetService("RunService")
 local name = "EmberShake"..game:GetService("HttpService"):GenerateGUID(false)
 local shakeT0
 K:at(T.contact, function()
  if not (cam and f.hit) then return end
  shakeT0 = os.clock(); shakeBound = true
  RunS:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 1, function()
   local u = os.clock() - shakeT0
   if u > .35 or not K.folder.Parent then RunS:UnbindFromRenderStep(name); shakeBound = false; return end
   local a = (1 - u / .35) ^ 2 * .6
   cam.CFrame = cam.CFrame * CFrame.Angles(math.rad(math.noise(u * 25, 1) * a), math.rad(math.noise(u * 25, 2) * a), 0)
  end)
 end)
 K.folder.Destroying:Connect(function() if shakeBound then RunS:UnbindFromRenderStep(name) end end)

 for _, tt in {.35, .62, .82, .95} do
  K:at(tt, function() K:emitter(flareR, ball, (.03 + .05 * tt) * s):Emit(1) end)
 end
 K:every(function(t)
  do -- orbiting flame streams: gather in the charge, ride the ball, fling outward on impact
   local g = math.clamp(t / T.launch, 0, 1)
   local fly = t >= T.launch and t < T.contact
   local gone = t >= T.contact
   local u = gone and math.clamp((t - T.contact) / .3, 0, 1) or 0
   for i, o in orbits do
    local d = o.d
    local r = gone and (.9 + 4 * u) * ts or (fly and .75 * s or (1.4 - .55 * Kit.ease(g)) * s)
    local w = gone and (.6 - .5 * u) * ts or (.18 + .32 * Kit.ease(g)) * s
    local a = gone and (.2 + .8 * u) or (1 - .9 * math.clamp((t - .15) / .4, 0, 1))
    local c = gone and to or ball.Position
    o.h.CFrame = CFrame.new(c) * f.axis * d.tilt * CFrame.Angles(0, t * .7 * i, 0)
    o.r.set(r, w, a, t * d.sp * (1 + g), ARC)
   end
  end
  -- charge growth
  if t < T.launch then
   local g = Kit.ease(t / T.launch)
   local pulse = 1 + .12 * math.sin(t * 30) * g
   core.Size = Kit.nseq(coreR.p.Size, (.05 + .17 * g) * s * pulse)
   core2.Size = Kit.nseq(core2R.p.Size, (.04 + .13 * g) * s * pulse)
   hotcore.Size = Kit.nseq(core2R.p.Size, (.02 + .08 * g) * s)
   swirl.Size = Kit.nseq(swirlR.p.Size, (.03 + .1 * g) * s)
   light.Brightness = .5 + 2 * g * (1 + .5 * math.max(0, math.sin(t * (8 + 22 * g)))); light.Range = (4 + 6 * g) * s
   local r = (2.2 - 1.1 * g) * s
   cr1.set(r, (.25 + .3 * g) * s, 1 - .75 * g, t * 9, ARC)
   cr2.set(r * .8, (.2 + .25 * g) * s, 1 - .65 * g, -t * 12, ARC)
   local mp = mouthNow(g)
   ball.CFrame = CFrame.new(mp) * f.axis
   suck.CFrame = CFrame.new(mp)
   mouthAtt.CFrame = CFrame.new(mp) * f.axis
   from = mp
   chargeRingH.CFrame = CFrame.new(mp) * f.axis * CFrame.Angles(math.rad(90), 0, 0) * CFrame.Angles(0, 0, math.sin(t * 3) * .3)
  elseif t < T.launch + .12 then
   cr1.set(1, .1, 1, 0); cr2.set(1, .1, 1, 0)
  end
  -- flight
  if t >= T.launch and t <= T.contact + .05 then
   local u = Kit.ease((t - T.launch) / (T.contact - T.launch))
   local p = from:Lerp(to, u) + up * math.sin(u * math.pi) * .4 * s
   ball.CFrame = CFrame.lookAt(p, to) * CFrame.Angles(0, math.rad(90), 0)
   light.Brightness = 2
  end
  -- impact rings expand and fade
  if t >= T.contact then
   local u = math.clamp((t - T.contact) / .55, 0, 1)
   local e = 1 - (1 - u) ^ 3
   br1.set((.5 + 5 * e) * ts, (1.6 - 1 * u) * ts, u, t * 4)
   br2.set((.4 + 3.6 * e) * ts, (1.2 - .8 * u) * ts, .1 + .9 * u, -t * 6)
   br3.set((.4 + 4.2 * e) * ts, (1 - .6 * u) * ts, .15 + .85 * u, t * 5)
   do -- dome grows from the ground, rises a little, then thins and fades
    local du = math.clamp((t - T.contact) / .45, 0, 1)
    local R = (.6 + 3.4 * (1 - (1 - du) ^ 3)) * ts
    local alpha = f.hit and (du < .25 and .05 or .05 + .95 * (du - .25) / .75) or 1
    local w = (1.1 - .9 * du) * ts
    local c = domeBase + up * (.3 + .6 * du) * ts
    for _, d in dome do
     if d.kind == "lat" then
      d.h.CFrame = CFrame.new(c + up * R * math.sin(d.lat))
      d.r.set(R * math.cos(d.lat), w, alpha, t * 3 + d.lat)
     else
      d.h.CFrame = CFrame.new(c) * CFrame.Angles(0, d.yaw + t * .8, 0) * CFrame.Angles(0, 0, math.rad(90))
      d.r.set(R, w * .8, math.min(1, alpha + .1), -t * 4, {1, .7, .7, 1})
     end
    end
   end
   if light.Parent ~= hitAtt then light.Parent = hitAtt end
   light.Range = 14 * ts
   light.Brightness = Kit.after(t, T.contact, f.hit and 3.5 or 1.5, .2)
  end
 end)
 -- sounds: LihFolkSFX defs in Presentation.SFX.VoxelMoveSFX (licensed takes, layered, pooled, full natural length),
 -- timed on this renderer's own clock; skipped in manual freeze mode
 local okS, V = pcall(function() return not ctx.manual and not ctx.mute and require(game:GetService("ReplicatedStorage"):WaitForChild("Presentation"):WaitForChild("SFX"):WaitForChild("VoxelMoveSFX", 2)) or nil end)
 V = okS and V or nil
 -- each sound is started `lead` seconds early so its measured peak lands exactly on the visual moment `t`
 local AUDIO_LATENCY = .07 -- start a hair early: sound reaches the speakers ~50 ms after Play()
 local function sfx(t, name, pos) K:at(math.max(0, t - AUDIO_LATENCY - (V and V.lead(name) or 0)), function() if V then V.play(name, pos) end end) end
 -- ignite + crackle bed while the ball grows -> airy hiss on the wiggle -> the suck-in swell peaks just before the spit
 -- -> torch burst on the head snap + fire whoosh through the flight -> flame burst + low tail + pebbles on the foe
 -- -> the scorch sizzles and dies away
 sfx(.06, "EmberIgnite", f.mouth); sfx(.5, "EmberCrackle", f.mouth); sfx(.55, "EmberHiss", f.mouth)
 sfx(.95, "EmberCharge", f.mouth); sfx(.99, "EmberSpit", f.mouth)
 if f.hit then sfx(T.contact, "EmberImpact", to); sfx(T.contact + .07, "EmberBurn", f.dst) end
 return K:run()
end

return M
