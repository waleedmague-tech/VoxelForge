local RS=game:GetService("ReplicatedStorage")
local Tween=game:GetService("TweenService")
local Players=game:GetService("Players")
local W=require(RS:WaitForChild("MeadowWidgets"))
local Candy=require(RS:WaitForChild("MeadowCandyPages"))
local C=W.C
local center=Enum.TextXAlignment.Center
local Menu={}
local items={"Prism","Sprout","Salts","Revive","BrightPrism","Shard","Charm","Reed","Seed","Stool","Crest"}
local desc={Prism="Catches a weakened wild Voxel.",BrightPrism="A stronger prism for catching wild Voxels.",Sprout="Restores 18 HP.",Salts="Clears a status condition.",Revive="Wakes a fainted Voxel with half HP.",Shard="Evolves compatible Voxels.",Charm="A charm for a Voxel to hold.",Reed="A material for field crafting.",Seed="Plant in your homestead garden.",Stool="A seat for your homestead.",Crest="A keepsake of your championship."}
local function display(id) return id=="BrightPrism" and "Bright Prism" or id end
local function cap(value) value=tostring(value or "");return value:sub(1,1):upper()..value:sub(2) end
local function motion() return Players.LocalPlayer:GetAttribute("VW_motion")~=false end
local bagOnScreen

local function entrance(root,scale,start,elapsed)
 if not motion() then return end
 local spring=W.new("UIScale",root,"OpenScale",{Scale=start})
 Tween:Create(spring,TweenInfo.new(elapsed,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=scale}):Play()
end
local function shade(ctx)
 local s=W.frame(ctx.root,"Shade",0,0,ctx.l.w,ctx.l.h,C.deep)
 s.BackgroundTransparency=.55;s.Active=true
 return s
end
local hex=Color3.fromHex
local P={night=hex("302236"),ink=hex("2C1D30"),pane=hex("473449"),tile=hex("FAEDD8"),line=hex("A48071"),
 cream=hex("FFF8E9"),soft=hex("674958"),dim=hex("785E6A"),pink=hex("D97082"),sky=hex("E6CBE5"),mint=hex("347C60"),
 sun=hex("F5C275"),red=hex("A84562"),green=hex("D6EDC2")}
local themes={
 party={"PreviewVoxels",hex("7A4D73"),P.pink},clinic={"PreviewHeal",hex("346655"),P.mint},shop={"PreviewStore",hex("694634"),P.sun},
 archive={"PreviewStorage",hex("675079"),P.sky},nature={"PreviewSeed",hex("3C664D"),P.mint},workshop={"PreviewCraft",hex("85543A"),P.sun},
 dex={"PreviewDex",hex("5F526F"),P.sky},social={"PreviewTrade",hex("634461"),P.pink},quest={"PreviewQuests",hex("785337"),P.sun},
 danger={"PreviewHeal",hex("76364C"),P.red},travel={"PreviewMap",hex("48644D"),P.mint},log={"PreviewJournal",hex("5D4562"),P.sky},
}
local families={Partner="party",Party="party",Learn="party",Replace="party",Rename="party",Targets="danger",Confirm="danger",Heal="clinic",Shop="shop",
 Craft="workshop",Gather="nature",Breed="nature",Mate="nature",Home="nature",FarmHelper="nature",Furniture="nature",Quest="quest",Puzzle="quest",
 Storage="archive",Deposit="archive",Withdraw="archive",Social="social",Trade="social",SocialHub="social",InvitePeer="social",OfferItem="social",
 OfferVoxel="social",Species="dex",DexCatalog="dex",Map="travel",Log="log"}
function Menu.prepareStation(page)
 local theme=themes[families[page]]
 if theme then require(RS.MeadowArt).prepare(theme[1]) end
end
local icons={
 AtlasParty="Voxels",AtlasDex="Dex",AtlasTrade="Trade",AtlasMap="Map",AtlasCompass="Activities",AtlasSettings="Settings",
 AtlasLog="Journal",AtlasBadge="Badge",AtlasStar="Badge",AtlasQuest="Quests",AtlasStore="Store",AtlasHeal="Heal",AtlasCraft="Craft",
 AtlasCamp="Camp",AtlasNursery="Egg",AtlasCheck="Quests",AtlasLeaf="Leaf",AtlasAlert="Bell",AtlasSound="Bell",AtlasLock="Storage",
 CandyNavParty="Voxels",CandyNavDex="Dex",CandyNavBag="Bag",CandyNavSocial="Trade",CandyNavMap="Map",CandyNavActivities="Activities",
 CandyNavLog="Journal",CandyNavSettings="Settings",CandyCase="Heal",CBTickGold="Badge",CBTickGreen="Quests",CBHeart="Heal",
 CBPrism="Crystals",CBBrightPrism="Crystals",CBSprout="Heal",CBReed="Gather",CBSeed="Seed",CBCharm="Badge",
 CBShard="Stone",CBCrest="Badge",CBRevive="Heal",CBSalts="Tide",CBStool="Camp",
 Voxels="Voxels",Bag="Bag",Prism="Crystals",BrightPrism="Crystals",Reed="Gather",Seed="Seed",Charm="Badge",
 Sprout="Heal",Shard="Stone",Crest="Badge",Stool="Camp",Salts="Tide",Revive="Heal",Recall="Summon",Run="Run",Fight="Fight",
 Rush="Plain",Ember="Ember",Flare="Ember",Brace="Stone",Gust="Gale",Root="Leaf",Mend="Heal",Ripple="Tide",Arc="Spark",
 Rime="Ice",Boulder="Stone",Quake="Stone",Mirage="Mind",Wisp="Shadow",Spore="Leaf",Struggle="Fight",
}
local function glyph(parent,key,x,y,w,h)
 local id=icons[key]
 local art=id and ((math.max(w,h)>=78 and "PreviewArt" or "Preview")..id) or key
 local host=W.art(parent,art,x,y,w,h)
 if id and #host:GetChildren()==0 then host:Destroy();return W.art(parent,key,x,y,w,h)end
 return host
end
local function rounded(p,name,x,y,w,h,color,r,border)
 local box=W.frame(p,name,x,y,w,h,color)
 W.round(box,r or 12)
 if border then W.edge(box,border,1.5) end
 return box
end
local function lacquer(parent,name,x,y,w,h,base,edge,radius)
 local face=rounded(parent,name,x,y,w,h,base,radius or 11,edge)
 W.gradient(face,base:Lerp(P.cream,.12),base:Lerp(P.night,.13))
 return face
end
local function text(p,name,value,x,y,w,h,size,tone,align,body)
 local t=W.label(p,name,value,x,y,w,h,size,tone or P.cream,align,body~=true)
 return W.fit(t,size)
end
local function control(p,name,x,y,w,h,fn,back)
 local b=W.place(W.new("TextButton",p,name,{Text="",AutoButtonColor=false,BackgroundTransparency=1,BorderSizePixel=0,Active=fn~=nil,Selectable=fn~=nil}),x,y,w,h)
 if fn then table.insert(W.buttons,b);W.bind(b,fn,nil,back) end
 return b
