local MoveVFX=require(script.Parent.MeadowMoveVFX)
local RS=game:GetService("ReplicatedStorage")
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Actors=require(script.Parent.MeadowActors)
local Score=require(script.Parent.MeadowChoreography)
local Timeline=require(script.Parent.MeadowTimeline)
local Ambient=require(script.Parent.MeadowAmbient)
local Prisms=require(script.Parent.MeadowPrisms)
local Effects=require(RS:WaitForChild("MeadowEffects"))
local player=Players.LocalPlayer
local Presentation={}
local running
local function active(b,i)
 local t=b and b.teams and b.teams[i];return t and t.units and t.units[t.active or 1]
end
local function flat(v)return Vector3.new(v.X,0,v.Z)end
local function snapHP(slot,v)
 if v==nil then return end
 player:SetAttribute("MeadowHitTarget",slot);player:SetAttribute("MeadowHitHP",v)
 player:SetAttribute("MeadowHitSeq",(player:GetAttribute("MeadowHitSeq") or 0)+1)
end
local function disposeActors(s)
 for _,v in s.slots do
  MoveVFX.release(v);v.prepared=false
  if v.actor then v.actor.model:Destroy();v.actor=nil end
 end
end
local function surface(a,toward)
 local pt=Actors.point(a,"chest");local side=flat(toward-pt)
 return pt+(side.Magnitude>.05 and side.Unit or a.base.LookVector)*math.min(a.width,a.depth)*.27
end
local function rushTarget(peer,from)
 if not peer or not peer.actor then return end
 local actor=peer.actor
 local chest=actor.model:FindFirstChild("Breast") or actor.model:FindFirstChild("Body")
 if not chest or not chest:IsA("BasePart") then
  return Actors.point(actor,"chest")
 end
 local toward=(from-chest.Position)*Vector3.new(1,0,1)
 if toward.Magnitude<.05 then return chest.Position end
 local direction=chest.CFrame:VectorToObjectSpace(toward.Unit)
 local half=chest.Size*.5
 local edge=math.min(half.X/math.max(math.abs(direction.X),.001),
  half.Y/math.max(math.abs(direction.Y),.001),half.Z/math.max(math.abs(direction.Z),.001))
 return chest.Position+toward.Unit*(edge-.015)
end

local function poseRound(s,now,motion,clock)
 for i,seat in s.slots do local a=seat.actor
  if not a then continue end
  local p=Score.idle(a.species,motion and clock*.94+i*1.15 or .85,0,"battle",0)
  local acting=seat.acting
  local contact
  if motion and acting and now<=acting.start+acting.length then
   local peer=s.slots[acting.to];local distance=peer and (seat.cf.Position-peer.cf.Position).Magnitude or a.depth
   local span=math.max(.30,distance-(a.depth+(peer and peer.actor and peer.actor.depth or 2))*.47)
   local age=math.max(0,now-acting.start)
   Score.performance(p,a.species,acting.move,age,span/a.height,acting.outcome)
   if acting.move=="Rush" and acting.outcome=="impact"
    and peer and peer.actor and peer.actor.base then
    local beat=Score.beat("Rush",a and a.species or "Fox")
    local elapsed=age-beat[1]-beat[2]
    local point=elapsed>=-.11 and elapsed<.13 and rushTarget(peer,seat.cf.Position)
    local weight=Score.ease((elapsed+.11)/.11)*(1-Score.ease((elapsed-.075)/.055))
    if point then contact={point=point,weight=weight} end
   end
  end
  local react=seat.react
  if motion and react and now>=react.start and now<=react.start+react.duration then
   Score.reaction(p,a.species,react.kind,(now-react.start)/react.duration,react.critical)
  end
  local scale,alpha=1,seat.down and 1 or 0;local form=seat.form
  if form then
   local u=math.clamp((now-form.start)/form.duration,0,1)
   if form.kind=="summon"then scale=.025+.975*Score.ease((u-.13)/.64);alpha=1-scale
   elseif form.kind=="recall"then scale=1-.975*Score.ease((u-.08)/.8);alpha=Score.ease((u-.12)/.67)
   elseif form.kind=="capture"then scale=1-.975*Score.ease((u-.20)/.20);alpha=Score.ease((u-.24)/.21)
   elseif form.kind=="breakout"then scale=.025+.975*Score.ease(u/.64);alpha=1-scale
   elseif form.kind=="faint"then alpha=Score.ease((u-.49)/.51);scale=1-.14*u end
   if not motion then scale=1 end
  end
  a.groundY=seat.cf.Y;Actors.pose(a,seat.cf,p,scale,alpha,contact)
  if a.teamLabel then
   if not a.tagPlaced and scale>.94 then
    local bounds,size=a.model:GetBoundingBox()
    a.teamLabel.StudsOffsetWorldSpace=Vector3.yAxis*(bounds.Y+size.Y*.5-a.teamLabel.Adornee.CFrame.Y+.35)
    a.tagPlaced=true
   end
   a.teamLabel.Enabled=s.own~=nil and a.tagPlaced==true and alpha<.45
  end
 end
