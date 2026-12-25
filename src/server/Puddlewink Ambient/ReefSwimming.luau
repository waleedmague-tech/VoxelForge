local Fish={}
local states={}
local random=Random.new()
local interest=require(script.Parent.AmbientInterest).new()
local largestRadius=0
local configs={Tang=script.Tang:GetAttributes(),Clownfish=script.Clownfish:GetAttributes()}
local terrain=RaycastParams.new()
terrain.FilterType=Enum.RaycastFilterType.Include
terrain.FilterDescendantsInstances={workspace.Terrain}
local function column(s,x,z)
 local pos=Vector3.new(x,s.level+2,z)
 local r=workspace:Raycast(pos,-Vector3.yAxis*8,terrain)
 if not r or r.Material~=Enum.Material.Water or math.abs(r.Position.Y-s.level)>1 then return end
 local bed=workspace:Raycast(r.Position+Vector3.yAxis*.12,-Vector3.yAxis*100,s.floor)
 return r.Position.Y,bed and bed.Position.Y or r.Position.Y-100
end
local function swimspace(s, p)
 local margin = s.radius + s.cfg.ShoreMargin
 if s.sampleMargin ~= margin then
  s.sampleMargin = margin
  s.sampleOffsets = {Vector2.zero,Vector2.new(margin,0),Vector2.new(-margin,0),Vector2.new(0,margin),Vector2.new(0,-margin)}
 end
 local top, bed = math.huge, -math.huge
 for _, offset in s.sampleOffsets do
  local surface, floor = column(s, p.X+offset.X, p.Z+offset.Y)
  if not surface then return end
  top, bed = math.min(surface,top), math.max(floor,bed)
 end
 return bed+s.below+.035, top-s.above-.035
end

local function register(m)
 if states[m] or not m:IsA("Model") or not m:GetAttribute("AmbientReefFish") or not m:IsDescendantOf(workspace) then return end
 local root=m:FindFirstChild("Root")
 local joints=m:FindFirstChild("Joints")
 local body=m:FindFirstChild("Body")
 if not root or not joints or not body or not body:FindFirstChild("Mouth") then return end
 local cfg=m.Name=="Cobalt Tang" and configs.Tang or configs.Clownfish
 local p,scale=root.Position,m:GetScale()
 local dir=-root.CFrame.RightVector
 local s={m=m,root=root,home=p,p=p,cfg=cfg,scale=scale,radius=3.05*scale,yaw=math.atan2(dir.Z,dir.X),
  speed=0,phase=random:NextNumber(0,6),pause=0,next=0,wakeOffset=random:NextNumber(0,.25)}
 states[m]=s
 largestRadius=math.max(largestRadius,s.radius)
 interest:setRange(s,cfg.ActiveDistance,cfg.DormantDistance)
 interest:move(s,p)
end

-- Terrain sampling, joint caches and particle instances are only needed for fish a viewer can approach.
local function prepare(s)
 local m,p=s.m,s.p
 local r=workspace:Raycast(p+Vector3.yAxis*24,-Vector3.yAxis*70,terrain)
 s.level=r and r.Position.Y or p.Y
 local center,size=m:GetBoundingBox()
 s.above,s.below=center.Y+size.Y/2-p.Y,p.Y-center.Y+size.Y/2
 s.floor=RaycastParams.new()
 s.floor.FilterDescendantsInstances={m}
 s.floor.IgnoreWater=true
 s.floor.RespectCanCollide=true
 s.over=OverlapParams.new()
 s.over.FilterDescendantsInstances={m,workspace.Terrain}
 s.over.RespectCanCollide=true
 s.over.MaxParts=1
 s.joints={}
 for _,joint in m.Joints:GetChildren() do
  table.insert(s.joints,{name=joint.Name,joint=joint,rest=joint.C0})
 end
 local emitter=Instance.new("ParticleEmitter")
 emitter.Name="Gill bubbles"
 emitter.Texture="rbxasset://textures/particles/sparkles_main.dds"
 emitter.Rate=0
 emitter.Speed=NumberRange.new(.8,1.4)
 emitter.Lifetime=NumberRange.new(.45,.85)
 emitter.Size=NumberSequence.new(.13,.03)
 emitter.LightEmission=.35
 emitter.Color=ColorSequence.new(Color3.fromRGB(171,234,255))
 emitter.Parent=m.Body.Mouth
 s.bubbles=emitter
 local lo,hi=swimspace(s,p)
 if lo and lo<=hi then
  local candidate=Vector3.new(p.X,math.clamp(p.Y,lo,hi),p.Z)
  local middle=candidate+Vector3.yAxis*((s.above-s.below)/2)
  if #workspace:GetPartBoundsInBox(CFrame.new(middle),Vector3.new(s.radius*2,s.above+s.below-.02,s.radius*2),s.over)==0 then
   s.p=candidate
   interest:move(s,candidate)
  end
 end
