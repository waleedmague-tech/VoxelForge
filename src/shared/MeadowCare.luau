-- Local instrument playback. Healing has already been committed by the server.
local RS=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local Players=game:GetService("Players")
local Tags=game:GetService("CollectionService")
local Sounds=require(RS:WaitForChild("MeadowSounds"))
local Care={}
local cues={dock="dock",pulse="servicePulse",done="serviceDone"}
local packages=require(RS.Presentation.VFX.ClientPackages)
function Care.prepare() require(RS.MeadowPrisms).prepare() end
local up=Vector3.yAxis
local cream=Color3.fromHex("FFF3B7")
local mint=Color3.fromHex("59F1B7")
local brass=Color3.fromHex("FEC762")
local function unit(t)return math.clamp(t,0,1)end
local function ease(t)t=unit(t);return t*t*(3-2*t)end
local function cf(v)
 if v:IsA("Attachment")then return v.WorldCFrame end
 if v:IsA("Model")then return v:GetPivot()end
 return v.CFrame
end
local function machine(station,point)
 local sockets,rotors,lamps={},{},{}
 if station then for _,v in station:GetDescendants()do
  if not(v:IsA("BasePart") or v:IsA("Attachment"))then continue end
  local role=v:GetAttribute("ServiceRole");local i=v:GetAttribute("ServiceIndex") or tonumber(v.Name:match("ServiceSocket(%d+)"))
  if i and (role=="Anchor" or v:IsA("Attachment") and v.Name:match("^ServiceSocket"))then sockets[i]=cf(v)
  elseif i and role=="Rotor" and v:IsA("BasePart")then table.insert(rotors,{v=v,i=i,cf=v.CFrame})
  elseif i and (role=="Lamp" or role=="Meter")and v:IsA("BasePart")then
   table.insert(lamps,{v=v,i=i,role=role,color=v.Color,mat=v.Material})
  end
 end end
 -- A builder-supplied infirmary may expose a mount but no indexed sockets.
 local base=station and (station:FindFirstChild("ServiceMount") or station) or nil
 local center=base and cf(base) or CFrame.new(point)
 for i=1,6 do if not sockets[i]then sockets[i]=center*CFrame.new((math.ceil(i/2)-2)*.9,base and base:IsA("Attachment") and .20 or .52,(i%2-.5)*.8)end end
 for _,r in rotors do r.relative=sockets[r.i]:ToObjectSpace(r.cf)end
 return sockets,rotors,lamps
end
local function capsule(parent,source)
 local model=Instance.new("Model");model.Name="Recovery prism"
 local center,size=source:GetBoundingBox();local factor=.73/math.max(.01,size.X,size.Y,size.Z)
 local parts,rows={},{}
 for _,p in source:GetDescendants()do if p:IsA("BasePart")and p.Transparency<.98 then
  local part=p:Clone()
  for _,node in part:GetChildren()do
   if not(node:IsA("SurfaceAppearance")or node:IsA("DataModelMesh")or node:IsA("Texture")or node:IsA("Decal"))then node:Destroy()end
  end
  part.Anchored=true;part.CanTouch=false;part.CanQuery=false;part.CanCollide=false;part.Size*=factor
  local rest=center:ToObjectSpace(p.CFrame)
  table.insert(parts,part);table.insert(rows,rest.Rotation+rest.Position*factor)
  part.LocalTransparencyModifier=1;part.Parent=model
 end end
 model.Parent=parent;return {parts=parts,rows=rows,model=model}
