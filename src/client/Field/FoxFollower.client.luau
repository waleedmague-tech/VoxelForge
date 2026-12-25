local Players=game:GetService("Players")
local Tags=game:GetService("CollectionService")
local Run=game:GetService("RunService")
local storage=game:GetService("ReplicatedStorage")
local Graphics=require(storage.MeadowGraphics)
local Actors=require(storage.MeadowActors)
local Score=require(storage.MeadowChoreography)

local followers={}
local random=Random.new()
local function stride(phase)
 phase%=1
 if phase<.58 then return 1-2*phase/.58 end
 return 2*Score.ease((phase-.58)/.42)-1
end
local function gesture(age,start,enter,hold,release)
 return Score.ease((age-start)/enter)*(1-Score.ease((age-start-enter-hold)/release))
end

local shoreDirections={Vector3.xAxis,-Vector3.xAxis,Vector3.zAxis,-Vector3.zAxis}
local function isWater(hit)
 return hit and (hit.Material==Enum.Material.Water or Tags:HasTag(hit.Instance,"VWWater"))
end

local function findScent(f,ownerPosition,home)
 local origin=home+Vector3.yAxis*2
 local best,nearest=nil,10
 for _,wild in Tags:GetTagged("VWWild") do
  if wild==f.lastPlant or not wild:IsDescendantOf(workspace) then continue end
  local point=wild:GetPivot().Position
  local delta=point-origin
  local distance=delta.Magnitude
  if distance>3 and distance<nearest and math.abs(delta.Y)<3
   and not workspace:Raycast(origin,delta,f.ray) then
   nearest=distance
   best={kind="wild",plant=wild,point=point,stop=home,noticed=f.clock}
  end
 end
 if best then return best end

 for _,direction in shoreDirections do
  local surface=workspace:Raycast(origin+direction*4,-Vector3.yAxis*5,f.ray)
  if not isWater(surface) or surface.Instance==f.lastPlant or (surface.Position-ownerPosition).Magnitude>12 then continue end
  local dry=workspace:Raycast(origin+direction*1.7,-Vector3.yAxis*5,f.ray)
  if dry and not isWater(dry) and dry.Normal.Y>.85
   and math.abs(dry.Position.Y-surface.Position.Y)<1.25
   and not workspace:Raycast(origin,direction*1.7,f.ray) then
   return {kind="water",plant=surface.Instance,point=surface.Position,stop=dry.Position,noticed=f.clock}
  end
 end

 nearest=9
 local seen={}
 for _,part in workspace:GetPartBoundsInRadius(home,9) do
  local plant=part:FindFirstAncestorOfClass("Model")
  if not plant or seen[plant] or plant==f.lastPlant then continue end
  seen[plant]=true
  if plant.Name~="VW_MushroomPatch" and not plant.Name:match("^VW_%a+Flowers$") then continue end
  local point=plant:GetPivot().Position
  local offset=(point-home)*Vector3.new(1,0,1)
  local distance=offset.Magnitude
  if distance<3 or distance>=nearest or (point-ownerPosition).Magnitude>12 then continue end
  local stop=point-offset.Unit*1.65
  local from=home+Vector3.yAxis
  local to=Vector3.new(stop.X,from.Y,stop.Z)
  if workspace:Raycast(from,to-from,f.ray) then continue end
  local ground=workspace:Raycast(to+Vector3.yAxis*2,-Vector3.yAxis*5,f.ray)
  local middle=workspace:Raycast((from+to)*.5+Vector3.yAxis*2,-Vector3.yAxis*5,f.ray)
  if ground and middle and math.abs(ground.Position.Y-middle.Position.Y)<1.5 then
   nearest=distance
   best={plant=plant,point=point,stop=ground.Position,noticed=f.clock}
  end
 end
 return best
end

local function steer(from,to,limit)
 local angle=math.atan2(from:Cross(to).Y,from:Dot(to))
 local turn=math.clamp(angle,-limit,limit)
 return CFrame.fromAxisAngle(Vector3.yAxis,turn):VectorToWorldSpace(from),turn
end

local function remove(player)
 local follower=followers[player]
 if follower then follower.actor.model:Destroy();followers[player]=nil end