end
local function button(p,name,label,x,y,w,h,fn,tone,back)
 local b=control(p,name,x,y,w,h,fn,back)
 local face=W.frame(b,"Face",w*.5,h*.5,w-2,h-4)
 face.AnchorPoint=Vector2.new(.5,.5);W.new("UIScale",face,"Lift",{Scale=1})
 local danger=tone==themes.danger[2]
 local main=fn and not back and (tone==P.sun or danger)
 local base=not fn and hex("564451") or danger and P.red or main and P.mint or back and P.pane or P.tile
 lacquer(face,"Enamel",0,0,w-2,h-4,base,main and P.sun or P.line,math.min(15,h*.32))
 text(face,"Label",label,8,0,w-18,h-5,math.clamp(h*.43,16,23),(danger or back or main or not fn) and P.cream or P.ink,center)
 b:SetAttribute("ActionLabel",label)
 return b
end
local short={Confirm=225,Rename=311,InvitePeer=355,Gather=348,Storage=382,Furniture=555,Learn=488,Replace=453,Targets=370}
local function shell(ctx,title)
 local l=ctx.l;local page=ctx.node and ctx.node.name or "Menu";local theme=themes[families[page] or "log"]
 local partner=page=="Partner";local narrow=l.w<470
 local w=math.min(l.w-2*l.pad,math.clamp(l.w*(l.compact and .90 or .62),partner and 635 or 510,partner and 806 or 686))
 if short[page] and page~="Furniture" then w=math.min(w,page=="Rename" and 556 or 610) end
 local h=math.min(l.h-2*l.pad,math.floor((short[page] or (partner and 497 or 488))*math.clamp(l.k,.91,1.08)))
 if partner then
  local _,_,mw,mh=W.modalBounds(l,l.w<l.h and .85 or 1.50);w,h=mw,mh
 elseif l.w>=540 and l.w>=l.h then
  w=math.min(w,math.floor(l.w*.72))
  h=math.min(h,math.floor(l.h*(l.h<445 and .87 or .77)))
 end
 local pad=math.clamp(math.round(w*.048),16,32);local topPad=math.clamp(math.round(h*.061),14,28);local header=math.clamp(h*.108,44,58)
 local overlay=shade(ctx)
 local plate=lacquer(overlay,partner and "Dossier" or "SecondaryPage",(l.w-w)*.5,(l.h-h)*.5,w,h,P.night,P.sun,math.clamp(w*.035,17,27))
 plate.AnchorPoint=Vector2.new(.5,.5);plate.Position=UDim2.fromOffset(l.w*.5,l.h*.5)
 plate:SetAttribute("Route",page)
 local banner=lacquer(plate,"Header",pad,topPad,w-2*pad,header,theme[2],P.line,13)
 local mark=math.min(60,header*.90)
 glyph(banner,theme[1],0,(header-mark)*.5,mark,mark)
 local bw=l.compact and 72 or 90
 text(banner,"Title",title,mark+8,0,w-pad*2-mark-bw-24,header,math.clamp(header*.67,23,37),P.cream)
 button(banner,"Back","‹  Back",w-2*pad-bw,(header-44)*.5,bw,44,ctx.back,P.ink,true)
 local top=topPad+header+math.clamp(h*.014,4,8)
 if W.pageChanged and (not ctx.node or not ctx.node.entered) then
  if ctx.node then ctx.node.entered=true end
  W.pop(plate,"Shell/"..page)
 end
 return plate,w,h,pad,top,theme,narrow
end
-- Mark the scroll rail outside item art. The native scrollbar still handles drag.
local function scrollRail(parent,list,x,y,viewport,content)
 if content<=viewport then return end
 local track=rounded(parent,"ScrollRail",x,y,5,viewport,P.ink,3)
 local thumb=rounded(track,"Thumb",1,0,3,1,P.sun,2)
 local thumbH=math.clamp(viewport*viewport/content,12,viewport)
 thumb.Size=UDim2.fromOffset(3,thumbH)
 local function update()
  local progress=math.clamp(list.CanvasPosition.Y/(content-viewport),0,1)
  thumb.Position=UDim2.fromOffset(1,math.round(progress*(viewport-thumbH)))
 end
 update();list:GetPropertyChangedSignal("CanvasPosition"):Connect(update)
end
local function entries(parent,x,y,w,h,theme,route,name)
 local list=W.scroll(parent,name or "Entries",x,y,w,h)
 list.ScrollBarImageColor3=theme[3];list.ScrollBarThickness=5
 list:SetAttribute("RowWidth",math.max(1,math.floor(w-8)));list:SetAttribute("Bottom",2)
 list:SetAttribute("Section",theme[1]);list:SetAttribute("Route",route);list:SetAttribute("Accent",theme[3])
 return list
end
local function listpage(ctx,title)
 local p,w,h,pad,top,theme=shell(ctx,title)
 return entries(p,pad,top,w-pad*2,h-top-pad,theme,ctx.node and ctx.node.name or "Menu")
end
Menu.page=listpage
local function advance(list,y)
 list:SetAttribute("Bottom",math.ceil(y));list.CanvasSize=UDim2.fromOffset(0,math.ceil(y)+4)
end
function Menu.silhouette(parent,id,x,y,w,h)
 local view=W.place(W.new("ViewportFrame",parent,"Silhouette",{BackgroundTransparency=1,ImageColor3=P.ink}),x,y,w,h)
 require(RS:WaitForChild("MeadowActors")).preview(view,id,{pose="portrait"})
 return view
end
local function picture(parent,id,x,y,w,h)
 local img=W.art(parent,"CandyHead"..id,x,y,w,h)
 if #img:GetChildren()>0 then img.Name="Portrait_"..id;return img end
 img:Destroy();return W.portrait(parent,id,x,y,w,h)
end
Menu.picture=picture
local function iconForRow(s,fallback)
 local known={["Your Voxels"]="CandyNavParty",["Open your satchel"]="CandyNavBag",["Voxel Dex"]="CandyNavDex",["Travel map"]="CandyNavMap",["Field activities"]="CandyNavActivities",
 ["Nearby trainers"]="CandyNavSocial",["Battle log"]="CandyNavLog",["Settings"]="CandyNavSettings",["Learn a move"]="CandyNavDex",["Rename"]="CandyNavParty",["Save nickname"]="CBTickGreen",
 ["Send out"]="Voxels",["Recall"]="Recall",["Ride"]="Run",["Favorite"]="CBHeart",["Remove favorite"]="CBHeart",["Set party leader"]="CBCrest",["Evolve"]="CBShard",
 ["Give held charm"]="CBCharm",["Trainers"]="CandyNavSocial",["Homestead"]="CBSeed",["Daily field notes"]="CandyNavLog",["Duel"]="Fight",["Trade"]="CandyNavSocial"}
 return known[s] or (table.find(items,s) and s) or fallback
end
function Menu.grid(list)
 if list:GetAttribute("RowWidth")<434 then return end
 list:SetAttribute("GridTop",list:GetAttribute("Bottom"));list:SetAttribute("GridCount",0)
