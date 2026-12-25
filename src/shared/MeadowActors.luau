local RS=game:GetService("ReplicatedStorage")
local ModelLookup=require(RS:WaitForChild("VoxelModelLookup"))
local Run=game:GetService("RunService")
local Players=game:GetService("Players")
local Score=require(script.Parent.MeadowChoreography)
local Actors={}
local templates=setmetatable({},{__mode="k"})
local foxTemplates=setmetatable({},{__mode="k"})
local groups={head=true,neck=true,tail=true,tail1=true,tail2=true,wingl=true,wingr=true,legfl=true,legfr=true,legbl=true,legbr=true,earl=true,earr=true}
local parentJoint={head="neck",jaw="head",earl="head",earr="head",antlers="head",gilll="head",gillr="head",tail2="tail1"}
local function groupOf(part,model,x)
 local name=part.Name:lower()
 if name=="antlers" or name=="canopy tine" then return "antlers" end
 if name=="chin" or name=="hook" then return "jaw" end
 if name:find("gill",1,true)then return x<0 and "gilll" or "gillr" end
 local node=part
 while node and node~=model do
  local key=node.Name:lower();if groups[key]then return key end;node=node.Parent
 end
 return "body"
end
local function extent(low,high,frame,size)
 local x,y,z=size.X*.5,size.Y*.5,size.Z*.5
 for _,i in {-x,x}do for _,j in {-y,y}do for _,k in {-z,z}do
  local v=frame*Vector3.new(i,j,k);low=low:Min(v);high=high:Max(v)
 end end end
 return low,high
end
local far=Vector3.one*1e8
local function shape(src,species)
 local cache=species=="Fox" and foxTemplates or templates
 if cache[src] then return cache[src] end
 local low,high=far,-far;local rows={};local pivot=src:GetPivot()
 for _,part in src:GetDescendants()do
  if part:IsA("BasePart") and part.Transparency<.98 then
   local cf=pivot:ToObjectSpace(part.CFrame);low,high=extent(low,high,cf,part.Size)
   table.insert(rows,{part=part,cf=cf,size=part.Size})
  end
 end
 if #rows==0 then return end
 local center=Vector3.new((low.X+high.X)/2,low.Y,(low.Z+high.Z)/2)
 local joints={}
 for _,row in rows do
  row.cf-=center;local key=groupOf(row.part,src,row.cf.X);row.group=key
  local joint=joints[key] or {low=far,high=-far};joints[key]=joint
  joint.low,joint.high=extent(joint.low,joint.high,row.cf,row.size)
 end
 for name,j in joints do
  local min,max=j.low,j.high;local v=(min+max)/2
  if name:sub(1,3)=="leg"then v=Vector3.new(v.X,max.Y-.10*(max.Y-min.Y),v.Z)
  elseif name:sub(1,3)=="ear" or name=="antlers"then v=Vector3.new(v.X,min.Y+.14*(max.Y-min.Y),v.Z)
  elseif name=="head" or name=="neck" or name=="jaw"then v=Vector3.new(v.X,min.Y+(max.Y-min.Y)*.44,max.Z)
  elseif name:sub(1,4)=="tail" then v=Vector3.new(v.X,min.Y+(max.Y-min.Y)*.31,min.Z)
  elseif name:sub(1,4)=="wing" or name:sub(1,4)=="gill" then v=Vector3.new(v.X>0 and min.X or max.X,v.Y,v.Z) end
  j.pivot=CFrame.new(v);j.inv=j.pivot:Inverse();j.sole=Vector3.new((min.X+max.X)*.5,min.Y,(min.Z+max.Z)*.5)
 end
 -- 2026-12-01: every species with Motor6Ds bends at its real joints (was Fox only)
 do
  for _,motor in src:GetDescendants() do
   if motor:IsA("Motor6D") and motor.Part0 and motor.Part1 then
    local name=motor.Part1.Name:lower()
    local joint=groups[name] and joints[name]
    if joint then
     joint.pivot=CFrame.new(pivot:PointToObjectSpace((motor.Part0.CFrame*motor.C0).Position)-center)
     joint.inv=joint.pivot:Inverse()
    end
   end
  end
 end
 -- Compile the skeleton once. Poses can then evaluate each joint after its parent.
 local order,scheduled={},{}
 local function schedule(name)
  if scheduled[name] then return end
  local joint=joints[name]
  local parent=parentJoint[name]
  if parent and joints[parent] then schedule(parent);joint.parent=parent end
  joint.name=name
  joint.isLeg=name:sub(1,3)=="leg"
  scheduled[name]=true
  table.insert(order,joint)
 end
 for name in joints do schedule(name) end
 local contactRow
 for i,row in rows do if row.part.Name=="LegFR" then contactRow=i;break end end
 local d={joints=joints,order=order,rows=rows,size=high-low,contactRow=contactRow}
 cache[src]=d
 src.Destroying:Once(function() cache[src]=nil end)
 return d