end
local function rayParams(s,folder)
 local omit={folder};for _,pl in Players:GetPlayers()do if pl.Character then table.insert(omit,pl.Character)end end
 local params=RaycastParams.new();params.FilterDescendantsInstances=omit;params.RespectCanCollide=true;return params
end
local function layout(s,folder)
 local counts={0,0};local maxDepth={2,2}
 for _,v in s.slots do counts[v.side]+=1;if v.actor then maxDepth[v.side]=math.max(maxDepth[v.side],v.actor.depth)end end
 local span=math.max(9,(maxDepth[1]+maxDepth[2])*.56+4)
 local rank={0,0};local right=s.axis:Cross(Vector3.yAxis);local params=rayParams(s,folder)
 if not s.stageOffset then
  local best=math.huge
  for _,lateral in {0,4,-4,8,-8,12,-12} do
   for _,depth in {0,4,-4} do
    local offset=right*lateral+s.axis*depth
    local lo,hi=math.huge,-math.huge
    for _,t in {-.5,0,.5} do
     local spot=s.origin+offset+s.axis*(span*t)
     local floor=workspace:Raycast(spot+Vector3.yAxis*12,-Vector3.yAxis*23,params)
     if not floor or floor.Normal.Y<.7 or floor.Material==Enum.Material.Water then hi=math.huge;break end
     lo=math.min(lo,floor.Position.Y);hi=math.max(hi,floor.Position.Y)
    end
    local cost=(hi-lo)*6+offset.Magnitude*.22+math.abs(hi-s.origin.Y)*1.3
    if cost<best then best=cost;s.stageOffset=offset end
   end
  end
  s.stageOffset=s.stageOffset or Vector3.zero
 end
 for _,v in s.slots do
  local side=v.side;rank[side]+=1;local stagger=(rank[side]-(counts[side]+1)/2)*5.8
  local foot=s.origin+s.stageOffset+s.axis*(side==1 and -span*.50 or span*.50)+right*stagger
  local floor=workspace:Raycast(foot+Vector3.yAxis*8,-Vector3.yAxis*19,params)
  if floor and floor.Normal.Y>.45 and math.abs(floor.Position.Y-s.origin.Y)<7 then foot=Vector3.new(foot.X,floor.Position.Y,foot.Z)end
  v.cf=CFrame.lookAt(foot,foot+s.axis*(side==1 and 1 or -1))
 end
end
local function updateModel(s,v,unit)
 if not unit or not unit.species then return end
 local changed=not v.unit or v.unit.id~=unit.id or v.unit.species~=unit.species
 if changed then
  if v.actor then v.actor.model:Destroy()end;v.actor=nil;v.form=nil;v.acting=nil;v.react=nil
  v.customMove=nil
 end
 if changed or not v.prepared then
  v.prepared=true
  -- Content modules may yield on first require. Keep the scene update synchronous.
  task.defer(function()
   if v.prepared and v.unit and v.unit.id==unit.id and v.unit.species==unit.species and s.folder.Parent then
    MoveVFX.prepare(unit.species,unit.moves,v)
   end
  end)
 end
 v.unit=unit
 if not v.actor then
  local a=Actors.new(unit.species,s.folder);v.actor=a
  if a then a.model:SetAttribute("MeadowStage",s.id);a.model:SetAttribute("TeamSlot",v.index);a.model:SetAttribute("Rare",unit.rare==true) end
 end
 return changed