end
function Menu.row(list,title,subtitle,callback,artKey,detail)
 local width=list:GetAttribute("RowWidth");local y=list:GetAttribute("Bottom");local sub=subtitle~=nil and subtitle~=""
 local count=list:GetAttribute("GridCount");local x=0
 if count then local right=math.ceil((width+6)*.5);local left=right-6;x=count%2==0 and 0 or right;width=count%2==0 and left or width-right end
 local h=sub and (width<340 and 72 or 63) or 47
 if count then
  local paired=count%2==1
  y=paired and list:GetAttribute("PairY") or y
  if not paired then list:SetAttribute("PairY",y) end
  list:SetAttribute("GridCount",count+1)
 end
 local b=control(list,"Row_"..title,x,y,width-2,h,callback)
 local canvas=b
 if callback then
  canvas=W.frame(b,"Face",(width-2)*.5,h*.5,width-2,h)
  canvas.AnchorPoint=Vector2.new(.5,.5);W.new("UIScale",canvas,"Lift",{Scale=1})
 end
 local tile=W.frame(canvas,"Surface",1,2,width-4,h-4)
 lacquer(tile,"RowPlate",0,0,width-4,h-4,P.tile,P.line,9)
 local icon=math.min(sub and 47 or 31,h-9);local ix=9
 if detail and detail.user and detail.user>0 then
  local avatar=W.new("ImageLabel",tile,"Trainer",{Image="rbxthumb://type=AvatarHeadShot&id="..detail.user.."&w=150&h=150",ScaleType=Enum.ScaleType.Fit,BackgroundColor3=P.ink,BorderSizePixel=0})
  W.place(avatar,ix,(h-icon)*.5-1,icon,icon);W.round(avatar,icon/2)
 elseif detail and detail.hidden then Menu.silhouette(tile,detail.hidden,ix,(h-icon)/2-1,icon,icon)
 elseif detail and detail.portrait then picture(tile,detail.portrait,ix,(h-icon)/2-1,icon,icon)
 elseif detail and detail.item then glyph(tile,"CB"..detail.item,ix,(h-icon)/2-1,icon,icon)
 else glyph(tile,artKey or iconForRow(title,list:GetAttribute("Section") or "CandyNavActivities"),ix,(h-icon)/2-1,icon,icon) end
 local left=ix+icon+9;local tw=width-left-(callback and 32 or 12)
 text(canvas,"Title",title,left,sub and 5 or 0,tw,sub and 26 or h,math.clamp(width*.060,16,24),P.ink)
 if sub then local t=W.wrap(canvas,"Subtitle",subtitle,left,31,tw,h-(detail and detail.max and 48 or 37),math.clamp(width*.042,13,17),P.soft);W.fit(t,t.TextSize);t.TextYAlignment=Enum.TextYAlignment.Top end
 if detail and detail.max then W.hp(canvas,"Health",left,h-15,tw,8,detail.hp,detail.max) end
 if callback then text(canvas,"Open","›",width-31,0,23,h,26,P.night,center)end
 advance(list,math.max(list:GetAttribute("Bottom"),y+h+4))
 return b