end
function Care.new(parent,fx)
 local me=Players.LocalPlayer;local jobs={};local connection
 local own;local self={}
 local function status(job,phase,amount)
  if not job.mine or own~=job then return end
  if job.phase~=phase then job.phase=phase;me:SetAttribute("MeadowCarePhase",phase)end
  if amount~=job.percent then job.percent=amount;me:SetAttribute("MeadowCareProgress",amount)end
 end
 local function stop(job)
  if not jobs[job.key]then return end
  for _,r in job.rotors do if r.v.Parent then r.v.CFrame=r.cf end end
  for _,l in job.lamps do if l.v.Parent then l.v.Color=l.color;l.v.Material=l.mat end end
  if own==job then status(job,nil,nil);own=nil end
  job.group:Destroy();jobs[job.key]=nil;Sounds.stop(job)
 end
 local function update(job,now)
  local age=now-job.start;local motion=me:GetAttribute("VW_motion")~=false
  if age>2.69 or job.station and not job.station.Parent then stop(job);return end
  local cam=workspace.CurrentCamera
  if cam and (cam.CFrame.Position-job.point).Magnitude>95 and not job.mine then stop(job);return end
  local charge=unit((age-.61)/1.27);local amount=math.floor(charge*20)*5
  status(job,age<.61 and "Docking" or age<1.88 and "Restoring" or "Complete",amount)
  if age>=.60 and not job.docked then job.docked=true;Sounds.action(cues.dock,job.point,{age=math.max(0,age-.60)},job)end
  if charge>0 and charge<1 then
   local pulse=math.floor(charge*3)
   if pulse~=job.pulse then job.pulse=pulse;Sounds.action(cues.pulse,job.point,nil,job)end
  elseif age>=1.88 and not job.done then
   job.done=true;Sounds.action(cues.done,job.point,{age=math.max(0,age-1.88)},job)
   if age<2.06 then
    local p=job.sockets[math.ceil(job.count*.5)].Position+up*.55
    fx:action("serviceSeal",{origin=p,target=p,size=1.65,duration=.61})
   end
  end
  for _,l in job.lamps do
   local lit=l.role=="Meter" and math.ceil(charge*6)>=l.i or l.role=="Lamp" and l.i<=job.count and age>.22+.035*l.i and age<2.48
   if age>=1.88 then lit=l.role=="Meter" or l.i<=job.count end
   if lit~=l.on then l.on=lit
    if l.v.Parent then l.v.Material=lit and Enum.Material.Neon or l.mat;l.v.Color=lit and (charge>=1 and mint or l.role=="Meter" and brass or cream)or l.color end
   elseif lit and charge>=1 and not l.sealed and l.v.Parent then l.v.Color=mint;l.sealed=true end
  end
  local turn=motion and ease(charge)*math.pi*2 or 0;local batch,frames=job.batch,job.frames;table.clear(batch);table.clear(frames)
  for _,r in job.rotors do if r.v.Parent and r.i<=job.count then
   table.insert(batch,r.v);table.insert(frames,job.sockets[r.i]*CFrame.Angles(0,turn,0)*r.relative)
  end end
  local trainer=Players:GetPlayerByUserId(job.user);local ch=trainer and trainer.Character
  local palm=ch and (ch:FindFirstChild("RightHand") or ch:FindFirstChild("Right Arm"))
  local hand=palm and (palm.Position-job.point).Magnitude<14 and palm.Position or job.hand
  for i,prop in job.props do
   local seat=job.sockets[i];local shift=(i-1)*.037
   local incoming=ease((age-shift)/.42);local returning=ease((age-2.01-shift)/.44)
   local bed=seat.Position+up*.42
   local p=hand:Lerp(bed,incoming):Lerp(hand,returning)
   if motion then p+=up*(math.sin(incoming*math.pi)*.72+math.sin(returning*math.pi)*.73+math.sin(charge*math.pi)*(.12+.085*math.sin(charge*6.28+i)))end
   local basis=seat.Rotation*CFrame.Angles(0,turn+i*.20,motion and math.sin(incoming*math.pi)*.22 or 0)+p
   local alpha=1-unit((age-shift)/.08)*(1-returning^4)
   for k,part in prop.parts do
    if alpha~=prop.alpha then part.LocalTransparencyModifier=alpha end
    table.insert(batch,part);table.insert(frames,basis*prop.rows[k])
   end
   prop.alpha=alpha
  end
  if #batch>0 then workspace:BulkMoveTo(batch,frames,Enum.BulkMoveMode.FireCFrameChanged)end
 end
 function self:play(action,point,data)
  if action~="infirmary"then fx:action(action,{origin=point,target=point,height=3});return end
  if typeof(point)~="Vector3"then return end
  data=data or {};local key=data.stationId or tostring(point);local now=workspace:GetServerTimeNow()
  if now-(data.at or now)>2.69 then return end
  local prior=jobs[key];if prior then if (data.at or now)<=prior.start then return end;stop(prior)end
  local station=data.station
  if not station and data.stationId then for _,v in Tags:GetTagged("VWStation") do if v:GetAttribute("StationId")==data.stationId then station=v;break end end end
  local sockets,rotors,lamps=machine(station,point)
  local group=Instance.new("Folder");group.Name="Infirmary recovery";group.Parent=parent
  local j={key=key,start=data.at or now,group=group,station=station,sockets=sockets,rotors=rotors,lamps=lamps,
   point=point,hand=data.hand or point+up*.5,user=data.userId or 0,mine=data.userId==me.UserId,count=math.clamp(data.count or 1,1,6),props={},batch={},frames={}}
  task.defer(function()
   local bank=packages.acquire("Prisms")
   if jobs[key]~=j or not group.Parent then return end
   local item=bank and bank:FindFirstChild("Prism")
   if item then for _=1,j.count do table.insert(j.props,capsule(group,item))end end
  end)
  jobs[key]=j;if j.mine then own=j end;update(j,now)
  if connection then return end
  local elapsed=0
  connection=Run.RenderStepped:Connect(function(dt)
   elapsed+=dt;if elapsed<1/30 then return end;elapsed=0
   local at=workspace:GetServerTimeNow();for _,job in jobs do update(job,at)end
   if not next(jobs)then connection:Disconnect();connection=nil end
  end)
 end
 function self:destroy()
  if connection then connection:Disconnect();connection=nil end
  for _,j in jobs do stop(j)end
 end
 return self
end
return Care
