-- Client-side, marker-driven effects. Each scene owns its jobs and its cleanup.
local RS=game:GetService("ReplicatedStorage")
local Graphics=require(RS:WaitForChild("MeadowGraphics"))
local Run=game:GetService("RunService")
local Players=game:GetService("Players")
local ContentProvider=game:GetService("ContentProvider")
local Sounds=require(RS:WaitForChild("MeadowSounds"))
local Effects={}
Effects.__index=Effects
local V=Vector3.new
local up=Vector3.yAxis
local tau=math.pi*2
local sin,cos=math.sin,math.cos
local glow=Enum.Material.Neon
local matte=Enum.Material.SmoothPlastic
local sharedParts,sharedParticles=0,0
local ready,library={},nil
local rushArtPreloaded=false
local moveColor={Ember="FF7A2E",Flare="FF9A39",Root="91D54E",Ripple="5DE5F7",Gust="E8F2C5",Quake="BF9B78",Boulder="B99972",
 Rush="FFBB6B",Struggle="F18978",Spore="D6C760",Arc="FFDD60",Rime="88DDF8",Mirage="DC9DEB",Wisp="A197EE",Brace="CAB486",Mend="9EE6A3"}
local function clamp(x)return math.clamp(x,0,1)end
local function ease(x)return 1-(1-clamp(x))^2 end
local function smooth(x)x=clamp(x);return x*x*(3-2*x)end
local function fade(t,a,b)return clamp((t-a)/(b-a))end
local function safe(v,default)return v.Magnitude>.001 and v.Unit or default end
local function aim(pos,direction)
 local v=safe(direction,Vector3.zAxis)
 return CFrame.lookAt(pos,pos+v,math.abs(v.Y)>.985 and Vector3.zAxis or up)
end
local function position(v)
 if typeof(v)=="Vector3" then return v end
 if typeof(v)=="CFrame" then return v.Position end
 if typeof(v)=="Instance" then
  if v:IsA("Attachment") then return v.WorldPosition elseif v:IsA("BasePart") then return v.Position end
 end
end
local function pref(key)local player=Players.LocalPlayer;return not player or player:GetAttribute(key)~=false end
local function lowDetail()
 local player=Players.LocalPlayer
 return Graphics.lowEffects(player)
end
local function cameraFacing(p)
 local cam=workspace.CurrentCamera
 return cam and aim(p,cam.CFrame.Position-p) or CFrame.new(p)
end
local moveTextures={
 Ember={"FireBloom"},Flare={"FireBloom"},Root={"Petal"},Ripple={"WaterFan","TideBubbles"},Gust={"BladeCrescent"},
 Quake={"Scree"},Boulder={"BasaltFlakes"},Rush={"CutSpecs"},Struggle={"CutSpecs"},Spore={"PollenStar"},
 Arc={"SparkFork"},Rime={"Frost"},Mirage={"Echo"},Wisp={"Spirit","DuskCrescent"},Brace={"GuardSeal"},Mend={"Petal"}
}
local pendingImages, retryAfter={},{}
local imageWorker=false
local function prepareImages(keys)
 if not keys or not pref("VW_effects") then return end
 library=RS:FindFirstChild("MeadowParticles")
 if not library then return end
 for _,key in keys do
  local src=library:FindFirstChild(key)
  local id=src and src:GetAttribute("SourceTexture")
  if type(id)=="string" and id:match("^rbxassetid://%d+$") and not ready[id] and not pendingImages[id] and os.clock()>=(retryAfter[id] or 0) then
   pendingImages[id]="queued"
  end
 end
 if imageWorker or not next(pendingImages) then return end
 imageWorker=true
 task.defer(function()
  while true do
   local batch={}
   for id,state in pendingImages do
    if state=="queued" then
     local image=Instance.new("ImageLabel");image.Image=id;table.insert(batch,image)
     pendingImages[id]="loading"
     if #batch>=8 then break end
    end
   end
   if #batch==0 then break end
   pcall(ContentProvider.PreloadAsync,ContentProvider,batch,function(uri,status)
    local n=uri:match("rbxassetid://(%d+)") or uri:match("[?&]id=(%d+)")
    if n and status==Enum.AssetFetchStatus.Success then ready["rbxassetid://"..n]=true end
   end)
   for _,image in batch do
    local id=image.Image
    if image.IsLoaded then ready[id]=true end
    pendingImages[id]=nil
    if not ready[id] then retryAfter[id]=os.clock()+10 end
    image:Destroy()
   end
  end
  imageWorker=false
 end)
end
local commonTextures={"ChargeVeil","SilkFlare"}
function Effects.prepareMoves(names)
 prepareImages(commonTextures)
 for _,id in names or {} do prepareImages(moveTextures[id]) end
end
local function part(c,name,shape,col,mat)
 if sharedParts>=162 or #c.parts>=82 then return end
 local pool=c.owner.pool
 local p=table.remove(pool)
 if not p then
  p=Instance.new("Part");p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false
  p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
 end
 p.Name=name;p.Shape=shape=="ball" and Enum.PartType.Ball or Enum.PartType.Block
 p.Color=Color3.fromHex(col);p.Material=mat or matte;p.Transparency=1;p.Size=V(.1,.1,.1);p.CFrame=CFrame.new(c.a)
 if shape=="wedge" then local mesh=Instance.new("SpecialMesh");mesh.MeshType=Enum.MeshType.Wedge;mesh.Parent=p end
 p.Parent=c.owner.root;table.insert(c.parts,p);sharedParts+=1
 return p
end
local function draw(c,fn)table.insert(c.frames,fn)end
local function put(p,cf,sz,alpha)
 if not p then return end
 p.Transparency=clamp(alpha or 0)
 if p.Transparency<1 then p.CFrame=cf;p.Size=V(math.max(.028,sz.X),math.max(.028,sz.Y),math.max(.028,sz.Z)) end
end
local function span(p,a,b,w,h,alpha)
 local d=b-a
 if d.Magnitude<.018 then if p then p.Transparency=1 end;return end
 put(p,aim((a+b)*.5,d),V(w,h,d.Magnitude+.03),alpha)
end
local function burst(c,key,p,color,count,direction)
 if not key or sharedParticles>=32 then return end
 if not library then prepareImages({key}) end
 if not library then return end
 local src=library:FindFirstChild(key)
 if not src or not src:IsA("ParticleEmitter") then return end
 local id=src:GetAttribute("SourceTexture");if not ready[id] then prepareImages({key});return end
 count=c.low and 1 or math.min(count,32-sharedParticles)
 local host=part(c,key.." socket",nil,color);if not host then return end
 host.CFrame=aim(p,direction or up)*CFrame.Angles(-math.pi/2,0,0)
 local att=Instance.new("Attachment");att.Parent=host
 local em=src:Clone();em.Texture=id;em.Enabled=false;em.Rate=0
 local layout=src:GetAttribute("SourceFlipbook")
 if layout and layout~="None" then em.FlipbookLayout=Enum.ParticleFlipbookLayout[layout];em.FlipbookMode=Enum.ParticleFlipbookMode.OneShot end
 em.Color=ColorSequence.new(Color3.fromHex(color),Color3.fromHex(color):Lerp(Color3.new(1,1,1),.25))
 em.Parent=att;em:Emit(count);c.emitted+=count;sharedParticles+=count
 c.tail=math.max(c.tail,em.Lifetime.Max)
