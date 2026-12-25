local Tags=game:GetService("CollectionService")
local Players=game:GetService("Players")
local Actors=require(script.Parent.MeadowActors)
local Score=require(script.Parent.MeadowChoreography)
local Prisms=require(script.Parent.MeadowPrisms)
local Ambient={}
function Ambient.new(folder,fx)
 local player=Players.LocalPlayer;local tracked={};local clock=0
 local self={};local prisms=Prisms.new(folder);local alive=true
 local function watch(m,quiet)
  if not m:IsA("Model") or m.Name~="FieldCompanion" and not m.Name:match("^Wild ") or m:GetAttribute("MeadowVisual") then return end
  tracked[m]={model=m,follow=m.Name=="FieldCompanion",seed=math.random()*5,visible={},seen=quiet==true}
 end
 local function putBack(entry)
  if not entry.actor then return end
  entry.actor.model:Destroy();entry.actor=nil;entry.root=nil
  for p,value in entry.visible do if p.Parent and p.LocalTransparencyModifier==1 then p.LocalTransparencyModifier=value end end
  table.clear(entry.visible)
 end
 local function changed(m)
  local e=tracked[m];if not e then return end
  if e.actor and e.follow and e.feet and workspace.CurrentCamera and (e.feet.Position-workspace.CurrentCamera.CFrame.Position).Magnitude<68 then
   local unit=e.feet.Position+Vector3.yAxis*e.actor.height*.4;local hand=e.hand or e.feet.Position-e.feet.LookVector*2+Vector3.yAxis*2
   local ownerId,companionId=m:GetAttribute("Owner"),m:GetAttribute("Unit")
   local owner=type(ownerId)=="number" and Players:GetPlayerByUserId(ownerId)
   local character=e.character
   local feet,height,species,started=e.feet.Position,e.actor.height,e.actor.species,clock
   -- The instance can disappear when it streams out. Only animate an actual tool state change.
   if owner and character and companionId then task.delay(.1,function()
    if not alive or owner.Character~=character or not character.Parent or owner:GetAttribute("FieldCompanion")==companionId then return end
    prisms:show("recall","Prism",hand,feet,started,.37)
    fx:action("recall",{origin=unit,target=hand,size=height,duration=.37,species=species})
   end) end
  end
  putBack(e);tracked[m]=nil
 end
 local subscriptions={}
 for _,tag in {"VWWild","VWAnimatedCompanion"} do
  table.insert(subscriptions,Tags:GetInstanceAddedSignal(tag):Connect(function(model)
   if model:IsDescendantOf(workspace) and not tracked[model] then watch(model,false) end
  end))
  table.insert(subscriptions,Tags:GetInstanceRemovedSignal(tag):Connect(changed))
  for _,model in Tags:GetTagged(tag) do
   if model:IsDescendantOf(workspace) and not tracked[model] then watch(model,true) end
  end
 end
 function self:step(dt,eye,hiddenWild,hiddenOwners)
  clock+=dt
  local camera=workspace.CurrentCamera
  local who=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
  local motion=player:GetAttribute("VW_motion")~=false
  for m,e in tracked do
   local root=m.PrimaryPart
   if not root or not root:IsDescendantOf(m) or not root:GetAttribute("VWStaticRoot") then putBack(e);continue end
   if e.root and e.root~=root then putBack(e) end
   local enc=root:FindFirstChild("Encounter")
   local conceal=enc and hiddenWild[enc:GetAttribute("EncounterId")] or e.follow and hiddenOwners[m:GetAttribute("Owner")]
   local pos=root.CFrame.Position;local dist=(pos-eye).Magnitude
   if dist>88 then putBack(e);e.seen=true;continue end
   if clock<(e.next or 0)then continue end
   -- 2026-12-01: near / on-screen creatures pose EVERY frame like Fox (was 24 / 13 / 7 fps = choppy)
   local interval=dist<45 and 0 or dist<70 and 1/30 or 1/12
   if dist>37 and camera then
    local _,onScreen=camera:WorldToViewportPoint(pos)
    if not onScreen then interval=math.max(interval,.25) end
   end
   e.next=clock+interval
   local a=e.actor
   if not a then
    local id=m:GetAttribute("Species") or root:GetAttribute("Species")
    a=id and Actors.new(id,folder);if not a then continue end;e.actor=a;e.root=root;e.start=clock;e.last=clock;e.previous=pos
    if e.follow then e.character=m.Parent end
    for _,part in m:GetDescendants() do if part:IsA("BasePart") and part.Transparency<.98 then e.visible[part]=part.LocalTransparencyModifier;part.LocalTransparencyModifier=1 end end
    if e.follow and not conceal and not e.seen then
     local surface=pos-Vector3.yAxis*a.height*.5
     local palm=m.Parent and (m.Parent:FindFirstChild("RightHand") or m.Parent:FindFirstChild("Right Arm"))
     local hand=palm and palm.Position or pos+root.CFrame.RightVector*2;local bed=surface+root.CFrame.RightVector*.45+Vector3.yAxis*.5
     prisms:show("summon","Prism",hand,bed,clock,.53)
     fx:action("summon",{origin=bed,target=surface+Vector3.yAxis*a.height*.40,size=a.height,duration=.53,species=id})
    elseif e.seen then e.start=clock-1
    end
    e.seen=true
   end
   local elapsed=math.max(.01,clock-e.last);local velocity=(pos-e.previous)/elapsed;e.previous=pos;e.last=clock
   local flat=Vector3.new(velocity.X,0,velocity.Z);local moving=math.clamp(flat.Magnitude/10,0,1)
   local heading=root.CFrame.LookVector;heading=Vector3.new(heading.X,0,heading.Z)
   if heading.Magnitude<.05 then heading=Vector3.new(0,0,-1)else heading=heading.Unit end
   local foot=pos-Vector3.yAxis*a.height*.5
   if e.follow then
    local owner=m.Parent;local hrp=owner and owner:FindFirstChild("HumanoidRootPart")
    if hrp then
     local palm=owner:FindFirstChild("RightHand") or owner:FindFirstChild("Right Arm");e.hand=palm and palm.Position or hrp.Position+Vector3.yAxis
     local hr=hrp.CFrame;local desired=hr:PointToWorldSpace(Vector3.new(a.width*.48+2,0,2.5))
     foot=Vector3.new(desired.X,foot.Y,desired.Z)
     if not e.lastRay or clock-e.lastRay>.15 then
      local params=e.floorRay
      if not params then params=RaycastParams.new();params.FilterDescendantsInstances={owner,folder};params.RespectCanCollide=true;e.floorRay=params end
      local hit=workspace:Raycast(foot+Vector3.yAxis*4,-Vector3.yAxis*10,params);e.floor=hit and hit.Normal.Y>.45 and hit.Position.Y or nil;e.lastRay=clock
     end
     if e.floor then foot=Vector3.new(foot.X,e.floor,foot.Z)end
     if e.feet and (e.feet.Position-foot).Magnitude<12 then
      local step=foot-e.feet.Position;local lateral=Vector3.new(step.X,0,step.Z)
      foot=e.feet.Position:Lerp(foot,1-math.exp(-elapsed*5.5));if lateral.Magnitude>.28 then heading=lateral.Unit end
      moving=math.clamp(lateral.Magnitude*.43,0,1)
     end
    end
   end
   if not e.follow then
    if e.smoothFoot and (e.smoothFoot-foot).Magnitude<8 then foot=e.smoothFoot:Lerp(foot,1-math.exp(-elapsed*14)) end
    e.smoothFoot=foot
   end
   local goal=CFrame.lookAt(foot,foot+heading)
   if e.feet then goal=e.feet.Rotation:Lerp(goal.Rotation,1-math.exp(-elapsed*7))+foot end
   e.feet=goal;local look=0
   if who and (who.Position-foot).Magnitude<15 then local v=goal:PointToObjectSpace(who.Position);look=math.clamp(math.atan2(-v.X,-v.Z),-.95,.95) end
   local p=Score.idle(a.species,motion and clock+e.seed or .65,motion and moving or 0,"field",motion and look or 0)
   local u=(clock-e.start)/.53;if e.follow and motion then Score.reaction(p,a.species,"greet",u)end
   a.groundY=foot.Y;Actors.pose(a,goal,p,e.follow and ((motion and .20 or .8)+Score.ease(u)*(motion and .80 or .20)) or 1,conceal and 1 or 0)
  end
  prisms:step(clock,motion)
 end
 function self:destroy()alive=false;for _,connection in subscriptions do connection:Disconnect() end;for _,e in tracked do putBack(e)end;table.clear(tracked);prisms:clear() end
 return self
end
return Ambient
