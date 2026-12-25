local Run=game:GetService("RunService")
local Players=game:GetService("Players")
local Tags=game:GetService("CollectionService")
local states={}
local cfg=script:GetAttributes()
local interest=require(script.AmbientInterest).new()
local terrain=RaycastParams.new()
terrain.FilterType=Enum.RaycastFilterType.Include
terrain.FilterDescendantsInstances={workspace.Terrain}
local directions={Vector3.zero,Vector3.xAxis,-Vector3.xAxis,Vector3.zAxis,-Vector3.zAxis}
local limbNames={"HaunchL","HaunchR","ForepawL","ForepawR"}
script.AttributeChanged:Connect(function(k)
 cfg[k]=script:GetAttribute(k)
 if k=="ActivationDistance" or k=="DormantDistance" then
  for _,s in states do interest:setRange(s,cfg.ActivationDistance,cfg.DormantDistance) end
 end
end)
local function water(s,p)
 local r=workspace:Raycast(Vector3.new(p.X,s.level+5,p.Z),Vector3.new(0,-15,0),s.terrain)
 return r and r.Material==Enum.Material.Water and math.abs(r.Position.Y-s.level)<1.2 and r.Position.Y
end
local function valid(s,a,b,mode,h)
 local radius=s.radius+cfg.ShoreMargin
 local delta=b-a
 local steps=math.max(1,math.ceil(delta.Magnitude/math.min(1.5,radius)))
 for i=0,steps do
 local t=i/steps local p=a:Lerp(b,t)
 for _,v in directions do if not water(s,p+v*radius) then return false end end
 end
 local bottom=s.level-cfg.SwimDepth*s.scale-(mode=="Dive" and 2*s.scale or 0)
 local top=s.level+3.9*s.scale+h
 local box=Vector3.new(radius*2,top-bottom,radius*2)
 local overlaps=workspace:GetPartBoundsInBox(CFrame.new(a.X,(bottom+top)/2,a.Z),box,s.overlap)
 if #overlaps>0 then return false end
 local hit=delta.Magnitude>.01 and workspace:Blockcast(CFrame.new(a.X,(bottom+top)/2,a.Z),box,delta,s.solid)
 if hit then return false end
 for i=0,steps do local p=a:Lerp(b,i/steps) local r=workspace:Raycast(Vector3.new(p.X,top,p.Z),Vector3.new(0,bottom-top,0),s.solid) if r then return false end end
 return true
end
local function register(m)
 if states[m] or not m:GetAttribute("AmbientPondFrog") then return end
 local root=m:FindFirstChild("Root") local js=m:FindFirstChild("Joints") if not root or not js then return end
 local rp=terrain
 local home=root.Position local r=workspace:Raycast(home+Vector3.yAxis*6,-Vector3.yAxis*20,rp)
 local scale=(m.Body:FindFirstChild("Pear-shaped back") and m.Body["Pear-shaped back"].Size.X/2.8) or m:GetScale()
 local s={m=m,root=root,home=home,pos=home,level=r and r.Position.Y or home.Y,scale=scale,radius=2.1*scale,terrain=rp,rand=Random.new(),timer=0,next=0,mode="Rest",yaw=0,rest={},phase=math.random()*6}
 s.overlap=OverlapParams.new() s.overlap.FilterDescendantsInstances={m,workspace.Terrain} s.overlap.RespectCanCollide=true s.overlap.MaxParts=1
 s.solid=RaycastParams.new() s.solid.IgnoreWater=true s.solid.RespectCanCollide=true s.solid.FilterDescendantsInstances={m}
 for _,j in js:GetChildren() do s.rest[j.Name]=j.C0 end
 s.duration=s.rand:NextNumber(cfg.RestMin,cfg.RestMax)
 s.wakeOffset=s.rand:NextNumber(0,.2)
 states[m]=s
 interest:setRange(s,cfg.ActivationDistance,cfg.DormantDistance)
 interest:move(s,home)
