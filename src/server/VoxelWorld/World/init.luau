local Tags=game:GetService("CollectionService")
local RS=game:GetService("ReplicatedStorage")
local Players=game:GetService("Players")
local ServerStorage=game:GetService("ServerStorage")
local CreatureModels=require(script.Parent.CreatureModels)
local C=require(script.Parent.Content)
local Rig=require(script.Parent.Rig)
local W={plots={},vaults={},mounts={},wild={},claims={},traveling={}}
local origin=Vector3.new(0,0.65,0)
local function part(parent,name,size,cf,color)
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color;p.Anchored=true;p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth;p.Parent=parent;return p
end
local function prompt(parent,action,name)
 local p=Instance.new("ProximityPrompt")
 p.Style=Enum.ProximityPromptStyle.Custom
 Tags:AddTag(p,"MeadowInteract")
 p.ActionText=action;p.ObjectText=name;p.RequiresLineOfSight=false;p.Parent=parent
 return p
end
local stationModels={Trade="Exchange",Heal="Infirmary",Shop="Outfitter",Craft="Workbench",Gather="Harvest",Quest="Survey",Breed="Nursery",Puzzle="Vault",Storage="Archive",Scout="Scout",Warden="Warden",Champion="Champion"}
local function stationTemplate(tag)
 local name=stationModels[tag]
 local bank=ServerStorage:FindFirstChild("VoxelFieldStations")
 local template=name and bank and bank:FindFirstChild(name)
 return template and template:IsA("Model") and template or nil
end
local function placeEquipment(model, ground)
 local bounds, size = model:GetBoundingBox()
 local foot = bounds * CFrame.new(0, -size.Y / 2, 0)
 model:PivotTo(ground * foot:ToObjectSpace(model:GetPivot()))
end
local function hasEquipment(marker)
 for _,piece in marker:GetDescendants() do
  if piece:IsA("Model") or piece:IsA("BasePart") or piece:GetAttribute("ServiceInstrument") then return true end
  if piece:IsA("Attachment") and (piece:GetAttribute("ServiceRole")=="Anchor" or piece.Name:match("^ServiceSocket%d+$")) then return true end
 end
 return false
end
local function marker(name,x,z,tag,site,face)
 local p=part(site and W.habitats or W.folder,name,Vector3.new(5,1,5),CFrame.new(site or origin+Vector3.new(x,0,z)),Color3.fromRGB(86,143,125))
 local source=stationTemplate(tag)
 if source then
  p.Transparency=1;p.CanCollide=false;p.CanQuery=false
  local display=source:Clone();display.Name=name.." equipment";local at=p.Position-Vector3.yAxis*.5;local toward=face and Vector3.new(face.X,at.Y,face.Z) or Vector3.new(origin.X,at.Y,origin.Z);placeEquipment(display,CFrame.lookAt(at,toward));display.Parent=p
 end
 p:SetAttribute("Station",tag);p:SetAttribute("StationId",game.HttpService:GenerateGUID(false));Tags:AddTag(p,"VWStation")
 if tag=="Meadow" or tag=="Ridge" then p.Transparency=1;p.CanCollide=false;p.CanQuery=false end
 prompt(p,({Heal="Restore party",Shop="Browse",Storage="Open storage",Trade="Exchange",Gather="Harvest",Meadow="Encounter",Ridge="Encounter",Scout="Challenge",Warden="Challenge",Champion="Challenge"})[tag] or "Interact",name)
 return p
end
local missingWildModels={}
local function wildModel(species)
 local template=CreatureModels.resolve(species)
 if template then return CreatureModels.clone(template) end
 if not missingWildModels[species] then
  missingWildModels[species]=true
  warn("[VoxelWorld] Missing wild model for "..species..". Using a placeholder.")
 end
 local model=Instance.new("Model")
 local body=Instance.new("Part")
 body.Name="Body"
 body.Size=Vector3.new(2,2,2)
 body.Color=Color3.fromRGB(152,145,136)
 body.Anchored=true
 body.Parent=model
 return model
