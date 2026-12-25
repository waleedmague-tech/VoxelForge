--!nonstrict
-- RushPlain (2026-12-01): the SHARED plain Rush every Voxelmon learns at level 1 (move plan doc: shared tier-1 plain move).
-- Same approved choreography as Fox's RushBonk, but element-neutral: cream / white / soft gold, no fire, works on any body
-- (charge gathers on Tail2/Tail1 if the species has a tail, else on the back of its Body). Fox and Sunflare keep RushBonk (fire variant).
-- Rush (Fox, cute, 2026-12-01): butt wiggle with dust kicks -> crouch -> ZOOM leaving an orange star + dust trail -> BONK on the
-- foe (vault Burst star flash + 4x4CartoonShockwave + pixel-star pop + tiny shake) -> dizzy pixel stars circle the foe ->
-- Fox hops home with a BACKFLIP (sparkle ring) -> lands in a dust puff. No text in the world.
-- Beats (speciesBeats Fox.Rush = {.78,.28,1.12}): crouch .74, dash .78, contact 1.06, flip 1.12-1.6, land 1.6, life 2.4.
local Kit = require(script.Parent:WaitForChild("MoveKit"))
local LY = require(script:WaitForChild("Layers"))
local GL = require(script.Parent:WaitForChild("BraceShield"):WaitForChild("BuffGlint")); Kit.expand(GL)
local LIST = {LY.shock, LY.burst, LY.puff, LY.puffRing, LY.puff2}; Kit.expand(LIST)
local M = {}
M.T = {wiggle = .1, crouch = .74, dash = .78, contact = 1.06, flip = 1.12, land = 1.6, life = 2.4}
local T = M.T
local PRO_ALL = require(script:WaitForChild("Pro")); Kit.expand(PRO_ALL)
local TAIL = require(script:WaitForChild("TailV4")); Kit.expand(TAIL)
M.preload = Kit.preloader({LIST, GL, PRO_ALL, TAIL}, {})
do
 local base = M.preload
 local primed = false
 M.preload = function()
  if not primed then
   primed = true
   pcall(function() local V = require(game:GetService("ReplicatedStorage"):WaitForChild("Presentation"):WaitForChild("SFX"):WaitForChild("VoxelMoveSFX", 2)); V.preload(V.Rush or {}) end)
  end
  return base()
 end
end
local ORANGE, GOLD, CREAM, DUST = Color3.fromHex("ffe7a6"), Color3.fromHex("ffd24a"), Color3.fromHex("fff3d6"), Color3.fromHex("e8d2b0")
local function backOut(u) u = math.clamp(u, 0, 1); local c1 = 2.2; return 1 + (c1 + 1) * (u - 1) ^ 3 + c1 * (u - 1) ^ 2 end
local STAR_ROWS = {"..X..", ".XXX.", "XXXXX", ".XXX.", ".X.X."} -- 5x5 pixel star

