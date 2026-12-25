local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local Input=game:GetService("UserInputService")
local Gui=game:GetService("GuiService")
local CAS=game:GetService("ContextActionService")
local Prompts=game:GetService("ProximityPromptService")
local Tags=game:GetService("CollectionService")
local Http=game:GetService("HttpService")
local player=Players.LocalPlayer
-- Restore a known starter's move assets while the field UI and session are starting.
-- The authoritative lead takes over the same package interest once its snapshot arrives.
local leadKnown=false
local function warmStarter()
 if leadKnown or player:GetAttribute("VW_effects")==false then return end
 local species=player:GetAttribute("StarterSpecies")
 if species~="Fox" and species~="Sunflare" then return end
 local registry=require(RS:WaitForChild("MeadowMoveVFX"))
 if not leadKnown then registry.prepare(species,{"Flare"},script) end
end
local starterWatch=player:GetAttributeChangedSignal("StarterSpecies"):Connect(warmStarter)
task.defer(warmStarter)
local api=RS:WaitForChild("VoxelAdventure")
local command=api:WaitForChild("Command")
local starter=RS:WaitForChild("VoxelStarterRequest")
local content=require(api:WaitForChild("Content"))
local W=require(RS:WaitForChild("MeadowWidgets"))
local Menus=require(RS:WaitForChild("MeadowMenus"))
local Notice=require(RS:WaitForChild("MeadowNotice"))
local Hud=require(RS:WaitForChild("VoxelHud"):WaitForChild("HudApi"))
local HudArt=require(RS:WaitForChild("MeadowArt"))
local HudActors=require(RS:WaitForChild("MeadowActors"))
local hudGuiRef
local function hudGui() if not (hudGuiRef and hudGuiRef.Parent) then hudGuiRef=player:WaitForChild("PlayerGui"):FindFirstChild("ExplorationHUD") end return hudGuiRef end
local exploring=false
local Battle=require(RS:WaitForChild("VoxelHud"):WaitForChild("BattleApi"))
local Satchel=require(RS:WaitForChild("VoxelHud"):WaitForChild("SatchelApi"))
local battling=false
local battleBridge,battleSubmitMove,battleOpenSatchel,satchelTargets
local Voxels,pushVoxels,openVoxelsWindow
local openSurveyWindow,openHomeWindow,refreshBoards
local pushShop,openShopWindow
local openMapWindow
local C=W.C
local center=Enum.TextXAlignment.Center
local backdrop=W.new("ScreenGui",player:WaitForChild("PlayerGui"),"MeadowStarterBackdrop",{ResetOnSpawn=false,DisplayOrder=14,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,ScreenInsets=Enum.ScreenInsets.None,ClipToDeviceSafeArea=false})
local background=W.new("Frame",backdrop,"GladeBackdrop",{BackgroundColor3=C.teal,BorderSizePixel=0,Size=UDim2.fromScale(1,1)})
W.gradient(background,Color3.fromHex("4B3545"),Color3.fromHex("18141F"))
local dimmer=W.new("Frame",backdrop,"FieldShade",{BackgroundColor3=Color3.fromHex("190F1D"),BackgroundTransparency=.68,BorderSizePixel=0,Size=UDim2.fromScale(1,1),Visible=false})
local gui=W.new("ScreenGui",player:WaitForChild("PlayerGui"),"MeadowHUD",{ResetOnSpawn=false,DisplayOrder=15,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets})
local main=W.new("Frame",gui,"Layout",{BackgroundTransparency=1,Size=UDim2.fromScale(1,1),BorderSizePixel=0})
local surface=W.new("Frame",main,"Views",{BackgroundTransparency=1,Size=UDim2.fromScale(1,1),BorderSizePixel=0})
local state,stamp,stage,starterState,starterBusy=nil,nil,nil,"loading",false
local stack,log,validPrompts={}, {}, {}
local offered,held,lastPrompt,promptTime
local hitHP,trackedSeq,trackedBattle={},0,nil
local transport=require(RS.VoxelHud.CommandClient).new(command,function() return state end)
local starterNames={"Stag","Fox","Cairnback"}
local starterSelection={index=2}
local redraw,request,open,back,close,snapshot,bootStarter
local function node() return stack[#stack] end
local function isPlaying() return player:GetAttribute("MeadowPlaying")==true end
local function desiredBattle() return state and (state.match or state.p.battle) end
local function battle()
 if stage and (stage.pending or isPlaying()) then return stage.before or stage.battle end
 return desiredBattle()
end
local function slot() return stage and (stage.pending or isPlaying()) and stage.slot or state and state.slot or 1 end
local function units()
 local b=battle()
 if b and b.teams[slot()] then
  local team=b.teams[slot()]
  local full=desiredBattle()
  local roster=full and full.teams[slot()] and full.teams[slot()].units
  local values={}
  for n,v in team.units do
   local fallback=roster and roster[n] or state.p.voxels[state.p.party[n]]
   local result=v.species and v or fallback
   if result and result.species then table.insert(values,result) end
  end
  return values,team.active
 end
 local arr={};for _,id in state.p.party do table.insert(arr,state.p.voxels[id]) end
 return arr,table.find(state.p.party,player:GetAttribute("FieldCompanion")) or 1
end
local function maxHP(v) return content.species[v.species][3]+3*v.level+(v.genes or 0) end
local function cap(x) return x:sub(1,1):upper()..x:sub(2) end
local logDetails={}
local function addLog(txt,detail)
 if not txt or txt=="" then return end
 table.insert(log,txt);table.insert(logDetails,detail or {});if #log>55 then table.remove(log,1);table.remove(logDetails,1) end
end
local function notify(msg,kind)
 if player:GetAttribute("VW_practice")==true and kind~="error" then return end -- practice arena: keep the screen clear
 if type(msg)=="string" and msg~="" then Notice.push(player,msg,kind) end
end
local clinicMessage,lastClinicSeal=nil,-math.huge
player:GetAttributeChangedSignal("MeadowCarePhase"):Connect(function()
 if player:GetAttribute("MeadowCarePhase")~="Complete" then return end
 lastClinicSeal=os.clock()
 if clinicMessage then Notice.push(player,clinicMessage.text,"success",true);clinicMessage=nil end
end)
local recent,keys={},{}
-- A command acknowledgement may beat the local timeline, or arrive after it.
-- Keep both paths keyed to the turn displayed to this participant.
local playedTurns,turnOrder={},{}
local activePlaybackId
local recentJournal
local function journal(record,text,isSummary,detail)
 if not text or text=="" or isSummary and record.journalSeen[text] then return end
 record.journalSeen[text]=true
 detail=detail or {};detail.turn=record.turn
 if record.done then addLog(text,detail) else table.insert(record.journal,{text,detail}) end
end
local function turnRecord(id,turn)
 local key=id..":"..turn
 if not playedTurns[key] then
  playedTurns[key]={battle=id,turn=turn,waiting={},journal={},journalSeen={},seen=false,done=false}
  table.insert(turnOrder,key)
  if #turnOrder>48 then playedTurns[table.remove(turnOrder,1)]=nil end
 end
 return playedTurns[key],key
end
local function finishPlayback(id)
 if not id then return end
 for _,key in turnOrder do
  local record=playedTurns[key]
  if record and record.battle==id and record.seen and not record.done then
   record.done=true
   for _,line in record.journal do addLog(line[1],line[2]) end
   table.clear(record.journal)
   for _,pending in record.waiting do notify(pending[1],pending[2]) end
   table.clear(record.waiting)
  end
 end
end
local function milestones(events,key,record)
 local found=false
 for _,e in events or {} do
  local kind=({level="level",reward="reward",evolve="success",capture="capture"})[e.kind]
  if kind and e.text then
   found=true
   local id=key.."|"..e.kind.."|"..tostring(e.id or "").."|"..e.text
   if not recent[id] then
    recent[id]=true;table.insert(keys,id)
    if #keys>64 then recent[table.remove(keys,1)]=nil end
    local message=e.kind=="evolve" and "Evolved into "..e.text or e.text
    if record and not record.done then table.insert(record.waiting,{message,kind}) else notify(message,kind) end
   end
  end
 end
 return found
end
local function closeSilent() table.clear(stack) end
local function leaveCurrent(callback)
 local page=node()
 if not page or not Menus.leave or not Menus.leave(page,callback) then callback() end
end
close=function() leaveCurrent(function() closeSilent();redraw() end) end
back=function()
 if #stack>0 then local old=node();leaveCurrent(function() if node()==old then table.remove(stack);redraw() end end) end
end
open=function(page,marker,options)
 local item=table.clone(options or {});item.name=page;item.marker=marker
 table.insert(stack,item);redraw()
end
local preparedLead
local movePresentation = require(RS.MeadowMoveVFX)
script.Destroying:Once(function() movePresentation.release(script) end)
local function updateState(nextState)
 if not nextState or not nextState.p then return false end
 local prior=desiredBattle()
 local prevInvites=state and #state.invites or 0
 if not prior and state and state.p.seen and nextState.p.seen then
  for species in nextState.p.seen do if not state.p.seen[species] then notify("Discovered "..species,"discovery") end end
 end
 state=nextState;starterState="owned"
 for _,k in {"effects","sound","motion"} do player:SetAttribute("VW_"..k,state.p.settings[k]~=false) end
 local lead=state.p.voxels[state.p.party[1]]
 local key=lead and table.concat({lead.species,table.concat(lead.moves or {},","),tostring(state.p.settings.effects),tostring(state.p.settings.sound)},":")
 if key~=preparedLead then
  preparedLead=key
  if not leadKnown then leadKnown=true;starterWatch:Disconnect() end
  if lead then task.defer(movePresentation.prepare,lead.species,lead.moves,script) else movePresentation.release(script) end
 end
 if #state.invites>prevInvites then notify(state.invites[#state.invites].name.." invited you · open Nearby trainers") end
 local current=desiredBattle()
 if prior and (not current or prior.id~=current.id) or current and not prior then closeSilent() end
 local bits={state.p.rev,current and current.id or "",current and current.turn or 0,state.submitted==true,state.slot or 0,state.tradeId or "",state.tradeRev or 0,state.saving==true,state.rematch and state.rematch.id or 0}
 for _,name in {"peers","invites","group","offers"} do
  local rows={}
  for _,v in state[name] or {} do
   rows[#rows+1]={v.id, v.name or v.player or "", v.kind or "", v.confirmed==true, v.voxel or "", v.item or ""}
  end
  bits[#bits+1]=rows
 end
 local fingerprint=Http:JSONEncode(bits)
 if stamp~=fingerprint then stamp=fingerprint;return true end
 return false
end
request=function(cmd,args,success)
 if cmd=="Deploy" or cmd=="Wild" or cmd=="Trainer" or cmd=="Capture" then require(RS.MeadowPrisms).prepare() end
 local accepted=transport:send(cmd,args,function()
  local issuedAt=os.clock()
  local priorBattle=desiredBattle()
  local battleCommand=cmd=="Move" or cmd=="MatchMove" or cmd=="Capture" or cmd=="BattleItem" or cmd=="Switch" or cmd=="Flee"
  local resultRecord,resultKey
  if priorBattle and battleCommand then resultRecord,resultKey=turnRecord(priorBattle.id,priorBattle.turn) end
  return function(res)
   if not res then
    if cmd~="Snapshot" or not state then notify("Connection interrupted. Please try again.") end
    return
   end
   local changed=updateState(res.state)
   if res.error then
    if cmd~="Snapshot" then notify(res.error,"error") end
   else
    local marked=cmd~="Snapshot" and milestones(res.events,resultKey or "profile:"..tostring(state and state.p.rev or 0),resultRecord)
    if cmd~="Snapshot" and not marked and not resultRecord and res.message and not (res.message:match("^Turn %d") or res.message=="Updated") then
     local tone=({Quest="quest",ResearchClaim="reward",Gather="reward",Heal="success",Hatch="discovery",Evolve="success",Capture="capture",Craft="success"})[cmd]
     if cmd=="Heal" then
      local pending={text=res.message}
      if lastClinicSeal>=issuedAt then Notice.push(player,pending.text,"success",true) else
       clinicMessage=pending
       task.delay(3.2,function()if clinicMessage==pending then clinicMessage=nil;notify(pending.text,"success")end end)
      end
     else notify(res.message,tone) end
    end
    if res.message and (cmd=="Wild" or cmd=="Trainer") then addLog(res.message) end
    if success then success(state,res.message) end
   end
   if changed or cmd~="Snapshot" then redraw() end
  end
 end)
 if not accepted then notify("Please wait for the current action") end
end
snapshot=function() if not transport:isBusy() and (player:GetAttribute("StarterVoxelId") or starterState=="owned") then request("Snapshot",{}) end end
local function round(cmd,args,success)
 local b=desiredBattle()
 if not b or isPlaying() or stage and stage.pending then return end
 args.battle=b.id;args.turn=b.turn
 if state.match then
  if cmd=="Switch" then cmd="MatchMove";args.kind="switch";args.index=args.n;args.n=nil
  elseif cmd=="Move" then cmd="MatchMove";args.kind="move";args.move=args.id;args.id=nil
  elseif cmd=="Flee" then cmd="Forfeit";args={}
  else notify("Items are unavailable in multiplayer battles");return end
 end
 request(cmd,args,success)
end
local function paintItemModel(view,id)
 task.defer(function()
  if not view.Parent then return end
  local package=require(RS.Presentation.VFX.ClientPackages).acquire("InventoryModels")
  if not view.Parent then return end
  local src=package and package:FindFirstChild(id)
  if not src then W.label(view,"Fallback",id,0,0,1,1,16,C.ink,center);return end
  local world=Instance.new("WorldModel");world.Parent=view
  local obj=src:Clone();obj.Parent=world
  local cf,sz=obj:GetBoundingBox()
  local cam=Instance.new("Camera");cam.FieldOfView=34;cam.Parent=view;view.CurrentCamera=cam
  cam.CFrame=CFrame.lookAt(cf.Position+Vector3.new(.65,.46,-1).Unit*math.max(.1,sz.Magnitude*1.28),cf.Position)
 end)
end
local function itemArt(host,id,x,y,w,h)
 if id~="Crest" and id~="Stool" then return W.art(host,id,x,y,w,h) end
 local v=W.place(W.new("ViewportFrame",host,"ItemModel",{BackgroundTransparency=1,LightColor=Color3.fromRGB(255,235,203),Ambient=Color3.fromRGB(175,176,172)}),x,y,w,h)
 paintItemModel(v,id)
end
local renderLegacyPage=require(script.ScreenBindings.LegacyPages)
local function showLegacyPage(l)
 renderLegacyPage(Menus,{l=l,root=surface,player=player,content=content,node=node(),snapshot=function() return state end,
  send=request,battle=battle,units=units,max=maxHP,slot=slot,round=round,open=open,back=back,close=close,
  redraw=redraw,notify=notify,log=log,logDetails=logDetails,itemArt=itemArt},Input,Gui)
end
local wild={
 night=Color3.fromHex("231925"), cobalt=Color3.fromHex("52364E"), slate=Color3.fromHex("614C61"),
 foam=Color3.fromHex("8ED9BA"), apricot=Color3.fromHex("F1B968"), coral=Color3.fromHex("D85D71"),
 cloud=Color3.fromHex("2C1D29"), mist=Color3.fromHex("6D5362"), gold=Color3.fromHex("F5C275"),
 ivory=Color3.fromHex("FFF8EB"), pearl=Color3.fromHex("F1DCC3"),
}
local function glass(parent,name,x,y,w,h,tint,tinted)
 local hue=tint or wild.cobalt
 local panel=W.frame(parent,name,x,y,w,h,wild.night)
 local radius=math.clamp(math.floor(h*.24),7,21)
 W.round(panel,radius);W.edge(panel,hue:Lerp(wild.gold,.38),2)
 local inset=h<26 and 2 or 3
 local fill=W.frame(panel,"Lacquer",inset,inset,w-2*inset,h-2*inset,wild.ivory)
 W.round(fill,math.max(3,radius-inset))
 W.gradient(fill,wild.ivory,tinted and wild.pearl:Lerp(hue,.19) or wild.pearl)
 return panel
end
local function glassButton(parent,name,label,x,y,w,h,fn,tint,reverse,selected)
 local hitW,hitH=math.max(44,w),math.max(44,h)
 local b=W.new("TextButton",parent,name,{Text="",AutoButtonColor=false,Active=true,Selectable=true,BackgroundTransparency=1,BorderSizePixel=0})
 W.place(b,x+(w-hitW)/2,y+(h-hitH)/2,hitW,hitH);b:SetAttribute("ActionLabel",label)
 local face=W.frame(b,"Face",hitW/2,hitH/2,w,h);face.AnchorPoint=Vector2.new(.5,.5)
 W.new("UIScale",face,"Lift",{Scale=1});glass(face,"Glass",0,0,w,h,tint,selected)
 table.insert(W.buttons,b);W.bind(b,fn,nil,reverse)
 return b,face
end
local function pill(p,name,label,x,y,w,h,base,ink)
 local f=W.panel(p,name,x,y,w,h,base or C.teal,math.floor(h/2));W.label(f,"Value",label,3,0,w-6,h,math.clamp(h*.53,14,25),ink or C.light,center);return f
end
local renderStarter=require(script.ScreenBindings.StarterPage)
local function cycleStarter(step)
 starterSelection.index=(starterSelection.index-1+step)%3+1
 redraw()
end
local function starterView(l)
 renderStarter(l,{
  W=W,C=C,Menus=Menus,wild=wild,center=center,Input=Input,Gui=Gui,surface=surface,
  glass=glass,pill=pill,glassButton=glassButton,content=content,starterNames=starterNames,
  bootStarter=bootStarter,starterState=starterState,selection=starterSelection,cycle=cycleStarter,
  isChoosing=function() return not state and starterState=="choose" end,
 })
end
bootStarter=function(choice)
 if starterBusy then return end
 starterBusy=true
 task.spawn(function()
  local ok,res=pcall(starter.InvokeServer,starter,choice)
  starterBusy=false
  if player:GetAttribute("StarterVoxelId") or ok and res and res.state=="owned" then starterState="owned";snapshot()
  elseif ok and res and res.state=="choose" then starterState="choose"
  elseif ok and res and res.state=="busy" then task.delay(.8,function() if not state then bootStarter(choice) end end)
  else starterState="retry";notify("Couldn’t open your save. Try again.") end
  redraw()
 end)
end
-- Plum surfaces and colored team edges keep battle details legible over the world.
local function duelPlate(parent,name,x,y,w,h,accent,selected,bodyColor)
 local radius=math.clamp(h*.28,7,16)
 local shell=W.frame(parent,name,x,y,w,h,wild.night)
 W.round(shell,radius);W.edge(shell,accent,selected and 2 or 1.5)
 local inner=W.frame(shell,"Lacquer",3,3,w-6,h-6,wild.cobalt);W.round(inner,math.max(3,radius-3))
 local shade=bodyColor or wild.cobalt
 W.gradient(inner,shade:Lerp(wild.pearl,.13),wild.night)
 return shell
end
local function status(l,b,i,side)
 local team=b.teams[i];if not team then return end
 local v=team.units[team.active];if not v or not v.species then return end
 local wide,high=l.statusW,l.statusH
 local rival=side=="Rival"
 local x=rival and l.w-l.pad-wide or l.pad
 local y=rival and l.pad or l.h-l.pad-high
 local plaque=W.frame(surface,side.."Status",x,y,wide,high)
 local hp=hitHP[i]~=nil and hitHP[i] or v.hp;local max=v.maxHP or maxHP(v)
 local function battlePlate(offset,top,width,height)
  local accent=rival and wild.coral or wild.foam
  duelPlate(plaque,"Badge",offset,top,width,height,accent,true)
  local notch=W.frame(plaque,"SpeedNotch",offset+(rival and width*.16 or width*.73),top+1,width*.13,3,wild.gold)
  W.round(notch,2)
 end
 local pipSize=math.clamp(math.floor(high*.31),14,24)
 local visible=#team.units
 local pips=W.frame(plaque,"TeamPips",rival and wide-visible*(pipSize+2) or 2,rival and high+2 or -pipSize-4,visible*(pipSize+2),pipSize)
 for n,unit in team.units do
  local alive=(unit.hp or 0)>0
  local ring=W.frame(pips,"Slot"..n,(n-1)*(pipSize+2),0,pipSize,pipSize,n==team.active and wild.gold or wild.slate)
  W.round(ring,pipSize);W.edge(ring,wild.ivory,1)
  local inside=W.frame(ring,"Fill",2,2,pipSize-4,pipSize-4,alive and wild.ivory or wild.slate)
  W.round(inside,pipSize)
  if alive and unit.species then W.portrait(inside,unit.species,0,0,pipSize-4,pipSize-4,"badge") end
 end
 if wide<192 then
  battlePlate(0,0,wide,high)
  local inset=math.max(7,math.floor(wide*.065))
  local bust=math.min(38,math.floor(high*.58),math.floor(wide*.28))
  local pos=rival and wide-inset-bust or inset;local labelX=rival and inset or inset+bust+3
  local labelW=wide-2*inset-bust-3
  W.portrait(plaque,v.species,pos,3,bust,bust,"badge")
  W.fit((W.label(plaque,"Name",v.nickname or v.species,labelX,3,labelW,high*.32,16,wild.ivory)),17)
  W.fit(W.label(plaque,"Level",(rival and "Foe" or "Ally").." · Lv."..v.level,labelX,high*.34,labelW,high*.24,12,wild.foam),13)
  local readW=math.max(40,math.floor(wide*.36));local barY=math.floor(high*.69)
  W.hp(plaque,"Health",inset,barY,wide-2*inset-readW-3,math.max(8,high*.16),hp,max,side,v.id)
  W.fit(W.label(plaque,"HP",hp.."/"..max,wide-inset-readW,barY-4,readW,high*.28,13,wild.ivory,Enum.TextXAlignment.Right),14)
  if v.status then pill(plaque,"Status",cap(v.status),rival and inset or wide-58-inset,rival and high-1 or -21,58,18,C.teal,C.paper) end
  return
 end
 local bust=math.floor(high*1.01);local py=math.floor(high*.16);local barH=math.floor(high*.82)
 battlePlate(rival and 0 or bust*.28,py,wide-bust*.28,barH)
 local endPad=math.max(12,barH*.38);local textW=wide-bust-2-endPad
 local left=rival and endPad or bust+2
 local lvW=math.clamp(textW*.30,32,92)
 local title=(W.label(plaque,"Name",v.nickname or v.species,left,py+barH*.025,textW-lvW-3,barH*.52,math.clamp(barH*.53,15,54),wild.ivory))
 if not v.nickname or #v.nickname<16 then W.fit(title,barH*.65) end
 local lv=(W.label(plaque,"Level","Lv."..v.level,left+textW-lvW,py+barH*.07,lvW,barH*.42,21,wild.ivory,Enum.TextXAlignment.Right));lv.Font=Enum.Font.BuilderSansExtraBold;W.fit(lv,barH*.51)
 local numberW=math.clamp(textW*.35,41,100);local by=py+barH*.64;local hh=math.max(9,barH*.23)
 local tagW=textW>150 and math.min(35,hh*1.65) or 0
 if tagW>0 then
  local tag=W.frame(plaque,"HPTag",left,by,tagW,hh,C.mint);W.round(tag,hh)
  W.label(tag,"HP","HP",1,-1,tagW-2,hh+1,math.clamp(hh*.75,9,17),C.deep,center)
 end
 W.hp(plaque,"Health",left+tagW+(tagW>0 and 4 or 0),by,textW-numberW-tagW-6,hh,hp,max,side,v.id)
 W.fit((W.label(plaque,"HP",hp.."/"..max,left+textW-numberW,py+barH*.56,numberW,barH*.33,20,wild.ivory,Enum.TextXAlignment.Right)),barH*.43)
 local accent=rival and wild.coral or wild.foam
 local medallion=W.frame(plaque,"PortraitMedallion",rival and wide-bust or 0,0,bust,bust,accent)
 W.round(medallion,bust);W.edge(medallion,wild.night,2)
 local inset=W.frame(medallion,"Enamel",3,3,bust-6,bust-6,Color3.new(1,1,1));W.round(inset,bust)
 W.gradient(inset,accent:Lerp(wild.ivory,.67),accent:Lerp(wild.night,.4))
 W.portrait(medallion,v.species,3,2,bust-6,bust-6,"badge")
 if v.status then pill(plaque,"Status",cap(v.status),left,rival and high-1 or -21,math.clamp(#v.status*8,47,92),18,C.teal,C.paper) end
end
-- Smooth native bevels retain a clean silhouette at desktop and touch resolutions.
local function battleCandy(face,name,w,h,tint,chosen)
 local r=math.clamp(math.floor(h*.38),14,28)
 local base=W.frame(face,name,1,1,w-2,h-2,wild.night);W.round(base,r)
 local rim=W.frame(base,"Shell",1,0,w-4,h-5,chosen and wild.gold or tint:Lerp(wild.ivory,.52));W.round(rim,r-1)
 local enamel=W.frame(rim,"Enamel",2,2,w-8,h-10,tint);W.round(enamel,r-3)
 W.gradient(enamel,tint:Lerp(wild.ivory,.26),tint:Lerp(wild.night,.22))
 local sheen=W.frame(enamel,"Highlight",r,2,math.max(9,w*.26),2,wild.ivory);W.round(sheen,2);sheen.BackgroundTransparency=.38
 return base
end
local function battleTile(parent,key,label,x,y,w,h,callback)
 local b=W.new("TextButton",parent,key,{Text="",AutoButtonColor=false,Active=true,Selectable=true,BackgroundTransparency=1,BorderSizePixel=0})
 W.place(b,x,y,w,h);b:SetAttribute("ActionLabel",label)
 local face=W.frame(b,"Face",w/2,h/2,w,h);face.AnchorPoint=Vector2.new(.5,.5)
 W.new("UIScale",face,"Lift",{Scale=1});table.insert(W.buttons,b);W.bind(b,callback)
 return b,face
end
local function commandTile(parent,k,label,x,y,w,h,fn,tint)
 local _,face=battleTile(parent,k,label,x,y,w,h,fn)
 battleCandy(face,"BattleKey",w,h,tint,false)
 local iconSize=math.floor(math.min(h*.84,w*.38))
 W.art(face,"Preview"..k,5,(h-iconSize)/2-1,iconSize,iconSize)
 local title=W.fit(W.label(face,"Action",label,iconSize+6,1,w-iconSize-14,h-5,26,wild.ivory,center),math.min(29,h*.46))
 title.TextStrokeColor3=wild.night;title.TextStrokeTransparency=.19
end
local function commandSize(l)
 local space=l.w-l.pad*2-l.gap-l.statusW-10
 local width=math.min(math.floor(space/2),math.clamp(math.round(l.w*.140),l.compact and 101 or 132,211))
 local height=math.clamp(math.round(width*.38),44,82)
 return width,height,l.gap
end
local badgeColors={ember=Color3.fromHex("A44632"),leaf=Color3.fromHex("486C46"),tide=Color3.fromHex("366375"),
 plain=wild.cobalt,stone=Color3.fromHex("806145"),air=Color3.fromHex("486F67"),electric=Color3.fromHex("91653E"),
 ice=Color3.fromHex("4C6583"),psychic=Color3.fromHex("804E7A"),ghost=Color3.fromHex("67517E")}
local moveGlyph={ember="Ember",leaf="Leaf",tide="Tide",plain="Plain",stone="Stone",air="Gale",
 electric="Spark",ice="Ice",psychic="Mind",ghost="Shadow"}
local fallbackPin={Root="Sprout",Boulder="Shard",Ripple="Prism",Brace="Charm",Mend="Sprout",Spore="Seed",Gust="Run",Quake="Shard",Arc="Fight",Rime="Prism",Mirage="BrightPrism",Wisp="Charm",Struggle="Rush"}
local function moves(l,b)
 local own=b.teams[slot()]
 local v=own.units[own.active]
 if not v.moves then return end
 local choices=table.clone(v.moves)
 local usable=false
 if #choices>1 and content.moves[choices[1]][1]=="plain" and content.moves[choices[2]][1]~="plain" then
  choices[1],choices[2]=choices[2],choices[1]
 end
 for _,id in choices do if (v.pp[id] or 0)>0 then usable=true end end
 if not usable then choices[math.min(#choices+1,4)]="Struggle" end
 local first=choices[1]
 for _,id in choices do
  if id=="Struggle" or (v.pp[id] or 0)>0 then first=id;break end
 end
 local foes={}
 for j,t in b.teams do
  if t.side~=own.side and t.units[t.active].hp>0 then table.insert(foes,j) end
 end
 local submitting=false
 local function submit(id)
  if submitting then return end
  if id~="Struggle" and (v.pp[id] or 0)<=0 then notify("No uses left for "..id,"warning");return end
  submitting=true
  if #foes>1 and content.moves[id][2]~="self" then
   open("Targets",nil,{move=id})
  else
   round("Move",{id=id,target=foes[1]},close)
  end
 end
 local gap=l.gap
 local cw=commandSize(l)
 local dockW=cw*2+gap
 local columns=l.compact and 2 or 1
 local rowH=l.compact and 50 or math.clamp(math.floor(55*l.k),48,65)
 local headerH=l.compact and 51 or 67
 local lineCount=math.ceil(#choices/columns)
 local rowsH=lineCount*(rowH+gap)-gap
 local total=headerH+gap+rowsH
 local dock=W.frame(surface,"MoveCommands",l.w-l.pad-dockW,l.h-l.pad-total,dockW,total)
 W.pop(dock)
 local backWidth=44
 local detailX=backWidth+gap
 local detailW=dockW-detailX
 local detail=duelPlate(dock,"MoveDetail",detailX,0,detailW,headerH,wild.gold,false)
 local split=math.floor(headerH*.46)
 local typeText=W.fit(W.label(detail,"Category","",7,2,detailW-14,split,22,wild.foam),l.compact and 17 or 23)
 local statText=W.fit(W.label(detail,"Stats","",7,split,detailW-14,headerH-split-3,23,wild.ivory),l.compact and 19 or 24)
 local rows={}
 local function focus(id)
  if not detail.Parent then return end
  for key,row in rows do row.active.Visible=key==id;row.idle.Visible=key~=id end
  local m=content.moves[id]
  typeText.Text=id.." · "..cap(m[1]).." · "..cap(m[2])
  if id~="Struggle" and (v.pp[id] or 0)==0 then
   statText.Text="No PP remaining"
  elseif m[2]=="self" then
   statText.Text=m[7]=="heal" and "Restores your Voxel’s HP" or "Guards your Voxel"
  else
   statText.Text=detailW<227 and ("PWR "..m[3].."  •  ACC "..m[4].."%") or ("Power "..m[3].."   •   Accuracy "..m[4].."%")
  end
 end
 local tileW=(dockW-(columns-1)*gap)/columns
 local list=W.frame(dock,"MoveList",0,headerH+gap,dockW,rowsH)
 for n,id in choices do
  local m=content.moves[id]
  local uses=id=="Struggle" and 1 or v.pp[id] or 0
  local row,face=battleTile(list,id,id,((n-1)%columns)*(tileW+gap),math.floor((n-1)/columns)*(rowH+gap),tileW,rowH,function()submit(id)end)
  local body=badgeColors[m[1]] or wild.cobalt
  local idle=battleCandy(face,"Idle",tileW,rowH,body,false)
  local active=battleCandy(face,"Selected",tileW,rowH,body,true)
  local glyph=math.min(rowH-10,math.floor(tileW*.28))
  local art=W.art(face,"Preview"..(moveGlyph[m[1]] or "Plain"),6,(rowH-glyph)/2,glyph,glyph)
  if #art:GetChildren()==0 then
   local fallback=W.art(face,id,6,(rowH-glyph)/2,glyph,glyph)
   if #fallback:GetChildren()==0 then require(RS.MeadowArt).paint(fallback,fallbackPin[id] or "Fight") end
  end
  local tx=glyph+9
  local pw=columns==1 and math.clamp(tileW*.22,72,98) or 0
  local nameY=columns==1 and 0 or 3
  local nameH=columns==1 and rowH-5 or rowH*.49
  W.fit(W.label(face,"Move",id,tx,nameY,tileW-tx-pw-8,nameH,22,wild.ivory),math.min(28,rowH*.48))
  local px=columns==1 and tileW-pw-12 or tx
  local py=columns==1 and 0 or rowH*.51
  W.fit(W.label(face,"Uses",uses.."/"..m[6].." PP",px,py,pw>0 and pw or tileW-tx-7,columns==1 and rowH-5 or rowH*.38,17,uses==0 and C.coral or wild.ivory,columns==1 and Enum.TextXAlignment.Right or nil),math.min(21,rowH*.42))
  rows[id]={idle=idle,active=active}
  row:SetAttribute("DefaultMove",id==first)
  row.MouseEnter:Connect(function()focus(id)end)
  row.SelectionGained:Connect(function()focus(id)end)
  if W.enter and W.pageChanged then W.enter(row,36,0,(n-1)*.034) end
 end
 local _,backFace=battleTile(dock,"Back","Back to commands",0,0,backWidth,headerH,back)
 battleCandy(backFace,"BackKey",backWidth,headerH,wild.cobalt,false)
 W.fit(W.label(backFace,"Label","‹",2,-2,backWidth-4,headerH,36,wild.ivory,center),36)
 focus(first)
 return l.h-l.pad-total
end
local function nearestPrompt()
 local char=player.Character;local root=char and char:FindFirstChild("HumanoidRootPart")
 if not root then return end
 local best,dist,params
 for obj in validPrompts do
  local m=obj.Parent
  if not m then validPrompts[obj]=nil;continue end
  if obj:GetAttribute("ChallengeTarget")==player.UserId then obj.Enabled=false;continue end
  if not obj.Enabled or not obj:IsDescendantOf(workspace) or not (m:GetAttribute("Station") or obj:GetAttribute("ChallengeTarget")) then continue end
  local owner=m:GetAttribute("Owner")
  if owner~=nil and owner~=player.UserId then continue end
  local pos=m:IsA("Attachment") and m.WorldPosition or m:IsA("BasePart") and m.Position or m:IsA("Model") and m:GetPivot().Position
  if not pos then continue end
  local d=(pos-root.Position).Magnitude
  if d>obj.MaxActivationDistance or dist and (d>dist or d==dist and obj~=offered) then continue end
  if obj.RequiresLineOfSight and d>1 then
   if not params then params=RaycastParams.new();params.RespectCanCollide=true end
   local targetModel=obj:GetAttribute("ChallengeTarget") and m:FindFirstAncestorOfClass("Model")
   params.FilterDescendantsInstances={char,targetModel or m}
   if workspace:Raycast(root.Position,pos-root.Position,params) then continue end
  end
  best,dist=obj,d
 end
 return best
end
local function interact(prompt)
 if not prompt or not prompt.Parent or not state or battle() or node() or nearestPrompt()~=prompt then return end
 if lastPrompt==prompt and os.clock()-(promptTime or 0)<.45 then return end
 lastPrompt,promptTime=prompt,os.clock()
 local mark=prompt.Parent;local tag=mark:GetAttribute("Station")
 local target=prompt:GetAttribute("ChallengeTarget")
 if target then open("Confirm",nil,{title="Challenge trainer",description="Invite "..prompt.ObjectText.." to a duel.",action="Invite",doIt=function() request("Invite",{kind="Duel",user=target},close) end});return end
 if not tag then return end
 if content.zones[tag] then request("Wild",{id=tag,marker=mark:GetAttribute("EncounterId")},close)
 elseif content.trainers[tag] then open("Confirm",nil,{title="Challenge "..tag,description=content.trainers[tag].talk,action="Battle",doIt=function() request("Trainer",{id=tag,station=mark:GetAttribute("StationId")},close) end})
 else open(tag,mark) end
end
local function beginInteraction(pr,source)
 if not pr or pr~=nearestPrompt() then return end
 local hold=pr.HoldDuration or 0
 if hold<=0 then interact(pr);return end
 if held and held.prompt==pr then return end
 local token={prompt=pr,source=source,started=os.clock(),duration=hold};held=token
 task.delay(hold,function()
  if held==token then
   held=nil
   if not Input:GetFocusedTextBox() and not Gui.MenuIsOpen then interact(pr) end
  end
 end)
end
local function refreshOffer()
 local current
 if state and not battle() and not node() then current=nearestPrompt() end
 if current==offered then return end
 offered=current;held=nil;redraw()
 if current then
  task.delay(.35,function()
   if current~=offered or not current.Parent then return end
   local station=current.Parent:GetAttribute("Station")
   if not station then return end
   Menus.prepareStation(station)
   if station=="Heal" then require(RS.MeadowCare).prepare() end
  end)
 end
end
local function fieldPartnerId()
 local active=player:GetAttribute("FieldCompanion")
 if active then return active end
 for _,id in state.p.party do
  local unit=state.p.voxels[id]
  if unit and unit.hp and unit.hp>0 then return id end
 end
end
local function fieldPartnerAction()
 local p=state.p
 if p.mount then request("Dismount");return end
 local id=fieldPartnerId()
 if not id then open("Bag")
 else request("Deploy",{id=id}) end
end
local function companionChoices(l,page,bottom)
 local eligible={}
 for _,id in state.p.party do
  local unit=state.p.voxels[id]
  if unit and (unit.hp or 0)>0 then table.insert(eligible,unit) end
 end
 if #eligible==0 then return end
 local index=1
 for n,v in eligible do if v.id==page.selected then index=n;break end end
 local selected=eligible[index]
 local function cycle(step)
  page.selected=eligible[(index+step-1)%#eligible+1].id
  redraw()
 end
 local w=math.min(l.w-2*l.pad,l.compact and 236 or 282)
 local h=l.compact and 168 or 192
 local card=duelPlate(surface,"SummonPicker",(l.w-w)/2,bottom-h,w,h,wild.gold,true)
 W.pop(card)
 local d=h*.47
 local portrait=W.art(card,"PreviewArt"..selected.species,(w-d)/2,7,d,d)
 if #portrait:GetChildren()==0 then
  portrait:Destroy()
  W.portrait(card,selected.species,(w-d)/2,7,d,d,"badge")
 end
 local _,closeFace=battleTile(card,"Back","Close summon",w-50,6,44,44,back)
 battleCandy(closeFace,"BackKey",44,44,wild.cobalt,false)
 W.label(closeFace,"Label","×",1,0,41,42,24,wild.ivory,center)
 for _,step in {-1,1} do
  local _,arrowFace=battleTile(card,step<0 and "SummonPrevious" or "SummonNext",step<0 and "Previous Voxel" or "Next Voxel",step<0 and 10 or w-54,h*.42,44,44,function()cycle(step)end)
  battleCandy(arrowFace,"PickerArrow",44,44,wild.cobalt,false)
  W.label(arrowFace,"Label",step<0 and "‹" or "›",1,0,41,44,27,wild.ivory,center)
 end
 W.fit(W.label(card,"Name",selected.nickname or selected.species,53,h*.52,w-106,24,22,wild.ivory,center),24)
 commandTile(card,"Summon","Summon",16,h-50,w-32,44,function()
  request("Deploy",{id=selected.id},back)
 end,Color3.fromHex("327C62"))
end
-- ExplorationHUD adapter: the exploration view now feeds VoxelHud.HudApi instead of drawing
-- the old field widgets. Battles, menus, the starter flow and the summon picker are unchanged.
local hudIcons={Brookfin="rbxassetid://0"} -- hand-picked portraits that replace the sheet art
local function hudPaint(species)
 return function(host)
  if hudIcons[species] then
   local i=Instance.new("ImageLabel");i.Name="Portrait_"..species;i.BackgroundTransparency=1
   i.Size=UDim2.fromScale(1,1);i.ScaleType=Enum.ScaleType.Fit;i.Image=hudIcons[species];i.Parent=host
   return
  end
  for _,artKey in {"PrismHead"..species,"PreviewArt"..species} do
   local img=HudArt.paint(host,artKey)
   if img then return end
   host:ClearAllChildren()
  end
  local v=Instance.new("ViewportFrame");v.Name="Portrait_"..species;v.BackgroundTransparency=1;v.Size=UDim2.fromScale(1,1)
  v.Ambient=Color3.fromRGB(194,201,193);v.LightColor=Color3.fromRGB(255,242,211);v.LightDirection=Vector3.new(-.6,-.9,-.75);v.Parent=host
  HudActors.preview(v,species,{pose="badge"})
 end
end
local hudPainters={}
local function hudCount(t) local n=0 for _ in t or {} do n+=1 end return n end
local function explore(l,picker)
 exploring=true
 if Voxels and Voxels.State.open then pushVoxels() end
 if pushShop then pushShop() end
 local p=state.p
 local active=player:GetAttribute("FieldCompanion")
 local id=p.mount or fieldPartnerId()
 local dest=player:GetAttribute("FieldDestination") or p.lastWaypoint
 Hud.SetLocation(({Home="Homestead",Ridge="Ridge ruins",Return="Overworld"})[dest] or "Meadow")
 Hud.SetCurrency(p.coins or 0,(p.bag and p.bag.Prism) or 0)
 local party,lead=units()
 local list={}
 for i,v in party do
  if i>5 then break end
  local limit=math.max(1,v.maxHP or maxHP(v))
  hudPainters[v.species]=hudPainters[v.species] or hudPaint(v.species)
  table.insert(list,{id=v.id,species=v.species,level=v.level,hp=math.clamp(v.hp or 0,0,limit),maxHp=limit,paint=hudPainters[v.species]})
 end
 Hud.SetParty(list,party[lead] and party[lead].id or (list[1] and list[1].id))
 local r=state.research
 if not p.quests.survey then
  local caught=math.min(hudCount(p.caught),2);local trail=p.badges and p.badges.Trail and 1 or 0
  Hud.SetQuest({title="Complete the survey",progress=caught+trail,goal=3})
  Hud.SetBadge("Quests",caught>=2 and trail==1)
 elseif r and not r.claimed then
  Hud.SetQuest({title="Daily field notes",progress=math.min(r.count,r.goal),goal=r.goal})
  Hud.SetBadge("Quests",r.count>=r.goal)
 else
  Hud.SetQuest(nil);Hud.SetBadge("Quests",false)
 end
 local label=p.mount and "Dismount" or active and "Recall" or id and "Summon" or "Items"
 Hud.SetSummonState(label,active~=nil,picker~=nil)
 Hud.SetSummoned(active~=nil)
 if picker then
  local portraitTouch=l.phone and l.h>l.w
  local bottom=l.h-l.pad-(portraitTouch and math.min(110,math.round(l.h*.14)) or 0)
  companionChoices(l,picker,bottom)
  offered=nil;Hud.SetInteraction(nil)
  return
 end
 local pr=nearestPrompt();offered=pr
 if pr then
  local mark=pr.Parent;local station=mark and mark:GetAttribute("Station")
  local title=station=="Heal" and "Heal Party" or (pr.ActionText~="" and pr.ActionText or "Interact")
  Hud.SetInteraction(station or "prompt",title,"E")
 else
  Hud.SetInteraction(nil)
 end
end

-- BattleHUD adapter: the battle view now feeds VoxelHud.BattleApi (new Battle HUD, Choose a
-- Reserve and Field Satchel) instead of drawing the old battle plates, rail and command dock.
local typeNames={plain="normal"}
local function btype(el) return typeNames[el] or el end
local itemCategory={capture="prisms",heal="care",revive="care",cure="care",held="gear",
 evolution="gear",material="materials",plant="materials",furniture="materials",key="materials"}
local itemText={Prism="Captures a weakened wild Voxel.",BrightPrism="A stronger prism. Captures far more reliably.",
 Sprout="Restores 18 HP to one Voxel.",Revive="Wakes a fainted Voxel with half its HP.",
 Salts="Clears a Voxel's status condition.",Shard="Evolves a Voxel that responds to it.",
 Charm="Held item. Steadies the Voxel carrying it.",Reed="Crafting material gathered in the field.",
 Seed="Plant it at camp and see what grows.",Stool="A seat for your camp.",Crest="Proof of a trial completed."}
local itemPainters={}
local function itemPaint(id)
 itemPainters[id]=itemPainters[id] or function(host)
  host:ClearAllChildren()
  if HudArt.paint(host,id) then return end
  if id~="Crest" and id~="Stool" then return end
  local v=Instance.new("ViewportFrame");v.BackgroundTransparency=1;v.Size=UDim2.fromScale(1,1);v.ZIndex=host.ZIndex
  v.LightColor=Color3.fromRGB(255,235,203);v.Ambient=Color3.fromRGB(175,176,172);v.Parent=host
  paintItemModel(v,id)
 end
 return itemPainters[id]
end
local moveStyles=require(RS.VoxelHud.MoveStyles)
local function moveList(v)
 local out={}
 if not v or not v.moves then return out end
 local choices=table.clone(v.moves)
 local usable=false
 for _,id in choices do if (v.pp and v.pp[id] or 0)>0 then usable=true end end
 if not usable then choices[math.min(#choices+1,4)]="Struggle" end
 for _,id in choices do
  local m=content.moves[id]
  if m then
   local detail
   if m[2]=="self" then detail=m[7]=="heal" and "Restores your Voxel's HP." or "Guards your Voxel."
   else detail="Power "..m[3].."  ·  Accuracy "..m[4].."%" end
   local style=moveStyles[id]
   table.insert(out,{id=id,name=style and style.name or id,icon=style and style.icon,type=btype(m[1]),pp=id=="Struggle" and 1 or (v.pp and v.pp[id] or 0),
    maxPp=m[6],power=m[3],accuracy=m[4],description=detail})
  end
 end
 return out
end
local function voxelEntry(v,extra)
 local limit=math.max(1,v.maxHP or maxHP(v))
 local info=content.species[v.species]
 hudPainters[v.species]=hudPainters[v.species] or hudPaint(v.species)
 local e={id=v.id or v.species,name=v.nickname or v.species,species=v.species,level=v.level,
  hp=math.clamp(v.hp or 0,0,limit),maxHp=limit,type=info and btype(info[2]) or "normal",
  status=v.status,stage=v.stage,paint=hudPainters[v.species]}
 if v.xp~=nil then e.xpCur=v.xp;e.xpMax=math.max(1,v.level*12);e.xp=math.clamp(v.xp/math.max(1,v.level*12),0,1) end
 if v.friendship~=nil then e.friendship=v.friendship end
 e.moves=moveList(v)
 for k,val in extra or {} do e[k]=val end
 return e
end
-- the foes the player may target right now
local function battleFoes(b,own)
 local team=b.teams[own];local foes={}
 for j,t in b.teams do
  if t.side~=team.side and t.units[t.active].hp>0 then table.insert(foes,j) end
 end
 return foes
end
battleSubmitMove=function(id)
 local b=battle();if not b then return end
 local own=slot();local v=b.teams[own].units[b.teams[own].active]
 if id~="Struggle" and (v.pp and v.pp[id] or 0)<=0 then notify("No uses left for "..id,"warning");return end
 local foes=battleFoes(b,own)
 if #foes>1 and content.moves[id] and content.moves[id][2]~="self" then open("Targets",nil,{move=id})
 else round("Move",{id=id,target=foes[1]},close) end
end
satchelTargets={}
battleOpenSatchel=function(context)
 local p=state and state.p;if not p then return end
 local list={}
 for id,n in p.bag or {} do
  local meta=content.items[id]
  if meta and n>0 then
   table.insert(list,{id=id,name=id,count=n,category=itemCategory[meta[2]] or "materials",
    description=itemText[id] or "",paint=itemPaint(id)})
  end
 end
 table.sort(list,function(a,c) return a.id<c.id end)
 local targets={}
 table.clear(satchelTargets)
 local party=units()
 for i,v in party do
  if i>6 then break end
  hudPainters[v.species]=hudPainters[v.species] or hudPaint(v.species)
  satchelTargets[i]=v
  table.insert(targets,{id="n"..i,name=v.nickname or v.species,index=i,paint=hudPainters[v.species]})
 end
 Satchel.SetItems(list);Satchel.SetTargets(targets)
 Satchel.Open(context or "battle")
end
local projectBattle=require(script.ScreenBindings.BattleState)
battleBridge=function(l,b,menu)
 battling=projectBattle({
  api=Battle, voxelEntry=voxelEntry, moveList=moveList, state=state, slot=slot(), units=units,
  playing=isPlaying() or stage and stage.pending, caption=player:GetAttribute("MeadowCaption"),
  showCaption=function(label)
   local cw=math.min(440*l.k,l.w-l.pad*2)
   local cue=duelPlate(surface,"BattleCaption",(l.w-cw)/2,l.h-l.pad-51,cw,51,wild.apricot,true)
   W.fit(W.label(cue,"Caption",label,9,0,cw-18,51,math.clamp(l.w*.025,15,24),wild.ivory,center),24)
  end,
 },b,menu)
end

local destinations={
 {"Party","Your Voxels","Your Voxels","439571","Voxels"},{"Bag","Open your satchel","Satchel","B37C4D","Bag"},
 {"Dex","Voxel Dex","Voxel Dex","8463A7","Dex"},{"Map","Travel map","Travel Map","3F867D","Map"},
 {"Activities","Field activities","Activities","7D994D","Camp"},{"Social","Nearby trainers","Trainers","BC6175","Trade"},
 {"Log","Battle log","Battle Log","AF7845","Journal"},{"Settings","Settings","Settings","93729D","Settings"},
}
local function trainerMenu(l,b)
 local portrait=l.h>l.w
 local x,y,w,h=W.modalBounds(l,portrait and .78 or 2.05,0)
 if not portrait then
  w=math.round(math.min(1090,l.w*.93,(l.h-2*l.pad)*1.91));h=math.round(w/1.91)
  x=math.floor((l.w-w)/2);y=math.floor((l.h-h)/2)
 end
 local panel=duelPlate(surface,"TrainerMenu",x,y,w,h,wild.gold,true)
 local pad=math.clamp(math.round(w*.019),8,18)
 local gap=math.clamp(math.round(w*.011),5,10)
 local header=math.clamp(math.round(h*.13),45,62)
 local profileW=portrait and 0 or math.floor(w*.34)
 local cols=portrait and 2 or 4;local rows=8/cols
 local gridX=profileW+pad
 local tw=(w-gridX-pad-gap*(cols-1))/cols
 local th=(h-header-pad-gap*(rows-1))/rows

 local profile=state.p
 local dexCount,total=0,0
 for species in content.species do total+=1;if profile.seen and profile.seen[species] then dexCount+=1 end end
 local partyCount=#profile.party
 local name=player.DisplayName or player.Name or "Trainer"
 if portrait then
  W.fit(W.label(panel,"Header",name.."  ·  "..partyCount.."/6",pad,0,w-pad*2-46,header,22,wild.ivory),27)
 else
  local ph=h-2*pad
  local pw=profileW-pad
  local profileCard=duelPlate(panel,"TrainerCard",pad,pad,pw,ph,wild.coral,false)
  local artH=math.floor(ph*.58)
  local portraitPane=W.new("ViewportFrame",profileCard,"TrainerAvatar",{BackgroundTransparency=1,BorderSizePixel=0,Ambient=Color3.fromRGB(177,184,207),LightColor=Color3.fromRGB(255,241,220),LightDirection=Vector3.new(-.5,-.6,-1)})
  W.place(portraitPane,0,0,pw,artH)
  local character=player.Character
  if character and character:IsA("Model") and character:FindFirstChild("Head") then
   local archivable=character.Archivable
   character.Archivable=true
   local ok,actor=pcall(function()return character:Clone()end)
   character.Archivable=archivable
   if ok and actor then
    for _,part in actor:GetDescendants() do
     if part:IsA("LuaSourceContainer") or part:IsA("Tool") or part:IsA("BillboardGui") or part:IsA("Highlight") then part:Destroy()
     elseif part:IsA("BasePart") then part.Anchored=true;part.LocalTransparencyModifier=0 end
    end
    local world=W.new("WorldModel",portraitPane,"PortraitWorld",{})
    actor.Parent=world
    local head=actor:FindFirstChild("Head")
    local root=actor:FindFirstChild("HumanoidRootPart") or head
    if head and root then
     local target=head.Position-Vector3.yAxis*head.Size.Y*.65
     local direction=(root.CFrame.LookVector+root.CFrame.RightVector*.18+Vector3.yAxis*.055).Unit
     local camera=W.new("Camera",portraitPane,"PortraitCamera",{FieldOfView=32})
     camera.CFrame=CFrame.lookAt(target+direction*math.max(6.7,head.Size.Y*6.7)*math.max(1,artH/pw),target)
     portraitPane.CurrentCamera=camera
    end
   end
  end
  if not portraitPane.CurrentCamera and (player.UserId or 0)>0 then
   W.new("ImageLabel",portraitPane,"AccountPortrait",{BackgroundTransparency=1,Size=UDim2.fromScale(1,1),Image="rbxthumb://type=AvatarBust&id="..player.UserId.."&w=420&h=420",ScaleType=Enum.ScaleType.Fit})
  end
  local ny=artH-math.floor(ph*.06);local nh=math.max(22,ph*.134)
  local ribbon=duelPlate(profileCard,"ProfileRibbon",8,ny,pw-16,nh,wild.gold,true)
  W.fit(W.label(ribbon,"TrainerName",name,8,0,pw-33,nh,26,wild.ivory,center),28)
  local faceSize=math.min((pw-12)/6,ph*.15)
  for n=1,6 do
   local cx=6+(n-1)*(pw-12)/6
   local cell=W.frame(profileCard,"Slot"..n,cx,ny+nh,faceSize-1,faceSize-1,wild.pearl);W.round(cell,faceSize*.5)
   local member=profile.voxels[profile.party[n]]
   if member then W.art(cell,"CandyHead"..member.species,0,0,faceSize-1,faceSize-1) end
  end
  local sy=ny+nh+faceSize+1;local band=math.max(12,(ph-sy-6)/3)
  local zone=player:GetAttribute("FieldDestination") or profile.lastWaypoint or "Meadow"
  local location=({Meadow="Meadow Fields",Home="Homestead",Return="Overworld",Ridge="Ridge"})[zone] or zone
  for j,text in {partyCount.."/6 Party",tostring(profile.coins or 0).." Coins",location} do
   W.fit(W.label(profileCard,"ProfileStat"..j,text,6,sy+(j-1)*band,pw-12,band,16,wild.ivory,center),18)
  end
  local headerRibbon=duelPlate(panel,"TrainerTitle",gridX,5,math.min(223,w-gridX-70),header-10,wild.gold,false)
  W.fit(W.label(headerRibbon,"Header","Trainer Menu",8,1,headerRibbon.Size.X.Offset-16,header-7,23,wild.ivory,center),25)
 end
 local _,backFace=glassButton(panel,"Back","Close trainer menu",w-pad-44,math.max(1,(header-44)/2),44,44,back,wild.coral,true)
 W.label(backFace,"Close","×",0,0,44,44,26,wild.cloud,center)
 for i,q in destinations do
  local enabled=not b or q[1]=="Party" or q[1]=="Bag" and not state.match or q[1]=="Log" or q[1]=="Settings"
  local function selectRoute() if enabled then open(q[1]) else notify("Available after the battle","info") end end
  local tint=enabled and Color3.fromHex(q[4]) or wild.slate
  local _,face=battleTile(panel,"Row_"..q[2],q[2],gridX+((i-1)%cols)*(tw+gap),header+math.floor((i-1)/cols)*(th+gap),tw,th,selectRoute)
  duelPlate(face,"RouteCard",0,0,tw,th,tint,false,tint:Lerp(wild.night,.46))
  local bottom=8
  local captionH=math.clamp(math.floor(th*.21),16,24)
  local stat=(not portrait and th>=86) and ((q[1]=="Dex" and dexCount.."/"..total.." seen") or (q[1]=="Social" and #(state.peers or {}).." nearby"))
  local statH=stat and 14 or 0
  local captionY=th-bottom-statH-captionH
  local plateH=math.max(10,captionY-8)
  W.art(face,"PreviewArt"..q[5],8,7,tw-16,math.max(6,plateH-4))
  W.fit(W.label(face,"Caption",q[3],8,captionY,tw-16,captionH,18,wild.ivory,center),math.min(19,captionH-1))
  if stat then W.fit(W.label(face,"Count",stat,8,th-bottom-statH,tw-16,statH,12,wild.pearl,center),12) end
  if not enabled then W.art(face,"AtlasLock",tw-20,4,16,16) end
 end
 W.pop(panel,"TrainerMenu")
end

-- Trainer Menu: the new menu art replaces trainerMenu(); data comes from the same profile
local menuWanted=false
local menuBattle=nil
local function hudMenu(b)
 menuWanted=true;menuBattle=b
 local p=state.p
 local zone=player:GetAttribute("FieldDestination") or p.lastWaypoint or "Meadow"
 local list={}
 for _,id in p.party do
  local v=p.voxels[id]
  if v then
   hudPainters[v.species]=hudPainters[v.species] or hudPaint(v.species)
   table.insert(list,{id=v.id or id,species=v.species,level=v.level,hp=v.hp or 0,maxHp=math.max(1,v.maxHP or maxHP(v)),paint=hudPainters[v.species]})
  end
 end
 Hud.SetTrainer({name=player.DisplayName or player.Name,partyMax=6,coins=p.coins or 0,
  location=({Meadow="Meadow Fields",Home="Homestead",Return="Overworld",Ridge="Ridge"})[zone] or zone,party=list})
end
local function draw(l)
 exploring=false
 battling=false
 menuWanted=false
 background.Visible=not state and starterState~="owned"
 dimmer.Visible=state~=nil and node()~=nil and node().name~="Moves" and node().name~="Summon" and node().name~="Menu"
 if Notice.setMenu then Notice.setMenu(dimmer.Visible) end
 backdrop.Enabled=background.Visible or dimmer.Visible
 if not state then starterView(l);return end
 local b=battle()
 local menu=node()
 if menu and menu.name~="Moves" and menu.name~="Summon" and (not isPlaying() or menu.name=="Settings" or menu.name=="Log" or menu.name=="Menu") then
  if menu.name=="Menu" then hudMenu(b) else showLegacyPage(l) end;return
 end
 if b then
  battleBridge(l,b,menu)

 else
  if not menu or menu.name=="Summon" then explore(l,menu);return end
 end
 if menu and menu.name~="Moves" then
  showLegacyPage(l)
 end
end
local rendering=false
redraw=function()
 if rendering or not surface.Parent then return end
 rendering=true
 task.defer(function()
  rendering=false
  local size=main.AbsoluteSize
  if size.X<10 or size.Y<10 then return end
  local l=W.layout(size.X,size.Y,Input.TouchEnabled)
  local focus=Gui.SelectedObject;local oldName=focus and focus:IsDescendantOf(surface) and focus.Name
  local kind=node() and node().name or not state and "Starter" or battle() and "Battle" or "Field"
  W.begin(surface,kind)
  local ok,message=pcall(draw,l)
  W.finish();local hg=hudGui();if hg then hg:SetAttribute("HudWanted",exploring and ok) end;Hud.SetMenuOpen(menuWanted and ok);if not (battling and ok) then Battle.Hide();Battle.HideReserve();if Satchel.State.context=="battle" then Satchel.Close() end end
  if not ok then warn("Meadow HUD",message);return end
  if Input:GetLastInputType().Name:match("^Gamepad") then
   local nextFocus,default
   for _,button in W.buttons do
    if button.Name==oldName then nextFocus=button end
    if button.Name=="Fight" or button.Name=="Choose" or button.Name=="Item_Prism" or button.Name=="Menu" or button:GetAttribute("DefaultMove") then default=button end
   end
   Gui.SelectedObject=nextFocus or default or W.buttons[1]
  end
 end)
end
local function screenAction()
 if not state then return end
 if node() then back() else open("Menu") end
end
local function key(_,phase,obj)
 if phase~=Enum.UserInputState.Begin or Input:GetFocusedTextBox() then return Enum.ContextActionResult.Pass end
 if not state then
  if starterState=="choose" and starterSelection.ready and not starterBusy and (obj.KeyCode==Enum.KeyCode.Left or obj.KeyCode==Enum.KeyCode.Right) then
   cycleStarter(obj.KeyCode==Enum.KeyCode.Left and -1 or 1);return Enum.ContextActionResult.Sink
  end
  return Enum.ContextActionResult.Pass
 end
 if obj.KeyCode==Enum.KeyCode.Escape or obj.KeyCode==Enum.KeyCode.M or obj.KeyCode==Enum.KeyCode.ButtonStart then screenAction()
 elseif obj.KeyCode==Enum.KeyCode.ButtonB then if node() then back() else return Enum.ContextActionResult.Pass end
 elseif obj.KeyCode==Enum.KeyCode.Tab then if node() and node().name=="Menu" then back() elseif not node() and not isPlaying() then open("Menu") else return Enum.ContextActionResult.Pass end
 elseif not node() and not isPlaying() then
  local b=battle()
  if obj.KeyCode==Enum.KeyCode.B then if not state.match then open("Bag") end
  elseif b and obj.KeyCode==Enum.KeyCode.One then open("Moves")
  elseif not b and obj.KeyCode==Enum.KeyCode.Q then openSurveyWindow()
  elseif not b and (obj.KeyCode==Enum.KeyCode.R or obj.KeyCode==Enum.KeyCode.ButtonY) then fieldPartnerAction()
  elseif not b and obj.KeyCode==Enum.KeyCode.V then openVoxelsWindow()
  elseif not b and (obj.KeyCode==Enum.KeyCode.E or obj.KeyCode==Enum.KeyCode.ButtonX) and offered then beginInteraction(offered,"key")
  else return Enum.ContextActionResult.Pass end
 else return Enum.ContextActionResult.Pass end
 return Enum.ContextActionResult.Sink
end
CAS:BindActionAtPriority("MeadowNavigation",key,false,Enum.ContextActionPriority.High.Value+2,
 Enum.KeyCode.Escape,Enum.KeyCode.M,Enum.KeyCode.ButtonStart,Enum.KeyCode.ButtonB,Enum.KeyCode.B,Enum.KeyCode.One,Enum.KeyCode.Q,Enum.KeyCode.Left,Enum.KeyCode.Right,Enum.KeyCode.R,Enum.KeyCode.V,Enum.KeyCode.E,Enum.KeyCode.ButtonX,Enum.KeyCode.ButtonY)
-- Roblox can reserve Escape on some devices. Keep the trainer menu available after its native overlay closes.
Gui.MenuOpened:Connect(function() if state and not node() then open("Menu") end end)
main:GetPropertyChangedSignal("AbsoluteSize"):Connect(redraw)
Input.LastInputTypeChanged:Connect(function(device) if device.Name:match("^Gamepad") and not Gui.SelectedObject then redraw() end end)
for _,k in {"FieldCompanion","FieldDestination","MeadowCaption"} do player:GetAttributeChangedSignal(k):Connect(redraw) end
player:GetAttributeChangedSignal("MeadowPlaying"):Connect(function()
 if isPlaying() then
  activePlaybackId=player:GetAttribute("MeadowBattleId") or stage and stage.id
  if stage then stage.pending=false end
  if node() and node().name~="Settings" and node().name~="Log" then closeSilent() end
 else
  finishPlayback(activePlaybackId or player:GetAttribute("MeadowBattleId") or stage and stage.id);activePlaybackId=nil
  stage=nil;table.clear(hitHP);snapshot()
 end
 redraw()
end)
player:GetAttributeChangedSignal("MeadowHitSeq"):Connect(function()
 local target=player:GetAttribute("MeadowHitTarget");local hp=player:GetAttribute("MeadowHitHP")
 if type(target)=="number" and type(hp)=="number" then hitHP[target]=hp;redraw() end
end)
player:GetAttributeChangedSignal("StarterVoxelId"):Connect(function()
 if player:GetAttribute("StarterVoxelId") then starterState="owned";snapshot();redraw() end
end)
local presentation=api:WaitForChild("Presentation")
presentation.OnClientEvent:Connect(function(packet)
 local mySlot=type(packet)=="table" and packet.participantSlots and packet.participantSlots[tostring(player.UserId)]
 if not mySlot then return end
 if packet.kind=="stage" then
  trackedSeq=trackedBattle==packet.id and math.max(trackedSeq,packet.seq or 0) or packet.seq or 0;trackedBattle=packet.id
  -- A battle the server started on its own (trainer, encounter, practice) reaches us here first. Fetch the
  -- profile now so the Battle HUD opens with the stage, instead of waiting for a hint or the slow poll.
  if not battle() then snapshot() end
 elseif packet.kind=="round" and (trackedBattle~=packet.id or packet.seq>trackedSeq) then
  trackedBattle=packet.id;trackedSeq=packet.seq;table.clear(hitHP)
  stage={id=packet.id,slot=mySlot,before=packet.before,battle=packet.battle,pending=not isPlaying()}
  local current=stage
  local record,key=turnRecord(packet.id,packet.before and packet.before.turn or packet.seq)
  record.seen=true
  if isPlaying() then activePlaybackId=packet.id end
  milestones(packet.events,key,record)
  recentJournal=record
  local lastMove,subjects,impacts={},{},{}
  for index,team in (packet.before and packet.before.teams) or {} do
   subjects[index]=team.units[team.active]
  end
  for _,e in packet.events or {} do
   local target=e.to or e.from or 1
   if e.kind=="switch" and e.species then
    subjects[target]={species=e.species,nickname=e.label}
    impacts[target]=nil
   end
   local subject=subjects[target]
   local detail={kind=e.kind,species=subject and subject.species,move=lastMove[e.from or 1]}
   if e.kind=="windup" then
    local actor=subjects[e.from or 1]
    lastMove[e.from or 1]=e.text
    journal(record,((actor and (actor.nickname or actor.species)) or "Voxel").." used "..tostring(e.text),false,{kind=e.kind,move=e.text,species=actor and actor.species})
   elseif e.kind=="impact" then
    impacts[target]=e
    if e.critical then journal(record,"Critical hit!") end
   elseif e.kind=="damage" then
    local hit=impacts[target]
    if hit and hit.from==e.from and hit.hp==e.hp then detail.amount=hit.amount end
    impacts[target]=nil
    journal(record,e.text,false,detail)
   elseif e.kind~="strike" and e.kind~="ranged" and e.kind~="impact" then journal(record,e.text,false,detail) end
  end
  if isPlaying() or stage.pending then if node() and node().name~="Settings" and node().name~="Log" then closeSilent() end end
  task.delay(.95,function() if stage==current and not isPlaying() then stage=nil;snapshot();redraw() end end)
 elseif packet.kind=="end" then
  if packet.result and recentJournal and recentJournal.battle==packet.id then journal(recentJournal,packet.result,true) end
  if not isPlaying() and not (stage and stage.pending) then stage=nil;snapshot() end
 end
 redraw()
end)
local function register(pr)
 if not pr:IsA("ProximityPrompt") then return end
 validPrompts[pr]=true
 if pr:GetAttribute("ChallengeTarget")==player.UserId then pr.Enabled=false end
end
for _,pr in Tags:GetTagged("MeadowInteract") do register(pr) end
Tags:GetInstanceAddedSignal("MeadowInteract"):Connect(register)
Tags:GetInstanceRemovedSignal("MeadowInteract"):Connect(function(pr) validPrompts[pr]=nil;refreshOffer() end)
Prompts.PromptShown:Connect(function(pr)
 if pr.Parent and (pr.Parent:GetAttribute("Station") or pr:GetAttribute("ChallengeTarget")) then register(pr);refreshOffer() end
end)
Prompts.PromptTriggered:Connect(function(pr,who) if (not who or who==player) and not node() then interact(pr) end end)
local steer=api:WaitForChild("Steer")
task.spawn(function()
 while gui.Parent do
  task.wait(.21)
  refreshOffer()
  if not state or not state.p.mount or node() or battle() then continue end
  local character=player.Character;local humanoid=character and character:FindFirstChildOfClass("Humanoid")
  if humanoid then
   local motion=humanoid.MoveDirection;motion=Vector3.new(motion.X,0,motion.Z)
   if Input:IsKeyDown(Enum.KeyCode.Space) then steer:FireServer("Up")
   elseif Input:IsKeyDown(Enum.KeyCode.LeftControl) then steer:FireServer("Down")
   elseif motion.Magnitude>.05 then steer:FireServer("Forward",motion.Unit) end
  end
 end
end)
do
 -- External mutations (party, trade, match or settlement) invalidate only the affected owner.
 -- Keep one slow reconciliation request for a missed hint or an unavailable save.
 local queued=false
 local function refresh()
  if not gui.Parent then return end
  if transport:isBusy() then task.delay(.25,refresh);return end
  queued=false
  snapshot()
 end
 local function invalidate()
  if queued or not gui.Parent then return end
  queued=true
  task.delay(.25,refresh)
 end
 local hints=api:WaitForChild("StateChanged").OnClientEvent:Connect(invalidate)
 local joined=Players.PlayerAdded:Connect(invalidate)
 local left=Players.PlayerRemoving:Connect(invalidate)
 gui.Destroying:Once(function()
  hints:Disconnect();joined:Disconnect();left:Disconnect()
 end)
 task.spawn(function()
  while gui.Parent do
   task.wait((not state or state.saving) and 1.6 or 15)
   if gui.Parent and not queued then snapshot() end
  end
 end)
end
redraw()
-- ExplorationHUD buttons -> the game's existing pages and commands
Hud.Requests.Navigate:Connect(function(name)
 if not state or battle() or isPlaying() then return end
 if name=="Voxels" then openVoxelsWindow();return end
 if name=="Quests" then openSurveyWindow();return end
 if name=="Camp" then openHomeWindow();return end
 if name=="Shop" then openShopWindow("buy");return end
 if name=="Map" then openMapWindow();return end
 if name=="Satchel" then if node() then closeSilent() end battleOpenSatchel("field");return end
 if name=="Menu" then if node() then closeSilent() end open("Menu") end
end)
Hud.Requests.BuyCurrency:Connect(function() openShopWindow("buy") end)
Hud.Requests.Summon:Connect(function() if state and not battle() and not node() then fieldPartnerAction() end end)
Hud.Requests.Recall:Connect(function()
 local id=player:GetAttribute("FieldCompanion")
 if state and id and not battle() and not node() then request("Deploy",{id=id}) end
end)
Hud.Requests.SetActiveVoxel:Connect(function(id) if state and not battle() and not isPlaying() then openVoxelsWindow(id) end end)
Hud.Requests.Interact:Connect(function() if offered then beginInteraction(offered,"hud") end end)
-- Tab = Menu. Roblox's player list claims Tab before ContextActionService, so listen directly.
Input.InputBegan:Connect(function(i)
 if i.KeyCode~=Enum.KeyCode.Tab or Input:GetFocusedTextBox() or not state then return end
 if node() and node().name=="Menu" then back() elseif not node() and not isPlaying() then open("Menu") end
end)
-- Field Activities window (Journal / Achievements open their own windows; Survey and Quests use the Quests route)
local FieldActivities = require(game:GetService("ReplicatedStorage"):WaitForChild("VoxelHud"):WaitForChild("FieldActivitiesApi"))
FieldActivities.OnTab:Connect(function(tab)
 if tab=="Survey" or tab=="Quests" then FieldActivities.Close(); task.delay(0.25,function() Hud.Requests.Navigate:Fire("Quests") end) end
end)
-- Trainer Menu tiles -> the same routes the old trainer menu used (pushed over the Menu page)
Hud.Requests.MenuNavigate:Connect(function(name)
 if not state or not node() or node().name~="Menu" then return end
 if name=="Satchel" and not menuBattle then back();battleOpenSatchel("field");return end
 if name=="Voxels" and not menuBattle then back();openVoxelsWindow();return end
 if name=="Map" and not menuBattle then back();openMapWindow();return end
 if name=="Activities" and not menuBattle then back();FieldActivities.Open();return end
 local route=({Voxels="Party",Satchel="Bag",Dex="Dex",Map="Map",Activities="Activities",Social="Social",Log="Log",Settings="Settings"})[name]
 if not route then return end
 local b=menuBattle
 local enabled=not b or route=="Party" or route=="Bag" and not state.match or route=="Log" or route=="Settings"
 if enabled then open(route) else notify("Available after the battle","info") end
end)
Hud.Requests.MenuClose:Connect(function() if node() and node().name=="Menu" then back() end end)

local Tags=game:GetService("CollectionService")
local function near(tag)
 local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart");if not root then return false end
 if tag=="Home" then
  local area=workspace:FindFirstChild("VW_Backend_Test_Area");local plot=area and area:FindFirstChild("Plot_"..player.UserId)
  local base=plot and plot:FindFirstChild("Homestead");return base~=nil and (root.Position-base.Position).Magnitude<16
 end
 for _,part in Tags:GetTagged("VWStation") do
  if part:IsA("BasePart") and part:IsDescendantOf(workspace) and part:GetAttribute("Station")==tag and (root.Position-part.Position).Magnitude<16 then
   local o=part:GetAttribute("Owner");if not o or o==player.UserId then return true end
  end
 end
 return false
end
local function prepareMenuOpen()
 if not state or battle() or isPlaying() then return false end
 if node() then closeSilent();redraw() end
 return true
end
local function getState() return state end
local bindings=script:WaitForChild("ScreenBindings")
require(bindings.BattleActions)({
 battleApi=Battle, satchelApi=Satchel, battle=battle, isPlaying=isPlaying, getState=getState,
 node=node, open=open, back=back, close=close, round=round, request=request, notify=notify,
 units=units, submitMove=battleSubmitMove, openSatchel=battleOpenSatchel,
 getSatchelTarget=function(index) return satchelTargets[index] end,
})
local roster=require(bindings.Roster)({
 content=content, actors=HudActors, cap=cap, voxelEntry=voxelEntry,
 getState=getState, prepareOpen=prepareMenuOpen, battle=battle, isPlaying=isPlaying,
 request=request, notify=notify, open=open,
})
Voxels,pushVoxels,openVoxelsWindow=roster.api,roster.refresh,roster.open
local boards=require(bindings.FieldBoards)({
 content=content, getState=getState, prepareOpen=prepareMenuOpen, battle=battle, near=near, request=request, open=open,
})
openSurveyWindow,openHomeWindow,refreshBoards=boards.openSurvey,boards.openHome,boards.refresh
local shop=require(bindings.Shop)
local outlet=shop({
 content=content, itemPaint=itemPaint, itemText=itemText, getState=getState,
 prepareOpen=prepareMenuOpen, near=near, request=request, notify=notify,
})
pushShop,openShopWindow=outlet.refresh,outlet.open
openMapWindow=require(bindings.TravelMap)({
 content=content, art=HudArt, hudPainters=hudPainters, hudPaint=hudPaint,
 getState=getState, prepareOpen=prepareMenuOpen, battle=battle, notify=notify, request=request,
}).open

player:WaitForChild("PlayerGui").ChildAdded:Connect(function(c) if c.Name=="ExplorationHUD" then c.Enabled=false;redraw() end end)
if player:GetAttribute("StarterVoxelId") then starterState="owned";snapshot() else bootStarter(nil) end