end
local function wild(marker,zone)
 local rows=C.zones[zone];local total=0 for _,r in rows do total+=r[2] end
 local roll=math.random(total);local e=rows[1]
 for _,r in rows do roll-=r[2];if roll<=0 then e=r;break end end
 local model=wildModel(e[1])
 model.Name="Wild "..e[1]
 local bb,size=model:GetBoundingBox()
 local ray=RaycastParams.new();ray.RespectCanCollide=true;ray.FilterDescendantsInstances={marker,model}
 local hit=workspace:Raycast(marker.Position+Vector3.yAxis*2,-Vector3.yAxis*8,ray)
 local floor=hit and hit.Position or marker.Position
 model:PivotTo(model:GetPivot()+(floor+Vector3.yAxis*size.Y/2-bb.Position))
 local root=Rig.prepare(model)
 local level=math.random(e[3],e[4])
 local template=marker:FindFirstChildOfClass("ProximityPrompt")
 local joint=Instance.new("Attachment");joint.Name="Encounter";joint:SetAttribute("Station",zone);joint.Parent=root
 local key=game.HttpService:GenerateGUID(false);joint:SetAttribute("EncounterId",key)
 local rare=math.random(32)==1
 local title=(rare and "✦ " or "")..e[1].."  ·  Lv "..level
 local pr=prompt(joint,"Encounter",title)
 if template then
  pr.MaxActivationDistance=template.MaxActivationDistance;pr.HoldDuration=template.HoldDuration
  pr.KeyboardKeyCode=template.KeyboardKeyCode;pr.GamepadKeyCode=template.GamepadKeyCode
  template.Enabled=false
 end
 local nature=(C.dispositions[e[1]] or {"calm"})[1]
 model:SetAttribute("Rare",rare);root:SetAttribute("Rare",rare);root:SetAttribute("Species",e[1])
 model:SetAttribute("Temperament",nature)
 W.wild[marker]={id=key,species=e[1],level=level,rare=rare,model=model,rest=root.CFrame,height=size.Y*.5,width=math.max(size.X,size.Z),nature=nature}
 Tags:AddTag(model,"VWWild")
 model.Parent=W.folder
end
-- Runtime stations use the village fountain and ruins as landmarks. Only stand
-- a station where its complete footprint is dry, level, and free of map geometry.
local placementShifts={Vector2.zero}
for _,radius in {4,8,12,18,24,32} do
 for _,direction in {Vector2.xAxis,Vector2.yAxis,-Vector2.xAxis,-Vector2.yAxis,Vector2.one,Vector2.new(-1,1),-Vector2.one,Vector2.new(1,-1)} do
  table.insert(placementShifts,direction*radius)
 end
end