end
-- Track streamed character components on change. Any equipped companion needs a frame callback.
local roster, active = {}, {}
local connection
local updateFrame
local function unbind(list)
 for _, signal in list do signal:Disconnect() end
 table.clear(list)
end
local function refresh(player, record)
 local character = player.Character
 local marker = character and character:FindFirstChild("FieldCompanion")
 if marker ~= record.marker then
  if record.species then record.species:Disconnect(); record.species = nil end
  record.marker = marker
  if marker then
   record.species = marker:GetAttributeChangedSignal("Species"):Connect(function() refresh(player, record) end)
  end
 end
 record.root = character and character:FindFirstChild("HumanoidRootPart")
 record.humanoid = character and character:FindFirstChildOfClass("Humanoid")
 if marker and type(marker:GetAttribute("Species"))=="string" and record.root and record.humanoid then -- every species (2026-12-01; was Fox only)
  active[player] = record
  if not connection then connection = Run.RenderStepped:Connect(updateFrame) end
 else
  active[player] = nil
  remove(player)
  if connection and next(active)==nil then connection:Disconnect(); connection = nil end
 end
end
local function watch(player)
 if roster[player] then return end
 local record = {parts={}}
 roster[player] = record
 local function bindCharacter()
  unbind(record.parts)
  local character = player.Character
  if character then
   local function changed(child)
    if child.Name=="FieldCompanion" or child.Name=="HumanoidRootPart" or child:IsA("Humanoid") then refresh(player, record) end
   end
   table.insert(record.parts, character.ChildAdded:Connect(changed))
   table.insert(record.parts, character.ChildRemoved:Connect(changed))
  end
  refresh(player, record)
 end
 record.characterChanged = player:GetPropertyChangedSignal("Character"):Connect(bindCharacter)
 bindCharacter()
end
local function unwatch(player)
 local record = roster[player]
 if not record then return end
 record.characterChanged:Disconnect()
 unbind(record.parts)
 if record.species then record.species:Disconnect() end
 active[player], roster[player] = nil, nil
 remove(player)
 if connection and next(active)==nil then connection:Disconnect();connection=nil end
end
local remoteInterval=Graphics.remotePoseInterval(Players.LocalPlayer)
local preferences={}
for _,key in {"MeadowCosmeticTier","MeadowGraphicsLowFX","MeadowLowFX","VW_lowFX"} do
 table.insert(preferences,Players.LocalPlayer:GetAttributeChangedSignal(key):Connect(function()
  remoteInterval=Graphics.remotePoseInterval(Players.LocalPlayer)
 end))