function M.play(parent, ctx)
 local K, keep = Kit.new(parent, ctx, {name = "Rush", life = T.life})
 if not K then return keep end
 task.defer(M.preload)
 local f = K.f
 local up = Kit.up
 local h, s = f.h, f.s
 local home = f.src
 local hit = ctx.hit ~= false and not ctx.missed
 -- ELEMENT (2026-12-01, user: "every element should have its own color + its own finisher"): the attacker's element
 -- tints the whole move and picks the finisher on the foe. Plain stays neutral. ctx.element overrides (Move Lab / tests).
 local ELEMENT = ctx.element
 if not ELEMENT and ctx.sourceModel then
  local ok, def = pcall(function()
   return require(game:GetService("ReplicatedStorage"):WaitForChild("VoxelAdventure"):WaitForChild("Content"):WaitForChild("Creatures"):FindFirstChild(ctx.sourceModel.Name))
  end)
  ELEMENT = ok and type(def) == "table" and (def.Element or def.element) or nil
 end
 ELEMENT = ELEMENT or "plain"
 local PAL = ({ -- hue, saturation (HSV) per element
  ember = {.065, .82}, leaf = {.32, .68}, tide = {.575, .74}, electric = {.14, .85}, stone = {.085, .55},
  ice = {.52, .42}, air = {.44, .36}, psychic = {.89, .55}, ghost = {.76, .58},
 })[ELEMENT]
 local function foxPos() local p = ctx.travelAt and ctx.travelAt(); return p or home end
 local function impact() local p = ctx.impactAt and ctx.impactAt(); return p or f.chest end
 local function part(name, col, mat)
  local p = K:holder(name, CFrame.new(home)); p.Color = col; p.Material = mat or Enum.Material.SmoothPlastic; p.Transparency = 1
  return p
 end
 -- holders
 local feet = K:holder("Feet", CFrame.new(home + up * .2), Vector3.new(h * .5, .1, h * .5))
 local trailH = K:holder("Trail", CFrame.new(home + up * h * .4), Vector3.new(h * .5, h * .4, h * .5))
 local hitH = K:holder("Hit", CFrame.new(f.chest))
 local landH = K:holder("Land", CFrame.new(home + up * .2), Vector3.new(h * .6, .1, h * .6))
 -- dust puffs (vault 4x4Smoke, tinted warm dust) for wiggle kicks, dash trail and the landing
 local function dust(holder, sc) return K:emitter(LY.puff, holder, sc, {Color = "e8d2b0", LightEmission = 0, Lifetime = .7, Speed = {1, 2}, SpreadAngle = {60, 60}}) end
 local kick = dust(feet, .22 * s)
 for _, tt in {.2, .36, .52, .66} do K:burst(kick, 1, tt) end
 local trailDust = dust(feet, .3 * s)
 K:window(trailDust, T.dash, T.contact, 26)
 local landDust = dust(landH, .35 * s); local landRing = K:emitter(LY.puffRing, landH, .35 * s, {Color = "f3e2c8", LightEmission = 0, Brightness = 1})
 K:burst(landDust, 3, T.land); K:burst(landRing, 1, T.land)
 -- orange star trail (Chromatic's Spinners star glints) streaming off Fox during the dash
 local starRec = Kit.find(GL, "Star")
 local starTrail = K:emitter(starRec, trailH, .35 * s, {Color = "fff1cf", LightEmission = .6, Lifetime = .45, LockedToPart = false, Speed = {0, .5}})
 local dots = K:emitter(Kit.find(GL, "dots"), trailH, .4 * s, {Color = "ffefc6", LockedToPart = false})
 K:window(starTrail, T.dash, T.contact + .04, 40); K:window(dots, T.dash, T.contact, 30)
 -- BONK: vault Burst (warm star flash) + CartoonShockwave, both recoloured to orange/gold
 local burst = K:emitter(LY.burst, hitH, .95 * s, {Color = "fff3d6", Brightness = 3, Lifetime = .5})
 local shock = K:emitter(LY.shock, hitH, 1.1 * s, {Color = "ffe9b0", Lifetime = .45})
 local bonkStars = K:emitter(starRec, hitH, .5 * s, {Color = "fff3cf", LightEmission = .8, Lifetime = .6, Speed = {6, 11}, SpreadAngle = {180, 180}, Drag = 4, LockedToPart = false})
 if hit then K:burst(burst, 1, T.contact); K:burst(shock, 1, T.contact); K:burst(bonkStars, 10, T.contact)
 else K:burst(shock, 1, T.contact) end
 -- pixel stars: 4 cube stars pop out of the bonk, then 3 of them circle the foe's head (dizzy)
 local function pixelStar(col)
  local cubes = {}
  for r, row in STAR_ROWS do for c = 1, #row do if row:sub(c, c) == "X" then
   table.insert(cubes, {p = part("StarPix", (r == 2 and c == 3) and CREAM or col), x = c - 3, y = 3 - r})
  end end end
  return cubes
 end
 local stars = {}
 for k = 1, 4 do stars[k] = {cubes = pixelStar(k % 2 == 0 and GOLD or ORANGE), a = k / 4 * math.pi * 2, k = k} end
 -- backflip sparkle ring around Fox (cube sparkles orbit while he flips)
 local flipSpark = K:emitter(starRec, trailH, .3 * s, {Color = "fff0b8", LightEmission = .7, Lifetime = .35, LockedToPart = false, Speed = {0, .3}})
 K:window(flipSpark, T.flip + .05, T.land - .04, 35)
 -- tiny camera bonk shake (live only)
 local cam = not ctx.manual and not ctx.noShake and workspace.CurrentCamera
 local RunS = game:GetService("RunService")
 local shakeName = "RushBonkShake" .. game:GetService("HttpService"):GenerateGUID(false)
 local bound = false
 K:at(T.contact, function()
  if not (cam and hit) then return end
  local t0 = os.clock(); bound = true
  RunS:BindToRenderStep(shakeName, Enum.RenderPriority.Camera.Value + 1, function()
   local u = os.clock() - t0
   if u > .25 or not K.folder.Parent then RunS:UnbindFromRenderStep(shakeName); bound = false; return end
   local a = (1 - u / .25) ^ 2 * .5
   cam.CFrame = cam.CFrame * CFrame.Angles(math.rad(math.noise(u * 30, 1) * a), math.rad(math.noise(u * 30, 2) * a), 0)
  end)
 end)
 K.folder.Destroying:Connect(function() if bound then RunS:UnbindFromRenderStep(shakeName) end end)

 ---------------- PRO LAYERS (vault Workspace/Dash complete move + ImpactFlash + VictimHit, measured; recoloured green -> Fox orange/gold)
 local PRO = require(script:WaitForChild("Pro")); Kit.expand(PRO)
 local function warm(hex)
  local c = Color3.fromHex(hex)
  local r, g, b = c.R, c.G, c.B
  if g > r * 1.12 and g > b then -- green family -> orange/gold, keep lightness
   local L = math.max(r, g, b)
   if math.min(r, g, b) > .62 then return "ffe7c2" end
   return Color3.new(L, L * .95, L * .84):ToHex()
  end
  return hex
 end
 local function recol(c)
  if type(c) == "string" then return warm(c) end
  if type(c) == "table" then local o = {}; for k, kp in c do o[k] = {kp[1], warm(kp[2])} end; return o end
 end
 local REC = {}
 for _, r in PRO do REC[r.n] = r end
 local function E(name, holder, sc, extra)
  local r = REC[name]; local o = {Color = recol(r.p.Color)}
  for k, v in extra or {} do o[k] = v end
  return K:emitter(r, holder, sc, o)
 end
 local dir = f.dir
 local function dashFrame(pos) return CFrame.fromMatrix(pos, -dir, up) end -- holder Left (-X) = dash direction, like the source rig
 local SD, SI = .16 * s, .2 * s
 -- launch (Blast Off) at Fox's start point
 local launchH = K:holder("ProLaunch", dashFrame(home + up * .3))
 local floorL = K:holder("ProLaunchFloor", CFrame.new(home + up * .15))
 K:burst(E("Ground/Dust3", launchH, SD, {Color = "f3dcb8", LightEmission = 0}), 22, T.dash)
 K:burst(E("Ground/Dust2", launchH, SD, {Color = "f3dcb8", LightEmission = 0}), 22, T.dash)
 K:burst(E("Ground/Shine", floorL, SD, {Brightness = 6}), 1, T.dash)
 K:burst(E("Impact/ToonLightning", launchH, SD * 1.2, {Brightness = 8}), 8, T.dash)
 -- moving dash rig (follows Fox): streak sets x3, wind rings x3, speed line + FWOOSH air streaks, rolling dust
 local dashH = K:holder("ProDash", dashFrame(home + up * h * .45), Vector3.new(h * .6, h * .3, h * .4))
 local main = {}
 for _, n in {"Particles/Lightning3", "Particles/Debris2", "Particles/Sticks2", "Particles/Lighting2", "Particles/Lightning"} do main[n] = E(n, dashH, SD, {LockedToPart = false}) end
 for _, tt in {T.dash + .02, T.dash + .1, T.dash + .18} do
  K:burst(main["Particles/Lightning3"], 3, tt); K:burst(main["Particles/Debris2"], 2, tt); K:burst(main["Particles/Sticks2"], 6, tt)
  K:burst(main["Particles/Lighting2"], 5, tt); K:burst(main["Particles/Lightning"], 3, tt)
 end
 local rings = {}
 for _, n in {"Wind/Circle1", "Wind/Circle1(nodrag)", "Wind/Wind1", "Wind2/Circle1", "Wind2/Wind1", "Wind3/Circle1", "Wind3/Wind1"} do rings[n] = E(n, dashH, SD * .8, {LockedToPart = false, Brightness = (REC[n].p.Brightness or 1) > 20 and 8 or nil}) end
 K:burst(rings["Wind/Circle1"], 1, T.dash + .04); K:burst(rings["Wind/Circle1(nodrag)"], 1, T.dash + .04); K:burst(rings["Wind/Wind1"], 1, T.dash + .04)
 K:burst(rings["Wind3/Circle1"], 2, T.dash + .13); K:burst(rings["Wind3/Wind1"], 1, T.dash + .13)
 K:burst(rings["Wind2/Circle1"], 1, T.dash + .22); K:burst(rings["Wind2/Wind1"], 1, T.dash + .22)
 K:burst(E("Line/Line", dashH, SD, {Brightness = 10}), 1, T.dash + .02)
 K:burst(E("Line/Sticks", dashH, SD, {Brightness = 4}), 30, T.dash + .05)
 for _, n in {"Attachment/FWOOSH", "Attachment/FWOOSH2", "Attachment/FWOOSH3"} do K:burst(E(n, dashH, SD, {Brightness = 6}), 3, T.dash + .03) end
 local smoke1, smoke2 = E("Dust/Smoke1", feet, SD * .5, {Color = "efd8b4", LockedToPart = false}), E("Dust/Smoke2", feet, SD * .5, {Color = "efd8b4", LockedToPart = false})
 K:window(smoke1, T.dash, T.contact, 45); K:window(smoke2, T.dash, T.contact, 35)
 -- impact: front blast (Effects), ImpactFlash, VictimHit ground rings at the foe's feet
 local effH = K:holder("ProFront", dashFrame(f.chest) * CFrame.Angles(0, 0, math.rad(85)))
 local flashH = K:holder("ProFlash", CFrame.new(f.chest))
 local centerH = K:holder("ProCenter", CFrame.new((ctx.targetGround or f.dst) + up * .15))
 if hit then
  local fx = {Shockwave2 = 3, Gust1 = 2, Air = 4, Gust2 = 3, Sticks = 40, Spots = 25, Debris1 = 12, Debris2 = 12}
  for n, c in fx do K:burst(E("Effect/" .. n, effH, SI, (n == "Gust1" or n == "Gust2") and {Brightness = .8, Color = "ffdca8"} or (n == "Air") and {Color = "fff0d6"} or nil), c, T.contact) end
  K:burst(E("Flash/1", flashH, SI * .55, {Color = "fff3dc"}), 2, T.contact)
  K:burst(E("Flash/2", flashH, SI, {Color = "fff0cc"}), 20, T.contact)
  local vc = {SlowRings = 4, SlowRings2 = 8, Shock2 = 6, Stripes = 10, Shockwave = 4, SideOrbs = 14, Orbs = 10, Dust = 30}
  for n, c in vc do
   local col = (n == "Dust") and "f3dcb8" or (n == "SideOrbs" or n == "Orbs") and "ffd27a" or "fff0d8"
   K:burst(E("Center/" .. n, centerH, SI, {Color = col}), c, T.contact)
  end
  K:burst(E("Ground/WaveUp", centerH, SI, {Color = "ffe2a8"}), 16, T.contact)
 end
 K:every(function(t)
  local fp = foxPos()
  dashH.CFrame = dashFrame(fp + up * h * .45)
  local ip = impact()
  effH.CFrame = dashFrame(ip) * CFrame.Angles(0, 0, math.rad(85)); flashH.CFrame = CFrame.new(ip)
 end)

 K:every(function(t)
  local fp = foxPos()
  feet.CFrame = CFrame.new(fp + up * .2)
  trailH.CFrame = CFrame.new(fp + up * h * .45)
  local ip = impact()
  hitH.CFrame = CFrame.new(ip)
  local camera = workspace.CurrentCamera
  -- pixel stars
  local px = .15 * s * 2
  local headTop = (ctx.targetGround or f.dst) + up * (f.th * 1.05)
  for _, st in stars do
   local vis, pos, k = false, nil, 0
   if hit and t >= T.contact then
    local u = t - T.contact
    if u < .25 then -- pop out from the bonk
     k = backOut(u / .2)
     pos = ip + Vector3.new(math.cos(st.a), .6 + math.sin(st.a) * .5, math.sin(st.a)) * h * .5 * math.min(1, u / .2)
     vis = true
    elseif st.k <= 3 and t < T.life - .15 then -- dizzy orbit over the foe's head
     local v = (t - T.contact - .25) / (T.life - .15 - T.contact - .25)
     local ang = st.a + (t - T.contact) * 5
     pos = headTop + Vector3.new(math.cos(ang) * f.th * .38, math.sin(ang * 2) * .08 * h, math.sin(ang) * f.th * .38)
     k = .8 * (1 - math.clamp((v - .7) / .3, 0, 1))
     vis = k > .02
    end
   end
   local face = (vis and camera) and CFrame.lookAt(pos, camera.CFrame.Position) * CFrame.Angles(0, 0, t * 3 + st.a) or nil
   for _, c in st.cubes do
    if vis then
     c.p.Size = Vector3.one * px * k * .95
     c.p.CFrame = face * CFrame.new(c.x * px * k, c.y * px * k, 0)
     c.p.Transparency = 0
    else c.p.Transparency = 1 end
   end
  end
 end)

 ---------------- TAIL POWER v4 (2026-12-01): vault FullMoveAssets/LightningBlast (IntCharge streaks, Ki Ball lightning + glow, Projectile orb, Blast rings,
 -- Shockwave1, CircularTrail + projectile Trails) + 1:WORKSHOP/FlameSword#2 fire, all gold/orange. Charge gathers on the tail -> tail burns through the dash ->
 -- on the bonk the charge leaves the tail as ONE orb on a smooth Bezier with ribbon trails (the tail rings collapse into it) -> foe burst -> foe engulfed -> release pop.
 local TV = require(script:WaitForChild("TailV4")); Kit.expand(TV)
 local TR = {}
 for _, r in TV do TR[r.n] = r end
 local GOLDMAP = { ffa245 = "ffe6ad", fff697 = "ffd54a", fffaaf = "ffe07a", fdffa2 = "ffd860", fff3b7 = "ffd98a", ffe1b2 = "ffc98a", ffdf95 = "ffc65a", ffffff = "fff0c8",
  fff6b3 = "ffdc80", faff99 = "ffd65a", fffca7 = "ffd870", fff49d = "ffcf5a", ffe492 = "ffc44a", f75737 = "ff7a2a"}
 local function gcol(c)
  if type(c) == "string" then return GOLDMAP[c] or c end
  if type(c) == "table" then
   local o = {}
   for k, kp in c do o[k] = {kp[1], kp[2] == "f7552d" and "ffe9bd" or "fff3dc"} end
   return o
  end
 end
 local function V(name, holder, sc, extra)
  local r = TR[name]; local o = {Color = gcol(r.p.Color)}
  for k, v in extra or {} do o[k] = v end
  local e = K:emitter(r, holder, sc * s, o)
  return e
 end
 local function smooth(u) u = math.clamp(u, 0, 1); return u * u * (3 - 2 * u) end
 local model, tModel = ctx.sourceModel, ctx.targetModel
 local tail2 = model and model:FindFirstChild("Tail2", true)
 local tail1 = model and model:FindFirstChild("Tail1", true)
 tail2 = (tail2 and tail2:IsA("BasePart")) and tail2 or nil
 tail1 = (tail1 and tail1:IsA("BasePart")) and tail1 or nil
 local tailRef = tail2 or tail1
 -- CHARGE SPOT (2026-12-01, user: "every voxelmon should have its own charge, like the stag's antlers"):
 -- the charge gathers on each species' signature part (tail stays the default for tailed species without one).
 local CHARGE = {
  Stag = {"Antlers", "Canopy tine"}, Groveheart = {"Antlers", "Canopy tine"},
  Cairnback = {"Crown crystal"}, Craglord = {"Crown crystal"},
  Brookfin = {"Gills", "Gill tip"}, Rivercrest = {"River crown", "Crown tine"},
  Kitelet = {"Swept crest", "Crown"},
 }
 local spotParts = {}
 local names = model and CHARGE[model.Name]
 if names then
  for _, d in model:GetDescendants() do
   if d:IsA("BasePart") and table.find(names, d.Name) then table.insert(spotParts, d) end
  end
 end
 local spotSize
 if #spotParts > 0 then
  local lo, hi = Vector3.one * 1e9, -Vector3.one * 1e9
  for _, p in spotParts do lo = lo:Min(p.Position - p.Size / 2); hi = hi:Max(p.Position + p.Size / 2) end
  spotSize = (hi - lo) * 1.05
 end
 local function tailCF()
  if #spotParts > 0 and spotParts[1].Parent then
   local c = Vector3.zero
   for _, p in spotParts do c += p.Position end
   return CFrame.new(c / #spotParts) * spotParts[1].CFrame.Rotation
  end
  if tailRef and tailRef.Parent then
   if tail1 and tail2 then return CFrame.new(tail2.Position:Lerp(tail1.Position, .3)) * tail2.CFrame.Rotation end
   return tailRef.CFrame
  end
  local body = model and (model:FindFirstChild("Body", true) or model:FindFirstChild("Torso", true))
  if body and body:IsA("BasePart") then return CFrame.new(body.Position - dir * body.Size.Z * .45 + up * body.Size.Y * .55) end
  return CFrame.new(foxPos() - dir * h * .45 + up * h * .5)
 end
 local function tailPos() return tailCF().Position end
 local tailSize = spotSize or (tailRef and tailRef.Size * 1.05) or Vector3.one * h * .3
 local foeSize = (tModel and tModel:IsA("Model")) and tModel:GetExtentsSize() or Vector3.one * f.th
 -- trails (vault LightningBlast trail settings: WidthScale 0 -> 1 @.1 -> .73 @.56 -> 0, LightEmission 1, FaceCamera)
 local WS = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(.0994, 1), NumberSequenceKeypoint.new(.5587, .7312), NumberSequenceKeypoint.new(1, 0)})
 local function mkTrail(holder, tex, w, life, col, bright)
  local a0 = Instance.new("Attachment"); a0.Position = Vector3.new(0, w / 2, 0); a0.Parent = holder
  local a1 = Instance.new("Attachment"); a1.Position = Vector3.new(0, -w / 2, 0); a1.Parent = holder
  local tr = Instance.new("Trail"); tr.Attachment0 = a0; tr.Attachment1 = a1; tr.Texture = "rbxassetid://" .. tex
  tr.Lifetime = life; tr.FaceCamera = true; tr.LightEmission = 1; tr.LightInfluence = 0; tr.Brightness = bright or 2
  tr.Color = ColorSequence.new(Color3.fromHex(col)); tr.WidthScale = WS; tr.MinLength = .02; tr.Enabled = false; tr.Parent = holder
  return tr
 end
 local function trailWindow(tr, t0, t1) K:at(t0, function() tr:Clear(); tr.Enabled = true end); K:at(t1, function() tr.Enabled = false end) end
 local function light(holder, col, range)
  local l = Instance.new("PointLight"); l.Color = Color3.fromHex(col); l.Range = range; l.Brightness = 0; l.Shadows = false; l.Parent = holder
  return l
 end
 -- orbiting ring systems (vault CircularTrailYellow: 2 opposite points on a spinning frame, Lifetime .35)
 local rings2 = {}
 local function ringSystem(centerFn, radiusFn, tilt, spin, t0, t1, w)
  local sys = {c = centerFn, r = radiusFn, tilt = tilt, spin = spin, t0 = t0, pts = {}}
  for k = 1, 2 do
   local ph = K:holder("TailRing", CFrame.new(centerFn()), Vector3.new(.1, .1, .1))
   local tr = mkTrail(ph, 0, w, .35, k == 1 and "ffe6a6" or "fff6e6", 1.6)
   local tr2 = mkTrail(ph, 0, w * .55, .3, "fff3cf", 1)
   trailWindow(tr, t0, t1); trailWindow(tr2, t0, t1)
   sys.pts[k] = {h = ph, off = (k - 1) * math.pi}
  end
  table.insert(rings2, sys)
 end
 -- holders
 local tailH = K:holder("TailCore", tailCF(), Vector3.new(h * .3, h * .3, h * .3))
 local fireH = K:holder("TailFire", tailCF(), tailSize)
 local tailLight = light(tailH, "fff0d0", h * 3)
 -- CHARGE (.12-.74): IntCharge streaks rush inward, Ki Ball lightning pulses grow, a glow core swells, two tilted gold rings spin up around the tail
 K:window(V("ic/Charge#2", tailH, .55), .12, T.crouch, 70)
 local kL = {V("kb/ToonLightning", tailH, .4), V("kb/movinglightning", tailH, .4), V("kb/lightning", tailH, .45), V("kb/lightning#4", tailH, .45), V("kb/ToonLightning#4", tailH, .4)}
 local spk = V("ic/Sparkflipx2#2", tailH, .6)
 for i, tt in {.2, .34, .47, .58, .67} do
  for j, e in kL do K:burst(e, j == 5 and 1 + math.floor(i / 2) or 1 + i, tt) end
  K:burst(spk, 4 + i * 2, tt)
 end
 K:window(V("kb/Smoke1#2", tailH, .045), .15, .45, 18)
 K:window(V("kb/Smoke1#2", tailH, .085), .45, T.contact, 24)
 local tailR = function(t)
  if t < T.crouch then return h * (.75 - .3 * smooth((t - .15) / .59)) end
  if t < T.contact then return h * .45 end
  return h * .45 * (1 - smooth((t - T.contact) / .1))
 end
 ringSystem(tailPos, tailR, CFrame.Angles(math.rad(68), 0, math.rad(15)), 1, .15, T.contact + .1, h * .14)
 ringSystem(tailPos, function(t) return tailR(t) * .85 end, CFrame.Angles(math.rad(-25), 0, math.rad(72)), -1, .22, T.contact + .1, h * .11)
 -- lock-in at the crouch: shockwave + flare + a final crackle
 K:burst(V("sh/1#2", tailH, .14), 2, T.crouch); K:burst(V("sh/5#2", tailH, .12), 3, T.crouch)
 K:burst(V("pj/Flare1#2", tailH, .07), 2, T.crouch); K:burst(kL[5], 3, T.crouch)
 -- CARRY: FlameSword fire wraps the tail (soft start in the charge, full through the dash), crackles keep popping, then the fire leaves with the orb
  -- PLAIN: no fire. The tail/back glows with soft energy: glow core + sparkle specs + gentle crackle.
 local fArt, fGaga, fSmoke = V("kb/Smoke1#2", fireH, .07, {Color = "fff3d8", Lifetime = {.2, .3}}), V("pj/Specs#2", fireH, .045, {Color = "fff6e0"}), V("ic/Sparkflipx2#2", fireH, .55, {Color = "fff1cf"})
 K:window(fArt, .4, T.crouch, 14); K:window(fGaga, .4, T.crouch, 14); K:window(fSmoke, .45, T.crouch, 10)
 K:window(fArt, T.crouch, T.contact + .04, 30); K:window(fGaga, T.crouch, T.contact + .04, 30); K:window(fSmoke, T.crouch, T.contact + .04, 22)
 K:window(V("ic/lightning#2", tailH, .5), T.crouch, T.contact, 14)
 -- TRANSFER (hit): one orb leaves the tail and follows a smooth cubic Bezier over Fox into the foe, ribbon trails + 2 helix trails, rings shed behind it
 local TT = .3
 local L0, L1 = T.contact, T.contact + TT
 local orb = K:holder("TailOrb", tailCF(), Vector3.new(.2, .2, .2))
 local helix = {}
 local foeH = K:holder("FoeCore", CFrame.new(f.chest), Vector3.new(foeSize.X * .5, foeSize.Y * .5, foeSize.Z * .5))
 local foeFire = K:holder("FoeFire", CFrame.new(f.chest), foeSize * .7)
 local foeLight = light(foeH, "fff0d0", f.th * 3)
 local orbLight = light(orb, "fff3d8", h * 3)
 local P = {}
 if hit then
  local trA = mkTrail(orb, 0, h * .55, .4, "ffe6a6", 1.2)
  local trB = mkTrail(orb, 0, h * .45, .45, "fff1d2", 1.4)
  local trC = mkTrail(orb, 0, h * .2, .3, "fff3cf", 1)
  for _, tr in {trA, trB, trC} do trailWindow(tr, L0, L1 + .02) end
  K:window(V("pj/Flare1#2", orb, .06), L0, L1, 45)
  K:window(V("kb/Smoke1#2", orb, .07), L0, L1, 40)
  K:window(V("pj/HalfRing1", orb, .06), L0, L1, 30); K:window(V("pj/HalfRing1#5", orb, .05), L0, L1, 20)
  K:window(V("pj/Specs#2", orb, .05), L0, L1, 30); K:window(V("pj/Specs#3", orb, .05), L0, L1, 25)
  K:burst(V("pj/Flare1#2", tailH, .1), 3, L0) -- launch flash on the tail
  for k = 1, 2 do
   local hh = K:holder("TailHelix", tailCF(), Vector3.new(.1, .1, .1))
   local tr = mkTrail(hh, 0, h * .12, .28, k == 1 and "fff0c2" or "fff6e6", 1.6)
   trailWindow(tr, L0, L1)
   helix[k] = {h = hh, off = (k - 1) * math.pi}
  end
  -- ARRIVE (L1): Shockwave1 set + Blast swirl rings + Projectile big rings + Ki Ball lightning + flare + sparks, light flash
  local arrive = L1
  K:burst(V("sh/1#2", foeH, .26), 3, arrive); K:burst(V("sh/4#2", foeH, .3), 1, arrive); K:burst(V("sh/5#2", foeH, .24), 4, arrive)
  K:burst(V("bl/HalfRing1#3", foeH, .16), 5, arrive); K:burst(V("pj/HalfRing1#6", foeH, .12), 5, arrive)
  K:burst(V("pj/Flare1#2", foeH, .16), 3, arrive)
  local fL = {V("kb/ToonLightning", foeH, .75), V("kb/movinglightning", foeH, .75), V("kb/lightning", foeH, .8), V("kb/lightning#4", foeH, .8), V("kb/ToonLightning#4", foeH, .7)}
  for _, e in fL do K:burst(e, 4, arrive) end
  K:burst(V("ic/Sparkflipx2#2", foeH, 1.1), 18, arrive)
  -- ENGULF (arrive -> 2.1): FlameSword fire wraps the foe, Ki Ball crackles keep popping, two gold rings orbit the foe and tighten
  require(script:WaitForChild("ElementFinish")).play(ELEMENT, {K = K, V = V, E = E, TR = TR, foeH = foeH, foeFire = foeFire, foeSize = foeSize,
   impact = impact, ground = (ctx.targetGround or f.dst), arrive = arrive, stop = 2.05, s = s, h = h, th = f.th, up = up, dir = dir, Kit = Kit, mkTrail = mkTrail, trailWindow = trailWindow})
  local cr = V("ic/lightning", foeH, .9)
  for tt = arrive + .12, 1.95, .13 do K:burst(cr, 3, tt); K:burst(fL[2], 1, tt + .05) end
  local foeR = function(t) local u = (t - arrive) / (2.05 - arrive); return f.th * (.75 - .45 * smooth(u)) end
  local fc = function() return impact() end
  ringSystem(fc, foeR, CFrame.Angles(math.rad(75), 0, math.rad(-12)), 1, arrive, 2.05, h * .16)
  ringSystem(fc, function(t) return foeR(t) * .8 end, CFrame.Angles(math.rad(-18), 0, math.rad(70)), -1, arrive + .05, 2.05, h * .13)
  -- RELEASE (2.08): everything snaps inward and pops
  K:burst(V("pj/Flare1#2", foeH, .14), 2, 2.08); K:burst(fL[5], 3, 2.08); K:burst(V("sh/4#2", foeH, .22), 1, 2.08); K:burst(V("sh/1#2", foeH, .18), 2, 2.08)
  -- second, smaller camera kick on arrival (live only)
  local cam2 = not ctx.manual and not ctx.noShake and workspace.CurrentCamera
  if cam2 then
   local nm = shakeName .. "B"
   K:at(arrive, function()
    local t0 = os.clock()
    RunS:BindToRenderStep(nm, Enum.RenderPriority.Camera.Value + 1, function()
     local u = os.clock() - t0
     if u > .2 or not K.folder.Parent then RunS:UnbindFromRenderStep(nm); return end
     local a = (1 - u / .2) ^ 2 * .35
     cam2.CFrame = cam2.CFrame * CFrame.Angles(math.rad(math.noise(u * 34, 3) * a), math.rad(math.noise(u * 34, 4) * a), 0)
    end)
   end)
   K.folder.Destroying:Connect(function() pcall(function() RunS:UnbindFromRenderStep(nm) end) end)
  end
 end
 local function bez(t)
  local tp = P.tp or tailPos()
  local ip = impact()
  local p1 = tp + up * h * 1.7 - dir * h * .2
  local p2 = ip + up * h * 1.9 - dir * h * .3
  local e = math.clamp(t, 0, 1)
  e = e < .5 and 2 * e * e or 1 - (-2 * e + 2) ^ 2 / 2 -- ease in-out quad: no jerk at launch or landing
  local a = 1 - e
  return a * a * a * tp + 3 * a * a * e * p1 + 3 * a * e * e * p2 + e * e * e * ip, e
 end
 K:every(function(t)
  local tcf = tailCF()
  local tp = tcf.Position
  tailH.CFrame = CFrame.new(tp); fireH.CFrame = tcf
  local ip = impact()
  foeH.CFrame = CFrame.lookAt(ip, ip + dir); foeFire.CFrame = CFrame.new(ip)
  -- lights: charge ramps up, flashes at the lock-in, rides the orb, flares on the foe, fades
  tailLight.Brightness = (t < T.crouch and 1.4 * smooth((t - .12) / .6) or t < T.contact and 1.4 + 2 * math.max(0, 1 - (t - T.crouch) / .1) or 1.4 * (1 - smooth((t - T.contact) / .12)))
  if t < L0 then P.tp = nil end
  if hit then
   if t < L0 then
    orb.CFrame = CFrame.new(tp); orbLight.Brightness = 0
    for _, hx in helix do hx.h.CFrame = CFrame.new(tp) end
   else
    P.tp = P.tp or tp
    local u = (t - L0) / TT
    local pos, e = bez(u)
    local ahead = bez(u + .02)
    local fwd = (ahead - pos).Magnitude > 1e-3 and (ahead - pos).Unit or dir
    orb.CFrame = CFrame.lookAt(pos, pos + fwd)
    orbLight.Brightness = u <= 1 and 4 or 0
    local side = fwd:Cross(up); side = side.Magnitude > 1e-3 and side.Unit or Vector3.xAxis
    local up2 = side:Cross(fwd)
    for _, hx in helix do
     local a = hx.off + u * math.pi * 5
     local rr = h * .45 * math.sin(math.pi * math.clamp(u, 0, 1)) + h * .05
     hx.h.CFrame = CFrame.new(pos + (side * math.cos(a) + up2 * math.sin(a)) * rr)
    end
   end
   local ua = t - L1
   foeLight.Brightness = ua < 0 and 0 or ua < .12 and 7 * (1 - ua / .12) + 2 or t < 2.05 and 2 or math.max(0, 2 - (t - 2.05) * 10)
  end
  -- rings
  for _, sys in rings2 do
   local c = sys.c()
   local r = sys.r(t)
   local dt = math.max(0, t - sys.t0)
   local ang = sys.spin * (9 * dt + 7 * dt * dt)
   for _, pt in sys.pts do
    local a = ang + pt.off
    pt.h.CFrame = CFrame.new(c + sys.tilt:VectorToWorldSpace(Vector3.new(math.cos(a), 0, math.sin(a))) * math.max(r, .01))
   end
  end
 end)

 -- element landing burst under the attacker's feet as it lands from the backflip
 require(script:WaitForChild("ElementFinish")).landing(ELEMENT, {K = K, V = V, E = E, ground = home, t = T.land, s = s, h = h, up = up})

 -- sounds (VoxelMoveSFX defs, started AUDIO_LATENCY early); skipped in manual mode
 local okS, V = pcall(function() return not ctx.manual and not ctx.mute and require(game:GetService("ReplicatedStorage"):WaitForChild("Presentation"):WaitForChild("SFX"):WaitForChild("VoxelMoveSFX", 2)) or nil end)
 V = okS and V or nil
 local AUDIO_LATENCY = .07
 local function sfx(t, name, pos) K:at(math.max(0, t - AUDIO_LATENCY), function() if V then V.play(name, pos and pos() or nil) end end) end
 sfx(T.wiggle, "RushWiggle", foxPos); sfx(.2, "RushCharge", foxPos); sfx(T.dash, "RushDash", foxPos)
 if hit then
  sfx(T.contact, "RushBonk", impact); sfx(T.contact + .02, "RushOrb", impact)
  sfx(T.contact + .3, "RushBurst", impact); sfx(T.contact + .45, "RushDizzy", impact)
 end
 sfx(T.flip, "RushFlip", foxPos); sfx(T.land, "RushLand", foxPos)
 -- tint every layer to the element: keep each colour's brightness, take the element's hue (dust and smoke stay natural)
 if PAL then
  local function tint(c)
   local h0, s0, v0 = c:ToHSV()
   return Color3.fromHSV(PAL[1], math.clamp(PAL[2] * (.42 + s0 * 1.4), 0, 1), v0)
  end
  local function skip(name) return name:find("Dust") or name:find("Smoke%d") or name:lower():find("puff") or name:find("WaveUp") end
  for _, d in K.folder:GetDescendants() do
   if d:GetAttribute("ElementKeep") then continue end
   if d:IsA("ParticleEmitter") and not skip(d.Name) then
    local kp = {}
    for _, k in d.Color.Keypoints do table.insert(kp, ColorSequenceKeypoint.new(k.Time, tint(k.Value))) end
    d.Color = ColorSequence.new(kp)
   elseif d:IsA("Trail") then
    local kp = {}
    for _, k in d.Color.Keypoints do table.insert(kp, ColorSequenceKeypoint.new(k.Time, tint(k.Value))) end
    d.Color = ColorSequence.new(kp)
   elseif d:IsA("PointLight") then d.Color = tint(d.Color)
   elseif d:IsA("BasePart") and d.Name == "StarPix" then d.Color = tint(d.Color) end
  end
 end
 return K:run()
end
return M
