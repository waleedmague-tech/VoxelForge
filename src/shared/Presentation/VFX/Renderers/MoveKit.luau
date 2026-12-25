--!nonstrict
-- MoveKit: shared toolkit for battle-move renderers (Move VFX Style Guide in the vault).
-- A move renderer describes its look; MoveKit builds emitters from measured vault records, schedules them,
-- moves projectiles, drives lights and cleans up. Renderer contract stays play(parent, ctx) / preload().
--   local K = MoveKit.new(parent, ctx, {name="Ember", life=1.6})   -- nil when effects are off
--   local e = K:emitter(record, holder, scale, overrides)           -- measured record -> ParticleEmitter
--   K:burst(e, count, t)  K:window(e, t0, t1, rate)  K:at(t, fn)  K:every(fn)  -- fn(t, dt) each frame
--   return K:run()   -- Heartbeat clock from ctx.age; ctx.manual returns {step, folder, emitters, destroy}
local Run = game:GetService("RunService")
local Players = game:GetService("Players")
local ContentProvider = game:GetService("ContentProvider")
local RS = game:GetService("ReplicatedStorage")

local Kit = {}
Kit.__index = Kit
Kit.up = Vector3.yAxis

local LONG = {O="Orientation", LE="LightEmission", Br="Brightness", LI="LightInfluence", Lf="Lifetime", Sp="Speed", SA="SpreadAngle", Dr="Drag", Ac="Acceleration", Sz="Size", Tr="Transparency", C="Color", Ro="Rotation", RS="RotSpeed", Z="ZOffset", Sq="Squash", TS="TimeScale", Lk="LockedToPart", Sh="Shape", SS="ShapeStyle", SIO="ShapeInOut", SP="ShapePartial", ED="EmissionDirection", FL="FlipbookLayout", FM="FlipbookMode", FR="FlipbookFramerate", FSR="FlipbookStartRandom", VI="VelocityInheritance", Ra="Rate", En="Enabled"}
local ENUM = {VPerp="VelocityPerpendicular", VPar="VelocityParallel", Face="FacingCamera", FaceUp="FacingCameraWorldUp"}

-- expand a generated layer list (short keys) once; safe to call twice
function Kit.expand(list)
 for _, r in list do
  if not r.expanded then
   local o = {}
   for k, v in r.p do o[LONG[k] or k] = ENUM[v] or v end
   r.p = o; r.expanded = true
  end
 end
 return list
end

function Kit.find(list, name)
 for _, r in list do if r.n == name then return r end end
 error("MoveKit: no layer "..name)
end