local function villageServices()
 local function landmark(name,reference,anchorTag)
  for _,anchor in Tags:GetTagged(anchorTag) do
   if anchor:IsDescendantOf(workspace) and (anchor:IsA("BasePart") or anchor:IsA("Model")) then return anchor:GetPivot().Position end
  end
  local best,limit=nil,90
  for _,obj in workspace:GetChildren() do
   if obj.Name==name and (obj:IsA("Model") or obj:IsA("BasePart")) then
    local pos=obj:GetPivot().Position;local d=(pos-reference).Magnitude
    if d<limit then best=pos;limit=d end
   end
  end
  return best
 end
 local village=landmark("VW_CrystalFountain",Vector3.new(-50,6,353),"VWMeadowAnchor")
 local ridge=landmark("VW_BrokenRuins",Vector3.new(-131,15,326),"VWRidgeAnchor")
 if not village then return true end
 if not W.habitats then W.habitats=Instance.new("Folder");W.habitats.Name="Village field services";W.habitats.Parent=W.folder end
 local ray=RaycastParams.new();ray.RespectCanCollide=true;ray.FilterDescendantsInstances={W.folder}
 local overlap=OverlapParams.new();overlap.RespectCanCollide=true;overlap.FilterDescendantsInstances={W.folder}
 local occupied={}
 for _,marker in W.habitats:GetChildren() do if marker:IsA("BasePart") then table.insert(occupied,marker.Position) end end
 for _,at in W.arrivals or {} do table.insert(occupied,at) end
 local complete=true
 local externalStations=Tags:GetTagged("VWStation")
 local function freeFoot(center,dx,dz,radius)
  for _,shift in placementShifts do
   local point=center+Vector3.new(dx+shift.X,0,dz+shift.Y)
   local floor=workspace:Raycast(point+Vector3.yAxis*9,-Vector3.yAxis*22,ray)
   if not floor or floor.Normal.Y<.94 or floor.Material==Enum.Material.Water or math.abs(floor.Position.Y-center.Y)>12 then continue end
   local safe=true;local p=floor.Position
   for _,v in {Vector2.new(-1,-1),Vector2.new(-1,1),Vector2.new(1,-1),Vector2.new(1,1)} do
    local foot=workspace:Raycast(p+Vector3.new(v.X*radius,2,v.Y*radius),-Vector3.yAxis*5,ray)
    if not foot or foot.Material==Enum.Material.Water or math.abs(foot.Position.Y-p.Y)>.48 then safe=false;break end
   end
   for _,other in occupied do if (p-other).Magnitude<11 then safe=false;break end end
   if safe and #workspace:GetPartBoundsInBox(CFrame.new(p+Vector3.yAxis*3),Vector3.new(radius*2,4.8,radius*2),overlap)==0 then table.insert(occupied,p);return p end
  end
 end
 W.arrivals=W.arrivals or {}
 for _,row in {
  {"Meadow arrival","arrival",village,0,14},{"Infirmary","Heal",village,-14,20},
  {"Archive","Storage",village,-27,18},{"Exchange","Trade",village,-27,34},
  {"Nursery","Breed",village,16,22},{"Outfitter","Shop",village,0,32},
  {"Workshop","Craft",village,-14,34},{"Survey board","Quest",village,15,36},
  {"Scout","Scout",village,28,22},{"Reed bed","Gather",village,28,38},
  {"Meadow habitat","Meadow",village,-37,57},{"Meadow thicket","Meadow",village,-9,62},{"Meadow brook","Meadow",village,15,81},{"Meadow verge","Meadow",village,-50,76},
  {"Ridge arrival","ridgeArrival",ridge,15,1},{"Ridge nest","Ridge",ridge,28,6},
  {"Ridge lookout","Ridge",ridge,35,19},{"Ridge hollow","Ridge",ridge,13,-24},{"Vault seal","Puzzle",ridge,-34,22},
  {"Vault keeper","Warden",ridge,-14,11},{"Championship","Champion",ridge,-19,-6}
 } do
  local name,tag,center=row[1],row[2],row[3]
  if not center or W.habitats:FindFirstChild(name) or tag=="arrival" and W.arrivals.Meadow or tag=="ridgeArrival" and W.arrivals.Ridge then continue end
  local exists=false
  for _,external in externalStations do
   if external:IsA("BasePart") and external:IsDescendantOf(workspace) and not external:IsDescendantOf(W.folder) and external:GetAttribute("Station")==tag and (external.Position-(center+Vector3.new(row[4],0,row[5]))).Magnitude<25 then exists=true;break end
  end
  if exists then continue end
  local pos=freeFoot(center,row[4],row[5],(C.zones[tag] or tag=="arrival" or tag=="ridgeArrival") and 2 or 4)
  if pos then
   if tag=="arrival" or tag=="ridgeArrival" then W.arrivals[tag=="arrival" and "Meadow" or "Ridge"]=pos+Vector3.yAxis*3.7
   else
    local p=marker(name,0,0,tag,pos+Vector3.yAxis*.5,center)
    if C.zones[tag] then wild(p,tag) end
   end
  else complete=false end
 end
 return complete