end
updateFrame = function(frameDt)
 local camera=workspace.CurrentCamera
 if not camera then return end
 local eye=camera.CFrame.Position
 local motion=Players.LocalPlayer:GetAttribute("VW_motion")~=false
 for player,record in active do
  local character,marker,root,humanoid=player.Character,record.marker,record.root,record.humanoid
  if not character or not root.Parent or not marker.Parent or not humanoid.Parent then continue end
  local distance=(root.Position-eye).Magnitude
  local f=followers[player]
  if distance>(f and 115 or 110) then remove(player);continue end
  local dt=frameDt
  if player~=Players.LocalPlayer and distance>55 and f then
   f.pendingTime=(f.pendingTime or 0)+dt
   if f.pendingTime<remoteInterval then continue end
   dt=f.pendingTime;f.pendingTime=0
  elseif f and f.pendingTime then
   dt+=f.pendingTime;f.pendingTime=nil
  end
  local species=marker:GetAttribute("Species")
  if not f or f.marker~=marker or f.species~=species then
   remove(player)
   local actor=Actors.new(species,workspace)
   if not actor then continue end
   actor.model.Name=species.."Companion"
   actor.model:SetAttribute("Owner",player.UserId)
   local ray=RaycastParams.new()
   ray.RespectCanCollide=true
   ray.FilterDescendantsInstances={character}
   f={actor=actor,marker=marker,species=species,ray=ray,clock=0,speed=0,phase=0,idleWeight=0,attention=0,nap=0,wear=0}
   followers[player]=f
  end
  local facing=root.CFrame.LookVector*Vector3.new(1,0,1)
  facing=facing.Magnitude>.01 and facing.Unit or Vector3.new(0,0,-1)
  local velocity=root.AssemblyLinearVelocity*Vector3.new(1,0,1)
  local moving=velocity.Magnitude>1.35
  if moving then
   f.wear=math.min(1,f.wear+math.min(velocity.Magnitude,humanoid.WalkSpeed)*dt/65)
  else
   f.wear=math.max(0,f.wear-dt/34)
  end
  local recent=f.lastInvestigation and math.max(0,1-(f.clock-f.lastInvestigation)/28) or 0
  local restBias=math.max(f.wear,recent)
  if not f.followFacing then f.followFacing=facing
  elseif velocity.Magnitude>1.35 then f.followFacing=steer(f.followFacing,velocity.Unit,2.8*dt) end
  local right=f.followFacing:Cross(Vector3.yAxis)
  local footY=root.Position.Y-root.Size.Y*.5-humanoid.HipHeight
  local target=Vector3.new(root.Position.X,footY,root.Position.Z)
   +right*(root.Size.X*.5+f.actor.width*.5+.75)-f.followFacing*f.actor.depth*.7
  local scent=f.scent
  if scent and scent.kind=="wild" and scent.plant:IsDescendantOf(workspace) then
   scent.point=scent.plant:GetPivot().Position
  end
  if scent and (not motion or velocity.Magnitude>1.35 or not scent.plant:IsDescendantOf(workspace)
   or (scent.point-root.Position).Magnitude>12 or (scent.sniffAt and f.clock-scent.sniffAt>1.65)) then
   scent=nil
   f.restAt=math.max(f.restAt,f.clock+4)
  end
  if not scent and not f.consideredInterest and motion and f.position and velocity.Magnitude<.7
   and f.nap==0 and f.clock-f.idleAt>1.35 and f.clock>=(f.nextScent or 0) then
   local interest=findScent(f,root.Position,target)
   f.nextScent=f.clock+1
   if interest then
    f.consideredInterest=true
    local curiosity=.73-.54*restBias
    if curiosity>random:NextNumber(.40,.80) then
     scent=interest
     f.lastPlant=interest.plant
    end
   end
  end
  f.scent=scent
  local scentAge=scent and f.clock-scent.noticed or 0
  if scent then target=scentAge>.48 and scent.stop or f.position end
  local snap=not f.position or ((root.Position-f.position)*Vector3.new(1,0,1)).Magnitude>26
  local position=Vector3.new(target.X,footY,target.Z)
  local turn=0
  if snap then
   f.heading=f.followFacing
   f.travelSpeed=0
  else
   local delta=(target-f.position)*Vector3.new(1,0,1)
   local distance=delta.Magnitude
   local exploring=scent
   local direction=distance>.12 and delta.Unit or f.heading
   local inspecting=scent and (scentAge<=.48 or scent.kind=="wild" or distance<.42)
   if inspecting then
    local toward=(scent.point-f.position)*Vector3.new(1,0,1)
    if toward.Magnitude>.1 then direction=toward.Unit end
   end
   local turnRate=exploring and 3.5 or 5.0
   f.heading,turn=steer(f.heading,direction,turnRate*dt)
   local aligned=math.max(0,f.heading:Dot(direction))
   local maxSpeed=exploring and 5.0 or math.max(8,velocity.Magnitude+4)
   local desiredSpeed=math.min(maxSpeed,math.sqrt(44*math.max(0,distance-.12)))*aligned^2
   if inspecting then desiredSpeed=0 end
   local change=desiredSpeed-f.travelSpeed
   f.travelSpeed+=math.clamp(change,-28*dt,20*dt)
   local advance=math.min(f.travelSpeed*dt,math.max(0,distance-.12))
   if not inspecting then advance*=aligned end
   position=f.position+f.heading*advance
  end
  local floor=workspace:Raycast(position+Vector3.yAxis*(root.Position.Y-position.Y),-Vector3.yAxis*(root.Size.Y+humanoid.HipHeight+f.actor.height),f.ray)
  position=Vector3.new(position.X,floor and floor.Position.Y or (snap and footY or f.position.Y),position.Z)
  local step=snap and Vector3.zero or (position-f.position)*Vector3.new(1,0,1)
  local speed=step.Magnitude/math.max(dt,1e-4)
  if scent and scentAge>.48 and (scent.kind=="wild" or ((target-position)*Vector3.new(1,0,1)).Magnitude<.42) then
   if not scent.sniffAt then
    scent.sniffAt=f.clock
    f.lastInvestigation=f.clock
   end
  end
  local frame=CFrame.lookAt(position,position+f.heading)
  f.position=position
  local turnStep=math.min(.26,math.abs(turn)/math.max(dt,1e-4)*.07)
  f.speed+=(math.max(turnStep,math.clamp((speed-.3)/math.max(humanoid.WalkSpeed,1),0,1))-f.speed)*(1-math.exp(-10*dt))
  f.clock+=dt
  f.phase=(f.phase+(step.Magnitude+math.abs(turn)*.42)/(f.actor.height*1.25))%1
  local p=Score.idle(f.species,motion and f.clock or .68,0,"field",0)
  if snap or velocity.Magnitude>1.35 then
   f.brakeAt=nil
   if snap then
    f.idleAt=f.clock;f.idleWeight=0;f.consideredInterest=false
    f.restAt=f.clock+random:NextNumber(9,12)-4*restBias;f.nap=0
   end
   f.wasMoving=not snap
  elseif f.wasMoving and velocity.Magnitude<.7 then
   f.brakeAt=f.clock
   f.idleAt=f.clock
   f.idleWeight=0
   f.consideredInterest=false
   f.restAt=f.clock+random:NextNumber(9,12)-4*restBias
   f.wasMoving=false
  end
  local idleTarget=f.wasMoving and 0 or 1
  f.idleWeight+=(idleTarget-f.idleWeight)*(1-math.exp(-10*dt))
  local age=f.clock-f.idleAt
  local resting=motion and not scent and not f.wasMoving and speed<.45
   and humanoid.FloorMaterial~=Enum.Material.Air and f.clock>=f.restAt
  f.nap=math.clamp(f.nap+dt*(resting and .72 or -2.8),0,1)
  local toPlayer=frame:PointToObjectSpace(root.Position)
  local toward=root.Position-position
  local horizontal=toward*Vector3.new(1,0,1)
  local eyeContact=not f.wasMoving and horizontal.Magnitude>.001 and horizontal.Magnitude<7 and facing:Dot(-horizontal.Unit)>.82
  if eyeContact and not f.eyeContact then f.noticedAt=f.clock end
  f.eyeContact=eyeContact
  f.attention+=( (eyeContact and 1 or 0)-f.attention)*(1-math.exp(-12*dt))

  if humanoid.FloorMaterial==Enum.Material.Air then
   f.fallSpeed=math.min(f.fallSpeed or 0,root.AssemblyLinearVelocity.Y)
  elseif f.fallSpeed then
   if f.fallSpeed< -16 and horizontal.Magnitude<7 then f.landedAt=f.clock end
   f.fallSpeed=nil
  end
  if motion then
   local brake=f.brakeAt and gesture(age,0,.15,.08,.31) or 0
   local tuck=Score.ease(f.nap)
   local gait=f.speed*(1-.78*brake)*(1-tuck)
   local left,rightStep=stride(f.phase),stride(f.phase+.5)
   p.lf=left*.57*gait-.39*brake
   p.rb=left*.51*gait+.13*brake
   p.rf=rightStep*.57*gait-.19*brake
   p.lb=rightStep*.51*gait+.22*brake
   p.pitch-=.16*brake
   p.tail+=.14*brake
   if f.idleWeight>.005 and not scent and tuck<.01 then
    local listen=gesture(age,.33,.25,.76,.42)*f.idleWeight
    local glance=gesture(age,.48,.37,.85,.55)*f.idleWeight
    local yaw=math.clamp(math.atan2(-toPlayer.X,-toPlayer.Z),-.95,.95)
    p.ear+=.24*listen
    p.look=p.look*(1-glance)+yaw*glance
    p.head+=math.clamp(math.atan2(toPlayer.Y-f.actor.height*.65,Vector2.new(toPlayer.X,toPlayer.Z).Magnitude),.12,.43)*glance
    p.rf+=.28*glance
    local idle=math.max(0,age-2.25)
    local sniff=gesture(idle,1,.42,.55,.48)*f.idleWeight
    p.head+=sniff*(-.49+.065*math.sin(idle*22))
    p.pitch-=.12*sniff
    p.look+=.17*sniff*math.sin(idle*4)
    p.tail+=.24*sniff
    local stretch=gesture(idle,5.2,.52,.58,.66)*f.idleWeight
    p.lf+=.42*stretch;p.rf+=.37*stretch
    p.lb-=.12*stretch;p.rb-=.10*stretch
    p.pitch-=.25*stretch;p.head+=.13*stretch;p.tail-=.20*stretch
   end
   local fore=Score.ease((f.nap-.14)/.86)
   local headDown=Score.ease((f.nap-.42)/.58)
   local breath=math.sin(f.clock*2.3)
   p.lf=p.lf*(1-fore)+1.12*fore
   p.rf=p.rf*(1-fore)+.98*fore
   p.lb=p.lb*(1-tuck)-.98*tuck
   p.rb=p.rb*(1-tuck)-1.08*tuck
   p.lift-=tuck*(.19-.014*breath)
   p.pin*=1-.18*tuck
   p.pitch-=.06*fore
   p.head=p.head*(1-headDown)-(.28+.015*breath)*headDown
   p.look=p.look*(1-headDown)+.10*headDown
   p.ear=p.ear*(1-headDown)-.09*headDown
   p.tail=p.tail*(1-tuck)+.58*tuck
   if scent then
    local notice=gesture(scentAge,0,.18,.32,.26)
    local ageAtPlant=scent.sniffAt and f.clock-scent.sniffAt or -1
    local sniff=gesture(ageAtPlant,0,.27,.87,.35)
    p.ear+=.28*notice
    if scent.kind=="wild" then
     p.lf-=.20*sniff;p.rf-=.20*sniff
     p.forward-=.10*sniff;p.pitch+=.08*sniff
     p.head+=.22*notice+.18*sniff
     p.tail=p.tail*(1-sniff)-.30*sniff
    elseif scent.kind=="water" then
     local test=gesture(ageAtPlant,.22,.25,.26,.29)
     p.head-=.31*sniff
     p.pitch-=.14*sniff
     p.rf+=.60*test;p.roll-=.10*test
     p.tail+=.32*sniff
    else
     p.ear+=.10*sniff
     p.head+=.18*notice+(-.49+.055*math.sin(ageAtPlant*18))*sniff
     p.pitch-=.13*sniff
     p.tail+=.23*sniff
    end
   end

   if f.noticedAt and not scent then
    local elapsed=f.clock-f.noticedAt
    local ear=gesture(elapsed,0,.1,.56,.32)*f.attention
    local look=gesture(elapsed,.1,.24,.95,.48)*f.attention
    local yaw=math.clamp(math.atan2(-toPlayer.X,-toPlayer.Z),-1.18,1.18)
    p.ear+=.34*ear
    p.look+=(yaw-p.look)*look
    p.head+=(.32-p.head)*look
    p.roll+=.055*look
   end
   if f.landedAt then
    local elapsed=f.clock-f.landedAt
    local brace=gesture(elapsed,0,.08,.085,.31)
    p.ear-=.47*brace
    p.pitch-=.15*brace
    p.lf+=.24*brace;p.rf+=.20*brace
    p.tail-=.37*brace
    p.head+=.19*gesture(elapsed,.12,.16,.23,.34)
   end
  end
  Actors.pose(f.actor,frame,p,1,0)
 end
end
Players.PlayerAdded:Connect(watch)
Players.PlayerRemoving:Connect(unwatch)
for _, player in Players:GetPlayers() do watch(player) end
script.Destroying:Connect(function()
 for _,connection in preferences do connection:Disconnect() end
 for player in roster do unwatch(player) end
end)
