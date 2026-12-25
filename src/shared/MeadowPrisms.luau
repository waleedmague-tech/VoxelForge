local RS=game:GetService("ReplicatedStorage")
local Score=require(script.Parent.MeadowChoreography)
local packages=require(RS.Presentation.VFX.ClientPackages)
local Prisms={}
function Prisms.prepare()
 if not packages.peek("Prisms") then task.defer(packages.acquire,"Prisms") end
end
function Prisms.new(parent)
 local jobs={};local self={};local generation=0
 local function show(bank,mode,item,hand,land,now,duration)
  local src=bank and (bank:FindFirstChild(item or "Prism") or bank:FindFirstChild("Prism"))
  if not src then return end
  if #jobs>=6 then table.remove(jobs,1).model:Destroy() end
  local m=src:Clone();m.Name="Thrown "..src.Name
  local bounds,size=m:GetBoundingBox();local width=.81/math.max(size.X,size.Y,size.Z,.01);local parts,rows={},{}
  for _,p in m:GetDescendants() do
   if p:IsA("BasePart")then
    local rest=bounds:ToObjectSpace(p.CFrame);local q=rest.Position*width
    table.insert(parts,p);table.insert(rows,{cf=rest.Rotation+q,lid=q.Y>size.Y*width*.06,alpha=p.Transparency})
    p.Anchored=true;p.CanTouch=false;p.CanQuery=false;p.CanCollide=false;p.Size*=width;p.CFrame=CFrame.new(hand)*(rest.Rotation+q)
   elseif p:IsA("LuaSourceContainer") or p:IsA("JointInstance") or p:IsA("Constraint") then p:Destroy()end
  end
  local hinge=CFrame.new(0,0,size.Z*width*.33);m.Parent=parent
  table.insert(jobs,{model=m,mode=mode,parts=parts,rows=rows,frames={},hinge=hinge,back=hinge:Inverse(),at=now,d=duration,hand=hand,land=land})
 end
 function self:show(mode,item,hand,land,now,duration)
  local bank=packages.peek("Prisms")
  if bank then show(bank,mode,item,hand,land,now,duration);return end
  local version=generation
  local expires=os.clock()+duration
  task.defer(function()
   local payload=packages.acquire("Prisms")
   if payload and parent.Parent and generation==version and os.clock()<expires then
    show(payload,mode,item,hand,land,now,duration)
   end
  end)
 end
 function self:step(now,motion)
  for i=#jobs,1,-1 do
   local j=jobs[i];local t=math.clamp((now-j.at)/j.d,0,1)
   if t>=1 then j.model:Destroy();table.remove(jobs,i);continue end
   local ang,open=0,0;local pos
   if j.mode=="recall" then pos=j.hand;open=math.sin(t*math.pi)*1.15
   else
    local fly=math.min(t/(j.mode=="capture" and .22 or .45),1)
    pos=j.hand:Lerp(j.land,fly)+Vector3.yAxis*(math.sin(fly*math.pi)*(motion and 1.85 or .4))
    ang=motion and fly*math.pi*2 or 0
    if j.mode=="capture" then
     open=Score.ease((t-.11)/.11)*(1-Score.ease((t-.29)/.15))
     ang+=motion and math.sin((t-.43)*math.pi*10)*math.sin(math.clamp((t-.43)/.37,0,1)*math.pi)*.38 or 0
    else open=Score.ease((t-.32)/.18)*(1-Score.ease((t-.71)/.22)) end
   end
   local face=CFrame.new(pos)*CFrame.Angles(ang,now*.22,0);local lid=j.hinge*CFrame.Angles(-open*1.18,0,0)*j.back
   for k,part in j.parts do local row=j.rows[k];j.frames[k]=face*(row.lid and lid or CFrame.identity)*row.cf end
   workspace:BulkMoveTo(j.parts,j.frames,Enum.BulkMoveMode.FireCFrameChanged)
   if t>.87 then for k,p in j.parts do local a=j.rows[k].alpha;p.Transparency=a+(1-a)*Score.ease((t-.87)/.13)end end
  end
 end
 function self:clear() generation+=1;for _,j in jobs do j.model:Destroy()end;table.clear(jobs)end
 return self
end
return Prisms