end
function W.ensureCamp()
 if W.campReady then return end
 W.campReady=true
 part(W.folder,"Field camp",Vector3.new(150,2,100),CFrame.new(origin-Vector3.new(0,1.5,0)),Color3.fromRGB(130,159,96))
 if not workspace:FindFirstChildWhichIsA("SpawnLocation",true) then
  local spawn=Instance.new("SpawnLocation");spawn.Name="Field camp arrival";spawn.Anchored=true;spawn.CanCollide=false;spawn.CanTouch=false;spawn.CanQuery=false;spawn.Transparency=1;spawn.Neutral=true;spawn.Duration=0;spawn.Size=Vector3.new(5,1,5);spawn.CFrame=CFrame.new(origin+Vector3.new(1,1,3));spawn.Parent=W.folder;W.fallbackSpawn=spawn
 end
 part(W.folder,"Water course",Vector3.new(140,.35,12),CFrame.new(origin+Vector3.new(0,-.18,35)),Color3.fromRGB(60,150,178)):AddTag("VWWater")
 for _,s in {{"Infirmary",-12,0,"Heal"},{"Outfitter",0,-12,"Shop"},{"Archive",-22,-12,"Storage"},{"Exchange",-39,22,"Trade"},{"Workshop",12,-12,"Craft"},{"Reed bed",22,0,"Gather"},{"Vault seal",38,-10,"Puzzle"},{"Nursery",-20,12,"Breed"},{"Survey board",-12,-12,"Quest"}} do marker(table.unpack(s)) end
 for i,d in {{"Meadow",-32,-12},{"Meadow",-32,6},{"Ridge",46,16}} do local p=marker(d[1].." wild "..i,d[2],d[3],d[1]);wild(p,d[1]) end
end

function W.init()
 W.folder=Instance.new("Folder");W.folder.Name="VW_Backend_Test_Area";W.folder.Parent=workspace
 local function bindExternal(p)
  if not p:IsA("BasePart") or not p:IsDescendantOf(workspace) or p:IsDescendantOf(W.folder) then return end
  local tag=p:GetAttribute("Station");if not tag then return end
  if not p:GetAttribute("StationId") then p:SetAttribute("StationId",game.HttpService:GenerateGUID(false)) end
  local existing=p:FindFirstChildOfClass("ProximityPrompt")
  if existing then
   existing.Style=Enum.ProximityPromptStyle.Custom
   Tags:AddTag(existing,"MeadowInteract")
  else
   prompt(p,C.zones[tag] and "Encounter" or "Interact",p.Name)
  end
  if C.zones[tag] then
   if not W.wild[p] then wild(p,tag) end
  elseif (tag=="Heal" or tag=="Breed" or tag=="Storage" or tag=="Trade") and not hasEquipment(p) then
   -- A bare service marker can still use the baked, static station model.
   local source=stationTemplate(tag)
   if source then
    local socket=p:FindFirstChild("ServiceMount")
    local ground=socket and socket:IsA("Attachment") and socket.WorldCFrame or p.CFrame*CFrame.new(0,p.Size.Y*.5,0)
    local model=source:Clone();model.Name=source.Name.." equipment";model:PivotTo(ground);model.Parent=p
   end
  end
 end
 require(script.StationLifecycle)(Tags, "VWStation", workspace, bindExternal, function(marker)
  local encounter = W.wild[marker]
  W.wild[marker] = nil
  W.claims[marker] = nil
  if encounter then encounter.model:Destroy() end
 end)
 if not villageServices() then
  -- Imported Terrain regions can become raycastable a few physics frames after PasteRegion.
  task.spawn(function()for _,delayTime in {.8,2,4} do task.wait(delayTime);if villageServices() then break end end end)
 end
 local spawn=workspace:FindFirstChildWhichIsA("SpawnLocation",true)
 if not spawn or not W.habitats or (spawn.Position-origin).Magnitude<180 then W.ensureCamp() end