end
local function sync(s,b,folder)
 if not b or not b.teams then return end
 s.battle=b
 if s.asleep then return end
 for i,t in b.teams do
  local v=s.slots[i] or {index=i};s.slots[i]=v;v.side=t.side or (i==1 and 1 or 2)
  local u=active(b,i);if u then updateModel(s,v,u);v.down=u.hp~=nil and u.hp<=0 end
  local a=v.actor
  if a and s.own then
   if not a.teamLabel then
    local body=a.parts[1]
    for _,part in a.parts do if part.Size.Magnitude>body.Size.Magnitude then body=part end end
    local tag=Instance.new("BillboardGui");tag.Name="BattleTeam";tag.Adornee=body
    tag.Size=UDim2.fromOffset(74,26);tag.Enabled=false
    tag.MaxDistance=85;tag.LightInfluence=0;tag.Parent=a.model
    local label=Instance.new("TextLabel");label.Name="Team";label.Size=UDim2.fromScale(1,1)
    label.BackgroundTransparency=.08;label.Font=Enum.Font.BuilderSansBold;label.TextSize=17
    label.TextColor3=Color3.new(1,1,1);label.Parent=tag
    local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(.45,0);corner.Parent=label
    local edge=Instance.new("UIStroke");edge.Name="Accent";edge.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;edge.Thickness=1.5;edge.Parent=label
    a.teamLabel=tag
   end
   local ally=v.side==(b.teams[s.own].side or (s.own==1 and 1 or 2))
   a.teamLabel.Team.Text=i==s.own and "Yours" or ally and "Ally" or "Foe"
   a.teamLabel.Team.BackgroundColor3=Color3.fromHex(ally and "284F46" or "6D2941")
   a.teamLabel.Team.Accent.Color=Color3.fromHex(ally and "A3DDBB" or "F6A698")
  end
 end
 layout(s,folder)
end
local function context(s,mark,now,occurred)
 local e=mark.e;local from=s.slots[e.from or 1];local to=s.slots[e.to or ((e.kind=="capture" or e.kind=="breakout") and 2 or e.from or 1)]
 if not from or not to or not from.actor or not to.actor or not from.actor.base or not to.actor.base then return end
 local b=Score.beats[mark.move];local src=Actors.point(from.actor,b and b[4] or "chest")
 local cam=workspace.CurrentCamera
 local dst=surface(to.actor,cam and cam.CFrame.Position or from.cf.Position)
 return {origin=src,target=dst,axis=from.cf.LookVector,sourceGround=from.cf.Position,targetGround=to.cf.Position,
  originAt=function()if from.actor and from.actor.base then return Actors.point(from.actor,b and b[4] or "chest")end;return src end,
  duration=mark.duration,size=to.actor.height,height=to.actor.height,sourceHeight=from.actor.height,age=math.max(0,now-occurred),
  critical=e.critical,immune=e.immune,missed=e.kind=="miss" or mark.result and mark.result.kind=="miss" or false,
  item=e.item,species=to.actor.species}