end
local function finish(c)
 sharedParticles-=c.emitted
 for _,mesh in c.meshes or {} do sharedParts-=1;mesh:Destroy() end
 for _,p in c.parts do
  sharedParts-=1
  if p.Parent then
   p:ClearAllChildren();p.Parent=nil
   if #c.owner.pool<48 then table.insert(c.owner.pool,p) else p:Destroy() end
  end
 end
end
local function update(c,time)
 local age=time-c.start
 if age>=math.max(c.d,c.tail) then return false end
 if not c.done then
  local t=clamp(age/c.d)
  if t>=1 then
   c.done=true;for _,p in c.parts do p.Transparency=1 end
   for _,mesh in c.meshes or {} do mesh.Transparency=1 end
  else for _,f in c.frames do f(t) end end
 end
 return true
end
function Effects.new(parent)
 local root=Instance.new("Folder");root.Name="Meadow effects";root.Parent=parent or workspace
 local self=setmetatable({root=root,pool={},jobs={}},Effects)
 self.parentWatch=root.Destroying:Connect(function()self:destroy(true)end)
 return self
end
function Effects:clearVisuals()
 for _,c in self.jobs do finish(c) end
 table.clear(self.jobs)
 if self.connection then self.connection:Disconnect();self.connection=nil end
 -- Custom renderers also live here and own their own update connections.
 if not self.dead and self.root.Parent then self.root:ClearAllChildren() end
end
function Effects:clear()
 Sounds.stop(self)
 self:clearVisuals()
end
function Effects:destroy(fromParent)
 if self.dead then return end
 self.dead=true;self:clear()
 if self.parentWatch then self.parentWatch:Disconnect() end
 for _,p in self.pool do p:Destroy() end;table.clear(self.pool)
 if not fromParent then self.root:Destroy() end
end
local function context(self,opts,duration)
 if self.dead or not pref("VW_effects") then return end
 local a=position(opts.origin or opts.source);local b=position(opts.target) or a
 if not a or not b then return end
 local cam=workspace.CurrentCamera
 local dist=cam and math.min((cam.CFrame.Position-a).Magnitude,(cam.CFrame.Position-b).Magnitude) or 0
 if dist>110 then return end
 local age=math.max(0,opts.age or 0)
 if age>=duration then return end
 local d=safe(b-a,Vector3.zAxis)
 local height=math.clamp(tonumber(opts.height or opts.size) or 3,.75,12)
 local sourceHeight=math.clamp(tonumber(opts.sourceHeight) or height,.75,12)
 local ground=position(opts.targetGround) or b-up*height*.40
 local feet=position(opts.sourceGround) or a-up*sourceHeight*.40
 local forward=safe(V(d.X,0,d.Z),Vector3.zAxis);local right=forward:Cross(up)
 return {owner=self,parts={},frames={},emitted=0,tail=0,start=os.clock()-age,d=duration,
  a=a,b=b,feet=feet,ground=ground,dir=d,forward=forward,right=right,len=(b-a).Magnitude,
  s=math.clamp(height*.23+.35,.76,1.78),low=not pref("VW_motion") or lowDetail() or dist>50,calm=not pref("VW_motion")}
end
local function play(c)
 if #c.parts==0 and not (c.meshes and #c.meshes>0) then return end
 local self=c.owner;table.insert(self.jobs,c);update(c,os.clock())
 if self.connection then return end
 self.connection=Run.RenderStepped:Connect(function()
  if not pref("VW_effects") then
   for _,job in self.jobs do finish(job) end;table.clear(self.jobs)
  else
   local now=os.clock()
   for i=#self.jobs,1,-1 do if not update(self.jobs[i],now) then finish(self.jobs[i]);table.remove(self.jobs,i) end end
  end
  if #self.jobs==0 then self.connection:Disconnect();self.connection=nil end
 end)
end
local function object(c,name,shape,col,mat,pose)
 local p=part(c,name,shape,col,mat);if p then draw(c,function(t)put(p,pose(t))end)end
end
local function strips(c,name,n,fn,color,width,height,mat)
 for i=1,n do
  local p=part(c,name,nil,color,mat)
  if p then draw(c,function(t)
   local a,b,w,h,alpha=fn((i-1)/n,i/n,t)
   span(p,a,b,width*(w or 1),height*(h or 1),alpha)
  end)end
 end
end
local function orbitRing(c,name,center,radius,width,col,start)
 local n=c.low and 10 or 18
 local groundDelta=c.ground-c.feet
 local slope=math.clamp(groundDelta.Y/math.max(.1,V(groundDelta.X,0,groundDelta.Z).Magnitude),-.65,.65)
 strips(c,name,n,function(a,b,t)
  local u=clamp((t-start)/(1-start));local r=radius(u);local at=center(u)
  local function pt(x)local z=x*tau;local shift=V(cos(z)*r,0,sin(z)*r);return at+shift+up*shift:Dot(c.forward)*slope end
  return pt(a),pt(b),1-u*.32,1,t<start and 1 or fade(u,.80,1)
 end,col,width,.085,glow)
end
local function sprigs(c,name,from,travel,n,col,alternate)
 for i=1,n do local spin=(i-1)*2.4
  object(c,name,"ball",i%2==1 and col or alternate or "B9EC77",matte,function(t)
   local p=from+travel(t,i,spin)
   return cameraFacing(p)*CFrame.Angles(.24,0,.49+sin(spin+t*3)*.53),V(.55,.23,.13)*c.s*(1-.3*t),fade(t,.68,1)
  end)
 end
end
local function flight(c,t,arc,side)
 return c.a:Lerp(c.b,t)+up*(sin(t*math.pi)*arc)+c.right*(sin(t*math.pi)*(side or 0))
end
-- Sample once per newly grown joint. This keeps vines above stairs and changes
-- in terrain while leaving all frame updates free of raycasts.
local function floorPoint(c,p)
 if not c.ray then
  local ignore={c.owner.root}
  for _,pl in Players:GetPlayers() do if pl.Character then table.insert(ignore,pl.Character)end end
  c.ray=RaycastParams.new();c.ray.RespectCanCollide=true;c.ray.FilterDescendantsInstances=ignore
 end
 local hit=workspace:Raycast(p+up*3.2,-up*7.2,c.ray)
 return hit and hit.Normal.Y>.4 and math.abs(hit.Position.Y-p.Y)<3.1 and hit.Position or p