end
function Actors.new(species,parent)
 local src=ModelLookup.clientTemplate(species)
 if not src then return end
 local d=shape(src,species);if not d then return end
 local model=Instance.new("Model");model.Name=species;model:SetAttribute("MeadowVisual",true)
 local parts,frames={},{}
 for i,row in d.rows do
  local part=row.part:Clone()
  for _,child in part:GetChildren() do
   if not (child:IsA("SurfaceAppearance") or child:IsA("DataModelMesh") or child:IsA("Decal") or child:IsA("Texture")) then child:Destroy()end
  end
  part.Anchored=true;part.CanCollide=false;part.CanTouch=false;part.CanQuery=false;part.Massless=true;part.Parent=model;parts[i]=part
 end
 -- First pose determines the spawn position before any model is parented.
 return {model=model,parent=parent,species=species,size=d.size,data=d,parts=parts,frames=frames,posed={},height=d.size.Y,width=d.size.X,depth=d.size.Z}
end
local function rotation(n,p)
 if n=="neck"then return CFrame.Angles(p.head*.40,p.look*.32,0)
 elseif n=="head" then return CFrame.Angles(p.head,p.look,-p.roll*.23)
 elseif n=="jaw" then return CFrame.Angles(-p.jaw,0,0)
 elseif n=="earl" then return CFrame.Angles(p.ear*.35,0,-p.ear)
 elseif n=="earr" then return CFrame.Angles(p.ear*.53,0,p.ear*.71)
 elseif n:sub(1,4)=="tail" then return CFrame.Angles(-p.flair*.22,p.tail*(n=="tail2" and .68 or 1),p.roll*.45)
 elseif n=="wingl" or n=="wingr" then return CFrame.Angles(p.flair*.14,p.twist*.22,(n=="wingl" and -1 or 1)*p.wing)
 elseif n=="gilll" or n=="gillr" then return CFrame.Angles(0,(n=="gilll" and -1 or 1)*p.gill*.58,p.flair*.13)
 elseif n=="legfl" then return CFrame.Angles(p.lf,0,-p.roll*.4)
 elseif n=="legfr" then return CFrame.Angles(p.rf,0,-p.roll*.4)
 elseif n=="legbl" then return CFrame.Angles(p.lb,0,-p.roll*.4)
 elseif n=="legbr" then return CFrame.Angles(p.rb,0,-p.roll*.4) end
 return CFrame.identity