local function nseq(v, s)
 if v == nil then return NumberSequence.new(0) end
 if type(v) == "number" then return NumberSequence.new(v * s) end
 local k = {}
 for _, p in v do
  local t = p[1]
  if #k > 0 and t <= k[#k].Time then t = math.min(1, k[#k].Time + 1e-4) end
  if #k > 0 and k[#k].Time >= 1 then break end
  table.insert(k, NumberSequenceKeypoint.new(t, p[2] * s, (p[3] or 0) * s))
 end
 if #k == 1 then return NumberSequence.new(k[1].Value) end
 if k[#k].Time < 1 then table.insert(k, NumberSequenceKeypoint.new(1, k[#k].Value, k[#k].Envelope)) end
 return NumberSequence.new(k)
end
Kit.nseq = nseq
local function range(v, s)
 s = s or 1
 if v == nil then return NumberRange.new(0) end
 if type(v) == "number" then return NumberRange.new(v * s) end
 return NumberRange.new(math.min(v[1], v[2]) * s, math.max(v[1], v[2]) * s)
end
local function cseq(v)
 if v == nil then return ColorSequence.new(Color3.new(1, 1, 1)) end
 if typeof(v) == "Color3" then return ColorSequence.new(v) end
 if type(v) == "string" then return ColorSequence.new(Color3.fromHex(v)) end
 local k = {}
 for _, p in v do table.insert(k, ColorSequenceKeypoint.new(p[1], typeof(p[2]) == "Color3" and p[2] or Color3.fromHex(p[2]))) end
 if k[1].Time > 0 then table.insert(k, 1, ColorSequenceKeypoint.new(0, k[1].Value)) end
 if k[#k].Time < 1 then table.insert(k, ColorSequenceKeypoint.new(1, k[#k].Value)) end
 return ColorSequence.new(k)
end

local function pref(key) local p = Players.LocalPlayer; return not p or p:GetAttribute(key) ~= false end
local function lowDetail()
 local ok, G = pcall(require, RS:WaitForChild("MeadowGraphics"))
 return ok and G.lowEffects and G.lowEffects(Players.LocalPlayer) or false
end

-- preload every texture of the given layer lists (plus extra ids); returns true when all loaded
function Kit.preloader(lists, extra)
 local ready, loading, retry = false, false, 0
 return function()
  if ready or loading then return true end
  if os.clock() < retry then return false end
  loading = true
  local seen, probes = {}, {}
  local function add(id) if id and not seen[id] then seen[id] = true; local d = Instance.new("Decal"); d.Texture = "rbxassetid://"..id; table.insert(probes, d) end end
  for _, list in lists do for _, r in list do add(r.tex) end end
  for _, id in extra or {} do add(id) end
  local okAll = true
  local ok = pcall(ContentProvider.PreloadAsync, ContentProvider, probes, function(_, status) if status ~= Enum.AssetFetchStatus.Success then okAll = false end end)
  for _, d in probes do d:Destroy() end
  ready = ok and okAll; loading = false
  if not ready then retry = os.clock() + 5 end
  return ready
 end
end

-- geometry every move needs, from the battle context
local function frame(ctx)
 local up = Vector3.yAxis
 local h = math.clamp(ctx.sourceHeight or 4, 2, 12)
 local th = math.clamp(ctx.height or 4, 1, 14)
 local src = ctx.sourceGround or (ctx.origin and ctx.origin - up * h * .5) or Vector3.zero
 local dst = ctx.targetGround or (ctx.target and ctx.target - up * th * .5) or src + Vector3.new(0, 0, -12)
 local flat = (dst - src) * Vector3.new(1, 0, 1)
 local dir = flat.Magnitude > .01 and flat.Unit or Vector3.new(0, 0, -1)
 local mouth = ctx.origin or (src + up * h * .6 + dir * h * .4)
 local chest = ctx.target or (dst + up * th * .5)
 return {s = h / 4, h = h, th = th, src = src, dst = dst, dir = dir, mouth = mouth, chest = chest,
  axis = CFrame.fromMatrix(Vector3.zero, dir:Cross(up), dir), -- +Y (Top) points at the target
  hit = ctx.hit ~= false and not ctx.missed}
end
Kit.frame = frame

function Kit.new(parent, ctx, opts)
 if not parent or not parent:IsDescendantOf(workspace) then return nil, false end
 if not pref("VW_effects") and not ctx.manual then return nil, true end
 local self = setmetatable({}, Kit)
 self.ctx = ctx
 self.f = frame(ctx)
 self.low = lowDetail()
 self.rate = self.low and .45 or 1
 self.life = opts.life or 2
 self.events, self.windows, self.frames, self.all = {}, {}, {}, {}
 local fx = Instance.new("Folder"); fx.Name = "Move_"..(opts.name or "FX"); fx.Parent = parent
 self.folder = fx
 return self
end

function Kit:holder(name, cf, size)
 local p = Instance.new("Part")
 p.Name = name; p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false
 p.Transparency = 1; p.Size = size or Vector3.one * .1; p.CFrame = cf; p.Parent = self.folder
 return p
end

-- measured record -> emitter. overrides: any long-key property, plus tex=assetId
function Kit:emitter(rec, parent, sc, over)
 local p = table.clone(rec.p)
 for k, v in over or {} do p[k] = v end
 local e = Instance.new("ParticleEmitter")
 e.Name = rec.n
 e.Texture = "rbxassetid://"..(p.tex or rec.tex)
 e.Size = nseq(p.Size, sc)
 e.Speed = range(p.Speed, sc)
 local acc = p.Acceleration or {0, 0, 0}
 e.Acceleration = Vector3.new(acc[1], acc[2], acc[3]) * sc
 e.Lifetime = range(p.Lifetime)
 e.Transparency = nseq(p.Transparency, 1)
 e.Squash = nseq(p.Squash, 1)
 e.Color = cseq(p.Color)
 e.Rotation = range(p.Rotation)
 e.RotSpeed = range(p.RotSpeed)
 local sa = p.SpreadAngle or {0, 0}
 e.SpreadAngle = Vector2.new(sa[1], sa[2])
 e.Drag = p.Drag or 0
 e.LightEmission = p.LightEmission or 0
 e.Brightness = p.Brightness or 1
 e.LightInfluence = p.LightInfluence or 0
 e.ZOffset = p.ZOffset or 0
 e.TimeScale = p.TimeScale or 1
 e.LockedToPart = p.LockedToPart or false
 e.VelocityInheritance = p.VelocityInheritance or 0
 e.Orientation = Enum.ParticleOrientation[p.Orientation or "FacingCamera"]
 e.Shape = Enum.ParticleEmitterShape[p.Shape or "Box"]
 e.ShapeStyle = Enum.ParticleEmitterShapeStyle[p.ShapeStyle or "Volume"]
 e.ShapeInOut = Enum.ParticleEmitterShapeInOut[p.ShapeInOut or "Outward"]
 e.ShapePartial = p.ShapePartial or 1
 e.EmissionDirection = Enum.NormalId[p.EmissionDirection or "Top"]
 if p.FlipbookLayout then
  e.FlipbookLayout = Enum.ParticleFlipbookLayout[p.FlipbookLayout]
  e.FlipbookMode = Enum.ParticleFlipbookMode[p.FlipbookMode or "OneShot"]
  local fr = p.FlipbookFramerate or 1
  if type(fr) == "number" and (fr > 1000 or fr <= 0) then fr = 30 end -- source sentinels (0, 9.99e18)
  e.FlipbookFramerate = range(fr)
  e.FlipbookStartRandom = p.FlipbookStartRandom or false
 end
 e.Rate = p.Rate or 0
 e.Enabled = false
 e.Parent = parent
 table.insert(self.all, e)
 return e, p
end

function Kit:at(t, fn) table.insert(self.events, {t = t, f = fn}) end
function Kit:burst(e, n, t) local low = self.low; self:at(t, function() e:Emit(math.max(1, math.floor(n * (low and .6 or 1) + .5))) end) end
function Kit:window(e, t0, t1, rate, decay) table.insert(self.windows, {e = e, t0 = t0, t1 = t1, rate = (rate or e.Rate) * self.rate, acc = 0, decay = decay}) end
function Kit:every(fn) table.insert(self.frames, fn) end

-- fire every layer of a list on one holder at time t (EmitCount of each record)
function Kit:burstAll(list, parent, sc, t, overFor)
 local out = {}
 for _, r in list do
  local e = self:emitter(r, parent, sc, overFor and overFor(r) or nil)
  self:burst(e, (r.a and r.a.EmitCount) or 1, t + ((r.a and r.a.EmitDelay) or 0))
  out[r.n] = e
 end
 return out
end

function Kit:light(color, range, parent)
 local l = Instance.new("PointLight"); l.Color = typeof(color) == "Color3" and color or Color3.fromHex(color)
 l.Range = range; l.Brightness = 0; l.Shadows = false; l.Parent = parent
 return l
end

function Kit.after(t, t0, amp, tau) return t >= t0 and amp * math.exp(-(t - t0) / tau) or 0 end
function Kit.ease(u) u = math.clamp(u, 0, 1); return 1 - (1 - u) ^ 2 end

function Kit:run()
 local ctx = self.ctx
 table.sort(self.events, function(a, b) return a.t < b.t end)
 local nextEv, lastT = 1, nil
 local skip = (ctx.age or 0) - .25
 while self.events[nextEv] and self.events[nextEv].t < skip do nextEv += 1 end
 local conn
 local function finish()
  if conn then conn:Disconnect(); conn = nil end
  if self.folder then self.folder:Destroy() end
 end
 local function step(t)
  if t >= self.life or not self.folder.Parent or (ctx.isCurrent and not ctx.isCurrent() and t < self.life * .5) then finish(); return end
  while self.events[nextEv] and self.events[nextEv].t <= t do self.events[nextEv].f(); nextEv += 1 end
  local prev = lastT or t; lastT = t
  for _, w in self.windows do
   local span = math.min(t, w.t1) - math.max(prev, w.t0)
   if span > 0 then
    local r = w.rate
    if w.decay then r *= 1 - math.clamp((t - w.t0) / (w.t1 - w.t0), 0, 1) end
    w.acc += r * span
    local n = math.floor(w.acc)
    if n > 0 then w.e:Emit(n); w.acc -= n end
   end
  end
  for _, fn in self.frames do fn(t, t - prev) end
 end
 if ctx.manual then return {step = step, folder = self.folder, emitters = self.all, destroy = finish} end
 local begun = os.clock() - (ctx.age or 0)
 conn = Run.Heartbeat:Connect(function() step(os.clock() - begun) end)
 return true
end

return Kit