end
-- A stepped ember with a hotter nose and a broken, diminishing tail. Its peak
-- stays below the value of the contact star.
local function fire(c)
 local size=.94*c.s
 local body={{"Ember shell",0,0,0,V(.99,.92,1.16),"FFA32D","ball"},
  {"Ember facet",0,-.01,0,V(.84,.73,.83),"FFB231"},
  {"Hot cheek",0,.035,-.38,V(.83,.81,.55),"FFD16D","ball"},
  {"Firelight",-.08,.42,-.22,V(.61,.14,.70),"FFDC84"},
  {"Ember mantle",0,-.016,.40,V(.81,.75,.36),"E36B20"},
  {"Bright nose",0,.045,-.60,V(.43,.43,.15),"FFF095"}}
 for _,v in body do
  object(c,v[1],v[7],v[6],(v[1]=="Firelight" or v[1]=="Hot cheek") and glow or matte,function(t)
   local p=flight(c,t,.18*c.s);local basis=aim(p,c.dir)
   return basis*CFrame.Angles(.13,.16,.10+sin(t*math.pi)*.09)*CFrame.new(size*v[2],size*v[3],size*v[4]),v[5]*size,0
  end)
 end
 for i=1,(c.low and 2 or 4) do
  object(c,"Ember tail",nil,i%2==1 and "FFAE3B" or "F78330",i%2==1 and glow or matte,function(t)
   local behind=(i*.31)*smooth(t*6)*c.s;local p=flight(c,t,.18*c.s)-c.dir*behind+up*((i%2)*.10*c.s)
   return aim(p,c.dir)*CFrame.Angles(.11*i,0,.31*i),V(.51,.50,.68)*size*(1-i*.13),i*.095
  end)
 end
 if not c.low then
  for i=1,3 do local phase=i*2.19
   object(c,"Trailing cinder",nil,"FFBD48",glow,function(t)
    local u=math.max(0,t-i*.057);local p=flight(c,u,.18*c.s)+c.right*sin(phase+t*3)*.20*c.s+up*cos(phase)*.23*c.s
    return CFrame.new(p)*CFrame.Angles(.35,i,.60),V(.14,.14,.17)*c.s,t<.14 and 1 or .17
   end)
  end
 end
end
local function contactStar(c,color,celebration)
 local normal=cameraFacing(c.b)
 local n=c.low and 4 or 6
 for i=1,n do
  local angle=(i-1)*tau/n+.17;local u=V(cos(angle),sin(angle),0)
  object(c,"Contact ray","wedge",i%2==1 and "FFE995" or color,glow,function(t)
   local s=c.s*(.78+.35*sin(t*math.pi));local len=(i%2==1 and .77 or .55)*s
   return normal*CFrame.new(u*(len*.52))*CFrame.Angles(0,0,angle-math.pi/2)*CFrame.Angles(0,math.pi/2,0),V(.16,len,.40*s),fade(t,.38,1)
  end)
 end
 object(c,"Contact star core",nil,"FFF3B3",glow,function(t)return normal*CFrame.Angles(0,0,.74),V(.54,.54,.23)*c.s*(1-.33*t),fade(t,.42,1)end)
 for i=1,(c.low and 2 or 5) do local a=(i-1)*2.4
  object(c,celebration and "Prism glint" or "Escaping ember",nil,celebration and (i%2==0 and "FFE88B" or "89DED2") or (i%2==0 and "FFAA40" or "EF6D38"),matte,function(t)
   local p=normal*V(cos(a)*(.42+ease(t)*1.0)*c.s,sin(a)*(.42+ease(t)*.82)*c.s+.15*t,0)
   return CFrame.new(p)*CFrame.Angles(t,i,t*2),V(.19,.17,.21)*c.s,fade(t,.48,1)
  end)
 end
 burst(c,celebration and "PollenStar" or "FireBloom",c.b,celebration and "FFE096" or "FFAB49",2,-c.dir)
end
local function roots(c)
 local n=c.low and 5 or 8;local path={}
 for i=0,n do
  local u=i/n;local wiggle=sin(i*1.72)*sin(u*math.pi)
  path[i]=floorPoint(c,c.feet:Lerp(c.ground,u)+c.right*(wiggle*.73*c.s))+up*(.15+.20*(i%2))*c.s
 end
 local function point(i)
  return path[i]
 end
 for i=1,n do
  local wood=part(c,"Vine stem",nil,"568E22",matte);local light=part(c,"Vine ridge",nil,"A6D83E",matte)
  local a,b=point(i-1),point(i);local leaf,vein
  if i%2==0 then leaf=part(c,"Vine tip","ball","AAD946",matte);if not c.low then vein=part(c,"Leaf midrib",nil,"D2EF73",matte)end end
  draw(c,function(t)
   local u=clamp(t*n-i+1);local tip=a:Lerp(b,ease(u));local alpha=u==0 and 1 or 0
   span(wood,a,tip,(.43-.10*i/n)*c.s,.34*c.s,alpha);span(light,a+up*.14*c.s,tip+up*.14*c.s,.24*c.s,.13*c.s,alpha)
   if leaf then
    local sign=i%4==0 and 1 or -1;local direction=c.right*sign*.4+up*(.47+.62*ease(u))
    local basis=cameraFacing(tip+direction*.43*c.s)*CFrame.Angles(.08,.09,-sign*.67)
    local length=c.s*math.max(.03,ease(u))
    put(leaf,basis,V(.42,.91,.24)*length,alpha)
    put(vein,basis*CFrame.new(0,-.025*length,-.108*length),V(.055,.66,.04)*length,alpha)
   end
  end)
 end
 -- The tip curls up as the grounded stem advances between the creatures.
 strips(c,"Vine fiddlehead",c.low and 3 or 5,function(a,b,t)
  local k=math.min(n-1,math.floor(t*n));local p=point(k):Lerp(point(k+1),t*n-k)
  local function tip(u)
   local theta=-math.pi*.50+u*math.pi*1.53
   return p+c.forward*(cos(theta)*.51*c.s)+up*((sin(theta)+1)*.38*c.s)
  end
  return tip(a),tip(b),1-.57*b,1-.46*b,0
 end,"88C748",.27*c.s,.24*c.s,matte)
end
local function rootContact(c)
 for i=1,(c.low and 2 or 3) do local a=(i-1)*tau/3;local dir=V(cos(a),0,sin(a));local base=c.ground+dir*c.s*.57
  local twig=part(c,"Root tendril",nil,"67992D",matte);local leaf=part(c,"Ground shoot","ball",i==2 and "A3D842" or "B1E454",matte)
  draw(c,function(t)
   local s=(.44+.83*ease(t*3))*c.s;local tip=base+dir*s*.49+up*(s*(.91+.13*(i%2)))
   local alpha=fade(t,.64,1);span(twig,base,tip,.27*c.s,.23*c.s,alpha)
   put(leaf,cameraFacing(tip)*CFrame.Angles(.06,.09,(i-2)*.68),V(.45,.76,.22)*s,alpha)
  end)
 end
 sprigs(c,"Returning leaf",c.b,function(t,i,angle)
  local u=clamp((t-i*.05)/(.98-i*.05));return (c.a-c.b)*u+up*(.32+sin(u*math.pi)*(.85+i*.13))*c.s+c.right*sin(u*math.pi+angle)*.31*c.s
 end,c.low and 2 or 4,"CBFF8D")
 burst(c,"Petal",c.b,"BCE984",3,up)