end
function Actors.pose(a,cf,p,scale,alpha,contact)
 scale=math.clamp(scale or 1,.022,1.5);alpha=math.clamp(alpha or 0,0,1)
 if alpha==1 and a.alpha==1 then return end
 local sy=math.clamp(1+p.squash,.69,1.27);local sx=1/math.sqrt(sy)
 local stretch=Vector3.new(sx,sy,sx)*scale;local data=a.data
 local base=cf*CFrame.new(p.side*a.width,p.lift*a.height,-p.forward*a.height)*CFrame.Angles(p.pitch,p.twist,p.roll)
 local foot=math.huge
 for _,joint in data.order do
  local chain=joint.parent and a.posed[joint.parent] or CFrame.identity
  local m=chain*joint.pivot*rotation(joint.name,p)*joint.inv
  a.posed[joint.name]=m
  if joint.isLeg and p.pin>0 then foot=math.min(foot,(base*((m*joint.sole)*stretch)).Y) end
 end
 if p.pin>0 and foot<math.huge then base+=Vector3.yAxis*math.clamp(cf.Y-foot,-a.height*.33,a.height*.33)*p.pin end
 for i,row in data.rows do
  local m=a.posed[row.group]*row.cf;a.frames[i]=base*(m.Rotation+m.Position*stretch)
  if a.stretch~=stretch then a.parts[i].Size=row.size*stretch end
  if a.alpha~=alpha then a.parts[i].LocalTransparencyModifier=alpha end
 end
 if contact and data.contactRow then
  local i=data.contactRow
  local size=data.rows[i].size
  local tip=a.frames[i]*Vector3.new(0,-size.Y*stretch.Y*.48,-size.Z*stretch.Z*.34)
  local offset=contact.point-tip
  offset*=math.min(1,a.height*.75/math.max(offset.Magnitude,.001))*contact.weight
  base+=offset
  for index,frame in a.frames do a.frames[index]=frame+offset end
 end
 if a.model.Parent~=a.parent then a.model.Parent=a.parent end
 local world=a.parent:IsA("WorldModel") and a.parent or workspace
 world:BulkMoveTo(a.parts,a.frames,Enum.BulkMoveMode.FireCFrameChanged)
 a.base=base;a.stretch=stretch;a.alpha=alpha
end
function Actors.point(a,kind)
 local j=a.data.joints;local group=kind=="mouth" and "head" or kind=="tail" and (j.tail2 and "tail2" or j.tail1 and "tail1" or "tail")
  or kind=="crown" and (j.antlers and "antlers" or "head") or kind=="wing" and (j.wingr and "wingr" or "legfr") or (kind=="fore" or kind=="ground") and "legfr" or "body"
 local g=j[group] or j.body or j.head;local pt
 if kind=="chest" then pt=Vector3.new(0,a.height*.48,-a.depth*.23)
 elseif kind=="ground"then
  local paw=j.legfr and a.base*((a.posed.legfr*j.legfr.sole)*a.stretch) or a.base.Position+a.base.LookVector*a.depth*.32
  return Vector3.new(paw.X,a.groundY or a.base.Y,paw.Z)
 elseif g then local c=(g.low+g.high)/2
  pt=kind=="mouth" and Vector3.new(c.X,g.low.Y+(g.high.Y-g.low.Y)*.34,g.low.Z) or kind=="crown" and Vector3.new(c.X,g.high.Y,c.Z) or kind=="tail" and Vector3.new(c.X,g.high.Y,g.high.Z) or c
 else pt=Vector3.new(0,a.height*.51,-a.depth*.2) end
 local m=a.posed[group] or CFrame.identity
 return a.base*((m*pt)*a.stretch)
end
local previews={};local clock=0;local previewTick
local function isOnScreen(widget)
 local parent=widget.Parent
 local left,top,right,bottom
 while parent do
  if parent:IsA("GuiObject") then
   if not parent.Visible then return false end
   if parent.ClipsDescendants or parent:IsA("ScrollingFrame") then
    if not left then local p,z=widget.AbsolutePosition,widget.AbsoluteSize;left,top,right,bottom=p.X,p.Y,p.X+z.X,p.Y+z.Y end
    local p,z=parent.AbsolutePosition,parent.AbsoluteSize
    left,top=math.max(left,p.X),math.max(top,p.Y);right,bottom=math.min(right,p.X+z.X),math.min(bottom,p.Y+z.Y)
    if left>=right or top>=bottom then return false end
   end
  elseif parent:IsA("LayerCollector") and not parent.Enabled then return false end
  parent=parent.Parent
 end
 return true