end
function W.prepareNearbyCamp(pl)
 if W.campReady then return end
 local root=W.root(pl)
 if root and (root.Position-origin).Magnitude<180 then W.ensureCamp() end
end
function W.root(pl) return pl.Character and pl.Character:FindFirstChild("HumanoidRootPart") end
function W.nearest(pl,tag,encounterId)
 local r=assert(W.root(pl),"Character unavailable")
 local best,dist=nil,16
 for _,p in Tags:GetTagged("VWStation") do if p:IsA("BasePart") and p:IsDescendantOf(workspace) and p:GetAttribute("Station")==tag and (not p:GetAttribute("Owner") or p:GetAttribute("Owner")==pl.UserId) then
  local wild=W.wild[p]
  if encounterId and (wild and wild.id or p:GetAttribute("StationId"))~=encounterId then continue end
  local at=wild and wild.model.PrimaryPart and wild.model.PrimaryPart.Position or p.Position
  local d=(r.Position-at).Magnitude;if d<dist then best=p;dist=d end
 end end
 return assert(best,"Walk closer to "..tag)
end
local function moveCharacter(pl,root,frame)
 assert(not W.traveling[pl],"Already traveling")
 if workspace.StreamingEnabled and (root.Position-frame.Position).Magnitude>90 then
  W.traveling[pl]=true
  local ok,err=pcall(pl.RequestStreamAroundAsync,pl,frame.Position,3)
  W.traveling[pl]=nil
  if not ok then warn("Voxel destination stream request failed: "..tostring(err)) end
 end
 local character=pl.Character
 local humanoid=character and character:FindFirstChildOfClass("Humanoid")
 assert(pl.Parent==Players and root.Parent==character and W.root(pl)==root
  and humanoid and humanoid.Health>0,"Character changed; retry travel")
 root.CFrame=frame
end
function W.travel(pl,to)
 local r=assert(W.root(pl),"Character unavailable");local pos=origin+Vector3.new(0,4,0)
 local returnFrame=to~="Return" and (r.Position-origin).Magnitude>200 and not W.vaults[pl] and r.CFrame
 if to=="Ridge" then pos=origin+Vector3.new(42,4,14) elseif to=="Home" then pos=W.plot(pl).base.Position+Vector3.new(0,4,0) elseif to=="Return" then local sp=workspace:FindFirstChildWhichIsA("SpawnLocation",true);local saved=W.returns and W.returns[pl];pos=saved and saved.Position or sp and sp.Position+Vector3.yAxis*5 or origin+Vector3.new(0,4,4) end
 if W.arrivals and W.arrivals[to] and not (W.testCamp and W.testCamp(pl)) then pos=W.arrivals[to] end
 for _,point in Tags:GetTagged("VWTravelPoint") do
  if point:IsDescendantOf(workspace) and not (W.testCamp and W.testCamp(pl)) and point:IsA("BasePart") and point:GetAttribute("Destination")==to and (to=="Meadow" or to=="Ridge") then pos=point.Position+Vector3.new(0,4,0);break end
 end
 if to=="Home" or (pos-origin).Magnitude<95 then W.ensureCamp() end
 moveCharacter(pl,r,CFrame.new(pos))
 if returnFrame then
  W.returns=W.returns or {}
  W.returns[pl]=returnFrame
 end
 pl:SetAttribute("FieldDestination",to)
end
function W.plot(pl)
 if W.plots[pl] then return W.plots[pl] end
 local n=0;local used={} for _,r in W.plots do used[r.n]=true end while used[n] do n+=1 end
 local f=Instance.new("Folder");f.Name="Plot_"..pl.UserId;f.Parent=W.folder
 local base=part(f,"Homestead",Vector3.new(14,1,14),CFrame.new(origin+Vector3.new(-63+(n%8)*16,0,-40-math.floor(n/8)*17)),Color3.fromRGB(172,150,113))
 W.plots[pl]={base=base,n=n,f=f};return W.plots[pl]