end
local function caption(s,text)if s.own and text and player:GetAttribute("VW_practice")~=true then player:SetAttribute("MeadowCaption",text)end end -- no captions in the practice arena
local function apply(s,m,at,now,round,out)
 local e=m.e;local kind=m.kind;local from=s.slots[e.from or 1]
 local toIndex=e.to or ((kind=="capture" or kind=="catch" or kind=="breakout") and 2 or e.from or 1)
 local to=s.slots[toIndex]
 if kind=="windup" and from then
  local outcome=m.result and m.result.kind
  if m.result and m.result.immune then outcome=nil end
  from.acting={start=at,move=m.move,length=m.duration,to=toIndex,outcome=outcome}
  if m.move=="Rush" and outcome=="miss" and to then
   local beat=Score.beat("Rush",from.unit.species)
   to.react={kind="rushDodge",start=at+beat[1]+beat[2]-.085,duration=beat[3]+.085}
  end
  caption(s,(from.unit.nickname or from.unit.species).." used "..m.move.."!")
 elseif kind=="contact" and to then
  local foxRush=m.move=="Rush" and from~=nil -- every species uses the cute Rush now
  if e.kind=="impact" and not e.immune then
   to.react={kind=foxRush and "rushHit" or m.move=="Gust" and "gustHit" or m.move=="Leafage" and "leafageHit" or m.move=="VerdantStorm" and "stormHit" or m.move=="CinderBarrage" and "cinderHit" or m.move=="Inferno" and "infernoHit" or m.move=="SplashJet" and "splashHit" or m.move=="Ripple" and "rippleHit" or m.move=="Riptide" and "riptideHit" or "hit",start=(m.move=="VerdantStorm" or m.move=="CinderBarrage" or m.move=="Inferno") and at-.8 or m.move=="Ripple" and at-.7 or m.move=="Riptide" and at-4.4 or at,duration=m.move=="Leafage" and 1.7 or m.move=="VerdantStorm" and 8.8 or m.move=="CinderBarrage" and 5.7 or m.move=="Inferno" and 11.1 or m.move=="SplashJet" and 7.33 or m.move=="Ripple" and 3.4 or m.move=="Riptide" and 7.0 or m.duration,critical=e.critical}
  elseif e.kind=="miss"then
   if not foxRush or not to.react or to.react.kind~="rushDodge" then
    to.react={kind="dodge",start=at,duration=m.duration}
   end
   caption(s,"The attack missed.")
  elseif e.kind=="heal"then to.react={kind="greet",start=at,duration=m.duration}end
  if s.own and e.hp~=nil then snapHP(toIndex,e.hp)end
 elseif kind=="damage" or kind=="help"then
  if to and (not e.unit or to.unit and to.unit.id==e.unit) then
   if s.own and e.hp~=nil then snapHP(toIndex,e.hp)end
   to.react={kind=kind=="help" and "greet" or "hit",start=at,duration=m.duration}
  end
  caption(s,e.text)
 elseif kind=="faint" or kind=="recall" or kind=="capture" or kind=="breakout" then
  if to then to.form={kind=kind,start=at,duration=m.duration};to.down=kind=="faint"
   if kind=="faint"then to.react={kind="faint",start=at,duration=m.duration}end
  end
  caption(s,kind=="capture" and "The prism closes…" or kind=="breakout" and "It broke free!" or e.text)
 elseif kind=="catch"then caption(s,e.text)
 elseif kind=="switch" and to then
  local team=round.final and round.final.teams[toIndex];local unit
  if team then for _,v in team.units do if v.id==e.unit then unit=v;break end end end
  if not unit and e.species then unit={species=e.species,id=e.unit,nickname=e.label,level=e.level,rare=e.rare}end
  if unit then updateModel(s,to,unit);to.down=false;to.form={kind="summon",start=at,duration=m.duration};to.react={kind="greet",start=at+.2,duration=.63};caption(s,e.text)end
 elseif kind=="note"then caption(s,e.text)end
 local age=now-at
 -- A custom renderer can seek its timeline after a delayed round packet or frame.
 local ongoing=kind=="windup" and age<m.duration and from and from.unit and MoveVFX.get(from.unit.species,m.move)
 if age<=.28 or ongoing then table.insert(out,{mark=m,at=at})end
end
local function customMove(s,m,ctx,from,at,definition,phase)
 if m.kind~="windup" then
  local cast=from.customMove
  if phase and not definition.ownSound then s.fx:move(m.move,phase,ctx,cast~=nil and cast.move==m.move and cast.playing==true) end
  return
 end
 local actor=from.actor
 local result=m.result
 local target=s.slots[m.e.to or (result and result.to) or (definition.context=="flare" and 2 or 1)]
 if definition.targetFoe then for _,seat in s.slots do if seat~=from and seat.actor then target=seat;break end end end -- Howl: self move aimed at the foe
 local customContext=table.clone(ctx)
 if target and target.cf then customContext.targetGround=target.cf.Position end
 customContext.sourceModel=actor.model
 customContext.targetModel=target and target.actor and target.actor.model
 customContext.defenseFrom=(from.unit and tonumber(from.unit.stage)) or 0 -- Brace shows DEF +N
 if definition.context=="flare" then
  customContext.sourceGround=from.cf.Position
  customContext.sourceHeight=actor.height
  customContext.origin=Actors.point(actor,"mouth")
  customContext.target=target and target.actor and Actors.point(target.actor,"chest") or customContext.targetGround
  customContext.hit=result==nil and not ctx.missed or result~=nil and result.kind=="impact" and not result.immune
 elseif definition.context=="rush" then
  customContext.hit=result~=nil and result.kind=="impact" and not result.immune
  customContext.travelAt=function()
   if from.actor==actor and actor.base then return actor.base.Position end
  end
  customContext.frontAt=function()
   if from.actor==actor and actor.base then return Actors.point(actor,"mouth") end
  end
  customContext.impactAt=function()
   return rushTarget(target,from.cf.Position)
  end
 end
 local cast={move=m.move}
 from.customMove=cast
 local root=s.fx.root
 customContext.isCurrent=function()
  return from.customMove==cast and from.actor==actor and not s.asleep and player:GetAttribute("VW_effects")~=false and root:IsDescendantOf(workspace)
 end
 -- Charge audio follows the timeline even when the visual renderer has to yield.
 if not definition.ownSound then s.fx:move(m.move,"charge",customContext,true) end
 task.defer(function()
  if not customContext.isCurrent() then return end
  cast.playing=MoveVFX.play(definition,root,customContext,at)
  cast.failed=not cast.playing
  if not customContext.isCurrent() then return end
  if cast.failed then
   ctx.duration=Score.beat(m.move,m.e.species)[1]
   ctx.age=math.max(0,workspace:GetServerTimeNow()-at)
   s.fx:move(m.move,"charge",ctx,false,true)
  end
 end)
