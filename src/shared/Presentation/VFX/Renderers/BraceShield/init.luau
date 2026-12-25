--!nonstrict
-- Brace (Fox): cute amber hex shield. Plant paws -> puff up while motes gather -> shield POPS up bottom-to-top with
-- a bouncy overshoot + ground ring -> ripple flash across the tiles -> jelly wobble + twinkles -> pops away in sparkles.
-- Beats (AnimationCatalog speciesBeats Fox.Brace = {.55,.20,.95}): pop .55, ripple .75, vanish 1.4, life 1.9.
-- Hex tiles are 3 overlapping Neon bars (a regular hexagon = 3 rectangles a x a*sqrt3 at 0/60/120 deg): voxel-friendly.
local Kit = require(script.Parent:WaitForChild("MoveKit"))
local EL = require(script.Parent:WaitForChild("EmberMove"):WaitForChild("EmberLayers"))
Kit.expand(EL.ball)
local M = {}
M.T = {plant = .06, gather = .2, pop = .55, ripple = .75, vanish = 1.4, life = 2.5}
local T = M.T
local STRIP, STRIP2 = 0, 0
M.preload = Kit.preloader({EL.ball}, {STRIP, STRIP2})
do
 local base = M.preload
 local primed = false
 M.preload = function()
  if not primed then
   primed = true
   pcall(function() local V = require(game:GetService("ReplicatedStorage"):WaitForChild("Presentation"):WaitForChild("SFX"):WaitForChild("VoxelMoveSFX", 2)); V.preload(V.Brace or {}) end)
   pcall(function() require(game:GetService("ReplicatedStorage"):WaitForChild("VoxelHud"):WaitForChild("StatBanner")).preload() end)
  end
  return base()
 end
end
local AMBER, HOT, DEEP, CREAM = Color3.fromHex("ff9a2e"), Color3.fromHex("ffd88a"), Color3.fromHex("c8641e"), Color3.fromHex("ffe9c4")
local function backOut(u) u = math.clamp(u, 0, 1); local c1 = 2.2; return 1 + (c1 + 1) * (u - 1) ^ 3 + c1 * (u - 1) ^ 2 end

local function ring(holder, cHot, cMain)
 local atts, beams = {}, {}
 for i = 1, 4 do local a = Instance.new("Attachment"); a.Parent = holder; atts[i] = a end
 for i = 1, 4 do
  local b = Instance.new("Beam")
  b.Attachment0, b.Attachment1 = atts[i], atts[i % 4 + 1]
  b.Texture = "rbxassetid://" .. STRIP; b.TextureMode = Enum.TextureMode.Stretch; b.TextureSpeed = 1.4
  b.Color = ColorSequence.new(cHot or HOT, cMain or AMBER); b.LightEmission = .7; b.Brightness = 2.5; b.LightInfluence = 0
  b.FaceCamera = false; b.Segments = 16; b.Transparency = NumberSequence.new(1); b.Parent = holder; beams[i] = b
 end
 local R = {}
 function R.set(r, w, alpha, spin)
  local c = 4 / 3 * math.tan(math.pi / 8) * r
  for i = 1, 4 do
   local ang = (i - 1) * math.pi / 2 + spin
   atts[i].CFrame = CFrame.Angles(0, -ang, 0) * CFrame.new(r, 0, 0) * CFrame.Angles(0, math.pi / 2, 0)
   local b = beams[i]; b.CurveSize0 = -c; b.CurveSize1 = c; b.Width0 = w; b.Width1 = w
   b.Transparency = NumberSequence.new(math.clamp(alpha, 0, 1))
  end
 end
 R.set(.1, .1, 1, 0)
 return R
end