end
local function ripple(c)
 local distance=(c.ground-c.feet).Magnitude;local reach=math.clamp(distance*.65,1.45,10)
 local n=c.low and 2 or 3
 for i=1,n do
  orbitRing(c,"Water ring",function(u)return c.feet:Lerp(c.ground,.10+.28*u)+up*(.12+i*.033)end,
   function(u)return (.23+(reach-.23)*u)*(1-(i-1)*.18) end,c.s*(i==1 and .175 or .118),i==2 and "3ABBD8" or "7BE9ED",(i-1)*.09)
 end
 if not c.low then
  -- The bright lip rides on a narrow band of colored water, like the front
  -- edge of an illustrated wave. Sixteen pieces leave gaps for the meadow.
  local center=c.feet:Lerp(c.ground,.2);local offsets={}
  for i=0,12 do local a=i*tau/12;local v=V(cos(a),0,sin(a));local point=center+v*reach
   offsets[i]=(floorPoint(c,point)-point).Y
  end
  strips(c,"Translucent water lip",12,function(a,b,t)
   local function pt(u)local i=math.floor(u*12+.5);local ang=u*tau
    return c.feet:Lerp(c.ground,.10+.28*t)+V(cos(ang)*reach*t,.095+(offsets[i] or 0)*t,sin(ang)*reach*t)
   end
   return pt(a),pt(b),1,1,.43+.40*t
  end,"168EBB",.44*c.s,.093*c.s,matte)
 end
end
local function splash(c)
 local n=c.low and 3 or 6
 for i=1,n do local a=(i-.5)/n*tau;local v=V(cos(a),0,sin(a));local at=c.ground+up*.2
  object(c,"Splash finger","ball",i%2==0 and "41BDDA" or "A1EDF2",matte,function(t)
   local lift=sin(t*math.pi);local rise=(.40+lift*(i%2==0 and .94 or .60))*c.s
   local p=at+v*(.32+ease(t)*.80)*c.s+up*rise
   return aim(p,up+v*.47),V(.20,.17,.63)*c.s*(1-.33*t),fade(t,.65,1)
  end)
 end
 orbitRing(c,"Splash rim",function()return c.ground+up*.15 end,function(t)return (.38+.94*ease(t))*c.s end,.14*c.s,"72DEE9",0)
 burst(c,"WaterFan",c.ground+up*.27,"84E6EF",4,up);burst(c,"TideBubbles",c.b,"B2F6F0",2,up)
end
local function gust(c)
 local lanes=c.low and 1 or 2
 local function path(u,lane)
  local amp=sin(math.pi*u);return c.a:Lerp(c.b,u)+up*(sin(u*tau-.62+lane*2.13)*amp*1.35*c.s)+c.right*(sin(u*tau+lane*1.29)*amp*1.28*c.s)
 end
 for j=1,lanes do local lane=j-1
  strips(c,"Wind streamer",c.low and 6 or 9,function(a,b,t)
   local head=ease(t);local spanU=math.min(head,.72);local u=head-spanU
   local size=.27+.73*sin((a+b)*math.pi*.5)
   return path(u+a*spanU,lane)+up*lane*.28*c.s,path(u+b*spanU,lane)+up*lane*.28*c.s,size,size,head<.005 and 1 or .06+lane*.12
  end,j==1 and "FFF9DD" or "CDEEDF",.38*c.s,.17*c.s,matte)
 end
 if not c.low then
  strips(c,"Wingtip loop",9,function(a,b,t)
   local reach=math.min(1,t*2);local center=c.a:Lerp(c.b,.23+.24*t)
   local function pt(u)local theta=-.83+reach*u*4.87
    return center+c.right*cos(theta)*1.03*c.s+up*sin(theta)*.82*c.s+c.forward*(u-.5)*1.24*c.s
   end
   return pt(a),pt(b),.20+.80*sin((a+b)*math.pi*.5),1,fade(t,.52,1)
  end,"FFFBE5",.23*c.s,.13*c.s,matte)
 end
 for i=1,(c.low and 1 or 4) do local a=i*2.4
  object(c,"Wind leaf","ball",i%2==0 and "E6A943" or "FFDD71",matte,function(t)
   local u=clamp(t*1.08-i*.035)
   local p=path(u,i%2)+c.right*sin(a+u*5)*.47*c.s+up*(.25+cos(a+u*5)*.36)*c.s
   return cameraFacing(p)*CFrame.Angles(.16,0,.49+sin(a+u*4)*.58),
    V(.48,.20,.12)*c.s,u<=0 and 1 or fade(t,.89,1)
  end)
 end
end
local function quake(c)
 local n=c.low and 3 or math.clamp(math.floor(c.len/2),4,7)
 local extent=math.clamp((c.ground-c.feet).Magnitude/n,1.0,2.9)
 for i=0,n do local at=c.feet:Lerp(c.ground,i/n)+up*.06;local basis=aim(at,c.forward)
  local seam=part(c,"Split ground",nil,"6D5351",matte)
  local slabs={part(c,"Fault bank",nil,"A78B70",matte),part(c,"Fault bank","wedge","BEA285",matte)}
  draw(c,function(t)
   local u=(t-i/(n+1))*(n+1)*.75
   if u<0 or u>2.2 then
    for _,p in slabs do p.Transparency=1 end;if seam then seam.Transparency=1 end;return
   end
   local pulse=sin(math.pi*clamp(u/2.20));local rise=c.calm and .11 or .39*pulse
   put(seam,basis,V(.70*c.s,.065,extent),fade(u,1.55,2.2))
   for j,p in slabs do local sign=j==1 and -1 or 1
    put(p,basis*CFrame.new(sign*(.37+.12*pulse)*c.s,(.07+rise)*c.s,sign*extent*.07)*CFrame.Angles(.13*pulse,.10*sign,-sign*(.11+.36*pulse)),
     V(.68*c.s,.32*c.s,extent*.93),fade(u,1.5,2.2))
   end
  end)
 end
end
local function scattering(c,label,color,shape,n,from,radius,loft)
 for i=1,n do local a=i*2.399+.30;local side=V(cos(a),0,sin(a))
  object(c,label,shape,i%2==1 and color[1] or color[2],matte,function(t)
   local s=c.s*(.21+.065*(i%3));local p=from+side*(.25+ease(t)*radius)*c.s+up*(.18+loft*sin(t*math.pi))*c.s
   return CFrame.new(p)*CFrame.Angles(i*.53+t*1.65,i*.72+t*.91,.27+i*.18),V(s*1.25,s*.89,s*1.39),fade(t,.58,1)
  end)
 end
end
local function stones(c)
 local sizes={V(1.10,.97,1.08),V(.78,.41,.83),V(.64,.53,.75)}
 local offsets={V(0,0,0),V(-.18,.31,-.16),V(.33,.10,.16)}
 for i=1,(c.low and 2 or 3)do
  object(c,"Lofted boulder",i==1 and "ball" or "wedge",({"987D69","C3A482","AC8E6E"})[i],matte,function(t)
   local cf=CFrame.new(flight(c,t,math.clamp(c.len*.20,1.35,3.3)))*CFrame.Angles(t*(c.calm and .6 or 3.6),t*1.83,.28)
   return cf*CFrame.new(offsets[i]*c.s),sizes[i]*c.s,0
  end)
 end
