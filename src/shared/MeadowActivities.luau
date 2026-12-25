local RS=game:GetService("ReplicatedStorage")
local C=require(RS:WaitForChild("VoxelAdventure"):WaitForChild("Content"))
local W=require(RS:WaitForChild("MeadowWidgets"))
local Tags=game:GetService("CollectionService")
local Menus=require(RS:WaitForChild("MeadowMenus"))
local Candy=require(RS:WaitForChild("MeadowCandyPages"))
local A={}
local color=W.C
local function sorted(map)
 local keys={};for key in map or {} do table.insert(keys,key) end
 table.sort(keys);return keys
end
local function title(v) return (v.nickname or v.species).." · Lv. "..v.level end
local function location(marker)
 while typeof(marker)=="Instance" do
  local id=marker:GetAttribute("StationId");if id then return id end
  marker=marker.Parent
 end
end
local function count(t) local n=0;for _,v in t or {} do if v then n+=1 end end;return n end
local destinations={
 Craft={"Craft","the workshop"},Gather={"Gather","the reed bed"},Breed={"Breed","the nursery"},Mate={"Breed","the nursery"},
 Quest={"Quest","the survey board"},Home={"Home","your homestead"},FarmHelper={"Home","your homestead"},Furniture={"Home","your homestead"},
}
local function nearby(player,tag,id)
 local character=player.Character;local root=character and character:FindFirstChild("HumanoidRootPart")
 if not root then return end
 if tag=="Home" then
  local area=workspace:FindFirstChild("VW_Backend_Test_Area")
  local plot=area and area:FindFirstChild("Plot_"..player.UserId);local base=plot and plot:FindFirstChild("Homestead")
  return base and (root.Position-base.Position).Magnitude<16 and base or nil
 end
 local best,distance=nil,16
 for _,part in Tags:GetTagged("VWStation") do
  if not part:IsA("BasePart") or not part:IsDescendantOf(workspace) or part:GetAttribute("Station")~=tag then continue end
  if id and part:GetAttribute("StationId")~=id then continue end
  local owner=part:GetAttribute("Owner")
  if not owner or owner==player.UserId then
   local d=(root.Position-part.Position).Magnitude;if d<distance then best=part;distance=d end
  end
 end
 return best