end
-- Authored frogs are top-level. Tag nested frogs to include them at startup.
local function registerFrog(model)
 if model:IsA("Model") and model.Name=="Puddlewink" and model:IsDescendantOf(workspace) then
  register(model)
 end
end
workspace.DescendantAdded:Connect(function(model)
 if model:IsA("Model") and model.Name=="Puddlewink" then task.defer(registerFrog,model) end
end)
workspace.DescendantRemoving:Connect(function(model)
 local state=states[model]
 if state then states[model]=nil interest:remove(state) end
end)
Tags:GetInstanceAddedSignal("AmbientPondFrog"):Connect(registerFrog)
for _,model in Tags:GetTagged("AmbientPondFrog") do registerFrog(model) end
for _,model in workspace:GetChildren() do registerFrog(model) end
local function effect(s,n)
 local at=s.root:FindFirstChild("Landing") local e=at and at:FindFirstChild("Splash") if not e then return end
 local marker=s.m.Body:FindFirstChild("Waterline")
 if not marker then marker=Instance.new("Attachment",s.m.Body) marker.Name="Waterline" local clone=e:Clone() clone.Parent=marker end
 marker.WorldPosition=Vector3.new(s.pos.X,s.level+.06,s.pos.Z)
 marker.Splash:Emit(math.max(1,math.round(n*cfg.SplashIntensity)))
end
local function surfaceFX(s,bubble)
 local part=Instance.new("Part") part.Name=bubble and "Dive bubble" or "Pond ripple" part.Anchored=true part.CanQuery=false part.CanTouch=false part.CanCollide=false part.CastShadow=false part.Transparency=1
 local k=s.scale part.Size=Vector3.new(.32,.025,.32)*k part.Position=Vector3.new(s.pos.X,s.level+.04,s.pos.Z) part.Parent=s.m
 local tween=game:GetService("TweenService")
 if bubble then
 part.Shape=Enum.PartType.Ball part.Size=Vector3.one*.18*k part.Material=Enum.Material.Glass part.Color=Color3.fromRGB(155,231,241) part.Transparency=.4 part.Position-=Vector3.yAxis*.7*k
 tween:Create(part,TweenInfo.new(.8),{Position=part.Position+Vector3.yAxis*.85*k,Transparency=1}):Play()
 else
 local gui=Instance.new("SurfaceGui",part) gui.Face=Enum.NormalId.Top gui.CanvasSize=Vector2.new(128,128) gui.LightInfluence=.4
 local ring=Instance.new("Frame",gui) ring.Size=UDim2.fromScale(.90,.90) ring.Position=UDim2.fromScale(.05,.05) ring.BackgroundTransparency=1
 local corner=Instance.new("UICorner",ring) corner.CornerRadius=UDim.new(.5,0)
 local stroke=Instance.new("UIStroke",ring) stroke.Color=Color3.fromRGB(189,238,243) stroke.Transparency=.4 stroke.Thickness=3
 tween:Create(part,TweenInfo.new(1.1),{Size=Vector3.new(3,.025,3)*k}):Play()
 tween:Create(stroke,TweenInfo.new(1.1),{Transparency=1}):Play()
 end
 game:GetService("Debris"):AddItem(part,1.2)