end
local function doubleCut(c,name,at,dir,life,tint,radius,tilt)
 local basis=aim(at,dir)*CFrame.Angles(.22,.64,tilt)
 strips(c,name,c.low and 5 or 7,function(a,b,t)
  local function p(x)
   local angle=-1.36+(x*.88+t*.12)*2.76
   return basis*V(cos(angle)*radius*c.s,sin(angle)*radius*c.s,-life*.22*t)
  end
  local taper=.18+.82*sin((a+b)*.5*math.pi)
  return p(a),p(b),taper,1,fade(t,.54,1)
 end,tint,.34*c.s,.13*c.s,matte)
end
local function rush(c,uneven)
 local lanes=uneven and 2 or 1
 for j=1,lanes do
  strips(c,uneven and "Scramble arc" or "Shoulder wake",6,function(a,b,t)
   local center=flight(c,t,.18)+c.right*((j-1)*.58-.20)*c.s+up*(j-1)*.24
   local frame=aim(center,c.dir)*CFrame.Angles(.21,uneven and (j-.8)*.67 or -.72,(j-1)*math.pi+(uneven and t*.6 or -.27))
   local function p(u)local ang=(u-.5)*2.60;return frame*V(cos(ang)*.70*c.s,sin(ang)*.70*c.s,0)end
   return p(a),p(b),.20+.8*sin((a+b)*math.pi*.5),1,0
  end,j==1 and (uneven and "E69875" or "FFE09C") or "D78272",.32*c.s,.15*c.s,matte)
 end
end
local function spores(c)
 for i=-1,1 do
  local stem=part(c,"Spore stalk","ball","FFF0B2");local cap=part(c,"Spore cap","ball",i==0 and "F1AA73" or "CCD56A")
  draw(c,function(t)
   local arc=sin(t*math.pi);local p=c.a:Lerp(c.b,t)+up*(arc*(1.22+i*.24))*c.s+c.right*i*(arc*.75+.24*t)*c.s
   local cf=CFrame.new(p)*CFrame.Angles(.12*arc,i*t*1.53,.19*i)
   put(stem,cf*CFrame.new(0,-.12*c.s,0),V(.23,.40,.23)*c.s,0)
   put(cap,cf*CFrame.new(0,.10*c.s,0),V(.63,.38,.59)*c.s,0)
  end)
 end
end
local function bolt(c,impact)
 local data=impact and {{-.38,1.25},{-.65,.08},{.01,.32},{-.19,-.19},{.57,-.13},{.24,-1.13}} or nil
 local n=impact and #data-1 or 6
 local face=cameraFacing(c.b)
 local function pt(i)
  if data then return face*V(data[i+1][1]*c.s,data[i+1][2]*c.s,0)end
  local u=i/n;local k=i==0 or i==n
  return c.a:Lerp(c.b,u)+(k and Vector3.zero or c.right*(i%2==0 and -.51 or .57)*c.s+up*(i%2==0 and .24 or -.23)*c.s)
 end
 for i=1,n do local a,b=pt(i-1),pt(i)
  local rim=part(c,"Arc gold",nil,"F7B94A");local core=part(c,"Arc filament",nil,"FFF1AC",glow)
  draw(c,function(t)
   local u=impact and 1 or clamp(t*n-i+1);local alpha=u<=0 and 1 or impact and fade(t,.56,1) or .10
   local dest=a:Lerp(b,u);span(rim,a,dest,.21*c.s,.19*c.s,alpha);span(core,a+up*.055,dest+up*.055,.09*c.s,.13*c.s,alpha)
  end)
 end
end
local function ice(c)
 object(c,"Rime lance","wedge","68C4DA",matte,function(t)return aim(flight(c,t,.35*c.s),c.dir)*CFrame.Angles(0,0,.72),V(.58,.59,1.34)*c.s,0 end)
 object(c,"Rime bevel","wedge","B8E9EF",glow,function(t)return aim(flight(c,t,.35*c.s)+up*.15*c.s,c.dir)*CFrame.Angles(0,0,.74),V(.23,.28,1.05)*c.s,0 end)
end
local function iceContact(c)
 local n=c.low and 3 or 5
 for i=1,n do local a=((i-.5)/n-.5)*2.83;local front=workspace.CurrentCamera and safe(workspace.CurrentCamera.CFrame.Position-c.ground,-c.forward) or -c.forward
  front=safe(V(front.X,0,front.Z),-c.forward)
  local v=front*cos(a)+front:Cross(up)*sin(a);local at=c.ground+v*1.13*c.s
  object(c,"Rime crystal","wedge",i%2==1 and "4CA5C7" or "95DCE5",matte,function(t)
   local height=(.29+ease(t*3)*1.34)*c.s*(i%2==0 and 1.18 or 1)
   return aim(at+up*height*.46,v)*CFrame.Angles(-.16,0,.18*sin(a)),V(.57*c.s,height,.58*c.s),fade(t,.64,1)
  end)
 end
 burst(c,"Frost",c.b,"C5F3FA",3,up)
end
local function psyche(c)
 for i=1,(c.low and 1 or 2)do local phi=(i-1)*math.pi
  strips(c,"Mirage iris",7,function(a,b,t)
   local center=flight(c,t,.36,c.s*(i==1 and -.49 or .49))
   local cf=aim(center,c.dir)*CFrame.Angles(.18,i==1 and -.70 or .70,phi+t*1.41)
   local function p(u)local angle=(u-.5)*4.71;return cf*V(cos(angle)*.61*c.s,sin(angle)*.61*c.s,0)end
   return p(a),p(b),.25+.75*sin((a+b)*math.pi*.5),1,0
  end,i==1 and "D594CF" or "A380D3",.26*c.s,.14*c.s,matte)
 end
end
local function spirits(c)
 for i=1,(c.low and 1 or 3)do local phase=i*2.094
  local orb=part(c,"Wisp spirit","ball","9484CD");local tail=part(c,"Wisp flame","wedge","94DED4")
  draw(c,function(t)
   local s=sin(t*math.pi)*c.s;local a=phase+t*4.02
   local p=c.a:Lerp(c.b,t)+c.right*(cos(a)*s*.80)+up*(sin(a)*s*.73+s*.24)
   local cf=aim(p,c.dir)*CFrame.Angles(0,0,.19*cos(a))
   put(orb,cf,V(.50,.57,.49)*c.s,0);put(tail,cf*CFrame.new(.09*c.s,.24*c.s,.04*c.s)*CFrame.Angles(0,0,-.48),V(.30,.44,.31)*c.s,0)
  end)
 end
end
local function guard(c)
 local n=c.low and 3 or 6
 for i=1,n do local a=i*tau/n;local outward=V(cos(a),0,sin(a))
  local plate=part(c,"Guard buckler",nil,"927755");local rim=part(c,"Guard rim",nil,"EDD38C");local rivet=part(c,"Guard prism",nil,"FFEBBC",glow)
  draw(c,function(t)
   local p=c.ground+outward*c.s*(1.20+.14*ease(t*3))+up*(1.08*c.s)
   local cf=aim(p,outward)
   put(plate,cf,V(.75,.87,.21)*c.s,fade(t,.68,1))
   put(rim,cf*CFrame.new(0,.35*c.s,-.02*c.s),V(.78,.16,.25)*c.s,fade(t,.68,1))
   put(rivet,cf*CFrame.new(0,.013*c.s,-.14*c.s)*CFrame.Angles(0,0,.79),V(.27,.27,.09)*c.s,fade(t,.68,1))
  end)
 end
 burst(c,"GuardSeal",c.b,"E9C790",1,up)