end
local function furnitureTemplate(bank, item)
 if not bank then return nil end
 local furniture=game.ServerStorage.PresentationPackages.InventoryModels
 local template=type(item)=="string" and (furniture:FindFirstChild(item) or bank:FindFirstChild(item) or game.ServerStorage.VoxelFieldItems:FindFirstChild(item))
 if template and template:IsA("Model") then return template end
 local stool=furniture:FindFirstChild("Stool")
 return stool and stool:IsA("Model") and stool or nil
end

function W.showPlot(pl,p)
 local plot=W.plot(pl)
 local placed=plot.furniture or {}
 plot.furniture=placed
 for slot,visual in placed do
  if not p.furniture[slot] or visual.model.Parent~=plot.f then
   if visual.model.Parent==plot.f then visual.model:Destroy() end
   placed[slot]=nil
  end
 end
 local bank=game.ServerStorage.PresentationPackages.Prisms
 for slot,item in p.furniture do
  local template=furnitureTemplate(bank,item)
  local previous=placed[slot]
  if template and (not previous or previous.template~=template) then
   local index=tonumber(slot)
   if index and index%1==0 and index>=1 and index<=9 then
    local n=index-1
    local pos=plot.base.Position+Vector3.new((n%3-1)*3,.5,(math.floor(n/3)-1)*3)
    local model=template:Clone()
    placeEquipment(model,CFrame.new(pos))
    model.Parent=plot.f
    if previous then previous.model:Destroy() end
    placed[slot]={model=model,template=template}
   end
  end
 end
 if p.farm.ready then
  if not plot.crop or plot.crop.Parent~=plot.f then
   plot.crop=part(plot.f,"Crop",Vector3.new(1.5,2,1.5),plot.base.CFrame*CFrame.new(5,1.5,5),Color3.fromRGB(109,192,78))
  end
 elseif plot.crop then
  if plot.crop.Parent==plot.f then plot.crop:Destroy() end
  plot.crop=nil
 end
end
function W.enterVault(pl)
 local room=W.vaults[pl]
 if not room then
  local index=W.plot(pl).n
  room=Instance.new("Folder");room.Name="Vault_"..pl.UserId;room.Parent=W.folder
  local pos=origin+Vector3.new(index*36,0,-130)
  part(room,"Floor",Vector3.new(26,2,26),CFrame.new(pos),Color3.fromRGB(77,85,112))
  for _,x in {-12,12} do for _,z in {-12,12} do
   part(room,"Crystal pier",Vector3.new(2,7,2),CFrame.new(pos+Vector3.new(x,4,z)),Color3.fromRGB(119,99,161))
  end end
  local seal=part(room,"Keeper",Vector3.new(4,2,4),CFrame.new(pos+Vector3.new(0,2,-7)),Color3.fromRGB(118,91,164))
  seal:SetAttribute("Station","Warden");seal:SetAttribute("Owner",pl.UserId);Tags:AddTag(seal,"VWStation")
  prompt(seal,"Challenge","Vault keeper");W.vaults[pl]=room
 end
 local r=assert(W.root(pl),"Character unavailable")
 moveCharacter(pl,r,room.Floor.CFrame*CFrame.new(0,4,4))
end
function W.resetVault(pl)
 local room=W.vaults[pl];if room then W.vaults[pl]=nil;room:Destroy() end
end
function W.closeWild(marker)
 W.claims[marker]=nil
 local prompt=marker:FindFirstChildOfClass("ProximityPrompt");if prompt then prompt.Enabled=false end
 local e=W.wild[marker];if e then e.model:Destroy();W.wild[marker]=nil end
 task.delay(9,function()
  if marker:IsDescendantOf(workspace) and Tags:HasTag(marker,"VWStation") and not W.wild[marker] then wild(marker,marker:GetAttribute("Station")) end
 end)