end
local function renderPreviews(delta)
 clock+=delta;local now=os.clock()
 for v in previews do
  local widget=v.view
  if not widget.Parent then v:destroy();continue end
  if v.nextAt>now then continue end
  local primary=v.mode=="starter"
  v.nextAt=now+(primary and 0 or 1/30) -- 2026-12-01: every species as smooth as Fox (was 26 / 8 fps)
  if not widget.Visible or widget.AbsoluteSize.X<1 or not isOnScreen(widget) then
   v.nextAt=now+.20
   v.hiddenAt=v.hiddenAt or now
   if v.actor and now-v.hiddenAt>1.8 then v.actor.model:Destroy();v.actor=nil;v.dirty=true end
   continue
  end
  v.hiddenAt=nil
  local a=v.actor
  if not a then a=Actors.new(v.species,v.world);v.actor=a;if not a then v.nextAt=now+.3;continue end end
  local motion=Players.LocalPlayer:GetAttribute("VW_motion")~=false
  if not motion and not v.dirty and v.viewport==widget.AbsoluteSize then continue end
  local p=Score.idle(v.species,motion and clock or .68,0,primary and "starter" or "portrait",0)
  if primary and v.selected and motion then Score.reaction(p,v.species,"greet",math.clamp((now-v.chosen)/.87,0,1)) end
  Actors.pose(a,CFrame.identity,p,1,0)
  local size=widget.AbsoluteSize;local aspect=math.clamp(size.X/math.max(1,size.Y),.22,6)
  if v.dirty or v.viewport~=size then
   local badge=v.mode=="badge";local head=a.data.joints.head
   local eye=Vector3.new((v.species=="Stag" and -1 or 1)*(badge and .43 or .66),badge and .21 or .33,-1).Unit
   local target=Vector3.new(0,a.height*(primary and .50 or .56),primary and 0 or -a.depth*.07)
   if badge and head then target=(head.low+head.high)*.50+Vector3.yAxis*a.height*.04 end
   local sight=CFrame.lookAt(Vector3.zero,-eye)
   local tan=math.tan(math.rad(v.camera.FieldOfView*.5));local distance=2
   for _,row in a.data.rows do
    if badge and head and row.group~="head" and row.group~="earl" and row.group~="earr" and row.group~="antlers" and row.group~="jaw" then continue end
    for _,i in {-.5,.5} do for _,j in {-.5,.5}do for _,k in {-.5,.5}do
    local corner=sight:VectorToObjectSpace(row.cf*(Vector3.new(i,j,k)*row.size)-target)
    distance=math.max(distance,corner.Z+math.max(math.abs(corner.X)/aspect,math.abs(corner.Y))/tan)
   end end end end
   -- The circular HUD frame crops outer horns and shoulders, keeping eyes large.
   v.camera.CFrame=CFrame.lookAt(target+eye*distance*(primary and 1.09 or badge and .83 or 1.025),target);v.viewport=size;v.dirty=false
  end
 end
end
function Actors.preview(view,species,options)
 options=options or {}
 local world=Instance.new("WorldModel");world.Name="MeadowSpecimen";world.Parent=view
 local camera=Instance.new("Camera");camera.FieldOfView=34;camera.Parent=view;view.CurrentCamera=camera
 view.Ambient=Color3.fromRGB(198,198,198);view.LightColor=Color3.fromRGB(255,244,221);view.LightDirection=Vector3.new(-.65,-.85,-.51)
 local v={view=view,world=world,camera=camera,species=species,mode=options.pose or "portrait",selected=options.selected,chosen=os.clock(),dirty=true,nextAt=0}
 function v:select(value)self.selected=value;self.chosen=os.clock();self.dirty=true;self.nextAt=0 end
 function v:destroy()
  if not previews[self]then return end;previews[self]=nil
  if self.cleanup then self.cleanup:Disconnect()end
  self.world:Destroy();self.camera:Destroy()
  if not next(previews) and previewTick then previewTick:Disconnect();previewTick=nil end
 end
 previews[v]=true;v.cleanup=view.Destroying:Connect(function()v:destroy()end)
 if not previewTick then previewTick=Run.RenderStepped:Connect(renderPreviews)end
 return v
end
return Actors