end
local function blossom(c)
 local face=cameraFacing(c.b+up*.18*c.s);local n=c.low and 4 or 5
 for i=1,n do local a=i*tau/n
  object(c,"Mend petal","ball",i%2==1 and "F4A0AB" or "F9BDAB",matte,function(t)
   local open=.22+.77*ease(t*3)
   return face*CFrame.new(cos(a)*.35*c.s*open,sin(a)*.35*c.s*open+.22*c.s*t,0)*CFrame.Angles(0,0,a),
    V(.53,.36,.21)*c.s*open,fade(t,.67,1)
  end)
 end
 object(c,"Blossom heart","ball","FFE28B",matte,function(t)return face*CFrame.new(0,t*.22*c.s,-.12*c.s),V(.34,.34,.22)*c.s,fade(t,.67,1)end)
 burst(c,"Petal",c.b,"F2A9B8",3,up)
end
local function eye(c)
 local cf=cameraFacing(c.b)
 for _,sign in {-1,1} do
  strips(c,"Mirage lid",6,function(a,b,t)
   local function p(u)return cf*V((u-.5)*2.12*c.s,sign*sin(u*math.pi)*(.31+.20*sin(t*math.pi))*c.s,0)end
   return p(a),p(b),.55+.45*sin((a+b)*math.pi*.5),1,fade(t,.61,1)
  end,sign<0 and "B88CCE" or "E4A4D6",.18*c.s,.15*c.s,matte)
 end
 object(c,"Mirage pupil","ball","8365AC",matte,function(t)return cf,V(.35,.54,.18)*c.s,fade(t,.59,1)end)
 burst(c,"Echo",c.b,"EABBEF",2,-c.dir)
end
local function release(c,name)
 if name=="Flare" then fire(c)
 elseif name=="Root" then roots(c)
 elseif name=="Ripple" then ripple(c)
 elseif name=="Gust" then gust(c)
 elseif name=="Quake" then quake(c)
 elseif name=="Boulder" then stones(c)
 elseif name=="Rush" or name=="Struggle" then rush(c,name=="Struggle")
 elseif name=="Spore" then spores(c)
 elseif name=="Arc" then bolt(c,false)
 elseif name=="Rime" then ice(c)
 elseif name=="Mirage" then psyche(c)
 elseif name=="Wisp" then spirits(c)
 elseif name=="Brace" then doubleCut(c,"Guard gather",c.a,c.forward,0,"D2AF78",.68,.74)
 elseif name=="Mend" then sprigs(c,"Opening bud",c.a,function(t,i)return c.right*(i==1 and -1 or 1)*.29*c.s+up*.13*ease(t)*c.s end,2,"A5D488")
 end
end
local hitDuration={Ember=.22,Flare=.26,Root=.54,Ripple=.39,Gust=.34,Quake=.46,Boulder=.42,Rush=.24,Struggle=.29,Spore=.48,Arc=.28,Rime=.47,Mirage=.41,Wisp=.47,Brace=.58,Mend=.62}
local function contact(c,name)
 if name=="Flare" then contactStar(c,"FFD373")
 elseif name=="Root" then rootContact(c)
 elseif name=="Ripple" then splash(c)
 elseif name=="Gust" then
  local basis=cameraFacing(c.b)
  for i=1,(c.low and 1 or 2)do local offset=(i-1)*.39
   strips(c,"Curl of air",7,function(a,b,t)
    local function pos(v)return basis*V((v-.5)*2.15*c.s,(sin(v*math.pi+.36)*.50+v*.42-offset+t*.19)*c.s,0)end
    return pos(a),pos(b),.18+.82*sin((a+b)*math.pi*.5),1,fade(t,.60,1)
   end,i==1 and "F6F3D9" or "BEDFBC",.28*c.s,.16*c.s,matte)
  end
  sprigs(c,"Tossed golden leaf",c.b,function(t,i,a)return basis.RightVector*(cos(a)*ease(t)*1.15*c.s)+up*(sin(a)*ease(t)*.75*c.s) end,c.low and 1 or 3,"F7CD61","E6A943")
  burst(c,"BladeCrescent",c.b,"E8EFD4",2,c.dir)
 elseif name=="Quake" then
  scattering(c,"Heaved stone",{"9A806D","CBA984"},"wedge",c.low and 3 or 6,c.ground,1.47,1.10);burst(c,"Scree",c.ground,"C5A98D",4,up)
 elseif name=="Boulder" then scattering(c,"Stone chip",{"927963","CDA982"},nil,c.low and 3 or 5,c.b,.93,.66);burst(c,"BasaltFlakes",c.b,"C3A180",3,up)
 elseif name=="Rush" or name=="Struggle" then
  doubleCut(c,"Contact crescent",c.b,cameraFacing(c.b).LookVector,0,name=="Rush" and "FFD385" or "EEA687",.89,-.41)
  if name=="Struggle" then doubleCut(c,"Crossing crescent",c.b+up*.14,cameraFacing(c.b).LookVector,0,"D78774",.64,2.50) end
  burst(c,"CutSpecs",c.b,"FFD6A0",3,-c.dir)
 elseif name=="Spore" then scattering(c,"Pollen puff",{"D3D97B","F5C191"},"ball",c.low and 3 or 6,c.b,1.00,.37);burst(c,"PollenStar",c.b,"DDE39F",3,up)
 elseif name=="Arc" then bolt(c,true);burst(c,"SparkFork",c.b,"FFE992",c.low and 1 or 2,-c.dir)
 elseif name=="Rime" then iceContact(c)
 elseif name=="Mirage" then eye(c)
 elseif name=="Wisp" then doubleCut(c,"Spirit crescent",c.b,cameraFacing(c.b).LookVector,0,"AE94D7",1.03,.45);burst(c,"DuskCrescent",c.b,"B8ACF3",2,-c.dir);burst(c,"Spirit",c.b,"9DE1D8",2,up)
 elseif name=="Brace" then guard(c)
 elseif name=="Mend" then blossom(c) end