end
function W.ride(pl,p)
 local r=assert(W.root(pl),"Character unavailable")
 local unit=assert(p.voxels[p.mount],"Mount unavailable")
 local s=assert(C.species[unit.species],"Mount species unavailable")
 local template=assert(CreatureModels.resolve(unit.species),"Mount model unavailable")
 local m=CreatureModels.clone(template)
 W.stopRide(pl)
 local center=m:GetBoundingBox();m:PivotTo(CFrame.new(r.Position-Vector3.new(0,2,0))*center:ToObjectSpace(m:GetPivot()))
 local root=Rig.prepare(m,true)
 local w=Instance.new("WeldConstraint");w.Part0=r;w.Part1=root;w.Parent=root
 m.Parent=W.folder;W.mounts[pl]={model=m,kind=s[10]};r.Anchored=true
end
local function ray(pl,from,dir)
 local p=RaycastParams.new();p.RespectCanCollide=true;p.FilterDescendantsInstances={pl.Character,W.mounts[pl] and W.mounts[pl].model};return workspace:Raycast(from,dir,p)
end
function W.waterAt(pl,pos)
 local lane=W.folder:FindFirstChild("Water course")
 if lane then
  local rel=lane.CFrame:PointToObjectSpace(pos)
  if math.abs(rel.X)<lane.Size.X/2 and math.abs(rel.Z)<lane.Size.Z/2 and math.abs(rel.Y)<8 then return lane.Position.Y end
 end
 local hit=ray(pl,pos+Vector3.yAxis*5,-Vector3.yAxis*18)
 if hit and (hit.Material==Enum.Material.Water or Tags:HasTag(hit.Instance,"VWWater")) then return hit.Position.Y end
end
function W.stepRide(pl,dir,heading)
 local m=assert(W.mounts[pl],"Mount first");local r=assert(W.root(pl))
 local direction=({Forward=Vector3.new(0,0,-1),Back=Vector3.zAxis,Left=-Vector3.xAxis,Right=Vector3.xAxis,Up=Vector3.yAxis,Down=-Vector3.yAxis})[dir];assert(direction)
 if direction.Y~=0 then assert(m.kind=="Flight","Only flying mounts can climb") end
 local facing=r.CFrame.Rotation
 if heading and heading.Magnitude>.1 then facing=CFrame.lookAt(Vector3.zero,heading.Unit) end
 local pos=r.Position;local delta=facing:VectorToWorldSpace(direction)*3.75
 if ray(pl,pos,delta) then return end
 local dest=pos+delta
 local ground=ray(pl,dest+Vector3.yAxis*3,-Vector3.yAxis*110)
 if m.kind=="Water" then
  local level=W.waterAt(pl,dest);assert(level,"Stay in water");dest=Vector3.new(dest.X,level+3.3,dest.Z)
 elseif m.kind=="Ground" then
  if not ground or ground.Normal.Y<.48 or math.abs(ground.Position.Y+3.4-pos.Y)>4.5 then return end
  dest=Vector3.new(dest.X,ground.Position.Y+3.4,dest.Z)
 else
  if not ground then return end
  dest=Vector3.new(dest.X,math.clamp(dest.Y,ground.Position.Y+3.4,ground.Position.Y+60),dest.Z)
 end
 r.Anchored=true
 r.CFrame=CFrame.new(dest)*facing
end
function W.stopRide(pl)
 local m=W.mounts[pl];if m then m.model:Destroy();W.mounts[pl]=nil;local r=W.root(pl);if r then
  local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.FilterDescendantsInstances={pl.Character}
  local hit=workspace:Raycast(r.Position+Vector3.new(0,1,0),Vector3.new(0,-70,0),params)
  r.Anchored=false;r.CFrame=CFrame.new(hit and hit.Position+Vector3.new(0,3.5,0) or origin+Vector3.new(0,4,0))*r.CFrame.Rotation
 end end
end
function W.cleanup(pl)
 if W.returns then W.returns[pl]=nil end
 W.stopRide(pl)
 W.resetVault(pl)
 if W.plots[pl] then W.plots[pl].f:Destroy();W.plots[pl]=nil end
 for k,v in W.claims do if v==pl then W.closeWild(k) end end
end
return W