end

local function unregister(m)
 local s=states[m]
 if not s then return end
 states[m]=nil
 interest:remove(s)
 if s.bubbles then s.bubbles:Destroy() end
 if s.radius>=largestRadius then
  largestRadius=0
  for _,other in states do largestRadius=math.max(largestRadius,other.radius) end
 end
end

game.CollectionService:GetInstanceAddedSignal("AmbientReefFish"):Connect(register)
workspace.DescendantAdded:Connect(function(m)
 if m:IsA("Model") and m:GetAttribute("AmbientReefFish") then task.defer(register,m) end
end)
workspace.DescendantRemoving:Connect(function(m)
 if states[m] then unregister(m) end
end)
for _,m in game.CollectionService:GetTagged("AmbientReefFish") do register(m) end

for kind,cfg in configs do
 local settings=script[kind]
 settings.AttributeChanged:Connect(function(key)
  cfg[key]=settings:GetAttribute(key)
  if key=="ActiveDistance" or key=="DormantDistance" then
   for _,s in states do if s.cfg==cfg then interest:setRange(s,cfg.ActiveDistance,cfg.DormantDistance) end end
  end
 end)
end

local function plan(s, now)
 local c = s.cfg
 local bend = random:NextNumber(-1,1) * c.Turn
 local forward = Vector3.new(math.cos(s.yaw),0,math.sin(s.yaw))
 local aim = forward
 if (s.p-s.home).Magnitude > c.Radius*.62 then
  aim = s.home-s.p
 elseif random:NextNumber() < c.SchoolChance then
  local neighbor = interest:visit(s.p,c.SchoolDistance,function(other,d2)
   return other~=s and other.m.Name==s.m.Name and d2>0 and d2<c.SchoolDistance^2
  end)
  if neighbor then
   local gap = neighbor.p-s.p
   local heading = Vector3.new(math.cos(neighbor.yaw),0,math.sin(neighbor.yaw))
   aim = forward+heading*.7+gap.Unit*(gap:Dot(gap)<64 and -1.8 or .55)
  end
 end
 if aim ~= forward then
  bend = math.clamp((math.atan2(aim.Z,aim.X)-s.yaw+math.pi)%(2*math.pi)-math.pi,-c.Turn,c.Turn)
 end
 local speed = random:NextNumber(c.MinSpeed,c.MaxSpeed)*s.scale
 local length = random:NextNumber(1.3,2.7)
 local steps = math.ceil(length*speed/.7)
 local advance = length*speed/steps
 local p = s.p
 local path = {{p=p,y=s.yaw}}
 local targetY = s.level-random:NextNumber(c.MinDepth,c.MaxDepth)*s.scale
 local clearance = Vector3.new(s.radius*2+c.Clearance,s.above+s.below-.02,s.radius*2+c.Clearance)
 for i=1,steps do
  local yaw = s.yaw+bend*i/steps
  local q = p+Vector3.new(math.cos(yaw),0,math.sin(yaw))*advance
  local lo,hi = swimspace(s,q)
  if not lo or lo>hi then break end
  q = Vector3.new(q.X,p.Y+math.clamp(math.clamp(targetY,lo,hi)-p.Y,-.16,.16),q.Z)
  if q.Y<lo-.015 or q.Y>hi+.015 or (q-s.home).Magnitude>c.Radius*s.scale then break end
  local center = CFrame.new(q+Vector3.yAxis*((s.above-s.below)/2))
  if #workspace:GetPartBoundsInBox(center,clearance,s.over)>0 then break end
  table.insert(path,{p=q,y=yaw})
  p=q
 end
 if #path<3 then
  s.turn = s.yaw+random:NextNumber(.7,1.8)*(random:NextInteger(0,1)==0 and -1 or 1)
  s.pause = now+random:NextNumber(.8,1.8)
  return
 end
 s.path, s.start, s.length, s.speed = path, now, length*(#path-1)/steps, speed
end

local function advance(s, now)
 local t = math.clamp((now-s.start)/s.length,0,1)
 local fraction = t*t*(3-2*t)*(#s.path-1)
 local i = math.min(#s.path-1,math.floor(fraction)+1)
 local a,b = s.path[i],s.path[i+1]
 local alpha = fraction-i+1
 local goal = a.p:Lerp(b.p,alpha)
 local overlap = interest:visit(goal,(s.radius+largestRadius)*.9,function(other,d2)
  if other==s or d2>=((s.radius+other.radius)*.9)^2 then return false end
  local before = other.p-s.p
  return d2<before:Dot(before)
 end)
 local pitch = 0
 if not overlap then
  s.p = goal
  interest:move(s,goal)
  s.yaw = a.y+(b.y-a.y)*alpha
  local delta = b.p-a.p
  pitch = math.atan2(delta.Y,math.max(.01,math.sqrt(delta.X^2+delta.Z^2)))
 end
 if overlap or t==1 then
  s.path = nil
  s.pause = now+(random:NextNumber()<s.cfg.RestChance and random:NextNumber(.6,2) or .08)
 end
 return pitch
end

local function animate(s, now, dt, near, pitch)
 s.root.CFrame = CFrame.new(s.p)*CFrame.Angles(0,-s.yaw,0)*CFrame.Angles(0,math.pi,0)*CFrame.Angles(0,0,-pitch)
 s.phase += dt*s.cfg.TailRate*(s.path and .8+s.speed/6 or .55)
 local wave, fin = math.sin(s.phase), .18*math.cos(s.phase)
 for _, entry in s.joints do
  local name = entry.name
  local angle = name=="TailFan" and .45*math.sin(s.phase-.8)
   or name=="TailBase" and .26*wave or name=="Body" and .035*wave or fin*(name=="FinFar" and -1 or 1)
  entry.joint.C0 = entry.rest*(name=="Dorsal" and CFrame.Angles(angle*.3,0,0) or CFrame.Angles(0,angle,0))
 end
 if near and now>(s.bubbleAt or 0) then
  s.bubbles:Emit(1)
  s.bubbleAt = now+random:NextNumber(1.8,4)
 end
end
local function sleep(s)
 -- The next observed movement starts at the last visible position.
 s.path,s.turn=nil,nil
 s.pause=0
end

function Fish.refreshInterest(now,playerPositions)
 interest:refresh(playerPositions,now,sleep)
end

function Fish.step(now)
 for s,near in interest.active do
  if now<s.next then continue end
  if not s.joints then prepare(s) end
  local dt = math.min(now-(s.last or now),1)
  s.last = now
  s.next = now+(near and s.cfg.NearInterval or s.cfg.FarInterval)
  local pitch = 0
  if s.path then
   pitch = advance(s,now)
  elseif now>=s.pause then
   s.turn = nil
   plan(s,now)
  elseif s.turn then
   s.yaw += math.clamp(s.turn-s.yaw,-dt*s.cfg.Turn,dt*s.cfg.Turn)
  end
  animate(s,now,dt,near,pitch)
 end
end

return Fish