end
local function options(list,labels,selected,switch)
 local y=list:GetAttribute("Bottom");local w=list:GetAttribute("RowWidth");local gap=6;local cw=(w-(#labels-1)*gap)/#labels
 for i,label in labels do
  local b=button(list,"Filter_"..label,label,(i-1)*(cw+gap),y,cw,44,function()switch(i)end,i==selected and hex("75518D") or P.tile)
  if i==selected then rounded(b,"Selected",cw*.32,38,cw*.36,3,list:GetAttribute("Accent") or P.pink,2)end
 end
 advance(list,y+49)
end
Menu.options=options
function Menu.summary(list,key,title,note)
 local w=list:GetAttribute("RowWidth");local y=list:GetAttribute("Bottom");local h=math.clamp(w*.21,82,116)
 local hero=lacquer(list,"Summary",1,y,w-2,h,P.tile,P.line,12)
 local mw=math.min(w*.27,h*1.43)
 glyph(hero,key,9,5,mw-12,h-10)
 local x=mw+14
 text(hero,"Headline",title,x,6,w-x-14,h*.42,math.clamp(w*.053,19,29),P.ink)
 local caption=W.wrap(hero,"Note",note,x,h*.46,w-x-16,h*.46,math.clamp(w*.035,14,19),P.soft);W.fit(caption,caption.TextSize)
 advance(list,y+h+8);return hero
end

local function targetAllowed(ctx,id,v)
 local max=v.maxHP or ctx.max(v)
 if id=="Sprout" then return v.hp>0 and v.hp<max,v.hp==0 and "Fainted" or "Full HP"
 elseif id=="Revive" then return v.hp==0,"Already awake"
 elseif id=="Salts" then return v.status~=nil,"No condition"
 elseif id=="Charm" then return not v.held,"Holding an item"
 elseif id=="Shard" then local e=ctx.content.evolution[v.species];return e and e[1]=="item" and e[2]=="Shard","Incompatible" end
 return false,"Unavailable"
end
local function useOn(ctx,item,v,n)
 if ctx.battle() then ctx.round("BattleItem",{id=item,n=n},ctx.close)
 elseif item=="Charm" then ctx.send("Equip",{id=v.id},ctx.close)
 elseif item=="Shard" then ctx.send("Evolve",{id=v.id},ctx.close)
 else ctx.send("Use",{id=v.id,item=item},ctx.close) end
end
function Menu.party(ctx)
 return Candy.party(ctx,targetAllowed,useOn)
end
function Menu.leave(node,after)
 local live=bagOnScreen
 if not live or live.node~=node or not live.panel.Parent or not motion() then return false end
 if live.closing then return true end
 live.closing=true
 local s=live.panel:FindFirstChild("OpenScale") or W.new("UIScale",live.panel,"OpenScale",{Scale=1})
 Tween:Create(s,TweenInfo.new(.11,Enum.EasingStyle.Quad,Enum.EasingDirection.In),{Scale=.93}):Play()
 task.delay(.11,function() if bagOnScreen and bagOnScreen.node==node and bagOnScreen.panel.Parent then bagOnScreen=nil;after() end end)
 return true
end
function Menu.bag(ctx)
 local node,p,b=ctx.node,ctx.snapshot().p,ctx.battle()
 local units=ctx.units()
 local flags={"All","Care","Prisms","Gear","Materials"}
 local pocketIcons={"Bag","Heal","Prism","Settings","Reed"}
 local hues={hex("7B586C"),hex("397650"),hex("9A4F65"),hex("6E5588"),hex("8D5B33")}
 local function pocketFor(category)
  if category=="capture" then return 3 end
  if category=="heal" or category=="revive" or category=="cure" then return 2 end
  if category=="plant" or category=="material" then return 5 end
  return 4
 end
 local inventoryOrder={"Prism","Sprout","Reed","Seed","BrightPrism","Salts","Revive","Shard","Charm","Stool","Crest"}
 local order={}
 local pocket=math.clamp(node.pocket or 1,1,#flags)
 for _,id in inventoryOrder do
  local category=ctx.content.items[id][2]
  local tab=pocketFor(category)
  if (p.bag[id] or 0)>0 and (pocket==1 or pocket==tab) then table.insert(order,id) end
 end
 local view=node.screen or "grid"
 local pick=node.item
 if view~="grid" and (not pick or not table.find(order,pick)) then
  ctx.back()
  return
 end
 if not table.find(order,pick) then
  pick=table.find(order,"Sprout") and "Sprout" or order[1]
  node.item=pick
 end
 local l=ctx.l
 local left,top,width,height=W.modalBounds(l,l.w<440 and .81 or 1.64)
 local overlay=shade(ctx)
 local shell=W.frame(overlay,"Satchel",0,0,width,height)
 shell.AnchorPoint=Vector2.new(.5,.5);shell.Position=UDim2.fromOffset(left+width/2,top+height/2)
 lacquer(shell,"SatchelCase",0,0,width,height,P.night,P.sun,18)
 bagOnScreen={panel=shell,node=node}
 local opening=W.pop(shell,"Bag/"..view);if opening then opening.Name="OpenScale" end
 local pad=math.clamp(math.round(width*.036),9,23)
 local trailing=pad
 local foot=math.clamp(math.round(height*.034),6,15)
 local head=math.clamp(height*.145,44,68)
 local gap=math.clamp(width*.01,4,8)
 local headerY=math.clamp(math.round(height*.038),6,16)
 local bodyY=headerY+head+gap
 local bodyW=width-pad-trailing
 local bodyH=height-bodyY-foot
 local function drawItem(parent,id,x,y,w,h)
  local art=icons[id] or id
  local key=(math.max(w,h)>=62 and "PreviewArt" or "Preview")..art
  local host=W.skin(parent,key,x,y,w,h)
  if #host:GetChildren()>0 then return host end
  host:Destroy();return W.skin(parent,"PrismItem"..id,x,y,w,h)
 end
 local function tile(parent,name,x,y,w,h,fn,label,selected)
  local b=control(parent,name,x,y,w,h,fn)
  b:SetAttribute("ActionLabel",label)
  local face=lacquer(b,"Face",w/2,h/2,w-4,h-5,selected and hex("FFE0A2") or P.tile,selected and P.sun or P.line,10)
  face.AnchorPoint=Vector2.new(.5,.5);W.new("UIScale",face,"Lift",{Scale=1})
  face.Edge.Thickness=selected and 2.3 or 1
  if selected then
   local selectedMark=rounded(face,"Selection",5,5,math.min(21,w*.22),5,P.green,2)
   selectedMark.Rotation=-5
  end
  return face
 end
 local function inventoryTile(list,id,x,y,w,h)
  local isPick=id==pick
  local face=tile(list,"Item_"..id,x,y,w,h,function()
   if view=="grid" and node.item==id then ctx.open("Bag",nil,{screen="detail",item=id,pocket=pocket,previous=node.previous});return end
   node.previous=node.item;node.item=id;node.animateItem=id;ctx.redraw()
  end,display(id),isPick)
  local labelH=math.clamp(h*.25,18,30)
  local qtyW=math.clamp(w*.30,25,42)
  local icon=math.max(21,math.min(w*.80,h-labelH-7))
  drawItem(face,id,(w-icon)/2,2,icon,icon)
  local qty=rounded(face,"Quantity",w-qtyW-8,h-labelH-5,qtyW,labelH-3,isPick and P.mint or P.night,8)
  text(qty,"Value","×"..p.bag[id],1,0,qtyW-2,labelH-3,math.min(17,labelH),P.cream,center)
  text(face,"Name",display(id),5,h-labelH-6,w-qtyW-15,labelH,math.min(19,labelH),P.ink,center)
 end
 local headerW=bodyW
 local bar=lacquer(shell,"Binding",pad,headerY,headerW,head,P.pane,P.line,13)
 local backW=math.clamp(math.round(headerW*.19),48,92)
 local titleText=view=="grid" and "Field Satchel" or view=="detail" and "Item details" or "Choose a Voxel"
 local badge=math.min(52,head-6)
 drawItem(bar,"Bag",5,(head-badge)/2,badge,badge)
 text(bar,"Title",titleText,badge+10,1,headerW-badge-backW-25,head-2,math.clamp(head*.61,22,41),P.cream)
 local back=control(bar,"Back",headerW-backW-4,(head-44)/2,backW,44,ctx.back,true)
 back:SetAttribute("ActionLabel","Back")
 local backFace=lacquer(back,"Face",backW*.5,22,backW-6,31,P.night,P.line,13)
 backFace.AnchorPoint=Vector2.new(.5,.5);W.new("UIScale",backFace,"Lift",{Scale=1})
 local iconOnly=backW<65
 local arrowX=iconOnly and (backW-6)*.5-2 or 13
 for i,angle in {-42,42} do
  local arm=rounded(backFace,"Chevron"..i,arrowX-5,i==1 and 11 or 17,11,3,P.cream,2)
  arm.Rotation=angle
 end
 if not iconOnly then text(backFace,"Label","Back",21,0,backW-31,31,17,P.cream,center) end
 local function detailAction()
  local kind=ctx.content.items[pick][2]
  if b and ctx.snapshot().match then return "Duel rules",nil end
  if kind=="capture" then
   if b and b.mode=="Wild" then return "Throw prism",function()ctx.round("Capture",{id=pick},ctx.close)end end
   return "Wild battles only",nil
  end
  if kind=="heal" or kind=="cure" or kind=="revive" or not b and (pick=="Charm" or pick=="Shard") then
   for _,unit in units do
    if targetAllowed(ctx,pick,unit) then return "Choose a Voxel",function()ctx.open("Bag",nil,{screen="target",item=pick,pocket=pocket})end end
   end
   return pick=="Sprout" and "No injured Voxel" or "No eligible Voxel",nil
  end
  if not b and (pick=="Seed" or pick=="Stool" or pick=="Reed") then return "Field activities",function()ctx.open("Activities")end end
  return "Key item",nil
 end
 if view=="target" then
  local stoneH=math.clamp(bodyH*.23,45,73)
  local stone=lacquer(shell,"Treatment",pad,bodyY,bodyW,stoneH,P.tile,P.line,11)
  drawItem(stone,pick,4,3,stoneH-6,stoneH-6)
  text(stone,"Item",display(pick),stoneH+4,1,bodyW-stoneH-13,stoneH*.52,math.clamp(stoneH*.46,18,28),P.ink)
  text(stone,"Effect",desc[pick],stoneH+4,stoneH*.52,bodyW-stoneH-13,stoneH*.42,math.clamp(stoneH*.30,13,18),P.soft)
  local ctaH=math.clamp(bodyH*.17,44,55)
  local listH=bodyH-stoneH-ctaH-gap*2
  local list=W.scroll(shell,"BagPartyTargets",pad,bodyY+stoneH+gap,bodyW,listH);list.ScrollBarThickness=4
  local selected=node.target
  if not selected or not units[selected] or not targetAllowed(ctx,pick,units[selected]) then
   selected=nil;for n,v in units do if targetAllowed(ctx,pick,v) then selected=n;break end end;node.target=selected
  end
  local rh=math.clamp(listH*.42,55,78);local rw=bodyW-7
  for n,v in units do
   local enabled,reason=targetAllowed(ctx,pick,v);local label=v.nickname or v.species
   local face=tile(list,"Row_"..label,0,(n-1)*(rh+4),rw,rh,enabled and function()node.target=n;ctx.redraw()end or nil,label,n==selected)
   local d=rh-11;local headArt=W.skin(face,"CandyHead"..v.species,5,3,d,d)
   if #headArt:GetChildren()==0 then headArt:Destroy();W.portrait(face,v.species,5,3,d,d)end
   local x=d+12;local right=math.min(rw*.43,188);local nameW=rw-x-right-9
   text(face,"Name",label,x,4,nameW,rh*.47,math.min(23,rh*.45),P.ink)
   text(face,"Level","Lv. "..v.level,x,rh*.52,nameW,rh*.32,16,P.soft)
   local max=v.maxHP or ctx.max(v);local rx=rw-right-8
   if enabled and (pick=="Sprout" or pick=="Revive") then
    local after=pick=="Sprout" and math.min(max,v.hp+18) or math.ceil(max/2)
    text(face,"Current",v.hp.."/"..max,rx,0,right*.40,rh-5,18,P.soft,center)
    text(face,"Arrow","→",rx+right*.40,0,right*.16,rh-5,18,P.mint,center)
    text(face,"After",after.."/"..max,rx+right*.56,0,right*.44,rh-5,19,P.mint,center)
   else
    text(face,"Condition",enabled and (v.status or "Ready") or reason,rx,0,right,rh-5,17,enabled and P.mint or P.dim,center)
   end
  end
  list.CanvasSize=UDim2.fromOffset(0,#units*(rh+4))
  local v=selected and units[selected]
  button(shell,"Use",v and "Use "..display(pick) or "No eligible Voxel",pad,height-foot-ctaH,bodyW,ctaH,v and function()useOn(ctx,pick,v,selected)end or nil,P.sun)
  return
 end
 local partyW=view=="grid" and bodyW>=630 and math.floor(bodyW*.205) or 0
 local invLeft=pad+(partyW>0 and partyW+gap or 0)
 local columnsW=bodyW-(invLeft-pad)
 local invW=math.floor(columnsW*(view=="detail" and .36 or .54))
 if view=="grid" and columnsW>=360 then invW=math.max(invW,232) end
 local heroW=columnsW-invW-gap
 -- Category tabs run across the whole case so the five illustrations have
 -- room even when the inventory itself only has two columns.
 local stackIcons=bodyW<580
 local tabsH=math.clamp(math.floor(bodyH*(stackIcons and .29 or .22)),54,stackIcons and 77 or 68)
 if view=="grid" then
  local tabGap=bodyW<320 and 2 or 4
  local tabW=(bodyW-tabGap*(#flags-1))/#flags
  for i,label in flags do
   local selected=i==pocket
   local tb=control(shell,"Pocket_"..label,pad+(i-1)*(tabW+tabGap),bodyY,tabW,tabsH,function()
    if pocket~=i then node.pocket=i;node.item=nil;ctx.redraw() end
   end)
   tb:SetAttribute("ActionLabel",label)
   local fw,fh=tabW-2,tabsH-4
   local hue=hues[i]
   local base=selected and hue or P.cream:Lerp(hue,.11)
   local face=lacquer(tb,"Face",tabW/2,tabsH/2,fw,fh,base,selected and P.cream or hue,10)
   face.AnchorPoint=Vector2.new(.5,.5);W.new("UIScale",face,"Lift",{Scale=1})
   face.Edge.Thickness=selected and 2 or 1
   local labelH=math.clamp(math.round(fh*.32),17,22)
   local d=stackIcons and math.min(fh-labelH-1,fw-4) or math.min(fh-8,fw*.37,49)
   local ix=stackIcons and (fw-d)/2 or 4
   local iy=stackIcons and 1 or (fh-d)/2
   local well=rounded(face,"Badge",ix,iy,d,d,P.cream:Lerp(hue,.17),math.ceil(d*.31))
   glyph(well,pocketIcons[i],1,1,d-2,d-2)
   local lx=stackIcons and 1 or ix+d+2
   text(face,"Label",label,lx,stackIcons and fh-labelH or 0,fw-lx-2,stackIcons and labelH or fh,stackIcons and 18 or 20,selected and P.cream or P.ink,center)
  end
 end
 local iy=bodyY+(view=="grid" and tabsH+3 or 0)
 local ih=height-foot-iy
 if partyW>0 then
  local stage=lacquer(shell,"SatchelParty",pad,iy,partyW,ih,P.pane,P.line,12)
  text(stage,"PartyTitle","Party health",8,0,partyW-16,28,19,P.cream)
  local rail=W.scroll(stage,"SatchelPartyList",4,29,partyW-8,ih-33)
  local w=partyW-13
  for n,unit in units do
   local maximum=unit.maxHP or ctx.max(unit)
   local card=lacquer(rail,"BagCompanion",1,(n-1)*56,w,51,P.tile,P.line,9)
   picture(card,unit.species,4,4,39,42)
   text(card,"Name",unit.nickname or unit.species,46,3,w-49,22,17,P.ink)
   text(card,"Vitals",unit.hp.."/"..maximum.." HP",46,25,w-49,15,14,P.soft)
   W.hp(card,"Health",46,42,w-54,5,unit.hp,maximum)
  end
  rail.CanvasSize=UDim2.fromOffset(0,#units*56)
 end
 local inventory=lacquer(shell,"Inventory",invLeft,iy,invW,ih,P.pane,P.line,12)
 local lip=view=="detail" and math.clamp(ih*.13,25,36) or 2
 if view=="detail" then text(inventory,"Pocket","In this pocket",9,1,invW-17,lip,math.min(19,lip*.77),P.cream) end
 local list=W.scroll(inventory,"Items",4,lip,invW-8,ih-lip-4)
 list.ScrollBarThickness=4;list.ScrollBarImageColor3=P.cream
 local cols=view=="detail" and 1 or invW>=212 and 3 or invW>=126 and 2 or 1
 local slotW=math.floor((invW-21-(cols-1)*4)/cols)
 local slotH=math.clamp(slotW*1.13,64,158)
 local rows=math.ceil(#order/cols)
 local viewport=list.Size.Y.Offset
 if rows*(slotH+3)>viewport then
  local visible=math.clamp(math.round((viewport+3)/(slotH+3)),1,math.max(1,math.floor((viewport+3)/56)))
  slotH=math.floor((viewport+3)/visible)-3
  viewport=visible*(slotH+3)-3
  list.Size=UDim2.fromOffset(invW-14,viewport)
  scrollRail(inventory,list,invW-8,lip,viewport,rows*(slotH+3)-3)
 end
 for i,id in order do
  inventoryTile(list,id,((i-1)%cols)*(slotW+4),math.floor((i-1)/cols)*(slotH+3),slotW,slotH)
 end
 list.CanvasSize=UDim2.fromOffset(0,math.max(0,rows*(slotH+3)-3))
 if view=="detail" and node.previous==nil then
  local index=table.find(order,pick) or 1
  list.CanvasPosition=Vector2.new(0,math.max(0,math.floor((index-1)/cols)*(slotH+3)-slotH))
 end
 local hy=iy
 local hh=height-foot-hy
 local hero=lacquer(shell,"SelectedItem",invLeft+invW+gap,hy,heroW,hh,P.tile,P.line,12)
 if not pick then
  text(hero,"Empty","This pocket is empty.",7,3,heroW-14,hh-6,20,P.soft,center);return
 end
 local inset=math.clamp(heroW*.036,5,11)
 local ctaH=math.clamp(hh*.17,44,58)
 local targetH=math.clamp(hh*.22,38,72)
 local featureH=hh-3*inset-ctaH-targetH-4
 local wide=heroW>=185 or featureH<77
 local color=hues[pocketFor(ctx.content.items[pick][2])]
 local stage=lacquer(hero,"ItemStage",inset,inset,heroW-2*inset,featureH,color,P.line,11)
 stage.Color.Color=ColorSequence.new(P.cream:Lerp(color,.12),color:Lerp(P.cream,.67))
 local sw=heroW-2*inset
 local artW=wide and math.min(sw*.50,featureH-6) or math.min(sw*.72,featureH*.58)
 local artX=wide and 1 or (sw-artW)/2
 local artY=wide and (featureH-artW)/2 or 1
 local itemArt=drawItem(stage,pick,artX,artY,artW,artW)
 if node.animateItem==pick then node.animateItem=nil;entrance(itemArt,1,.90,.15)end
 local dataX=wide and artW+2 or 4
 local dw=sw-dataX-4
 local dy=wide and math.max(3,featureH*.11) or artW+1
 local dh=featureH-dy-3
 local titleH=math.max(12,dh*.34)
 text(stage,"Name",display(pick),dataX,dy,dw,titleH,math.clamp(titleH*.9,14,31),P.ink,center)
 local qtyH=math.max(10,dh*.24)
 local note=W.wrap(stage,"Effect",desc[pick],dataX,dy+titleH,dw,math.max(10,dh-titleH-qtyH),math.clamp(dh*.23,12,21),P.ink)
 note.TextXAlignment=center;W.fit(note,note.TextSize)
 text(stage,"Owned","Owned ×"..(p.bag[pick] or 0),dataX,featureH-qtyH-3,dw,qtyH,math.clamp(qtyH*.92,10,19),P.ink,center)
 local cy=inset+featureH+2
 local target=lacquer(hero,"EligibleTarget",inset,cy,sw,targetH,P.tile,P.line,9)
 local targetUnit=nil
 for _,v in units do if targetAllowed(ctx,pick,v) then targetUnit=v;break end end
 local itemClass=ctx.content.items[pick][2]
 local canTarget=itemClass=="heal" or itemClass=="cure" or itemClass=="revive" or pick=="Charm" or pick=="Shard"
 local previewUnit=targetUnit or (canTarget and units[1])
 if previewUnit and not (b and ctx.snapshot().match) then
  local thumb=math.min(targetH-3,sw*.27)
  picture(target,previewUnit.species,3,(targetH-thumb)/2,thumb,thumb)
  local cx=thumb+5;local cw=sw-cx-5
  local hp=previewUnit.hp;local max=previewUnit.maxHP or ctx.max(previewUnit)
  local result=targetUnit and (pick=="Sprout" and math.min(hp+18,max) or pick=="Revive" and math.ceil(max/2))
  local _,reason=targetAllowed(ctx,pick,previewUnit)
  text(target,"Candidate",previewUnit.nickname or previewUnit.species,cx,0,cw,targetH*.51,math.clamp(targetH*.38,14,23),P.ink)
  local status=result and (hp.." → "..result.." / "..max.." HP") or targetUnit and "Eligible target" or reason=="Full HP" and (hp.." / "..max.." HP · Full") or reason
  text(target,"Eligible",status,cx,targetH*.46,cw,targetH*.48,math.clamp(targetH*.31,11,18),targetUnit and P.mint or P.soft)
 else
  local effect,action=detailAction()
  text(target,"Availability",action and (pick=="Prism" or pick=="BrightPrism") and "Wild encounter" or effect,5,1,sw-10,targetH-2,math.clamp(targetH*.38,12,21),P.soft,center)
 end
 local label,fn=detailAction()
 if view=="grid" and not fn then
  label="Item details";fn=function()ctx.open("Bag",nil,{screen="detail",item=pick,pocket=pocket,previous=node.previous})end
 elseif label=="Choose a Voxel" and view=="grid" then label="Use item" end
 button(hero,"Use",label,inset,hh-inset-ctaH,heroW-inset*2,ctaH,fn,P.sun)
end

function Menu.loading(ctx,message,retry)
 local l=ctx.l;local w=math.min(l.w-22,420);local h=retry and 153 or 98
 local panel=lacquer(ctx.root,"Loading",(l.w-w)*.5,(l.h-h)*.5,w,h,P.night,P.line,20)
 local size=math.min(w*.20,66)
 glyph(panel,"CandyNavMap",w*.07,(h-(retry and 54 or 0)-size)*.5,size,size)
 local label=W.wrap(panel,"Message",message,size+w*.08+6,12,w-size-w*.16-9,64,math.clamp(w*.049,17,22),P.cream)
 W.fit(label,label.TextSize)
 if retry then button(panel,"Retry","Try again",size+20,91,w-size-39,46,retry,themes.dex[2])end
 return panel
end
local elementColors={ember=hex("934460"),stone=hex("665880"),leaf=hex("337568"),tide=hex("356DA2"),air=hex("5461A0")}
local function identity(ctx,host,v,x,y,w,h,flat)
 local info=ctx.content.species[v.species];local tone=elementColors[info[2]] or themes.party[2]
 local panel=lacquer(host,"Identity",x,y,w,h,P.tile,P.line,13)
 local nickname=v.nickname or v.species;local max=v.maxHP or ctx.max(v)
 local faceW=flat and math.min(w*.34,h) or w
 local footer=math.clamp(h*.43,113,161)
 local faceH=flat and h-3 or math.max(48,h-footer-5)
 local port=rounded(panel,"Habitat",0,0,faceW,faceH,tone,15)
 W.gradient(port,tone:Lerp(P.cream,.17),tone:Lerp(P.night,.35))
 local d=math.min(faceW*.90,faceH*.89);local portrait=W.portrait(port,v.species,(faceW-d)/2,(faceH-d)/2-1,d,d)
 if W.pageChanged then W.pop(portrait) end
 if v.favorite then glyph(port,"CBHeart",5,5,math.min(25,d*.24),math.min(25,d*.24)) end
 local ix=flat and faceW+12 or 10;local iy=flat and 4 or faceH+5;local iw=w-ix-8
 local line=flat and math.clamp((h-12)*.25,20,30) or math.clamp(footer*.23,22,35)
 text(panel,"Species",nickname,ix,iy,iw,line,math.min(37,line+2),P.ink)
 local sub=(v.nickname and v.nickname~=v.species and v.species.." · " or "")..cap(info[2]).." · Lv. "..v.level
 text(panel,"FieldType",sub,ix,iy+line,iw,math.max(20,line*.72),math.clamp(line*.61,13,18),P.soft)
 local hy=iy+line+math.max(21,line*.78)
 local flag=v.hp<=0 and "Fainted" or v.status and cap(v.status) or v.rare and "Rare" or "Health"
 local flagTone=v.hp<=0 and P.red or v.status and hex("A34711") or P.mint
 text(panel,"Condition",flag,ix,hy,iw*.45,19,14,flagTone)
 text(panel,"HP",v.hp.." / "..max.." HP",ix+iw*.4,hy,iw*.6,19,15,P.ink,Enum.TextXAlignment.Right)
 W.hp(panel,"Health",ix,hy+21,iw,10,v.hp,max)
 local extraY=hy+38
 if h-extraY>=18 and v.xp~=nil then
  text(panel,"XPLabel","XP",ix,extraY,25,15,12,P.soft)
  local meter=rounded(panel,"XPTrack",ix+27,extraY+4,iw-28,8,P.line,4)
  local xp=v.level>=100 and 1 or math.clamp(v.xp/math.max(1,v.level*12),0,1)
  if xp>0 then rounded(meter,"XP",0,0,(iw-28)*xp,8,P.night,4) end
 elseif h-extraY>=19 then text(panel,"Ability",v.ability or info[8],ix,extraY,iw,math.min(25,h-extraY-3),17,P.soft) end
 return panel
end
local function groupTitle(list,label)
 local y=list:GetAttribute("Bottom");local w=list:GetAttribute("RowWidth")
 local tab=lacquer(list,"Section_"..label,2,y,math.min(w-4,189),25,P.night,P.line,9)
 text(tab,"Label",label,9,0,math.min(w-22,171),25,18,P.cream)
 advance(list,y+27)
end
local function dossier(ctx,p,v)
 local plate,w,h,pad,top,theme=shell(ctx,"Partner dossier")
 local bw=w-pad*2;local bh=h-math.max(pad,h*.077)-top;local flat=bw<383 or ctx.l.w<ctx.l.h
 local list
 if flat then
  list=entries(plate,pad,top,bw,bh,theme,"Partner","PartnerChoices")
  local ih=126;identity(ctx,list,v,0,2,list:GetAttribute("RowWidth"),ih,true);advance(list,ih+9)
 else
  local left=math.min(bw*.36,305)
  identity(ctx,plate,v,pad,top,left,bh,false)
  list=entries(plate,pad+left+10,top,bw-left-10,bh,theme,"Partner","PartnerChoices")
 end
 local width=list:GetAttribute("RowWidth");local gap=5;local cw=(width-gap)/2
 local large=ctx.l.h>=550 and not flat
 local moves=v.moves or {};local y=list:GetAttribute("Bottom");local info=ctx.content.species[v.species]
 local trait=(v.trait and cap(v.trait).."   ·   " or "")..info[11].." skill"..(v.friendship and "   ·   "..v.friendship.." friendship" or "")
 local stamp=lacquer(list,"TraitBand",1,y,width-3,24,P.tile,P.line,7)
 text(stamp,"Trait",trait,5,1,width-13,22,large and 17 or 14,P.ink);advance(list,y+26)
 groupTitle(list,"Moves")
 local moveY=list:GetAttribute("Bottom")
 for i,move in moves do
  local d=ctx.content.moves[move]
  if d then
   local height=large and 61 or 52;local col=(i-1)%2;local row=math.floor((i-1)/2)
   local b=W.frame(list,"Move_"..move,col*(cw+gap),moveY+row*(height+gap),cw,height)
   lacquer(b,"MovePlate",1,1,cw-2,height-2,P.tile,P.line,8)
   local icon=math.clamp(cw*.24,26,47)
   glyph(b,move,6,(height-icon)*.5,icon,icon)
   local ix=icon+8
   text(b,"Name",move,ix,4,cw-ix-8,height*.48,large and 24 or 18,P.ink)
   text(b,"PP",(v.pp[move] or 0).."/"..d[6].." PP",ix,height*.50,cw-ix-8,height*.33,large and 18 or 14,P.soft)
  end
 end
 advance(list,moveY+math.ceil(#moves/2)*(large and 66 or 57)+4)
 groupTitle(list,"Partner actions")
 local actionY=list:GetAttribute("Bottom");local count=0
 local actionHeight=large and 58 or 46
 local free=list.Size.Y.Offset-actionY
 if free>=44 then
  local rows=math.max(1,math.floor((free+gap)/(44+gap)))
  local preferred=math.max(1,math.round((free+gap)/(actionHeight+gap)))
  actionHeight=math.clamp(math.floor((free+gap)/math.min(rows,preferred))-gap,44,66)
 end
 local function action(label,key,fn,note,visibleLabel)
  local n=count;count+=1
  local height=actionHeight;local b=control(list,"Row_"..label,(n%2)*(cw+gap),actionY+math.floor(n/2)*(height+gap),cw,height,fn)
  local base=W.frame(b,"Face",cw*.5,height*.5,cw-2,height-4)
  base.AnchorPoint=Vector2.new(.5,.5);W.new("UIScale",base,"Lift",{Scale=1})
  lacquer(base,"ActionPlate",0,0,cw-2,height-4,n==0 and P.green or P.tile,n==0 and P.mint or P.line,9)
  local icon=math.clamp(cw*.23,24,41)
  glyph(base,key,8,(height-icon)*.5-2,icon,icon)
  text(base,"Title",visibleLabel or label,icon+11,note and 5 or 1,cw-icon-20,note and height*.43 or height-8,math.clamp(cw*.16,15,24),fn and P.ink or P.dim)
  if note then text(base,"Requirement",note,icon+11,height*.48,cw-icon-20,height*.33,math.clamp(cw*.09,11,15),P.soft)end
  b:SetAttribute("ActionLabel",label)
 end
 local function command(cmd,done) return function()ctx.send(cmd,{id=v.id},done)end end
 local deployed=ctx.player:GetAttribute("FieldCompanion")==v.id
 action(deployed and "Recall" or "Send out",deployed and "Recall" or "Voxels",command("Deploy",ctx.close))
 local leader=p.party[1]==v.id
 action("Set party leader","CBCrest",not leader and command("Lead") or nil,nil,leader and "Party leader" or nil)
 action("Learn a move","CandyNavDex",function()ctx.open("Learn",nil,{id=v.id})end)
 action(v.favorite and "Remove favorite" or "Favorite","CBHeart",command("Favorite"))
 if p.mount==v.id then action("Dismount","Run",command("Dismount")) else action("Ride","Run",command("Mount"))end
 local evolution=ctx.content.evolution[v.species]
 if evolution then
  local rule,need=evolution[1],evolution[2]
  local reason=rule=="level" and v.level<need and ("At level "..need)
   or rule=="friendship" and (v.friendship or 0)<need and (need.." friendship")
   or rule=="item" and (p.bag[need] or 0)==0 and ("Needs "..need)
   or rule=="trade" and not v.traded and "After trading"
  action("Evolve","CBShard",not reason and command("Evolve") or nil,reason)
 end
 if v.held then action("Return "..v.held.." to the bag","CBCharm",command("Unequip"))
 elseif (p.bag.Charm or 0)>0 then action("Give held charm","CBCharm",command("Equip")) end
 action("Rename","CandyNavParty",function()ctx.open("Rename",nil,{id=v.id,draft=v.nickname or v.species})end)
 advance(list,actionY+math.ceil(count/2)*(actionHeight+gap)+5)
 local safe=false
 for _,id in p.party do if id~=v.id and p.voxels[id] and p.voxels[id].hp>0 then safe=true;break end end
 if v.id~=p.starterId and not v.favorite and not v.held and v.id~=p.helper and v.id~=p.mount and (not table.find(p.party,v.id) or safe) then
  local name=v.nickname or v.species
  Menu.row(list,"Release "..name,"Permanently remove this Voxel",function()
   ctx.open("Confirm",nil,{id=v.id,title="Release "..name.."?",description="This permanently removes "..name.." (Lv. "..v.level..") from your collection.",action="Release "..name,doIt=function()ctx.send("Release",{id=v.id,confirm=v.id},ctx.close)end})
  end,"CBHeart")
 end
 local available=list.Size.Y.Offset
 if list.CanvasSize.Y.Offset>available then
  local boundary=0
  for _,child in list:GetChildren() do
   if child:IsA("Frame") or child:IsA("TextButton") or child:IsA("TextLabel") then
    local bottom=child.Position.Y.Offset+child.Size.Y.Offset
    if bottom<=available then boundary=math.max(boundary,bottom) end
   end
  end
  if boundary>=math.min(100,available*.62) then list.Size=UDim2.fromOffset(list.Size.X.Offset,boundary);available=boundary end
  local lx,ly=list.Position.X.Offset,list.Position.Y.Offset
  scrollRail(plate,list,lx+list.Size.X.Offset+1,ly,available,list.CanvasSize.Y.Offset)
 end
 if ctx.l.h<445 and list.CanvasSize.Y.Offset>list.Size.Y.Offset then
  local header=plate.Header;local back=header.Back;local sw=math.min(85,header.Size.X.Offset*.21)
  local sx=back.Position.X.Offset-sw-4
  header.Title.Text="Partner"
  header.Title.Size=UDim2.fromOffset(math.max(26,sx-header.Title.Position.X.Offset-3),header.Title.Size.Y.Offset)
  local jump=button(header,"SectionJump","Actions ↓",sx,back.Position.Y.Offset,sw,44,function()
   local dest=list.CanvasPosition.Y>12 and 0 or math.min(actionY-29,list.CanvasSize.Y.Offset-list.Size.Y.Offset)
   list.CanvasPosition=Vector2.new(0,math.max(0,dest))
  end,themes.archive[2])
  list:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
   jump.Face.Label.Text=list.CanvasPosition.Y>12 and "Moves ↑" or "Actions ↓"
  end)
 end
end
local function confirm(ctx)
 -- Shown in the universal interaction window: trainer challenges as dialogue, everything else as a confirmation.
 local ext=RS:FindFirstChild("MeadowActivities")
 local Act=ext and require(ext)
 if Act and Act.present then
  local a=ctx.node;local v=a.id and ctx.snapshot().p.voxels[a.id]
  local trainer=a.title and a.title:match("^Challenge (.+)$")
  local d
  if trainer and a.description then
   d={mode="dialogue",title=a.title,icon="swords",dialogue=a.description,
    art={image=trainer=="Scout" and "scout" or Act.sprite("PreviewArtBadge","PreviewBadge")}}
  else
   d={mode="confirmation",title=a.title or "Confirm",icon="sparkle",message={title=a.title or "Are you sure?",text=a.description},
    art=v and {image=Act.sprite("PreviewArt"..v.species,"PrismHead"..v.species)} or nil}
  end
  d.buttons={{id="cancel",text="Cancel"},{id="go",text=a.action or "Confirm",primary=true,icon=trainer and "swords" or "sparkle"}}
  Act.present(ctx,"Confirm",d,{cancel=function() Act.leave(ctx) end,go=function() if a.doIt then a.doIt() end end})
  return
 end
 local a=ctx.node;local list=listpage(ctx,a.title or "Confirm")
 local w=list:GetAttribute("RowWidth");local v=a.id and ctx.snapshot().p.voxels[a.id]
 local size=math.min(63,w*.17)
 if v then picture(list,v.species,4,5,size,size) else glyph(list,"CBHeart",4,5,size,size)end
 lacquer(list,"DecisionPlate",size+8,0,w-size-10,71,P.tile,P.line,8)
 local message=W.wrap(list,"Description",a.description or a.title or "",size+17,3,w-size-21,66,math.clamp(w*.043,15,20),P.ink)
 W.fit(message,message.TextSize)
 local y=77;local half=(w-6)/2
 button(list,"Row_Cancel","Cancel",0,y,half,46,ctx.back,themes.archive[2],true)
 button(list,"Row_"..(a.action or "Confirm"),a.action or "Confirm",half+6,y,half,46,a.doIt,themes.danger[2])
 advance(list,y+50)
end

local function show(ctx)
 local page=ctx.node.name
 if page=="Bag" then return Menu.bag(ctx) elseif page=="Party" then return Menu.party(ctx) end
 if page=="Map" or page=="Log" or page=="Settings" then return Candy.open(ctx,page) end
 local p=ctx.snapshot().p
 local list
 if page=="Menu" then
  list=listpage(ctx,"Trainer menu")
  for _,q in {{"Party","Your Voxels"},{"Bag","Open your satchel"},{"Dex","Voxel Dex"},{"Map","Travel map"},{"Activities","Field activities"},{"Social","Nearby trainers"},{"Log","Battle log"},{"Settings","Settings"}} do
   if not ctx.battle() or table.find({"Party","Bag","Log","Settings"},q[1]) then Menu.row(list,q[2],nil,function() ctx.open(q[1]) end) end
  end
 elseif page=="Partner" then
  local v=p.voxels[ctx.node.id];if not v then return ctx.back() end
  return dossier(ctx,p,v)
 elseif page=="Learn" or page=="Replace" then
  local v=p.voxels[ctx.node.id];if not v then return ctx.back() end
  list=listpage(ctx,page=="Learn" and "Learn a move" or "Replace a move")
  Menu.summary(list,"CandyHead"..v.species,v.nickname or v.species,page=="Replace" and ("Choose a move to replace with "..ctx.node.move..".") or ("Level "..v.level.."  ·  "..#v.moves.." moves known"))
  if page=="Replace" then
   for n,old in v.moves do Menu.row(list,old,"Replace with "..ctx.node.move,function() ctx.send("Learn",{id=v.id,move=ctx.node.move,n=n},ctx.back) end,old) end
  else
   local available=0
   for n,move in ctx.content.species[v.species][9] do
    if not table.find(v.moves,move) then
     local unlocked=n<=v.level+1;local info=ctx.content.moves[move]
     Menu.row(list,move,unlocked and (info[1].." · Power "..info[3].." · "..info[6].." uses") or "Available at Lv. "..(n-1),unlocked and function()
      if #v.moves<4 then ctx.send("Learn",{id=v.id,move=move})
      else ctx.open("Replace",nil,{id=v.id,move=move}) end
     end or nil,move)
     available+=1
    end
   end
   if available==0 then Menu.row(list,"All species moves learned") end
  end
 elseif page=="Rename" then
  local a=ctx.node;list=listpage(ctx,"Rename your Voxel")
  local v=p.voxels[a.id];if not v then return ctx.back() end
  local width=list:GetAttribute("RowWidth")
  picture(list,v.species,3,1,68,68)
  text(list,"CurrentName",v.nickname or v.species,84,5,width-94,30,24,P.cream)
  text(list,"Identity",v.species.." · Lv. "..v.level,84,35,width-94,24,16,P.sky)
  local box=W.new("TextBox",list,"Nickname",{Text=a.draft or "",PlaceholderText="Enter a nickname",ClearTextOnFocus=false,TextSize=20,Font=Enum.Font.BuilderSansBold,TextColor3=P.ink,BackgroundColor3=P.cream,PlaceholderColor3=P.dim,BorderSizePixel=0})
  W.place(box,3,74,width-6,48);W.round(box,11);W.edge(box,P.pink,2)
  box:GetPropertyChangedSignal("Text"):Connect(function() a.draft=box.Text end)
  advance(list,131)
  Menu.row(list,"Save nickname","1–40 bytes. Roblox filters the name.",function()
   local name=box.Text:match("^%s*(.-)%s*$")
   if #name<1 or #name>40 then ctx.notify("Use a nickname between 1 and 40 bytes");return end
   ctx.send("Rename",{id=a.id,name=name},ctx.back)
  end)
 elseif page=="Confirm" then
  return confirm(ctx)
 elseif page=="Targets" then
  list=listpage(ctx,"Choose a target")
  local b=ctx.battle();local team=b and b.teams[ctx.slot()];if not team then return end
  for i,t in b.teams do local v=t.units[t.active];if t.side~=team.side and v.hp>0 then
   Menu.row(list,v.nickname or v.species,"Lv. "..v.level.."  ·  "..v.hp.."/"..ctx.max(v).." HP",function() ctx.round("Move",{id=ctx.node.move,target=i},ctx.close) end,nil,{portrait=v.species})
  end end
 else
  local ext=RS:FindFirstChild("MeadowActivities")
  if ext then return require(ext).open(ctx,page,ctx.node.marker) end
  list=listpage(ctx,page);Menu.row(list,"This activity is loading.")
 end
end
function Menu.show(ctx)
 show(ctx)
 local plate=ctx.root:FindFirstChild("SecondaryPage",true)
 if plate and plate:GetAttribute("Route") then return end
 local list=plate and plate:FindFirstChild("Entries")
 if not list then return end
 local available=list.Size.Y.Offset
 local needed=list.CanvasSize.Y.Offset
 if needed<=0 or needed>=available then return end
 local trim=math.floor(available-needed)
 -- Keep the same painted border and gutters when a page has only one or two choices.
 list.Size=UDim2.fromOffset(list.Size.X.Offset,available-trim)
 plate.Size=UDim2.fromOffset(plate.Size.X.Offset,plate.Size.Y.Offset-trim)
 plate.Position=plate.Position+UDim2.fromOffset(0,trim*.5)
end
return Menu