end
function Effects:move(name,phase,opts,soundOnly,visualOnly)
 if not soundOnly then prepareImages(moveTextures[name]) end
 if not moveColor[name] or self.dead then return end
 opts=opts or {};phase=phase=="windup" and "charge" or phase
 if phase~="charge" and phase~="release" and phase~="contact" and phase~="miss" then return end
 local a=position(opts.origin or opts.source);local b=position(opts.target) or a
 if not a or not b then return end
 if phase=="contact" and opts.missed then phase="miss" end
 if not visualOnly then Sounds.move(name,phase,(phase=="charge" or phase=="release") and a or b,opts,self) end
 if soundOnly or phase=="miss" then return end
 local duration=phase=="contact" and hitDuration[name] or math.clamp(tonumber(opts.duration or opts.travel) or (phase=="charge" and .27 or .46),.04,2.2)
 local c=context(self,opts,duration);if not c then return end
 if phase=="charge" then
  if name=="Flare" then
   object(c,"Muzzle ember",nil,"FFAB46",glow,function(t)
    local sz=(.13+.24*ease(t))*c.s
    local at=opts.originAt and position(opts.originAt()) or c.a
    return aim(at,c.dir)*CFrame.Angles(.17,.2,.20+t*.3),V(sz,sz,sz),.17
   end)
  elseif name=="Quake" then burst(c,"Scree",c.feet,"CBA789",2,up)
  elseif name=="Ripple" then orbitRing(c,"Water gather",function()return c.feet+up*.10 end,function(t)return c.s*(.57-.30*t)end,.08*c.s,"7EDBE8",0)
  elseif name=="Root" then sprigs(c,"Root bud",c.feet,function(t,i)return V((i-1.5)*.24,.15+.15*t,0)*c.s end,2,"93C550")
  elseif name=="Gust" then burst(c,"BladeCrescent",c.a,"DAE9C8",1,c.dir)
  else
   local textures=moveTextures[name]
   burst(c,textures and textures[1],c.a,moveColor[name],1,c.dir)
  end
 elseif phase=="release" then
  if opts.missed then
   c.b+=c.right*(2.70*c.s)+up*.27;c.ground+=c.right*2.70*c.s;c.dir=safe(c.b-c.a,c.dir)
  end
  release(c,name)
 elseif opts.immune then
  doubleCut(c,"Deflection",c.b,cameraFacing(c.b).LookVector,0,"C8CED7",.63,1.25)
 else contact(c,name);if opts.critical and not c.low then burst(c,"SilkFlare",c.b,"FFE5A0",1,-c.dir) end end
 play(c)
end
local foxRushDuration={rushScrape=.32,rushScrapeHeavy=.36,rushPushOff=.30,rushSkid=.26,rushImpact=.13,rushBow=.76}
function Effects:foxRush(beat,opts)
 if not rushArtPreloaded then
  local art=RS:FindFirstChild("FoxRushArt")
  if art then
   rushArtPreloaded=true
   local ids={}
   for _,mesh in art:GetChildren() do if mesh:IsA("MeshPart") then table.insert(ids,mesh) end end
   task.spawn(function() pcall(function() ContentProvider:PreloadAsync(ids) end) end)
  end
 end
 local c=context(self,opts,foxRushDuration[beat])
 if not c then return end
 local axis=safe(opts.axis or c.forward,c.forward)
 local right=axis:Cross(up)
 local heavy=beat=="rushScrapeHeavy" or beat=="rushPushOff"
 if beat=="rushBow" then
  local art=RS:FindFirstChild("FoxRushArt")
  if not art then return end
  local pieces={}
  c.meshes={}
  for _,source in art:GetChildren() do
   if not source:IsA("MeshPart") or sharedParts>=162 then continue end
   local shell=source.Name=="RushAmberBow"
   if c.low and source.Name=="RushOuterCrest" then continue end
   local mesh=source:Clone()
   mesh.Transparency=1;mesh.Parent=self.root
   table.insert(c.meshes,mesh);sharedParts+=1
   table.insert(pieces,{mesh=mesh,offset=source.Position,size=source.Size,shell=shell})
  end
  local function muzzle()
   return opts.originAt and position(opts.originAt()) or c.a
  end
  local bodyScale=math.clamp((opts.sourceHeight or 4)/4,.62,1.40)
  draw(c,function(t)
   local age=t*c.d
   local build=smooth(age/.425)
   local snap=ease((age-.478)/.053)
   local breakUp=smooth((age-.594)/.14)
   local quiet=math.sin(math.pi*fade(age,.41,.478))*.13
   local factor=(.18+.61*build-quiet+.99*snap+.29*breakUp)*bodyScale
   local position=muzzle()+axis*(.43+.15*build+.21*snap)-up*(.05+.21*snap)
   local base=aim(position,axis)
   for i,piece in pieces do
    local offset=piece.offset*factor
    if not piece.shell then
     offset+=V(piece.offset.X*.72,.18*(i%2==0 and -1 or 1),.55)*breakUp
    end
    local opacity=piece.shell and (.89-.26*build-.19*snap) or (.94-.54*build-.36*snap)
    put(piece.mesh,base*CFrame.new(offset),piece.size*factor,opacity+(1-opacity)*breakUp)
   end
  end)

  -- Outside air accelerates into the pressure seam, then disappears on release.
  for i=1,(c.low and 2 or 4) do
   strips(c,"Rush gathering wind",c.low and 3 or 6,function(a,b,t)
    local age=t*c.d
    local u=clamp(age/.435)
    local center=muzzle()+axis*.24-up*.34
    local function point(v)
     local theta=i*1.71+u*u*7.8-v*1.08
     local radius=(2.24-1.66*ease(u)+.64*(1-v))*bodyScale
     return center+right*(cos(theta)*radius)+up*(sin(theta)*radius*.49)
      -axis*((1-u)*(1.24+1.64*v)+.31*v)*bodyScale
    end
    local visible=fade(age,.014+i*.028,.137+i*.028)*(1-fade(age,.41,.467))
    return point(a),point(b),.27+.73*b,1,1-.76*visible
   end,i%2==0 and "6DAFAE" or "FFE8B8",.102*bodyScale,.073*bodyScale,i%2==0 and matte or glow)
  end

  -- Keep the acceleration lines on the flanks, with their tails behind Fox.
  for i=1,(c.low and 2 or 6) do
   local tail=part(c,"Rush speed ribbon",nil,i%2==1 and "FFF0C7" or "83BFC0",i==3 and glow or matte)
   draw(c,function(t)
    local age=t*c.d
    local delay=(i%3)*.017
    local u=clamp((age-.48-delay)/.24)
    local visibility=fade(age,.478+delay,.508+delay)*(1-fade(age,.64,.724))
    local lane=(i%2==1 and 1 or -1)*(.74+i*.16+.52*u)
    local at=muzzle()+right*lane*bodyScale-up*(.24+i*.047)-axis*(.33+1.03*u)
    local length=(.94+2.48*ease(u)+i*.11)*bodyScale
    span(tail,at,at-axis*length,.088*bodyScale,.058*bodyScale,1-.87*visibility)
   end)
  end

  -- A broken ring stays at takeoff and expands into the space Fox left.
  local ringOrigin=c.feet+up*.78-axis*.81
  local cam=workspace.CurrentCamera
  local toward=cam and safe(cam.CFrame.Position-ringOrigin,right) or right
  local plane=aim(ringOrigin,safe(axis+up*.46+toward*.66,axis))
  for i=1,(c.low and 2 or 3) do
   strips(c,"Rush launch gust",c.low and 4 or 8,function(a,b,t)
    local age=t*c.d
    local u=ease((age-.477)/.247)
    local function point(v)
     local theta=i*2.08+v*(i==2 and 1.39 or 1.70)+u*.24
     local radius=(.53+2.91*u)*bodyScale
     return plane*V(cos(theta)*radius,sin(theta)*radius*.72,.72*u)
    end
    local tail=sin((a+b)*math.pi*.5)
    local alpha=1-.87*fade(age,.477,.506)*(1-fade(age,.556,.735))
    return point(a),point(b),.32+.68*tail,1,alpha
   end,i==2 and "679A98" or (i==3 and "D99A55" or "FFF1CF"),.115*bodyScale,.075*bodyScale,i==1 and glow or matte)
  end
 elseif beat=="rushImpact" then
  local stripes=c.low and 2 or 3
  for i=1,stripes do
   local flank=(i-2)*.34
   local direction=safe(axis+right*flank+up*(.21+i*.1),axis)
   local tint=i==2 and "FFF2CD" or "C79263"
   object(c,"Fox Rush impact",nil,tint,i==2 and glow or matte,function(t)
    local at=c.a+direction*(.17+.52*ease(t))
    return aim(at,direction),V(.065,.080,(.46-.26*t)*c.s),t>.66 and 1 or .04
   end)
  end
 else
  local back=-axis
  burst(c,"FoxRushScrape",c.a,heavy and "D3B48E" or "CFB092",heavy and 2 or 1,back+up*.24)
  local count=c.low and 2 or heavy and 5 or 3
  for i=1,count do
   local spread=((i-1)/math.max(count-1,1)-.48)*.94
   local kick=back*(heavy and .87 or .53)+right*spread
   local shade=i%2==0 and "A37A56" or "C49D70"
   object(c,"Fox Rush grit",nil,shade,matte,function(t)
    local at=c.a+kick*(.10+1.30*ease(t))+up*(.04+(.17+i*.026)*sin(t*math.pi))
    local size=.115+.026*(i%3)
    return CFrame.new(at)*CFrame.Angles(i*.40+t*2.1,.7*i+t*2,.45+i*.38),V(size,size*.78,size*1.25),fade(t,.66,1)
   end)
  end
  if beat=="rushPushOff" and not c.low then
   for i=1,2 do
    local band=i==1 and -.22 or .24
    local trail=part(c,"Fox Rush low wake",nil,"DBB38A")
    draw(c,function(t)
     local start=c.a+right*band+up*.12+back*(.2+t*.44)
     span(trail,start,start+back*(.72-.21*t),.085,.061,fade(t,.11,.72))
    end)
   end
  end
 end
 play(c)