end
local function tickFrog(s,now,near)
 local dt=math.min(now-(s.last or now),.2) s.last=now
 s.next=now+(near and cfg.NearInterval or cfg.FarInterval)
 local rng=s.rand local js=s.m.Joints
 if near and s.action and now>(s.fxAt or 0) then surfaceFX(s,s.mode=='Dive') s.fxAt=now+(s.mode=='Rest' and 3 or .85) end
 s.timer+=dt local t=math.clamp(s.timer/s.duration,0,1) local smooth=t*t*(3-2*t)
 local offset,leg,pitch=0,0,0
 if s.mode=="Rest" then
 offset=.05*math.sin(now*2+s.phase)*s.scale
 if t>=1 then
 local angle=rng:NextNumber(-math.pi,math.pi) local jump=rng:NextNumber()<cfg.JumpChance
 local d=rng:NextNumber(cfg.MinDistance,cfg.MaxDistance)*s.scale local dir=Vector3.new(math.sin(angle),0,math.cos(angle))
 local b=s.pos+dir*d local mode=jump and "Hop" or rng:NextNumber()<cfg.DiveChance and "Dive" or "Swim"
 local h=jump and rng:NextNumber(cfg.MinHeight,cfg.MaxHeight)*s.scale or 0
 if (b-s.home).Magnitude<cfg.RoamRadius*s.scale and valid(s,s.pos,b,mode,h) then
 s.a=s.pos s.b=b s.action=mode s.h=h s.from=s.yaw local localDir=s.root.CFrame:VectorToObjectSpace(dir) local desired=math.atan2(localDir.X,localDir.Z) s.turn=(desired-s.yaw+math.pi)%(2*math.pi)-math.pi s.mode="Turn" s.duration=.4+math.abs(s.turn)*.28
 else s.duration=rng:NextNumber(.7,1.8) end s.timer=0 end
 elseif s.mode=="Turn" then s.yaw=s.from+s.turn*smooth if t>=1 then s.mode=s.action s.timer=0 s.duration=s.mode=="Hop" and .95 or (s.b-s.a).Magnitude/(cfg.SwimSpeed*s.scale) end
 else
 local f=smooth
 if s.mode=="Hop" then local flight=math.clamp((t-.2)/.63,0,1) f=flight*flight*(3-2*flight) local arc=4*flight*(1-flight)
 offset=s.h*arc-.14*s.scale*(t<.2 and math.sin(math.pi*t/.2) or t>.83 and math.sin(math.pi*(t-.83)/.17) or 0) leg=-28*arc pitch=-9*arc
 else leg=18*math.sin(t*math.pi*6)*math.sin(math.pi*t) offset=.07*s.scale*math.sin(t*math.pi*6) if s.mode=="Dive" then offset-=2*s.scale*math.sin(math.pi*t)^2 pitch=12*math.sin(2*math.pi*t) end end
 s.pos=s.a:Lerp(s.b,f)
 interest:move(s,s.pos)
 if t>=1 then if near then effect(s,s.mode=="Hop" and 10 or 3) end s.mode="Rest" s.duration=rng:NextNumber(cfg.RestMin,cfg.RestMax) s.timer=0 end
 end
 if s.action then s.settle=math.min(1,(s.settle or 0)+dt) end
 local y=s.home.Y+((s.level-cfg.SwimDepth*s.scale)-s.home.Y)*(s.settle or 0)+offset
 local v=s.root.CFrame:VectorToObjectSpace(Vector3.new(s.pos.X,y,s.pos.Z)-s.home)
 js.Body.C0=CFrame.new(v)*s.rest.Body*CFrame.Angles(0,s.yaw,0)*CFrame.Angles(math.rad(pitch),0,0)
 js.Head.C0=s.rest.Head*CFrame.Angles(0,math.rad(5*math.sin(now*.9+s.phase)),0)
 for _,n in limbNames do js[n].C0=s.rest[n]*CFrame.Angles(math.rad(leg*(n:sub(1,1)=="H" and 1 or -.45)),0,0) end
end
local Fish=require(script.ReefSwimming)
local playerPositions={}
local refreshAt=0
Run.Heartbeat:Connect(function()
 local now=os.clock()
 if now>=refreshAt then
  refreshAt=now+.25
  table.clear(playerPositions)
  for _,player in Players:GetPlayers() do
   local character=player.Character
   local root=character and character.PrimaryPart
   if root then table.insert(playerPositions,root.Position) end
  end
  Fish.refreshInterest(now,playerPositions)
  interest:refresh(playerPositions,now)
 end
 Fish.step(now)
 for state,near in interest.active do
  if now>=state.next then tickFrog(state,now,near) end
 end
end)
