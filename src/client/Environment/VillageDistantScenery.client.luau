-- Far scenery is visual only. The streamed landmark owns collision and interactions.
local Players = game:GetService("Players")
local Tags = game:GetService("CollectionService")
local entries = require(script.Parent.VillageSilhouettes)
local root = Instance.new("Folder")
root.Name = "Village distant scenery"
root.Parent = workspace
local active,live,detailed={},{},{}
local points=table.create(#entries)
for id,row in entries do points[id]=Vector3.new(table.unpack(row.pos)) end

-- Split on the longest axis. Each node covers a contiguous range of anchor IDs
-- in this ordering, so an unchanged interior or exterior region costs one bounds test.
local order=table.create(#entries)
for i=1,#entries do order[i]=i end
local function build(first,last)
 local lo,hi=points[order[first]],points[order[first]]
 for i=first+1,last do local p=points[order[i]];lo=lo:Min(p);hi=hi:Max(p) end
 local node={first=first,last=last,center=(lo+hi)*.5,half=(hi-lo)*.5,state="outside"}
 if last-first>=8 then
  local size=hi-lo
  local axis=if size.X>=size.Z and size.X>=size.Y then "X" elseif size.Z>=size.Y then "Z" else "Y"
  local section=table.move(order,first,last,1,{})
  table.sort(section,function(a,b)return points[a][axis]<points[b][axis] end)
  table.move(section,1,#section,first,order)
  local mid=math.floor((first+last)/2)
  node.left=build(first,mid);node.right=build(mid+1,last)
 end
 return node
end
local tree=build(1,#order)
local function update(id)
 local group=live[id]
 if not active[id] or detailed[id] then
  if group then group:Destroy();live[id]=nil end
  return
 end
 if group then return end
 local entry=entries[id]
 local holder
 for _,row in entry.boxes do
  local part=Instance.new("Part")
  part.Anchored=true;part.CanCollide=false;part.CanQuery=false;part.CanTouch=false;part.CastShadow=false
  part.Size=Vector3.new(table.unpack(row[2]));part.CFrame=CFrame.new(table.unpack(row[1]))
  part.Color=Color3.fromHex(row[3]);part.Material=Enum.Material.SmoothPlastic
  if holder then part.Parent=holder else holder=part;holder.Name=entry.kind.." "..id end
 end
 live[id]=holder;holder.Parent=root
end
local function loaded(part)
 local id=part:GetAttribute("VillageSilhouetteId")
 if not id or not entries[id] then return end
 detailed[id]=part;update(id)
end
Tags:GetInstanceAddedSignal("VillageSilhouetteDetail"):Connect(loaded)
Tags:GetInstanceRemovedSignal("VillageSilhouetteDetail"):Connect(function(part)
 local id=part:GetAttribute("VillageSilhouetteId")
 if not id or detailed[id]~=part then return end
 detailed[id]=nil;update(id)
end)
for _,p in Tags:GetTagged("VillageSilhouetteDetail") do loaded(p) end
local pending={}
local building=false
local function setActive(id,on)
 if (active[id]==true)==on then return end
 active[id]=on or nil
 if not on then update(id);return end
 table.insert(pending,id)
end
local function flush()
 if building or #pending==0 then return end
 building=true
 task.defer(function()
  local stamp=os.clock()
  while #pending>0 do
   update(table.remove(pending))
   if os.clock()-stamp>.0015 then game:GetService("RunService").Heartbeat:Wait();stamp=os.clock() end
  end
  building=false
 end)
end
local function fill(node,on)
 local state=on and "inside" or "outside"
 if node.state==state then return end
 node.state=state
 if node.left then fill(node.left,on);fill(node.right,on)
 else for i=node.first,node.last do setActive(order[i],on) end end
end
local outer=1200
local inner
local function visit(node,pos)
 local offset=(node.center-pos):Abs()
 local nearest=(offset-node.half):Max(Vector3.zero).Magnitude
 if nearest>=outer then fill(node,false);return nearest-outer end
 local farthest=(offset+node.half).Magnitude
 if farthest<inner then fill(node,true);return inner-farthest end
 node.state="mixed"
 if node.left then return math.min(visit(node.left,pos),visit(node.right,pos)) end
 local margin=math.huge
 for i=node.first,node.last do
  local id=order[i];local distance=(points[id]-pos).Magnitude
  local on=distance<(active[id] and outer or inner)
  setActive(id,on)
  margin=math.min(margin,math.abs(distance-(on and outer or inner)))
 end
 return margin
end
local last,margin=nil,0
local function configure()
 local n=script:GetAttribute("LoadDistanceStuds")
 inner=math.clamp(type(n)=="number" and n or 1150,1,outer)
 last=nil
end
configure()
script:GetAttributeChangedSignal("LoadDistanceStuds"):Connect(configure)
game:GetService("RunService").Heartbeat:Connect(function()
 local character=Players.LocalPlayer.Character
 local body=character and character:FindFirstChild("HumanoidRootPart")
 if not body then
  if last then fill(tree,false);last=nil end
  return
 end
 local pos=body.Position
 if last and (pos==last or (pos-last).Magnitude<margin) then return end
 last=pos
 margin=visit(tree,pos)
 flush()
end)