function M.play(parent, ctx)
 local K, keep = Kit.new(parent, ctx, {name = "Brace", life = T.life})
 if not K then return keep end
 task.defer(M.preload)
 local f = K.f
 local up = Kit.up
 local h = f.h
 -- ELEMENT (2026-12-01, shared Brace for every species): the dome, ring, sparkles and emblem take the caster's element.
 local ELEMENT = ctx.element
 if not ELEMENT and ctx.sourceModel then
  local ok, def = pcall(function()
   return require(game:GetService("ReplicatedStorage"):WaitForChild("VoxelAdventure"):WaitForChild("Content"):WaitForChild("Creatures"):FindFirstChild(ctx.sourceModel.Name))
  end)
  ELEMENT = ok and type(def) == "table" and (def.Element or def.element) or nil
 end
 ELEMENT = "ember" -- 2026-12-01 user: Brace looks the same for every species (the element code stays dormant)
 local PALS = { -- main, hot, deep, cream, tile material
  ember = {"ff9a2e", "ffd88a", "c8641e", "ffe9c4", "Neon"}, leaf = {"4fbf6a", "b6f5a0", "2f7a3c", "e8ffe0", "Neon"},
  tide = {"4fb4ff", "c8ecff", "2a6fb8", "eaf7ff", "Glass"}, stone = {"b08050", "e6c896", "6e4a2a", "f3e3c8", "Slate"},
  ice = {"8fe6ff", "e8fbff", "4aa6c8", "ffffff", "Ice"}, air = {"8ff0c8", "e0fff2", "4aa88a", "f4fffa", "Neon"},
  electric = {"ffd21f", "fff3a0", "c89a10", "fffbe0", "Neon"}, psychic = {"ff7fd6", "ffd0f0", "b0408e", "fff0fa", "Neon"},
  ghost = {"9a6bff", "d8c8ff", "4e2a9e", "f0e8ff", "Neon"}, plain = {"f0e2c0", "fff6e0", "b8a07a", "ffffff", "Neon"},
 }
 local PAL = PALS[ELEMENT] or PALS.ember
 local AMBER, HOT, DEEP, CREAM = Color3.fromHex(PAL[1]), Color3.fromHex(PAL[2]), Color3.fromHex(PAL[3]), Color3.fromHex(PAL[4])
 local TILEMAT = Enum.Material[PAL[5] ]
 local ground = f.src
 local center = ground + up * h * .42
 local R0 = h * .78
 local lightH = K:holder("Core", CFrame.new(center))
 local light = K:light(PAL[1], 10, lightH)

 ---------------- tiles on a dome: rings of hexes facing outward
 local rings = {{lat = -12, n = 11}, {lat = 14, n = 10}, {lat = 40, n = 7}, {lat = 64, n = 4}, {lat = 88, n = 1}}
 local tiles = {}
 local rng = Random.new(7)
 for ri, rr in rings do
  for k = 1, rr.n do
   local lon = (k - 1) / rr.n * math.pi * 2 + ri * .45
   local lat = math.rad(rr.lat)
   local nrm = Vector3.new(math.cos(lat) * math.cos(lon), math.sin(lat), math.cos(lat) * math.sin(lon))
   -- outline hex (solid, darker amber) + inner glow hex (Neon, softer) -> reads as a cute candy tile, not a blob
   local bars, glow = {}, {}
   for b = 1, 3 do
    local p = K:holder("HexEdge", CFrame.new(center))
    p.Material = Enum.Material.SmoothPlastic; p.Color = DEEP; p.Transparency = 1
    bars[b] = p
    local g = K:holder("Hex", CFrame.new(center))
    g.Material = TILEMAT; g.Color = AMBER; g.Transparency = 1
    glow[b] = g
   end
   table.insert(tiles, {n = nrm, bars = bars, glow = glow, ring = ri, t0 = T.pop + (ri - 1) * .045 + rng:NextNumber(0, .03),
    tw = rng:NextNumber(.8, 1.35), spin = rng:NextNumber(0, math.pi), lat = rr.lat})
  end
 end
 local side = R0 * .27 -- hex side length (leaves gaps between tiles)
 local function placeTile(tile, t, Rr, sy)
  local s
  if t < tile.t0 then s = 0
  elseif t < T.vanish then s = backOut((t - tile.t0) / .22)
  else
   local u = (t - T.vanish - (5 - tile.ring) * .03) / .16
   s = u < 0 and 1 or (u < .35 and 1 + .25 * (u / .35) or math.max(0, 1.25 * (1 - (u - .35) / .65)))
  end
  local n = tile.n
  local pos = center + Vector3.new(n.X * Rr, n.Y * Rr * sy, n.Z * Rr)
  local cf = CFrame.lookAt(pos, pos + n) * CFrame.Angles(0, 0, tile.spin)
  local a = side * s
  local vis = s > .02
  if vis then
   for b = 1, 3 do
    local rot = cf * CFrame.Angles(0, 0, (b - 1) * math.pi / 3)
    tile.bars[b].Size = Vector3.new(a * 1.732, a, .05); tile.bars[b].CFrame = rot
    tile.glow[b].Size = Vector3.new(a * 1.732 * .74, a * .74, .07); tile.glow[b].CFrame = rot * CFrame.new(0, 0, -.02)
   end
  end
  return vis
 end

 ---------------- gather motes (.2 -> .55)
 local suck = K:holder("Suck", CFrame.new(center), Vector3.one * R0 * 2.2)
 local motes = K:emitter(Kit.find(EL.ball, "ParticleEmitter#3"), suck, .35 * f.s,
  {Shape = "Sphere", ShapeInOut = "Inward", ShapeStyle = "Surface", Speed = {4, 7}, Lifetime = {.3, .45}, LockedToPart = false, Color = PAL[2], LightEmission = 1})
 K:window(motes, T.gather, T.pop, 60)
 ---------------- pop sparkles + vanish sparkles from the dome surface
 local shell = K:holder("Shell", CFrame.new(center), Vector3.one * R0 * 2)
 local pops = K:emitter(Kit.find(EL.ball, "ParticleEmitter#3"), shell, .45 * f.s,
  {Shape = "Sphere", ShapeInOut = "Outward", ShapeStyle = "Surface", Speed = {3, 7}, Lifetime = {.4, .7}, LockedToPart = false, Color = PAL[4], LightEmission = 1, Drag = 4})
 K:burst(pops, 26, T.pop + .08); K:burst(pops, 14, T.ripple); K:burst(pops, 44, T.vanish + .06)
 K:window(pops, T.ripple + .1, T.vanish, 14)
 ---------------- ground ring
 local gH = K:holder("GroundRing", CFrame.new(ground + up * .12))
 local gr, gr2 = ring(gH, HOT, AMBER), ring(gH, HOT, AMBER)
 -- element extras around the dome (leaf sprouts, water droplets, rock chips, frost, wind, sparks, rings, wisps)
 -- (element extras disabled: Brace is the same for everyone)

 K:every(function(t)
  -- jelly wobble after the ripple: radius breathes, vertical squash opposite
  local Rr, sy = R0, 1
  if t > T.ripple then
   local u = t - T.ripple
   local w = math.sin(u * 17) * math.exp(-u * 3.2)
   Rr = R0 * (1 + .07 * w); sy = 1 - .09 * w
  end
  -- gentle bob of the whole dome
  for _, tile in tiles do
   local vis = placeTile(tile, t, Rr, sy)
   local alpha = 1
   local col = AMBER
   if vis then
    alpha = .5
    -- ripple: a bright band sweeps top -> bottom
    if t > T.ripple and t < T.ripple + .45 then
     local front = 90 - (t - T.ripple) / .45 * 115
     local d = math.abs(tile.lat - front)
     if d < 22 then local k = 1 - d / 22; alpha = .32 - .27 * k; col = AMBER:Lerp(HOT, k) end
    end
    -- twinkles
    if t > T.ripple + .2 and t < T.vanish then
     local tw = math.max(0, math.sin(t * 9 * tile.tw + tile.spin * 3)) ^ 12
     alpha -= .22 * tw; col = col:Lerp(CREAM, tw)
    end
    -- fresh pop flash
    local since = t - tile.t0
    if since >= 0 and since < .15 then local k = 1 - since / .15; alpha -= .25 * k; col = col:Lerp(HOT, k) end
   end
   for b = 1, 3 do
    tile.glow[b].Transparency = vis and math.clamp(alpha + .12, 0, 1) or 1; tile.glow[b].Color = col
    tile.bars[b].Transparency = vis and math.clamp(alpha - .12, 0, 1) or 1; tile.bars[b].Color = DEEP:Lerp(col, .35)
   end
  end
  -- ground ring pulses on pop and ripple
  local function pulse(r, t0, maxR, wid)
   local u = (t - t0) / .45
   if u >= 0 and u <= 1 then local e = 1 - (1 - u) ^ 3; r.set((.3 + maxR * e) * R0, wid * (1 - .6 * u) * R0, .15 + .85 * u, t * 3)
   else r.set(.1, .1, 1, 0) end
  end
  pulse(gr, T.pop, 1.35, .32); pulse(gr2, T.ripple, 1.05, .22)
  -- light
  light.Brightness = Kit.after(t, T.pop, 1.2, .3) + Kit.after(t, T.ripple, .8, .3) + (t > T.pop and t < T.vanish and .3 or 0)
  light.Range = R0 * 2.4
 end)

 ---------------- 6. DEFENSE-UP EMBLEM (no text): a mini honeycomb shield (7 hex tiles, same build as the dome) pops out of
 -- the Skyrim Healing burst above Fox, with one glowing chevron per defense level stacked on top; rises and fades.
 local before = tonumber(ctx.defenseFrom) or 0
 local after = math.min(3, before + 1)
 local tagH = K:holder("DefenseTag", CFrame.new(ground + up * (R0 * 1.95 + .4)))
 local TAG0, TAG1 = T.ripple - .05, T.life - .15
 local es = R0 * .23 -- emblem hex side
 local emblem = {}
 local offs = {Vector2.new(0, 0)}
 for k = 0, 5 do local ang = k * math.pi / 3 + math.pi / 6; table.insert(offs, Vector2.new(math.cos(ang), math.sin(ang)) * es * 1.85) end
 for k, o in offs do
  local edge, glow = {}, {}
  for b = 1, 3 do
   local p = K:holder("EmbEdge", CFrame.new(tagH.Position)); p.Material = Enum.Material.SmoothPlastic; p.Color = DEEP; p.Transparency = 1; edge[b] = p
   local g = K:holder("Emb", CFrame.new(tagH.Position)); g.Material = Enum.Material.Neon; g.Color = k == 1 and HOT or AMBER; g.Transparency = 1; glow[b] = g
  end
  emblem[k] = {o = o, edge = edge, glow = glow, d = (k - 1) * .025}
 end
 local chev = {}
 for c = 1, after do
  local bars = {}
  for b = 1, 2 do local p = K:holder("Chevron", CFrame.new(tagH.Position)); p.Material = Enum.Material.Neon; p.Color = c <= before and AMBER or CREAM; p.Transparency = 1; bars[b] = p end
  chev[c] = {bars = bars, d = .12 + (c - 1) * .07, new = c > before}
 end
 -- the popup IS a vault effect: Skyrim Healing (hero burst) + Chromatic's Spinners star glints, measured records
 -- (vault Effect Studies/Brace Buff Text). Palette remapped to the shield amber; overrides listed in the study note.
 local HEAL = require(script:WaitForChild("BuffHeal")); Kit.expand(HEAL)
 local GLINT = require(script:WaitForChild("BuffGlint")); Kit.expand(GLINT)
 local REMAP = {ff8e4c = "ffb45a", ff5015 = "ff9a2e", ff6d3c = "ffa84a", ff561d = "ffa84a", ff5825 = "ffc070", ff612c = "ffc070"}
 local OVER = {LightRays = {Lifetime = 1.2, Brightness = 4}, Light = {Lifetime = {.6, 1}, Brightness = 5}, Ring = {Brightness = 7},
  Specs = {Lifetime = {.8, 1.4}}, Cracks = {Lifetime = 1, Brightness = 4}} -- daylight: Br up (study note)
 local hs, gs = 2.3 * f.s, .9 * f.s -- burst frames the words (rays ~12 studs)
 local healE = {}
 for _, r in HEAL do
  local o = table.clone(OVER[r.n] or {})
  if type(r.p.Color) == "string" and REMAP[r.p.Color] then o.Color = ELEMENT == "ember" and REMAP[r.p.Color] or PAL[1] end
  local e = K:emitter(r, tagH, hs, o)
  healE[r.n] = e
 end
 K:burst(healE.LightRays, 2, TAG0); K:burst(healE.Specs, 1, TAG0); K:burst(healE.Cracks, 1, TAG0)
 K:window(healE.Light, TAG0, TAG0 + .5, 20); K:window(healE.Ring, TAG0, TAG0 + .4, 4); K:window(healE.RingBG, TAG0, TAG0 + .4, 4)
 K:window(healE.Slashes, TAG0, TAG0 + .5, 3); K:window(healE["Slashes#2"], TAG0, TAG0 + .5, 3)
 K:window(healE.Specs, TAG0, TAG0 + .6, 25, true)
 for _, r in GLINT do
  local e = K:emitter(r, tagH, gs, ELEMENT ~= "ember" and {Color = PAL[2]} or nil)
  if r.n == "dots" then K:burst(e, 5, TAG0 + .05); K:window(e, TAG0 + .1, TAG0 + .5, 40, true)
  else K:window(e, TAG0 + .1, TAG1 - .3, 7) end
 end
 tagH.Size = Vector3.new(R0 * 2.4, R0 * .5, .2)
 -- the battle-HUD banner ("Defense rose!"), synced to the same beat; live battles only
 if not ctx.manual and not ctx.showcase and after > before then
  K:at(TAG0, function()
   pcall(function() require(game:GetService("ReplicatedStorage"):WaitForChild("VoxelHud"):WaitForChild("StatBanner")).show("defense", true) end)
  end)
 end
 local tag0Pos = tagH.Position
 K:every(function(t)
  local function hideAll() for _, e in emblem do for b = 1, 3 do e.edge[b].Transparency = 1; e.glow[b].Transparency = 1 end end; for _, c in chev do for _, p in c.bars do p.Transparency = 1 end end end
  if t < TAG0 then hideAll(); return end
  local u = (t - TAG0) / (TAG1 - TAG0)
  if u >= 1 then hideAll(); return end
  local cam = workspace.CurrentCamera
  local pos = tag0Pos + up * (R0 * .55 * (1 - (1 - u) ^ 2))
  local cf = cam and CFrame.lookAt(pos, cam.CFrame.Position) or CFrame.new(pos)
  tagH.CFrame = cf
  local fade = math.clamp((u - .55) / .45, 0, 1)
  local wob = 1 + .04 * math.sin(t * 10)
  for _, e in emblem do
   local k = backOut((t - TAG0 - e.d) / .25) * wob
   local a2 = es * math.max(0, k)
   local hc = cf * CFrame.new(e.o.X * math.max(0, k), e.o.Y * math.max(0, k), 0)
   for b = 1, 3 do
    local rot = hc * CFrame.Angles(0, 0, (b - 1) * math.pi / 3 + math.pi / 6)
    if a2 > .01 then
     e.edge[b].Size = Vector3.new(a2 * 1.732, a2, .05); e.edge[b].CFrame = rot
     e.glow[b].Size = Vector3.new(a2 * 1.732 * .74, a2 * .74, .07); e.glow[b].CFrame = rot * CFrame.new(0, 0, .03)
    end
    local flash = math.max(0, 1 - (t - TAG0 - e.d) / .2)
    e.glow[b].Transparency = a2 > .01 and math.clamp(.25 - .2 * flash + .75 * fade, 0, 1) or 1
    e.edge[b].Transparency = a2 > .01 and math.clamp(.1 + .9 * fade, 0, 1) or 1
   end
  end
  -- chevrons (^) stacked above the emblem; the new level pops in last, brightest, with a bounce
  for c, ch in chev do
   local k = math.max(0, backOut((t - TAG0 - ch.d) / .25))
   local y = es * 3.1 + (c - 1) * es * 1.05
   local w = es * 1.3 * k
   local base = cf * CFrame.new(0, y + (ch.new and .12 * math.sin(t * 12) * (1 - u) or 0), .05)
   for b, p in ch.bars do
    local sgn = b == 1 and 1 or -1
    if w > .01 then p.Size = Vector3.new(w, es * .32 * k, .06); p.CFrame = base * CFrame.new(sgn * w * .35, 0, 0) * CFrame.Angles(0, 0, -sgn * math.rad(35)) end
    p.Transparency = w > .01 and math.clamp((ch.new and .05 or .3) + .95 * fade, 0, 1) or 1
   end
  end
 end)

 -- sounds (LihFolk-style defs in VoxelMoveSFX, started AUDIO_LATENCY early); skipped in manual mode
 local okS, V = pcall(function() return not ctx.manual and not ctx.mute and require(game:GetService("ReplicatedStorage"):WaitForChild("Presentation"):WaitForChild("SFX"):WaitForChild("VoxelMoveSFX", 2)) or nil end)
 V = okS and V or nil
 local AUDIO_LATENCY = .07
 local function sfx(t, name, pos) K:at(math.max(0, t - AUDIO_LATENCY), function() if V then V.play(name, pos) end end) end
 sfx(T.plant, "BracePlant", ground); sfx(.1, "BraceGather", center); sfx(T.pop, "BracePop", center)
 sfx(T.ripple, "BraceRipple", center); sfx(T.ripple + .15, "BraceShimmer", center); sfx(T.vanish, "BraceVanish", center)
 return K:run()
end
return M