end
local function effects(s,m,at,now)
 local ctx=context(s,m,now,at);if not ctx then return end
 local k=m.kind
 local from=s.slots[m.e.from or 1]
 local definition=from and from.actor and MoveVFX.get(from.actor.species,m.move)
 if definition and (k=="release" or k=="windup" or k=="contact") then
  local phase=k=="release" and "release" or k=="contact" and (ctx.missed and "miss" or "contact")
  customMove(s,m,ctx,from,at,definition,phase)
  return
 end
 if k=="release" then s.fx:move(m.move,"release",ctx)
 elseif k=="windup" then ctx.duration=Score.beat(m.move,m.e.species)[1];s.fx:move(m.move,"charge",ctx)
 elseif k=="contact" then s.fx:move(m.move,m.e.kind=="miss" and "miss" or "contact",ctx)
 elseif k=="help"then
  local seat=s.slots[m.e.to or m.e.from or 1]
  if not m.e.unit or seat and seat.unit and seat.unit.id==m.e.unit then s.fx:action("heal",ctx)end
 elseif k=="throw" or k=="switch" or k=="recall" or k=="capture" or k=="breakout" or k=="catch" then
  local caster=s.slots[m.e.from or 1];local victim=s.slots[m.e.to or 2]
  local feet=ctx.targetGround;local bed=feet+victim.cf.RightVector*.56+Vector3.yAxis*.52
  local hand=caster.cf.Position-caster.cf.LookVector*2.3+Vector3.yAxis*2.0
  local user=tonumber(s.owners[caster.index])
  local pl=user and Players:GetPlayerByUserId(user);local char=pl and pl.Character;local palm=char and (char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm"))
  if palm and (palm.Position-feet).Magnitude<16 then hand=palm.Position end
  if k=="throw" then s.prisms:show("capture",m.e.item,hand,bed,at,m.duration);return end
  if k=="switch" then
   s.prisms:show("summon",m.e.item,hand,bed,at,m.duration);ctx.origin=bed;s.fx:action("summon",ctx)
  elseif k=="recall" then
   s.prisms:show("recall",m.e.item,hand,bed,at,m.duration);ctx.origin=ctx.target;ctx.target=hand;s.fx:action(k,ctx)
  elseif k=="capture" then ctx.origin=ctx.target;ctx.target=bed;s.fx:action(k,ctx)
  else ctx.origin=bed;if k=="catch"then ctx.target=bed end;s.fx:action(k,ctx)end
 elseif k=="faint"then s.fx:action(k,ctx)
 elseif k=="note" then
  local kind=m.e.kind
  if kind=="evolve" or kind=="reward" or kind=="level" then
   local recipient=s.slots[s.own or 1]
   if kind=="level" and m.e.id then
    recipient=nil;for _,seat in s.slots do if seat.unit and seat.unit.id==m.e.id then recipient=seat;break end end
   end
   if recipient and recipient.actor and recipient.actor.base then
    ctx.target=Actors.point(recipient.actor,"crown")+Vector3.yAxis*recipient.actor.height*.13;ctx.origin=ctx.target
    ctx.size=recipient.actor.height;s.fx:action(kind,ctx)
   end
  end
 end
end
function Presentation.start()
 if running then return running end
 local api=RS:WaitForChild("VoxelAdventure");local cue=api:WaitForChild("Presentation");local snapshot=api:WaitForChild("SceneSnapshot")
 local folder=Instance.new("Folder");folder.Name="MeadowFieldPresentation";folder.Parent=workspace
 local stages,finished,conns={},{},{};local ambientEffects=Effects.new(folder);local ambient=Ambient.new(folder,ambientEffects)
 local alive=true;local owner
 local cameraState
 local function clearSilhouette(state)
  if state.hidden then
   for part,alpha in state.hidden do if part.Parent then part.LocalTransparencyModifier=alpha end end
   state.hidden=nil
  end
 end
 local function keepActorsVisible(state)
  local character=player.Character
  local root=character and character:FindFirstChild("HumanoidRootPart")
  if not root then clearSilhouette(state);return end
  local eye=state.shot.Position
  local blocked=false
  for _,focus in state.subjects do
   local ray=focus-eye
   local along=(root.Position-eye):Dot(ray)/math.max(ray:Dot(ray),.01)
   if along>0 and along<1.08 and (eye+ray*along-root.Position).Magnitude<4.5 then blocked=true;break end
  end
  if not blocked then clearSilhouette(state);return end
  if not state.hidden then
   state.hidden={}
   for _,part in character:GetDescendants() do
    if part:IsA("BasePart") or part:IsA("Decal") then state.hidden[part]=part.LocalTransparencyModifier end
   end
  end
  for part in state.hidden do if part.Parent then part.LocalTransparencyModifier=1 end end
 end
 local function frameDuel(s,cam)
  if cameraState and cameraState.cam==cam then
   keepActorsVisible(cameraState)
   cam.CameraType=Enum.CameraType.Scriptable;cam.CFrame=cameraState.shot;cam.Focus=cameraState.target;cam.FieldOfView=48
   return
  end
  if not s.slots[s.own] then return end
  local home=s.slots[s.own];local rival
  for _,seat in s.slots do if seat.cf and home.cf and (seat.cf.Position-home.cf.Position):Dot(home.cf.LookVector)>1 then rival=seat;break end end
  if not rival then return end
  local a,b=home.cf.Position,rival.cf.Position
  local axis=(b-a).Unit;local right=axis:Cross(Vector3.yAxis).Unit
  local mid=(a+b)*.5+Vector3.yAxis*2
  local dist=math.clamp((b-a).Magnitude*1.1,11,23)
  local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
  params.FilterDescendantsInstances={folder,player.Character}
  local best,score=nil,-math.huge
  for _,height in {3.3,5.8,8.3} do
   for _,angle in {-.22,-.55,.22,.55} do
    for _,sign in {1,-1} do
     local offset=(right*sign+axis*angle).Unit*dist+Vector3.yAxis*height
     local block=workspace:Raycast(mid,offset,params)
     local eye=mid+offset*(block and math.clamp((block.Distance-.8)/offset.Magnitude,.15,1) or 1)
     local value=(eye-mid).Magnitude-height*.65
     for _,point in {a,b,a:Lerp(b,.5)} do
      for _,y in {.85,1.7,2.7} do
       if workspace:Raycast(eye,point+Vector3.yAxis*y-eye,params) then value-=12 end
      end
     end
     local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
     if root and (root.Position-eye).Magnitude<dist*.8 then value-=8 end
     local cf=CFrame.lookAt(eye,mid)
     if cf:PointToObjectSpace(a).X<0 then value+=3 end
     if value>score then best,score=cf,value end
    end
   end
  end
  local occluders={}
  local ignore={folder,player.Character}
  for _,point in {a,a:Lerp(b,.25),a:Lerp(b,.5),a:Lerp(b,.75),b} do
   for _,height in {.65,1.2,1.8,2.55} do
    local target=point+Vector3.yAxis*height
    params.FilterDescendantsInstances=ignore
    for _=1,3 do
     local hit=workspace:Raycast(best.Position,target-best.Position,params)
     if not hit then break end
     local part=hit.Instance
     if part==workspace.Terrain or not part:IsA("BasePart") or part.Size.Magnitude>24 then break end
     if occluders[part]==nil then occluders[part]=part.LocalTransparencyModifier end
     part.LocalTransparencyModifier=1
     table.insert(ignore,part)
     params.FilterDescendantsInstances=ignore
    end
   end
  end
  cameraState={occluders=occluders,cam=cam,kind=cam.CameraType,cf=cam.CFrame,focus=cam.Focus,fov=cam.FieldOfView,shot=best,target=CFrame.new(mid),subjects={a+Vector3.yAxis*1.5,b+Vector3.yAxis*1.5}}
  cam.CameraType=Enum.CameraType.Scriptable;cam.FieldOfView=48;cam.CFrame=best;cam.Focus=CFrame.new(mid)
 end
 local function releaseCamera()
   if cameraState then
    local v=cameraState;clearSilhouette(v);cameraState=nil
    for part,value in v.occluders do if part.Parent then part.LocalTransparencyModifier=value end end
    if v.cam==workspace.CurrentCamera and v.cam.CameraType==Enum.CameraType.Scriptable then
     v.cam.CFrame=v.cf;v.cam.Focus=v.focus;v.cam.FieldOfView=v.fov;v.cam.CameraType=v.kind
    end
   end
 end
 local function leaveSeat(s)
  if owner==s then
   releaseCamera()
   owner=nil;player:SetAttribute("MeadowPlaying",false);player:SetAttribute("MeadowCaption",nil);player:SetAttribute("MeadowBattleId",nil)
  end
 end
 local function drop(s)
  leaveSeat(s)
  s.prisms:clear();s.fx:destroy();disposeActors(s);s.folder:Destroy();stages[s.id]=nil
 end
 local function own(s)
  if not s.own or owner==s then return end
  if owner then drop(owner)end
  owner=s;player:SetAttribute("MeadowBattleId",s.id);player:SetAttribute("MeadowPlaying",false);player:SetAttribute("MeadowCaption",nil)

 end
 local nextFinishedExpiry=math.huge
 local function receive(p,quiet)
  if not alive or type(p)~="table" or type(p.id)~="string" then return end
  local now=workspace:GetServerTimeNow();local s=stages[p.id];local seq=p.seq or 0
  if finished[p.id] and seq<=finished[p.id].seq or s and seq<=s.seq then return end
  if p.kind=="end" then
   if s then s.seq=seq;s.ending=true;if p.outOfRange or #s.queue==0 then drop(s)end end
   local expiry=now+180
   finished[p.id]={seq=seq,untilTime=expiry};nextFinishedExpiry=math.min(nextFinishedExpiry,expiry);return
  end
  if not p.battle or typeof(p.origin)~="Vector3" or typeof(p.axis)~="Vector3"then return end
  finished[p.id]=nil
  if not s then
   local grp=Instance.new("Folder");grp.Name=p.id;grp.Parent=folder
   Prisms.prepare()
   s={id=p.id,slots={},queue={},folder=grp,fx=Effects.new(grp),prisms=Prisms.new(grp)};stages[p.id]=s
  end
  local initial=s.seq==nil;s.seq=seq;s.last=now;s.origin=p.origin;s.ending=false;s.owners=p.owners or s.owners or {};local axis=flat(p.axis)
  s.axis=axis.Magnitude>.01 and axis.Unit or Vector3.xAxis;s.encounter=p.encounterId or s.encounter
  local seat=p.participantSlots and p.participantSlots[tostring(player.UserId)]
  if not seat then for i,id in s.owners do if tonumber(id)==player.UserId then seat=i;break end end end
  s.own=seat
  if not seat then leaveSeat(s)end
  own(s)
  if p.kind=="round" then
   local marks,length=Timeline.build(p.events or p.battle.events)
   local prev=s.queue[#s.queue];local at=math.max(p.at or now,prev and prev.at+prev.length or 0)
   table.insert(s.queue,{marks=marks,at=at,length=length,before=p.before or s.battle or p.battle,final=p.battle,index=1})
   if initial then sync(s,p.before or p.battle,folder) end
   if s.own then player:SetAttribute("MeadowPlaying",true)end
  elseif initial or #s.queue==0 then
   sync(s,p.battle,folder)
   if initial and not quiet then s.intro=now end
  end
 end
 table.insert(conns,cue.OnClientEvent:Connect(receive))
 table.insert(conns,player:GetAttributeChangedSignal("VW_effects"):Connect(function()
  local enabled=player:GetAttribute("VW_effects")~=false
  if not enabled then ambientEffects:clearVisuals() end
  for _,scene in stages do
   if not enabled then scene.fx:clearVisuals() end
   for _,seat in scene.slots do
    if not enabled then MoveVFX.release(seat)
    elseif not scene.asleep and seat.unit then MoveVFX.prepare(seat.unit.species,seat.unit.moves,seat) end
   end
  end
 end))
 local empty=table.freeze({})
 local accumulator=0;local clock=0
 table.insert(conns,Run.RenderStepped:Connect(function(dt)
  clock+=dt;accumulator+=dt;if accumulator<1/45 then return end;local elapsed=accumulator;accumulator=0
  local cam=workspace.CurrentCamera;if not cam then return end
  local now=workspace:GetServerTimeNow();local eye=cam.CFrame.Position;local motion=player:GetAttribute("VW_motion")~=false
  local character=player.Character
  local root=character and character:FindFirstChild("HumanoidRootPart")
  local focus=root and root.Position or eye
  if owner then
   if (owner.origin-focus).Magnitude>1200 then releaseCamera()
   elseif not owner.asleep then
    -- free camera in battles by default; set the player attribute VW_lockBattleCam=true for the old framed shot
    if player:GetAttribute("VW_lockBattleCam")==true then frameDuel(owner,cam) elseif cameraState then releaseCamera() end
   end
  end
  local hasStages=next(stages)~=nil
  local hiddenWild,hiddenOwners=hasStages and {} or empty,hasStages and {} or empty
  if now>=nextFinishedExpiry then
   nextFinishedExpiry=math.huge
   for id,entry in finished do
    if entry.untilTime<=now then finished[id]=nil else nextFinishedExpiry=math.min(nextFinishedExpiry,entry.untilTime) end
   end
  end
  for _,s in stages do
   if now-s.last>420 then drop(s);continue end
   if (s.origin-focus).Magnitude>1200 or (not s.own and (s.origin-eye).Magnitude>130) then
    if not s.asleep then s.asleep=true;disposeActors(s);s.fx:clear();s.prisms:clear()end
    while s.queue[1] and now>=s.queue[1].at+s.queue[1].length do s.battle=s.queue[1].final;table.remove(s.queue,1)end
    if s.ending and #s.queue==0 then drop(s)end;continue
   elseif s.asleep then s.asleep=false;sync(s,s.battle,folder) end
   if s.encounter then hiddenWild[s.encounter]=true end
   for _,id in s.owners do if tonumber(id) then hiddenOwners[tonumber(id)]=true end end
   local pending
   local q=s.queue[1]
   if q and now>=q.at then
    if not q.begun then sync(s,q.before,folder);q.begun=true end
    while q.marks[q.index] and now>=q.at+q.marks[q.index].at do
     pending=pending or {}
     local m=q.marks[q.index];apply(s,m,q.at+m.at,now,q,pending);q.index+=1
    end
   end
   if not s.retry or s.retry<now then
    s.retry=now+.42;for _,seat in s.slots do if not seat.actor and seat.unit then updateModel(s,seat,seat.unit)end end
   end
   if s.intro and not q then
    for _,seat in s.slots do if seat.actor then
     seat.form={kind="summon",start=s.intro,duration=.56};seat.react={kind="greet",start=s.intro+.2,duration=.64}
     local pt=seat.cf.Position;local hand=pt-seat.cf.LookVector*2.8+Vector3.yAxis*2;local bed=pt+seat.cf.RightVector*.52+Vector3.yAxis*.50
     s.prisms:show("summon","Prism",hand,bed,s.intro,.55)
     s.fx:action("summon",{origin=bed,target=pt+Vector3.yAxis*seat.actor.height*.43,size=seat.actor.height,duration=.55,species=seat.actor.species})
    end end
   end
   s.intro=nil;poseRound(s,now,motion,clock)
   if pending then for _,p in pending do effects(s,p.mark,p.at,now)end end
   s.prisms:step(now,motion)
   if q and now>=q.at+q.length then
    sync(s,q.final,folder);table.remove(s.queue,1)
    if #s.queue==0 then
     if s.own then player:SetAttribute("MeadowPlaying",false);player:SetAttribute("MeadowCaption",nil)end
     if s.ending then drop(s)end
    end
   end
  end
  ambient:step(elapsed,eye,hiddenWild,hiddenOwners)
 end))
 local recoveryGeneration = 0
 local function requestResync()
  recoveryGeneration += 1
  local generation = recoveryGeneration
  task.spawn(function()
   for attempt=1,3 do
    if not alive or generation ~= recoveryGeneration then return end
    local ok, list = pcall(function() return snapshot:InvokeServer(2) end)
    if not alive or generation ~= recoveryGeneration then return end
    local delay = attempt * .6
    if ok and type(list) == "table" then
     if type(list.retryAfter) ~= "number" then
      for _, packet in list.stages or list do receive(packet,true) end
      return
     end
     delay = math.clamp(list.retryAfter + .03, .05, .55)
    end
    if attempt < 3 then task.wait(delay) end
   end
  end)
 end
 requestResync()
 table.insert(conns,player.CharacterAdded:Connect(requestResync))
 table.insert(conns,player.CharacterRemoving:Connect(function()
  recoveryGeneration += 1
  if owner then drop(owner) end
 end))
 local self={}
 function self:destroy()
  alive=false;for _,c in conns do c:Disconnect()end
  for _,s in stages do drop(s)end;ambient:destroy();ambientEffects:destroy();folder:Destroy();running=nil
 end
 running=self;return self
end
return Presentation