end
local banner=Menus.summary
local element={ember="Flare",leaf="Root",tide="Ripple",stone="Boulder",air="Gust"}
local function fieldDex(ctx,p)
 local node=ctx.node;local tab=node.dexTab or 1;local list=ctx.page("Voxel Dex")
 local catalog=sorted(C.species)
 banner(list,"PreviewDex","Field records",count(p.seen).." seen   ·   "..count(p.caught).." caught   ·   "..#catalog.." species")
 ctx.row(list,"Collection rewards","Track standard and radiant milestones.",function()ctx.open("CollectionRewards")end,"PreviewRewards")
 Menus.options(list,{"All","Seen","Caught","Radiant"},tab,function(i)node.dexTab=i;ctx.redraw()end)
 local y=list:GetAttribute("Bottom");local w=list:GetAttribute("RowWidth")
 local filter=W.new("TextBox",list,"Search",{Text=node.query or "",PlaceholderText="Search your field records",ClearTextOnFocus=false,TextSize=17,Font=Enum.Font.BuilderSansBold,TextColor3=color.ink,PlaceholderColor3=color.slate,BackgroundColor3=color.light,BorderSizePixel=0})
 W.place(filter,4,y,w-8,44);W.round(filter,12);W.edge(filter,Color3.fromHex("BE9A72"),1.5)
 local first=y+51;list:SetAttribute("Bottom",first)
 local rows={}
 for index,species in catalog do
  local seen=p.seen[species];local caught=p.caught[species]
  local radiant=p.rareCaught and p.rareCaught[species]
  if tab==1 or tab==2 and seen or tab==3 and caught or tab==4 and radiant then
   local label=seen and species or ("Unknown #"..string.format("%02d",index))
   local condition=radiant and "Radiant" or caught and "Caught" or "Seen"
   local item=ctx.row(list,label,seen and condition.."  ·  "..C.species[species][2] or "Undiscovered",function()ctx.open("Species",nil,{species=species})end,seen and element[C.species[species][2]] or "AtlasLock",seen and {portrait=species} or {hidden=species})
   table.insert(rows,{label=label:lower(),item=item})
  end
 end
 local empty=ctx.row(list,"No matching field records","Encounter new species as you explore.",nil,"AtlasDex")
 local function apply()
  node.query=filter.Text
  local q=node.query:lower();local nextY=first;local found=0
  for _,r in rows do
   local show=r.label:find(q,1,true)~=nil;r.item.Visible=show
   if show then r.item.Position=UDim2.fromOffset(2,nextY);nextY+=r.item.Size.Y.Offset+4;found+=1 end
  end
  empty.Visible=found==0
  if found==0 then empty.Position=UDim2.fromOffset(2,nextY);nextY+=empty.Size.Y.Offset+4 end
  list.CanvasSize=UDim2.fromOffset(0,nextY+4)
 end
 filter:GetPropertyChangedSignal("Text"):Connect(apply);apply()
end
local function specimen(ctx,p)
 local id=ctx.node.species;local d=C.species[id];local seen=d and p.seen[id]
 local list=ctx.page(seen and id or "Undiscovered")
 if not d then banner(list,"AtlasLock","Unknown Voxel","Encounter this species to record it.");return end
 local y=list:GetAttribute("Bottom");local w=list:GetAttribute("RowWidth");local h=math.clamp(w*.40,125,186)
 local hero=W.frame(list,"Specimen",1,y,w-2,h,Color3.fromHex("452F45"));W.round(hero,15);W.edge(hero,Color3.fromHex("BC9A60"),1.5)
 if seen then Menus.picture(hero,id,4,1,w*.51,h-5) else Menus.silhouette(hero,id,4,1,w*.51,h-5) end
 local x=w*.54
 W.art(hero,seen and element[d[2]] or "AtlasLock",x,9,h*.36,h*.36)
 W.label(hero,"Name",seen and id or "Unknown",x,h*.43,w-x-9,h*.22,math.clamp(w*.048,18,26),color.light)
 W.label(hero,"Status",p.caught[id] and "Caught" or seen and "Seen" or "Undiscovered",x,h*.69,w-x-12,h*.18,math.clamp(w*.036,14,21),color.paper)
 list:SetAttribute("Bottom",y+h+6)
 if not seen then ctx.row(list,"Field notes","Encounter this species to record it.",nil,"AtlasLog");return end
 ctx.row(list,d[2]:sub(1,1):upper()..d[2]:sub(2).." type",d[8].."  ·  "..d[10],nil,element[d[2]])
 ctx.row(list,"Field skill",d[11],nil,"AtlasCompass")
 for _,move in d[9] do ctx.row(list,move,C.moves[move][2].."   ·   "..C.moves[move][6].." PP",nil,move) end
end
-- Each station keeps an illustrated readout beside its scrollable actions.
local stationStyles={
 Home={"Homestead","Seed","87BC92"}, Gather={"Meadow reed bed","Gather","ADBE73"},
 FarmHelper={"Garden helpers","Stag","87BC92"}, Furniture={"Garden layout","Camp","D49A66"},
 Craft={"Workshop","Craft","EAA85C"}, Breed={"Nursery","Egg","CA83A1"}, Mate={"Second parent","Egg","CA83A1"},
 Quest={"Survey board","Quests","95B86E"}, JournalExtras={"Field journal","Journal","C1A1CA"},
 Shop={"Field outfitter","Store","F0BD69"}, Heal={"Infirmary","Heal","86C8A1"},
 Storage={"Voxel storage","Storage","B8A0D6"}, Deposit={"Deposit a Voxel","Storage","B8A0D6"},
 Withdraw={"Withdraw a Voxel","Storage","B8A0D6"}, TeamPresets={"Saved teams","Voxels","B8A0D6"},
 CollectionRewards={"Collection rewards","Rewards","F0BD69"}, Puzzle={"Keeper's trial","Badge","EAB875"},
 SocialHub={"Nearby trainers","Trade","82BCA0"}, Trade={"Exchange","Trade","DBAD79"},
 InvitePeer={"Trainer invitation","Voxels","DBAD79"}, OfferVoxel={"Offer a Voxel","Voxels","DBAD79"},
 OfferItem={"Include an item?","Bag","DBAD79"},
}
local ink=Color3.fromHex("271A29")
local shell=Color3.fromHex("39293B")
local rail=Color3.fromHex("4C354A")
local paper=Color3.fromHex("FFF8EB")
local cream=Color3.fromHex("ECD9C4")
local sun=Color3.fromHex("F0C478")
local rose=Color3.fromHex("B75C70")
local center=Enum.TextXAlignment.Center
local glyphs={
 AtlasMap="Map",AtlasParty="Voxels",AtlasCamp="Camp",AtlasTrade="Trade",AtlasCheck="Badge",AtlasClose="Run",
 AtlasHeal="Heal",AtlasLog="Journal",AtlasBadge="Badge",AtlasDex="Dex",AtlasNursery="Egg",AtlasQuest="Quests",
 Sprout="Heal",Seed="Seed",Reed="Gather",Fight="Fight",Voxels="Voxels",
}
local items={Prism="Crystals",BrightPrism="Crystals",Reed="Gather",Stool="Camp",Sprout="Heal",
 Salts="Heal",Revive="Heal",Shard="Crystals",Charm="Badge",Seed="Seed"}
local function rounded(parent,name,x,y,w,h,tone,radius)
 local f=W.frame(parent,name,x,y,w,h,tone)
 W.round(f,radius)
 return f
end
local function writing(parent,name,value,x,y,w,h,size,tone,align)
 return W.fit(W.label(parent,name,value,x,y,w,h,size,tone,align or Enum.TextXAlignment.Left),size)
end
local function art(parent,key,fallback,x,y,w,h)
 local host=W.skin(parent,key,x,y,w,h)
 if #host:GetChildren()>0 then return host end
 host:Destroy()
 return W.art(parent,fallback or key,x,y,w,h)
end
-- Legacy station panel (kept for reference / fallback; set USE_INTERACTION_UI=false to use it again).
local function legacyStationPage(ctx,page)
 local st=stationStyles[page]
 local emblem,accent=st[2],Color3.fromHex(st[3])
 local x,y,w,h=W.modalBounds(ctx.l,ctx.l.w<510 and .92 or 1.77)
 local shade=W.frame(ctx.root,"Shade",0,0,ctx.l.w,ctx.l.h,ink)
 shade.BackgroundTransparency=.53
 shade.Active=true

 local panel=rounded(shade,"SecondaryPage",x,y,w,h,shell,20)
 W.edge(panel,accent,1.6)
 W.gradient(panel,shell,ink)
 panel:SetAttribute("Route",page)
 local pad=math.max(8,math.round(w*.021))
 local header=math.clamp(math.round(h*.145),48,66)
 local bw=math.clamp(math.floor(w*.22),55,94)
 local head=rounded(panel,"Binding",pad,pad,w-2*pad,header,rail,13)
 W.gradient(head,rail,rail:Lerp(ink,.28))
 local icon=math.min(header-10,46)
 art(head,"Preview"..emblem,"PreviewArt"..emblem,8,(header-icon)/2,icon,icon)
 local titleX=icon+17
 writing(head,"Title",page=="InvitePeer" and ctx.node.peerName or st[1],titleX,0,w-2*pad-titleX-bw-12,header,math.clamp(header*.55,22,35),paper)
 local back=W.new("TextButton",head,"Back",{Text="",BackgroundTransparency=1,BorderSizePixel=0,Active=true,Selectable=true})
 W.place(back,w-2*pad-bw-3,2,bw,header-4)
 local backFace=rounded(back,"Face",bw*.5,(header-4)*.5,bw,header-4,rose,10)
 backFace.AnchorPoint=Vector2.new(.5,.5)
 W.gradient(backFace,rose,rose:Lerp(ink,.2))
 W.edge(backFace,rose:Lerp(paper,.5),1.2)
 W.new("UIScale",backFace,"Lift",{Scale=1})
 writing(backFace,"Arrow","‹ Back",0,0,bw,header-4,19,paper,center)
 table.insert(W.buttons,back)
 W.bind(back,ctx.back,nil,true)

 local top=2*pad+header
 local height=h-top-pad
 local heroW=math.floor((w-3*pad)*(w<460 and .30 or .37))
 local hero=rounded(panel,"IllustratedCard",pad,top,heroW,height,rail,14)
 local tinted=rail:Lerp(accent,.24)
 W.gradient(hero,tinted,ink:Lerp(tinted,.56))
 W.edge(hero,accent:Lerp(ink,.34),1)
 local sceneHeight=math.floor(height*.65)
 local badge=math.max(1,math.min(heroW-12,sceneHeight-10,186))
 art(hero,"PreviewArt"..emblem,"Preview"..emblem,(heroW-badge)/2,(sceneHeight-badge)/2,badge,badge)
 local list=W.scroll(panel,"Entries",2*pad+heroW,top,w-3*pad-heroW,height)
 list:SetAttribute("RowWidth",math.floor(w-3*pad-heroW-7))
 list:SetAttribute("Bottom",2)
 list:SetAttribute("Route",page)
 list:SetAttribute("Section","Preview"..emblem)
 list:SetAttribute("Accent",accent)
 list.ScrollBarImageColor3=accent
 list.ScrollBarThickness=4
 local function summary(_,_,label,note)
  local titleHeight=math.max(22,math.floor((height-sceneHeight)*.40))
  writing(hero,"ReadoutTitle",label,5,sceneHeight,heroW-10,titleHeight,24,paper,center)
  local t=writing(hero,"Readout",note,5,sceneHeight+titleHeight+2,heroW-10,height-sceneHeight-titleHeight-7,18,cream,center)
  t.TextWrapped=true
 end
 local function action(_,label,note,callback,glyph,detail)
  local width=list:GetAttribute("RowWidth")
  local rowY=list:GetAttribute("Bottom")
  local rowHeight=math.clamp(math.floor(height*.23),61,80)
  local b=W.new("TextButton",list,"Row_"..label,{Text="",BackgroundTransparency=1,BorderSizePixel=0,Selectable=callback~=nil,Active=callback~=nil})
  W.place(b,2,rowY,width-4,rowHeight)
  b:SetAttribute("ActionLabel",label)
  local tileW,tileH=width-4,rowHeight-4
  local face=rounded(b,"Face",tileW*.5,rowHeight*.5,tileW,tileH,rail,11)
  face.AnchorPoint=Vector2.new(.5,.5)
  local primary=callback and rowY==2 and not detail
  W.gradient(face,primary and sun or tinted,primary and Color3.fromHex("D99B64") or rail)
  W.edge(face,callback and accent or rail:Lerp(cream,.25),1.3)
  W.new("UIScale",face,"Lift",{Scale=1})
  local iconSize=math.min(rowHeight-13,math.floor(width*.23),54)
  local backing=rounded(face,"Swatch",6,(tileH-iconSize)/2,iconSize,iconSize,ink:Lerp(accent,.19),10)
  if detail and detail.portrait then
   art(backing,"PreviewArt"..detail.portrait,"PrismHead"..detail.portrait,2,2,iconSize-4,iconSize-4)
  elseif detail and detail.item then
   local item=detail.item
   art(backing,"Preview"..(items[item] or "Bag"),"PrismItem"..item,2,2,iconSize-4,iconSize-4)
  elseif detail and detail.user and detail.user>0 then
   local avatar=W.new("ImageLabel",backing,"Trainer",{Image="rbxthumb://type=AvatarHeadShot&id="..detail.user.."&w=150&h=150",ScaleType=Enum.ScaleType.Fit,BackgroundTransparency=1})
   W.place(avatar,2,2,iconSize-4,iconSize-4)
  else
   local key=glyph and glyphs[glyph]
   art(backing,key and "Preview"..key or glyph or "PreviewArt"..emblem,glyph,2,2,iconSize-4,iconSize-4)
  end
  local left=14+iconSize
  local textWidth=tileW-left-(callback and 27 or 9)
  local hasNote=note~=nil and note~=""
  writing(face,"Title",label,left,hasNote and 3 or 0,textWidth,hasNote and tileH*.47 or tileH,22,primary and ink or paper)
  if hasNote then
   local sub=writing(face,"Subtitle",note,left,tileH*.47,textWidth,tileH*.48-(detail and detail.max and 7 or 0),17,primary and ink or cream)
   sub.TextWrapped=true
  end
  if detail and detail.max then W.hp(face,"Health",left,tileH-8,textWidth,6,detail.hp,detail.max) end
  if callback then
   writing(face,"Open","›",tileW-23,0,17,tileH,26,primary and ink or sun,center)
   table.insert(W.buttons,b)
   W.bind(b,callback)
  end
  rowY+=rowHeight+4
  list:SetAttribute("Bottom",rowY)
  list.CanvasSize=UDim2.fromOffset(0,rowY+2)
  return b
 end
 W.pop(panel,"Station/"..page)
 return list,action,summary
end

-- ------------------------------------------------------------------------------------------------
-- Station pages now render through the universal interaction window (VoxelHud.InteractionApi).
-- The page code below is unchanged: it still calls row / summary / Menus.options and sends the same
-- commands. This adapter turns those calls into InteractionApi data and routes clicks back.
local USE_INTERACTION_UI=true
local Interaction=require(RS:WaitForChild("VoxelHud"):WaitForChild("InteractionApi"))
local Art=require(RS:WaitForChild("MeadowArt"))
-- new illustrated art + header icons for the stations shown in the reference; others use the game's own atlas art
local stationArt={Heal="infirmary",Shop="outfitter",Breed="egg",Mate="egg",Trade="exchange",SocialHub="exchange",
 InvitePeer="exchange",OfferVoxel="exchange",OfferItem="exchange"}
local stationIcon={Heal="medkit",Shop="bag",Breed="egg",Mate="egg",Trade="exchange",SocialHub="exchange",InvitePeer="exchange",
 OfferVoxel="exchange",OfferItem="exchange",Puzzle="star",Quest="scroll"}
local selectionPages={Breed=true,Mate=true,Deposit=true,Withdraw=true,FarmHelper=true,OfferVoxel=true}
local spriteCache={}
-- the image / atlas rectangle the game's own art system would paint for a key
local function sprite(key,fallback)
 for _,k in {key,fallback} do
  if k then
   if spriteCache[k]==nil then
    local host=Instance.new("Frame");host.Size=UDim2.fromOffset(64,64)
    local ok=pcall(Art.paint,host,k)
    local img=ok and host:FindFirstChildWhichIsA("ImageLabel",true)
    spriteCache[k]=img and img.Image~="" and {image=img.Image,offset=img.ImageRectOffset,size=img.ImageRectSize} or false
    host:Destroy()
   end
   if spriteCache[k] then return spriteCache[k] end
  end
 end
end
local live={gen=0,data=nil,calls={},buttons={},tabs=nil,ctx=nil,page=nil}
local function flush(gen)
 if gen~=live.gen or not live.data then return end
 local d=live.data
 -- already showing a station (same page redrawn, or moving between pages): refresh in place, no reopen
 if Interaction.IsOpen() and Interaction.State.data and Interaction.State.data.id=="station" then
  Interaction.State.data=d;Interaction.Requested:Fire("update",d) -- same station redrawn: refresh in place
 else
  Interaction.Open(d)
 end
end
Interaction.OnOption:Connect(function(id,optionId)
 if id~="station" then return end
 local fn=live.calls[optionId];if fn then fn() end
end)
Interaction.OnTab:Connect(function(id,tabId)
 if id~="station" or not live.tabs then return end
 local i=tonumber(tostring(tabId):match("%d+"));if i then live.tabs.switch(i) end
end)
Interaction.OnButton:Connect(function(id,buttonId)
 if id~="station" then return end
 local fn=live.buttons[buttonId];if fn then fn() end
end)
Interaction.OnBack:Connect(function(id) if id=="station" and live.ctx then live.leaving=true;live.ctx.back() end end)
Interaction.Closed:Connect(function(id,reason)
 if id=="station" and reason=="escape" and live.ctx and not live.leaving then live.ctx.back() end
end)

local function stationPage(ctx,page)
 if not USE_INTERACTION_UI then return legacyStationPage(ctx,page) end
 local st=stationStyles[page]
 live.gen+=1;local gen=live.gen
 live.ctx,live.page,live.leaving=ctx,page,false
 live.calls={};live.buttons={};live.tabs=nil
 local d={id="station",page=page,mode=selectionPages[page] and "selection" or "service",
  title=page=="InvitePeer" and ctx.node.peerName or st[1],
  icon=stationIcon[page] or sprite("Preview"..st[2],"PreviewArt"..st[2]),
  art={image=stationArt[page] or sprite("PreviewArt"..st[2],"Preview"..st[2])},
  options={},tabs={},empty="Nothing here yet.",stayOnBack=true}
 live.data=d
 -- an invisible anchor inside the HUD route: when the route closes or redraws, it goes away with it
 local list=Instance.new("Frame");list.Name="InteractionStation";list.BackgroundTransparency=1;list.Size=UDim2.new();list.Visible=false
 list:SetAttribute("RowWidth",400);list:SetAttribute("Bottom",0);list:SetAttribute("Route",page)
 list.Parent=ctx.root
 list.Destroying:Connect(function()
  task.defer(function() if live.gen==gen then live.data=nil;Interaction.Close() end end)
 end)
 local function summary(_,_,label,note) d.art.title=label;d.art.text=note end
 local firstAction=true
 local function action(_,label,note,callback,glyph,detail)
  local n=#d.options+1;local id="o"..n
  local o={id=id,title=label,text=(note~=nil and note~="") and note or nil}
  if detail and detail.portrait then o.icon=sprite("PreviewArt"..detail.portrait,"PrismHead"..detail.portrait)
  elseif detail and detail.item then o.icon=sprite("Preview"..(items[detail.item] or "Bag"),"PrismItem"..detail.item)
  elseif detail and detail.user and detail.user>0 then o.icon="rbxthumb://type=AvatarHeadShot&id="..detail.user.."&w=150&h=150"
  else local key=glyph and glyphs[glyph];o.icon=sprite(key and "Preview"..key or glyph or "PreviewArt"..st[2],glyph) end
  if detail and detail.max then o.progress={value=detail.hp,max=detail.max} end
  if callback then
   live.calls[id]=callback
   if firstAction and n==1 and not detail then o.selected=true end
  else o.chevron=false end
  firstAction=false
  table.insert(d.options,o)
  -- callers sometimes keep the row to check it is still on screen
  local stub=Instance.new("Frame");stub.Name="Row_"..label;stub.Visible=false;stub.Parent=list
  return stub
 end
 task.defer(flush,gen)
 return list,action,summary
end
-- Any other HUD route (e.g. trainer challenges, confirmations) can show itself in the interaction window.
-- d: InteractionApi data (id/page are filled in); buttons: { [buttonId] = function }.
function A.present(ctx,page,d,buttons)
 live.gen+=1;local gen=live.gen
 live.ctx,live.page,live.leaving=ctx,page,false
 live.calls={};live.buttons=buttons or {};live.tabs=nil
 d.id="station";d.page=page;d.stayOnBack=true;live.data=d
 local anchor=Instance.new("Frame");anchor.Name="InteractionRoute";anchor.BackgroundTransparency=1;anchor.Size=UDim2.new();anchor.Visible=false
 anchor:SetAttribute("Route",page);anchor.Parent=ctx.root
 anchor.Destroying:Connect(function()
  task.defer(function() if live.gen==gen then live.data=nil;Interaction.Close() end end)
 end)
 task.defer(flush,gen)
 return anchor
end
function A.leave(ctx) live.leaving=true;ctx.back() end
A.sprite=sprite
-- Menus.options / Menus.grid for station pages: tabs go to the interaction window, grids need nothing.
local StationMenus=setmetatable({
 options=function(_,labels,selected,switch)
  local d=live.data;if not d then return end
  d.tabs={};for i,label in labels do table.insert(d.tabs,{id="tab"..i,text=label}) end
  d.tab="tab"..(selected or 1);live.tabs={switch=switch}
 end,
 grid=function() end,
},{__index=Menus})

function A.open(ctx,page,marker)
 local state=ctx.snapshot();if not state or not state.p then return end
 local p=state.p;local row=ctx.row;local node=ctx.node;local station=location(marker)
 local stationList,stationRow,stationSummary
 if stationStyles[page] then stationList,stationRow,stationSummary=stationPage(ctx,page);row=stationRow end
 local Menus=(stationList and USE_INTERACTION_UI) and StationMenus or Menus
 local makePage=stationList and function()return stationList end or ctx.page
 local showSummary=stationSummary or banner
 local destination=destinations[page]
 local function send(cmd,args,done)
  args=args or {}
  if destination and cmd~="Travel" then
   local place=nearby(ctx.player,destination[1],station)
   if not place then ctx.notify("Visit "..destination[2].." first.","warning");ctx.redraw();return end
   args.station=place:GetAttribute("StationId")
  elseif station and cmd~="Travel" then args.station=station end
  ctx.send(cmd,args,done)
 end
 local function guide(list)
  local place=nearby(ctx.player,destination[1],station)
  local home=destination[1]=="Home"
  if not place then
   local detail=home and "Plant, harvest and manage helpers at your own plot." or "In Meadow village, interact with "..destination[2].." to use it."
   local canTravel=not p.mount and not ctx.battle() and (home or p.travel and p.travel.Meadow)
   if p.mount then detail=detail.." Dismount to travel." end
   row(list,home and "Travel home" or "Travel to Meadow",detail,canTravel and function()ctx.send("Travel",{to=home and "Home" or "Meadow"},home and ctx.redraw or ctx.close)end or nil,"AtlasMap")
  end
  local function check()
   if not list.Parent then return end
   if nearby(ctx.player,destination[1],station)~=place then ctx.redraw() else task.delay(.65,check) end
  end
  task.delay(.65,check)
  return place~=nil
 end
 local function button(list,label,note,cmd,args,glyph,done,enabled)
  return row(list,label,note,enabled~=false and function() send(cmd,args,done) end or nil,glyph)
 end
 local function nextPage(name,opts) ctx.open(name,marker,opts) end
 local all=sorted(p.voxels)
 table.sort(all,function(a,b)local av,bv=p.voxels[a],p.voxels[b];local na=(av.nickname or av.species):lower();local nb=(bv.nickname or bv.species):lower();return na==nb and a<b or na<nb end)
 local function pick(list,ids,onPick,filter,enabled)
  local n=0
  for _,id in ids do local v=p.voxels[id]
   if v and (not filter or filter(v,id)) then
    row(list,title(v),(v.rare and "Rare  ·  " or "")..(v.trait or C.species[v.species][2]).."  ·  "..v.hp.." / "..ctx.max(v).." HP",enabled~=false and function()onPick(id,v)end or nil,nil,{portrait=v.species,hp=v.hp,max=ctx.max(v)})
    n+=1
   end
  end
  if n==0 then row(list,"No eligible Voxels","Your collection updates as you explore.",nil,"AtlasParty") end
 end
 local function tradeArgs(id,item) return {trade=state.tradeId,rev=state.tradeRev,id=id,item=item} end
 if page=="Dex" or page=="Activities" or page=="Social" then return Candy.open(ctx,page)
 elseif page=="DexCatalog" then return fieldDex(ctx,p)
 elseif page=="Species" then return specimen(ctx,p)
 elseif page=="Shop" then
  local list=makePage("Field outfitter")
  showSummary(list,"PreviewCoins","Field supplies",p.coins.." coins available")
  local tab=node.shopTab or 1
  Menus.options(list,{"Buy","Sell"},tab,function(i)node.shopTab=i;ctx.redraw()end)
  Menus.grid(list)
  if tab==1 then
   for _,id in C.shops do
    local price=C.items[id][1];local num=p.bag[id] or 0
    row(list,"Buy "..id,price.." coins  ·  "..num.." owned",p.coins>=price and num<C.stackLimit and function()send("Buy",{id=id})end or nil,nil,{ctx=ctx,item=id})
   end
  else
   local n=0
   for _,id in sorted(p.bag) do if p.bag[id]>0 and C.items[id] and C.items[id][1]>0 then
    row(list,"Sell "..id,math.floor(C.items[id][1]/2).." coins each  ·  "..p.bag[id].." owned",function()send("Sell",{id=id})end,nil,{ctx=ctx,item=id});n+=1
   end end
   if n==0 then row(list,"Nothing to sell","Items you collect appear here.",nil,"Bag") end
  end
 elseif page=="Craft" then
  local list=makePage("Workbench")
  showSummary(list,"AtlasCraft","Fieldcraft",tostring(p.bag.Reed or 0).." reeds available")
  local atBench=guide(list)
  Menus.grid(list)
  for _,id in sorted(C.recipes) do
   local need={};local ready=atBench and (p.bag[id] or 0)<C.stackLimit
   for _,key in sorted(C.recipes[id]) do local n=C.recipes[id][key];table.insert(need,key.." ×"..n);if (p.bag[key] or 0)<n then ready=false end end
   row(list,"Craft "..id,table.concat(need,"  ·  "),ready and function()send("Craft",{id=id})end or nil,nil,{ctx=ctx,item=id})
  end
 elseif page=="Heal" then
  local list=makePage("Infirmary")
  local need=0
  for _,id in p.party do local v=p.voxels[id];local tired=false;for _,m in v.moves do if (v.pp[m] or 0)<C.moves[m][6] then tired=true end end;if v.status or v.hp<ctx.max(v) or tired then need+=1 end end
  showSummary(list,"AtlasHeal","Party care",need==0 and "Your party is in good health." or need.." of "..#p.party.." need care.")
  button(list,"Heal party","Restore health, clear conditions and refill moves","Heal",nil,"AtlasHeal",ctx.close)
  Menus.grid(list)
  for _,id in p.party do local v=p.voxels[id];row(list,title(v),v.hp.." / "..ctx.max(v).." HP"..(v.status and "  ·  "..v.status or ""),nil,nil,{portrait=v.species,hp=v.hp,max=ctx.max(v)}) end
 elseif page=="Gather" then
  local list=makePage("Harvest");showSummary(list,"Reed","Meadow reeds",(p.bag.Reed or 0).." in your satchel")
  local atReeds=guide(list)
  button(list,"Gather reeds","Collect two reeds from this patch","Gather",nil,"Reed",nil,atReeds)
 elseif page=="Storage" then
  local list=makePage("Archive")
  showSummary(list,"PreviewStorage","Your collection",#p.party.." in party  ·  "..(#all-#p.party).." in storage")
  row(list,"Deposit a Voxel","Move a party member into storage",#p.party>1 and function()nextPage("Deposit")end or nil,"AtlasParty")
  row(list,"Withdraw a Voxel","Bring a stored Voxel into your party",#all>#p.party and #p.party<C.partyLimit and function()nextPage("Withdraw")end or nil,"Voxels")
  row(list,"Saved teams","Save or restore one of your three party lineups.",function()nextPage("TeamPresets")end,"PreviewVoxels")
 elseif page=="TeamPresets" then
  local list=makePage("Saved teams")
  local slot=math.clamp(math.floor(tonumber(node.teamSlot) or 1),1,3)
  local saved=(p.teamPresets or {})[tostring(slot)] or {}
  local names,healthy={},false
  for _,id in saved do
   local v=p.voxels[id]
   if v then
    table.insert(names,v.nickname or v.species)
    healthy=healthy or v.hp>0
   end
  end
  local lineup=#names>0 and table.concat(names,", ") or "This lineup is empty."
  showSummary(list,"PreviewVoxels","Team "..slot,lineup)
  Menus.options(list,{"Team 1","Team 2","Team 3"},slot,function(i)node.teamSlot=i;ctx.redraw()end)
  local blocked=#saved==0 and "Save a lineup in this slot first."
   or #names~=#saved and "A member left your collection. Save a new lineup."
   or p.mount and "Dismount before switching teams."
   or not healthy and "This lineup needs a healthy Voxel."
  button(list,"Use team "..slot,blocked or lineup,"ApplyTeam",{n=slot},"PreviewVoxels",nil,not blocked)
  button(list,"Save current party",#names>0 and "Replace this saved lineup." or "Save your current party order.","SaveTeam",{n=slot},"PreviewStorage")
 elseif page=="CollectionRewards" then
  local list=makePage("Collection rewards")
  local rare=node.rare==true
  local total=count(rare and (p.rareCaught or {}) or p.caught)
  local thresholds=C.collectionRewards[rare and "rare" or "standard"]
  showSummary(list,"PreviewRewards",rare and "Radiant collection" or "Standard collection",total.." unique species")
  Menus.options(list,{"Standard","Radiant"},rare and 2 or 1,function(i)node.rare=i==2;ctx.redraw()end)
  for n,goal in thresholds do
   local claimed=(p.collectionClaims or {})[(rare and "rare" or "standard")..n]==true
   local title=claimed and "Milestone "..n.." claimed" or total>=goal and "Claim milestone "..n or "Milestone "..n
   local description=math.min(total,goal).." / "..goal.." species  ·  "..C.collectionRewards.coins[n].." coins"
   button(list,title,description,"CollectionClaim",{n=n,rare=rare},"PreviewBadge",nil,not claimed and total>=goal)
  end
 elseif page=="Deposit" or page=="Withdraw" then
  local list=makePage(page)
  showSummary(list,"PreviewStorage",page=="Deposit" and "Party roster" or "Stored Voxels",page=="Deposit" and "Select a party member to store." or "Select a stored Voxel to bring along.")
  Menus.grid(list)
  pick(list,page=="Deposit" and p.party or all,function(id)send(page,{id=id},ctx.back)end,function(v,id)return page=="Deposit" or not table.find(p.party,id)end)
 elseif page=="Breed" or page=="Mate" then
  local list=makePage(page=="Mate" and "Second parent" or "Nursery")
  local atNursery=guide(list)
  if p.egg then
   local remain=math.max(0,p.egg.ready-os.time());showSummary(list,"AtlasNursery","Egg cradle",remain==0 and "Your egg is ready to hatch." or "Your egg is incubating.")
   local b=button(list,"Hatch "..p.egg.species,remain==0 and "Ready to hatch" or ("Ready in "..remain.." seconds"),"Hatch",nil,"AtlasNursery",ctx.close,atNursery and remain==0)
   if remain>0 then task.delay(math.min(1,remain),function()if b.Parent then ctx.redraw()end end) end
  elseif page=="Mate" then
   local first=p.voxels[node.first];showSummary(list,"AtlasNursery","Choose a mate",first and ("First parent  ·  "..title(first)) or "Choose another level 2+ Voxel.")
   Menus.grid(list)
   pick(list,all,function(id) send("Breed",{id=node.first,mate=id},ctx.close) end,function(v,id)return v.level>=2 and id~=node.first end,atNursery)
  else
   showSummary(list,"AtlasNursery","Choose the first parent","Two different Voxels at level 2 or higher.")
   Menus.grid(list)
   pick(list,all,function(id)nextPage("Mate",{first=id})end,function(v)return v.level>=2 end,atNursery)
  end
 elseif page=="Quest" then
  local list=makePage("Survey");local r=state.research or {count=0,goal=2}
  showSummary(list,"AtlasQuest","Daily field notes",r.count.." / "..r.goal.." wild species documented")
  local atBoard=guide(list)
  if not r.claimed then button(list,"File notes","Earn 12 coins and a Bright Prism","ResearchClaim",nil,"AtlasLog",nil,atBoard and r.count>=r.goal)
  else row(list,"Notes filed","Your daily reward has been collected.",nil,"AtlasCheck") end
  if not p.quests.survey then button(list,"Complete the survey",C.surveyDescription(),"Quest",nil,"AtlasBadge",nil,atBoard and C.canCompleteSurvey(count(p.caught),p.badges))
  else row(list,"Survey completed","Your field survey is recorded.",nil,"AtlasBadge") end
 elseif page=="Puzzle" then
  local list=makePage("Keeper’s trial")
  local lead=p.voxels[p.party[1]]
  showSummary(list,"AtlasLock","Keeper’s trial",lead and ("Lead skill  ·  "..C.species[lead.species][11]) or "Choose a party leader.")
  local glyphs={Bramble="Flare",Vines="Root",Rubble="Boulder",Current="Ripple",Wind="Gust"}
  Menus.grid(list)
  for _,name in {"Bramble","Vines","Rubble","Current","Wind"} do button(list,name,"Use your lead Voxel’s field skill","Puzzle",{id=name},glyphs[name]) end
 elseif page=="Home" then
  local list=makePage("Homestead")
  local timeLeft=p.farm.ready and p.farm.ready-os.time()
  local status=not timeLeft and "Your garden bed is empty." or timeLeft<=0 and "Your crop is ready." or ("Ready in "..timeLeft.." seconds.")
  showSummary(list,"AtlasCamp","Your homestead",status)
  local atHome=guide(list)
  if timeLeft then
   local claim=button(list,"Harvest",timeLeft<=0 and "Collect the sprout from your garden." or "Growing at your plot.","Harvest",nil,"Sprout",nil,atHome and timeLeft<=0)
   if timeLeft>0 then task.delay(1,function()if claim:IsDescendantOf(ctx.root) then ctx.redraw()end end)end
  else button(list,"Plant a seed",tostring(p.bag.Seed or 0).." in your bag","Plant",nil,"Seed",nil,atHome and (p.bag.Seed or 0)>0) end
  row(list,"Choose a helper",p.helper and "Select your current helper to return it." or "Assign a Voxel to your garden.",function()nextPage("FarmHelper")end,"AtlasParty")
  row(list,"Arrange stools",tostring(p.bag.Stool or 0).." available",function()nextPage("Furniture")end,"AtlasCamp")
 elseif page=="FarmHelper" then
  local list=makePage("Farm helper");local helper=p.helper and p.voxels[p.helper];showSummary(list,"AtlasParty","Garden helper",helper and title(helper) or "Choose a Voxel to help your crops.");local atHome=guide(list);Menus.grid(list);pick(list,all,function(id)send("Helper",{id=id},ctx.back)end,nil,atHome)
 elseif page=="Furniture" then
  local list=makePage("Furniture");showSummary(list,"PrismItemStool","Your plot",count(p.furniture).." of 9 tiles furnished");local atHome=guide(list)
  Menus.grid(list)
  for n=1,9 do local used=p.furniture[tostring(n)];local can=atHome and (used or (p.bag.Stool or 0)>0)
   row(list,"Tile "..n,used and "Pick up stool" or "Place stool",can and function()send(used and "Lift" or "Place",{n=n})end or nil,nil,{ctx=ctx,item="Stool"})
  end
 elseif page=="OfferVoxel" or page=="OfferItem" then
  local list=makePage(page=="OfferVoxel" and "Offer a Voxel" or "Include an item?")
  showSummary(list,"PreviewTrade","Trade offer",page=="OfferVoxel" and "Choose a Voxel to trade." or "Attach one item from your Bag.")
  if not state.tradeId then row(list,"Exchange ended","Return to your field journal.",ctx.back,"AtlasTrade");return end
  if page=="OfferVoxel" then
   Menus.grid(list)
   pick(list,all,function(id)nextPage("OfferItem",{id=id})end,function(v,id)return id~=p.starterId and not v.favorite and not v.held end)
  else
   local v=p.voxels[node.id];if not v then row(list,"Voxel unavailable",nil,ctx.back,"AtlasAlert");return end
   button(list,"Voxel only",title(v),"Offer",tradeArgs(node.id),"Voxels",ctx.back)
   Menus.grid(list)
   for _,key in sorted(p.bag) do if p.bag[key]>0 and C.items[key][1]>0 then
    row(list,key,"Include one with the Voxel",function()send("Offer",tradeArgs(node.id,key),ctx.back)end,nil,{ctx=ctx,item=key})
   end end
  end
 elseif page=="InvitePeer" then
  local list=makePage(node.peerName or "Trainer")
  showSummary(list,"PreviewVoxels",node.peerName or "Trainer","Send an invitation.")
  for _,kind in {"Duel","Party","Trade"} do button(list,kind,"Send invitation","Invite",{kind=kind,user=node.user},kind=="Duel" and "Fight" or kind=="Party" and "AtlasParty" or "AtlasTrade",ctx.back) end
 elseif page=="SocialHub" or page=="Trade" then
  local list=makePage(page=="Trade" and "Exchange" or "Nearby trainers")
  showSummary(list,"AtlasTrade",state.tradeId and "Exchange in progress" or "Trainers in the field",#state.peers.." nearby   ·   "..#state.invites.." invitations")
  for _,v in state.invites do
   button(list,"Accept "..v.kind.." · "..v.name,"Join invitation","Respond",{user=v.id,accept=true},"AtlasCheck")
   button(list,"Decline · "..v.name,"Dismiss invitation","Respond",{user=v.id,accept=false},"AtlasClose")
  end
  if state.tradeId then
   for _,v in state.offers do row(list,v.player,v.voxel and (v.voxel..(v.item and " + "..v.item or "")..(v.confirmed and "  ·  Confirmed" or "")) or "Choosing an offer",nil,"AtlasTrade") end
   row(list,"Choose your offer","Select a Voxel and an optional item",function()nextPage("OfferVoxel")end,"AtlasTrade")
   button(list,"Confirm exchange","Confirm these exact offers","ConfirmTrade",tradeArgs(),"AtlasCheck")
   button(list,"Cancel trade","Return both offers","CancelTrade",tradeArgs(),"AtlasClose")
  else
   for _,peer in state.peers do row(list,peer.name,"Invite to a duel, party or trade",function()nextPage("InvitePeer",{peerName=peer.name,user=peer.id})end,"AtlasParty",{user=peer.id}) end
   if #state.peers==0 then row(list,"No other trainers here","Players in your server appear here.",nil,"AtlasParty") end
   if state.rematch then button(list,"Rematch "..state.rematch.name,"Invite to another duel","Invite",{kind="Duel",user=state.rematch.id},"Fight") end
   if #state.group>0 then
    for _,v in state.group do row(list,v.name,"Co-op party member",nil,"AtlasParty") end
    button(list,"Leave party","Return to solo play","LeaveParty",nil,"AtlasClose")
    if state.group[1].id==game:GetService("Players").LocalPlayer.UserId then for i=2,#state.group do local v=state.group[i];button(list,"Make "..v.name.." leader","Transfer party leadership","Transfer",{user=v.id},"AtlasBadge") end end
   end
   button(list,"Start raid","Meet at the Warden with a Trail badge","Raid",nil,"Fight")
  end
 else
  local list=makePage("Field journal")
  showSummary(list,"AtlasCompass","Field journal",count(p.caught).." species caught   ·   "..count(p.badges).." badges")
  row(list,"Voxel Dex","View species and collection records",function()ctx.open("Dex")end,"AtlasDex")
  row(list,"Trainers","Duels, trades and co-op parties",function()ctx.open("Social")end,"AtlasTrade")
  row(list,"Homestead","Farm, helpers and furniture",function()ctx.open("Home")end,"AtlasCamp")
  local badges=table.concat(sorted(p.badges),"   ·   ")
  row(list,"Badges",badges~="" and badges or "Challenge Scout in the meadow.",nil,"AtlasBadge")
 end
end
return A