end

local actionLength={summon=.53,recall=.44,capture=.45,breakout=.37,catch=.55,heal=.67,evolve=.88,faint=.42,
 serviceSeal=.61,hatch=1.03,reward=.63,level=.72}
function Effects:action(name,opts)
 if self.dead or not actionLength[name] then return end
 opts=opts or {};local a=position(opts.origin or opts.source);local b=position(opts.target) or a;if not a then return end
 Sounds.action(name,name=="recall" and a or b,opts,self)
 local c=context(self,opts,math.clamp(tonumber(opts.duration) or actionLength[name],.10,2.5));if not c then return end
 local color=opts.item=="BrightPrism" and "FFD778" or "77DFCF"
 if name=="heal" then blossom(c)
 elseif name=="serviceSeal" then
  local face=cameraFacing(c.b)
  for i,sz in {V(.61,.18,.095),V(.18,.61,.096)} do
   object(c,"Recovery cross",nil,"AAF3BC",glow,function(t)
    local lift=up*(.26*ease(t));return face+lift,sz*c.s*(.79+.2*ease(t)),fade(t,.72,1)
   end)
  end
  orbitRing(c,"Recovery halo",function()return c.b-up*.25 end,function(t)return .18+.65*ease(t)end,.078,"61D8BE",0)
 elseif name=="reward" or name=="level" or name=="hatch" then
  local face=cameraFacing(c.b);local n=c.low and 2 or 4
  if name=="hatch" then
   for i=1,2 do
    object(c,i==1 and "Speckled egg crown" or "Egg cradle","ball",i==1 and "FFE4A7" or "F4B977",matte,function(t)
     local open=ease((t-.38)/.49);local sign=i==1 and 1 or -1
     local shake=c.calm and 0 or sin(t*26)*sin(clamp(t/.42)*math.pi)*.13
     return face*CFrame.new(sign*(.33*open+shake),sign*(.15+.53*open),0)*CFrame.Angles(0,0,sign*(shake+open*.60)),
      V(.83,i==1 and .77 or .65,.83)*c.s,fade(t,.75,1)
    end)
   end
  end
  for i=1,n do local angle=(i-.5)*tau/n
   object(c,name=="hatch" and "Eggshell chip" or name=="level" and "Rising gold star" or "Reward coin",name=="hatch" and "wedge" or nil,
    name=="hatch" and (i%2==0 and "F9CF9E" or "FFF1CA")or i%2==0 and "FFBF42"or "FFE485",matte,function(t)
    local u=name=="hatch" and clamp((t-.38)/.62) or t
    local curve=name=="hatch" and sin(u*math.pi)or ease(u)
    local p=face*V(cos(angle)*(.24+.59*ease(u))*c.s,(sin(angle)*.31+.76*curve)*c.s,0)
    return CFrame.new(p)*face.Rotation*CFrame.Angles(0,u*2,.66+i),V(.28,.28,.13)*c.s,name=="hatch" and u==0 and 1 or fade(u,.59,1)
   end)
  end
  if name~="reward" then burst(c,"PollenStar",c.b,"FFE59A",c.low and 1 or 3,up)end
 elseif name=="catch" then
  contactStar(c,"F9D568",true)
  if not c.low then scattering(c,"Catch confetti",{"9EE6CC","F9BC83"},"wedge",4,c.b,.92,.9) end
 elseif name=="faint" then
  for i=1,(c.low and 1 or 3)do
   object(c,"Settling mote","ball","CEBFD4",matte,function(t)return CFrame.new(c.b+c.right*(i-2)*.27+up*(.10+t*.38)),V(.12,.20,.12)*c.s,fade(t,.45,1)end)
  end
 elseif name=="evolve" then
  for _,sign in {-1,1}do
   local cf=cameraFacing(c.b)
   strips(c,"Evolution arc",8,function(a,b,t)
    local function pt(x)local angle=(x-.5)*3.13;return cf*V(sign*(.34+ease(t)*.46+cos(angle)*.75)*c.s,(sin(angle)*1.04+t*.29)*c.s,0)end
    return pt(a),pt(b),.25+.75*sin((a+b)*math.pi*.5),1,fade(t,.72,1)
   end,sign==1 and "FFDC85" or "D8AAE5",.28*c.s,.16*c.s,matte)
  end
  burst(c,"AuraRing",c.ground+up*.12,"DADDAA",1,up)
 else
  local pull=name=="recall" or name=="capture"
  for i=1,(c.low and 1 or 3)do local phi=i*tau/3
   object(c,"Prism mote","ball",name=="breakout" and "FAB292" or color,i==1 and glow or matte,function(t)
    local u=ease(t);local sweep=sin(t*math.pi)*(c.low and .2 or .48)*c.s
    local line=c.a:Lerp(c.b,u);local p=line+(c.right*cos(phi+t*3)+up*sin(phi+t*3))*sweep
    return aim(p,c.dir),V(.21,.22,.44)*c.s,fade(t,.81,1)
   end)
  end
  if not pull then orbitRing(c,"Prism arrival",function()return c.ground+up*.12 end,function(t)return c.s*(.23+1.12*ease(t))end,.105*c.s,color,.07) end
  burst(c,"ChargeVeil",pull and c.a or c.b,color,2,up)
 end
 play(c)
end
return Effects
